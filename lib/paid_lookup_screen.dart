import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'app_theme.dart';
import 'lookup_api.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

/// Manual paid SIM lookup: create a request for a number, pay via
/// JazzCash/Easypaisa, upload the payment screenshot, and the delivered
/// owner details appear here once an admin approves them.
class PaidLookupScreen extends StatefulWidget {
  const PaidLookupScreen({this.initialNumber, super.key});

  final String? initialNumber;

  @override
  State<PaidLookupScreen> createState() => _PaidLookupScreenState();
}

class _PaidLookupScreenState extends State<PaidLookupScreen> {
  final _numberController = TextEditingController();
  late Future<LookupListResult> _listFuture;
  bool _creating = false;
  String? _uploadingForId;

  @override
  void initState() {
    super.initState();
    if (widget.initialNumber != null) {
      _numberController.text = widget.initialNumber!;
    }
    _listFuture = LookupApi.list();
  }

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() => _listFuture = LookupApi.list());
  }

  Future<void> _create() async {
    FocusScope.of(context).unfocus();
    final digits = _numberController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (!RegExp(r'^03\d{9}$').hasMatch(digits)) {
      showToolMessage(
        context,
        'Please enter a valid mobile number (03xxxxxxxxx).',
      );
      return;
    }
    setState(() => _creating = true);
    try {
      final result = await LookupApi.create(digits);
      if (!mounted) return;
      showToolMessage(
        context,
        result.existing
            ? 'You already have an open request for this number.'
            : 'Lookup request created. Please send the payment and '
                  'upload the screenshot.',
      );
      _numberController.clear();
      _refresh();
    } on LookupApiException catch (error) {
      if (!mounted) return;
      showToolMessage(context, error.message);
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'Could not create the lookup request.');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _uploadReceipt(LookupRequest request) async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingForId = request.id);
    try {
      final bytes = await picked.readAsBytes();
      final mime = LookupApi.detectMime(bytes);
      final result = await LookupApi.uploadReceipt(
        requestId: request.id,
        bytes: bytes,
        mimeType: mime,
      );
      if (!mounted) return;
      showToolMessage(
        context,
        result.message.isEmpty
            ? 'Receipt uploaded. We will review it and deliver your result.'
            : result.message,
      );
      _refresh();
    } on LookupApiException catch (error) {
      if (!mounted) return;
      showToolMessage(context, error.message);
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'Could not upload the receipt.');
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

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'Paid SIM Lookup',
      subtitle: 'Manual lookup by our team',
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
                InfoRowsCard(
                  title: 'Payment details',
                  rows: [
                    ('Amount', 'Rs. ${payment.amountPkr}'),
                    ('Delivery time', 'Within ${payment.etaHours} hours'),
                    for (final method in payment.methods)
                      (method.name, method.number),
                  ],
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
                    uploading: _uploadingForId == request.id,
                    onUploadReceipt: request.isAwaitingReceipt
                        ? () => _uploadReceipt(request)
                        : null,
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

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.status,
    required this.uploading,
    required this.onUploadReceipt,
  });

  final LookupRequest request;
  final (String, Color) status;
  final bool uploading;
  final VoidCallback? onUploadReceipt;

  @override
  Widget build(BuildContext context) {
    final owner = request.ownerData;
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
          const SizedBox(height: 10),
          Text(
            'Code: ${request.lookupCode} • Rs. ${request.amountPkr} • '
            'ETA ${request.etaHours}h',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
          ),
          if (request.adminNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              request.adminNote,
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
          ],
          if (onUploadReceipt != null) ...[
            const SizedBox(height: 14),
            GradientActionButton(
              label: uploading ? 'Uploading…' : 'Upload Payment Screenshot',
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
