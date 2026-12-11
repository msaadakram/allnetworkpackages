import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'app_actions.dart';
import 'app_theme.dart';
import 'lookup_api.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

typedef LookupListLoader = Future<LookupListResult> Function();
typedef LookupCreator = Future<LookupCreateResult> Function(String simNumber);
typedef LookupReceiptUploader = Future<LookupReceiptResult> Function({
  required String requestId,
  required Uint8List bytes,
  required String mimeType,
});

/// Manual paid SIM lookup — the same service, backend and wallet flow as
/// the SIM Owner Details app: create a request for a number, pay via
/// JazzCash/Easypaisa, upload the payment screenshot, and the owner
/// details are delivered here once an admin approves the payment.
/// Used automatically when a free search finds no record.
class PaidLookupScreen extends StatefulWidget {
  const PaidLookupScreen({
    this.initialNumber,
    this.listLoader,
    this.creator,
    this.receiptUploader,
    super.key,
  });

  final String? initialNumber;

  /// Test seams (default to the real backend APIs in production).
  final LookupListLoader? listLoader;
  final LookupCreator? creator;
  final LookupReceiptUploader? receiptUploader;

  @override
  State<PaidLookupScreen> createState() => _PaidLookupScreenState();
}

class _PaidLookupScreenState extends State<PaidLookupScreen> {
  final _numberController = TextEditingController();
  late Future<LookupListResult> _listFuture;
  bool _creating = false;
  String? _uploadingForId;

  Timer? _pollTimer;
  bool _polling = false;
  Map<String, String> _statusById = const {};

  LookupListLoader get _loadListFn => widget.listLoader ?? LookupApi.list;
  LookupCreator get _createFn => widget.creator ?? LookupApi.create;
  LookupReceiptUploader get _uploadFn =>
      widget.receiptUploader ?? LookupApi.uploadReceipt;

  @override
  void initState() {
    super.initState();
    if (widget.initialNumber != null) {
      _numberController.text = widget.initialNumber!;
    }
    _listFuture = _loadList();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _numberController.dispose();
    super.dispose();
  }

  Future<LookupListResult> _loadList({bool notify = false}) async {
    final result = await _loadListFn();
    _handleResult(result, notify: notify);
    return result;
  }

  void _handleResult(LookupListResult result, {required bool notify}) {
    final previous = _statusById;
    final next = <String, String>{
      for (final request in result.requests) request.id: request.status,
    };
    if (notify && mounted) {
      for (final request in result.requests) {
        final oldStatus = previous[request.id];
        if (oldStatus == null || oldStatus == request.status) continue;
        if (request.isDelivered) {
          showToolMessage(
            context,
            'Owner details for ${request.simNumber} are ready.',
          );
        } else if (request.isRejected) {
          showToolMessage(
            context,
            'Lookup for ${request.simNumber} was rejected.',
          );
        }
      }
    }
    _statusById = next;
    _syncPolling(result.requests);
  }

  void _syncPolling(List<LookupRequest> requests) {
    final shouldPoll = requests.any((r) => r.isPendingReview || r.isVerified);
    if (shouldPoll && _pollTimer == null) {
      _pollTimer = Timer.periodic(const Duration(seconds: 20), (_) => _poll());
    } else if (!shouldPoll) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  Future<void> _poll() async {
    if (_polling || !mounted) return;
    _polling = true;
    try {
      final result = await _loadList(notify: true);
      if (!mounted) return;
      setState(() => _listFuture = Future.value(result));
    } catch (_) {
      // Polling is best-effort; the refresh button remains available.
    } finally {
      _polling = false;
    }
  }

  void _refresh() {
    setState(() => _listFuture = _loadList(notify: true));
  }

  Future<void> _copy(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    showToolMessage(context, '$label copied.');
  }

  Future<void> _create() async {
    FocusScope.of(context).unfocus();
    final digits = _numberController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (!RegExp(r'^03\d{9}$').hasMatch(digits)) {
      showToolMessage(
        context,
        'Enter a valid 11-digit number starting with 03.',
      );
      return;
    }
    setState(() => _creating = true);
    try {
      final result = await _createFn(digits);
      if (!mounted) return;
      showToolMessage(
        context,
        result.existing
            ? 'Resuming your existing lookup request.'
            : 'Lookup ${result.request.lookupCode} is ready. '
                  'Send exactly Rs ${result.request.amountPkr} to one of '
                  'the wallets below, then upload the screenshot.',
      );
      _numberController.clear();
      _refresh();
    } on LookupApiException catch (error) {
      if (!mounted) return;
      showToolMessage(context, error.message);
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'Could not start the lookup. Please try again.');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  String _receiptFeedback(LookupReceiptResult result, LookupRequest request) {
    final receipt = result.receipt;
    if (receipt != null && receipt.checked) {
      final wallet = receipt.wallet.isNotEmpty ? ' ${receipt.wallet}' : '';
      final amount = receipt.amountPkr != null
          ? ' of Rs ${receipt.amountPkr}'
          : '';
      return 'Receipt received. It looks like a$wallet payment$amount. '
          'Our team will verify it and send the owner details within '
          '${request.etaHours} hours.';
    }
    if (result.message.isNotEmpty) return result.message;
    return 'Receipt received. Our team will verify it and send the '
        'owner details within ${request.etaHours} hours.';
  }

  Future<void> _uploadReceipt(LookupRequest request) async {
    if (_uploadingForId != null) return;
    if (!request.isAwaitingReceipt && !request.isPendingReview) return;

    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingForId = request.id);
    try {
      final bytes = await picked.readAsBytes();
      final mime = LookupApi.detectMime(bytes);
      final result = await _uploadFn(
        requestId: request.id,
        bytes: bytes,
        mimeType: mime,
      );
      if (!mounted) return;
      showToolMessage(context, _receiptFeedback(result, request));
      _refresh();
    } on LookupApiException catch (error) {
      if (!mounted) return;
      showToolMessage(context, error.message);
    } catch (_) {
      if (!mounted) return;
      showToolMessage(
        context,
        'Could not upload the receipt. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _uploadingForId = null);
    }
  }

  (String, Color) _statusStyle(LookupRequest request) {
    if (request.isDelivered) return ('Delivered', AppColors.success);
    if (request.isRejected) return ('Rejected', AppColors.danger);
    if (request.isVerified) return ('Verified', AppColors.primary);
    if (request.isPendingReview) return ('Pending review', AppColors.warning);
    return ('Awaiting payment', AppColors.warning);
  }

  String _stepText(LookupRequest request) {
    if (request.isAwaitingReceipt) {
      return 'Step 2 of 4 · Pay Rs ${request.amountPkr} and upload the receipt';
    }
    if (request.isPendingReview) {
      return 'Step 3 of 4 · Receipt under review (within ${request.etaHours} hours)';
    }
    if (request.isVerified) {
      return 'Step 3 of 4 · Payment verified — preparing your details';
    }
    if (request.isDelivered) return 'Completed · details delivered below';
    return 'Rejected — you can start a new lookup';
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'Paid SIM Lookup',
      subtitle: 'Manual lookup by our team',
      actions: [
        PremiumIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'Refresh requests',
          onPressed: _refresh,
        ),
      ],
      child: FutureBuilder<LookupListResult>(
        future: _listFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: PremiumLoadingIndicator(size: 52));
          }
          if (snapshot.hasError) {
            return ToolMessageState(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load requests',
              message:
                  'Your lookup requests could not be loaded. '
                  'Check your internet connection and try again.',
              actionLabel: 'Retry',
              onAction: _refresh,
            );
          }

          final result =
              snapshot.data ??
              const LookupListResult(requests: [], payment: null);
          final payment = result.payment;

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              const Text(
                'Owner details for this number are not in the free '
                'database. This is a manual paid service: send the '
                'number, pay the fee to JazzCash or Easypaisa, upload '
                'the payment screenshot, and verified details are '
                'delivered here.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              PremiumTextField(
                controller: _numberController,
                hintText: 'Enter mobile number (03xxxxxxxxx)',
                prefixIcon: Icons.phone_iphone_rounded,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _create(),
              ),
              const SizedBox(height: 12),
              GradientActionButton(
                label: _creating ? 'Creating…' : 'Start Paid Lookup',
                icon: Icons.support_agent_rounded,
                height: 52,
                compact: true,
                onPressed: _creating ? null : _create,
              ),
              if (payment != null) ...[
                const SizedBox(height: 16),
                _PaymentInfoCard(
                  payment: payment,
                  onCopyNumber: (method) =>
                      _copy(method.number, '${method.name} number'),
                ),
              ],
              const SizedBox(height: 20),
              const PremiumSectionTitle(title: 'My requests'),
              const SizedBox(height: 12),
              if (result.requests.isEmpty)
                const ToolMessageState(
                  icon: Icons.request_page_outlined,
                  title: 'No requests yet',
                  message:
                      'Enter a number above to start a paid lookup. '
                      'Most results are delivered within a few hours '
                      'after payment approval.',
                )
              else
                for (final request in result.requests) ...[
                  _RequestCard(
                    request: request,
                    status: _statusStyle(request),
                    stepText: _stepText(request),
                    uploading: _uploadingForId == request.id,
                    onUploadReceipt:
                        (request.isAwaitingReceipt || request.isPendingReview)
                        ? () => _uploadReceipt(request)
                        : null,
                    onCopy: _copy,
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _PaymentInfoCard extends StatelessWidget {
  const _PaymentInfoCard({required this.payment, required this.onCopyNumber});

  final LookupPaymentInfo payment;
  final ValueChanged<LookupPaymentMethod> onCopyNumber;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      radius: 23,
      depth: 5,
      color: AppColors.surfaceBright,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Send Rs ${payment.amountPkr}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              PremiumBadge(
                label: 'ETA ${payment.etaHours}h',
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!payment.canPay)
            const Text(
              'No wallet is configured right now. Please contact support.',
              style: TextStyle(color: AppColors.danger, fontSize: 12.5),
            )
          else
            for (final method in payment.methods) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.outline.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            method.name,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            method.number,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                          if (method.accountName.isNotEmpty)
                            Text(
                              method.accountName,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    PremiumIconButton(
                      icon: Icons.copy_rounded,
                      tooltip: 'Copy ${method.name} number',
                      onPressed: () => onCopyNumber(method),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          if (payment.instructions.isNotEmpty) ...[
            const SizedBox(height: 2),
            for (final line in payment.instructions)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        line,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 6),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.shield_rounded, color: AppColors.primary, size: 15),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Upload the successful payment screen. '
                  'Never send your PIN or OTP.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.status,
    required this.stepText,
    required this.uploading,
    required this.onUploadReceipt,
    required this.onCopy,
  });

  final LookupRequest request;
  final (String, Color) status;
  final String stepText;
  final bool uploading;
  final VoidCallback? onUploadReceipt;
  final Future<void> Function(String value, String label) onCopy;

  String? get _receiptText {
    final receipt = request.receipt;
    if (receipt == null) return null;
    if (receipt.checked) {
      final wallet = receipt.wallet.isNotEmpty ? ' ${receipt.wallet}' : '';
      final amount = receipt.amountPkr != null
          ? ' of Rs ${receipt.amountPkr}'
          : '';
      final match = receipt.amountMatches ? ' Amount verified.' : '';
      return 'Receipt received — it looks like a$wallet payment$amount.'
          '$match Our team will verify it and send the details within '
          '${request.etaHours} hours.';
    }
    return 'Receipt received. Our team will verify it manually and send '
        'the details within ${request.etaHours} hours.';
  }

  Future<void> _shareOwner(LookupOwnerData owner) async {
    try {
      await AppActions.share(
        'SIM Owner Details',
        'SIM Owner Details\n\n'
            'Number: ${request.simNumber}\n'
            'Name: ${owner.name}\n'
            'CNIC: ${owner.cnic}\n'
            'Operator: ${owner.operator}\n'
            'Address: ${owner.address}\n'
            'City: ${owner.city}\n'
            'Province: ${owner.province}',
      );
    } catch (_) {
      // Sharing unavailable on this device; copy actions still work.
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = request.ownerData;
    final receiptText = _receiptText;
    return NeumorphicSurface(
      radius: 23,
      depth: 5,
      color: AppColors.surfaceBright,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  request.simNumber,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              PremiumBadge(label: status.$1, color: status.$2),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            stepText,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Code: ${request.lookupCode} • Rs. ${request.amountPkr} • '
                  'ETA ${request.etaHours}h',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copy lookup code',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.copy_rounded, size: 16),
                color: AppColors.primary,
                onPressed: () => onCopy(request.lookupCode, 'Lookup code'),
              ),
            ],
          ),
          if (receiptText != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.outline.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.primary,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      receiptText,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (request.adminNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Admin note: ${request.adminNote}',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
          if (request.isDelivered && owner != null && owner.hasData) ...[
            const SizedBox(height: 12),
            InfoRowsCard(
              title: 'Owner details',
              rows: [
                ('Name', owner.name),
                ('CNIC', owner.cnic),
                ('Operator', owner.operator),
                ('Address', owner.address),
                ('City', owner.city),
                ('Province', owner.province),
                ('Notes', owner.notes),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GradientActionButton(
                    label: 'Share Details',
                    icon: Icons.share_rounded,
                    height: 46,
                    compact: true,
                    onPressed: () => _shareOwner(owner),
                  ),
                ),
                const SizedBox(width: 10),
                PremiumIconButton(
                  icon: Icons.copy_rounded,
                  tooltip: 'Copy number',
                  onPressed: () => onCopy(request.simNumber, 'Number'),
                ),
                const SizedBox(width: 10),
                PremiumIconButton(
                  icon: Icons.badge_rounded,
                  tooltip: 'Copy CNIC',
                  onPressed: owner.cnic.isEmpty
                      ? null
                      : () => onCopy(owner.cnic, 'CNIC'),
                ),
              ],
            ),
          ],
          if (onUploadReceipt != null) ...[
            const SizedBox(height: 14),
            GradientActionButton(
              label: uploading
                  ? 'Checking receipt…'
                  : request.isPendingReview
                  ? 'Upload a Clearer Screenshot'
                  : 'Upload Payment Screenshot',
              icon: Icons.upload_file_rounded,
              height: 48,
              compact: true,
              onPressed: uploading ? null : onUploadReceipt,
            ),
          ],
        ],
      ),
    );
  }
}
