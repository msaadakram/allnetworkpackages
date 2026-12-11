import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'app_theme.dart';
import 'lookup_api.dart';
import 'payment_api.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

/// Get Pro: pay by JazzCash/Easypaisa (manual wallet flow handled by the
/// same backend as the SIM Owner app), submit the transaction ID or a
/// payment screenshot, and Pro activates after admin approval.
class UpgradeScreen extends StatefulWidget {
  const UpgradeScreen({super.key});

  @override
  State<UpgradeScreen> createState() => _UpgradeScreenState();
}

class _UpgradeScreenState extends State<UpgradeScreen> {
  final _tidController = TextEditingController();
  late Future<(PaymentConfig, PaymentEntitlement)> _loadFuture;

  PaymentConfig? _config;
  String? _selectedPlanId;
  String? _selectedMethodId;
  PaymentOrder? _order;
  bool _creating = false;
  bool _submitting = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  @override
  void dispose() {
    _tidController.dispose();
    super.dispose();
  }

  Future<(PaymentConfig, PaymentEntitlement)> _load() async {
    final config = await PaymentApi.config();
    PaymentEntitlement entitlement;
    try {
      entitlement = await PaymentApi.entitlement();
    } catch (_) {
      entitlement = const PaymentEntitlement(
        proActive: false,
        proExpiresAt: null,
        serverTime: null,
      );
    }
    _config = config;
    _selectedPlanId ??= config.plans.isEmpty ? null : config.plans.first.id;
    _selectedMethodId ??=
        config.methods.isEmpty ? null : config.methods.first.id;
    return (config, entitlement);
  }

  void _refresh() {
    setState(() => _loadFuture = _load());
  }

  Future<void> _createOrder() async {
    final planId = _selectedPlanId;
    final methodId = _selectedMethodId;
    if (planId == null || methodId == null || _creating) return;
    setState(() => _creating = true);
    try {
      final order = await PaymentApi.createOrder(
        planId: planId,
        method: methodId,
      );
      if (!mounted) return;
      setState(() => _order = order);
      showToolMessage(
        context,
        'Order ${order.orderCode} created. Please send Rs. '
        '${order.amountPkr} and submit the transaction ID.',
      );
    } on PaymentApiException catch (error) {
      if (!mounted) return;
      showToolMessage(context, error.message);
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'Could not create the order.');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _submitTid() async {
    final order = _order;
    final tid = _tidController.text.trim();
    if (order == null || _submitting) return;
    if (tid.isEmpty) {
      showToolMessage(context, 'Please enter the transaction ID.');
      return;
    }
    setState(() => _submitting = true);
    try {
      final updated = await PaymentApi.submit(
        orderCode: order.orderCode,
        transactionId: tid,
      );
      if (!mounted) return;
      setState(() => _order = updated);
      showToolMessage(
        context,
        'Submitted. We will verify it and activate Pro shortly.',
      );
    } on PaymentApiException catch (error) {
      if (!mounted) return;
      showToolMessage(context, error.message);
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'Could not submit the transaction ID.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _uploadReceipt() async {
    final order = _order;
    if (order == null || _submitting) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      final bytes = await picked.readAsBytes();
      final result = await PaymentApi.uploadReceipt(
        orderCode: order.orderCode,
        bytes: bytes,
        mimeType: LookupApi.detectMime(bytes),
      );
      if (!mounted) return;
      if (result.order != null) setState(() => _order = result.order);
      showToolMessage(
        context,
        result.message.isEmpty
            ? 'Screenshot uploaded. We will verify it and activate Pro.'
            : result.message,
      );
    } on PaymentApiException catch (error) {
      if (!mounted) return;
      showToolMessage(context, error.message);
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'Could not upload the screenshot.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _checkStatus() async {
    final order = _order;
    if (order == null || _checking) return;
    setState(() => _checking = true);
    try {
      final updated = await PaymentApi.status(order.orderCode);
      if (!mounted) return;
      setState(() => _order = updated);
      if (updated.isApproved) {
        showToolMessage(context, 'Payment approved — Pro is active. Thank you!');
        _refresh();
      } else if (updated.isRejected) {
        showToolMessage(
          context,
          'This payment was rejected. Please contact support.',
        );
      } else {
        showToolMessage(
          context,
          'Status: ${updated.status}. Verification usually takes a few minutes.',
        );
      }
    } on PaymentApiException catch (error) {
      if (!mounted) return;
      showToolMessage(context, error.message);
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'Could not check the payment status.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  String _dateText(DateTime? date) {
    if (date == null) return '--';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'Get Pro',
      subtitle: 'Unlimited searches, no waiting',
      child: FutureBuilder<(PaymentConfig, PaymentEntitlement)>(
        future: _loadFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: PremiumLoadingIndicator(size: 52));
          }
          if (snapshot.hasError) {
            return ToolMessageState(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load plans',
              message:
                  'Payment options could not be loaded. '
                  'Check your internet connection and try again.',
              actionLabel: 'Retry',
              onAction: _refresh,
            );
          }

          final (config, entitlement) = snapshot.data!;
          final method = _config?.methodById(_selectedMethodId ?? '');

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              if (entitlement.proActive)
                InfoRowsCard(
                  title: 'Pro is active',
                  rows: [
                    ('Status', 'Active'),
                    ('Valid until', _dateText(entitlement.proExpiresAt)),
                  ],
                )
              else
                const InfoRowsCard(
                  title: 'Pro benefits',
                  rows: [
                    ('Searches', 'Unlimited SIM / CNIC lookups'),
                    ('Paid lookup', 'Priority manual lookups'),
                    ('Access', 'Latest SIM database features'),
                  ],
                ),
              const SizedBox(height: 18),
              const PremiumSectionTitle(title: 'Choose a plan'),
              const SizedBox(height: 10),
              for (final plan in config.plans) ...[
                _SelectableTile(
                  title: plan.title,
                  subtitle: plan.description,
                  trailing: 'Rs. ${plan.amountPkr}',
                  selected: _selectedPlanId == plan.id,
                  onTap: () => setState(() => _selectedPlanId = plan.id),
                ),
                const SizedBox(height: 10),
              ],
              const PremiumSectionTitle(title: 'Payment method'),
              const SizedBox(height: 10),
              for (final paymentMethod in config.methods) ...[
                _SelectableTile(
                  title: paymentMethod.name,
                  subtitle:
                      '${paymentMethod.number} (${paymentMethod.accountName})',
                  trailing: '',
                  selected: _selectedMethodId == paymentMethod.id,
                  onTap: () =>
                      setState(() => _selectedMethodId = paymentMethod.id),
                ),
                const SizedBox(height: 10),
              ],
              GradientActionButton(
                label: _creating ? 'Creating order…' : 'Create Order',
                icon: Icons.workspace_premium_rounded,
                height: 52,
                compact: true,
                onPressed: (_creating || !config.canPay) ? null : _createOrder,
              ),
              if (_order != null) ...[
                const SizedBox(height: 20),
                _orderCard(method),
              ],
              if (config.instructions.isNotEmpty) ...[
                const SizedBox(height: 16),
                InfoRowsCard(
                  title: 'How it works',
                  rows: [
                    for (var i = 0; i < config.instructions.length; i++)
                      ('${i + 1}.', config.instructions[i]),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _orderCard(PaymentMethod? method) {
    final order = _order!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoRowsCard(
          title: 'Order ${order.orderCode}',
          rows: [
            ('Plan', order.planTitle),
            ('Amount', 'Rs. ${order.amountPkr} (send exact amount)'),
            ('Method', order.methodName),
            ('Wallet number', method?.number ?? '--'),
            ('Account name', method?.accountName ?? '--'),
            ('Status', order.status),
            if (order.expiresAt != null)
              ('Order expires', _dateText(order.expiresAt)),
          ],
        ),
        const SizedBox(height: 14),
        PremiumTextField(
          controller: _tidController,
          hintText: 'Enter transaction ID (TID)',
          prefixIcon: Icons.receipt_long_rounded,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 12),
        GradientActionButton(
          label: _submitting ? 'Submitting…' : 'Submit Transaction ID',
          icon: Icons.send_rounded,
          height: 50,
          compact: true,
          onPressed: _submitting ? null : _submitTid,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GradientActionButton(
                label: 'Upload Screenshot',
                icon: Icons.image_rounded,
                height: 48,
                compact: true,
                onPressed: _submitting ? null : _uploadReceipt,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GradientActionButton(
                label: _checking ? 'Checking…' : 'Check Status',
                icon: Icons.refresh_rounded,
                height: 48,
                compact: true,
                onPressed: _checking ? null : _checkStatus,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SelectableTile extends StatelessWidget {
  const _SelectableTile({
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      radius: 20,
      depth: 5,
      color: selected ? AppColors.surface : AppColors.surfaceBright,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      border: selected
          ? Border.all(color: AppColors.primary, width: 1.5)
          : null,
      child: Row(
        children: [
          Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing.isNotEmpty)
            Text(
              trailing,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
        ],
      ),
    );
  }
}
