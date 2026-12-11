import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'ip_lookup_api.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

/// Shows this device's public IP address, ISP and approximate region.
class CheckIpScreen extends StatefulWidget {
  const CheckIpScreen({super.key});

  @override
  State<CheckIpScreen> createState() => _CheckIpScreenState();
}

class _CheckIpScreenState extends State<CheckIpScreen> {
  late Future<Map<String, String>> _detailsFuture;

  @override
  void initState() {
    super.initState();
    _detailsFuture = IpLookupApi.fetchMyIpDetails();
  }

  void _retry() {
    setState(() {
      _detailsFuture = IpLookupApi.fetchMyIpDetails();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'Check IP Address',
      subtitle: 'Your public IP & network provider',
      actions: [
        PremiumIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'Refresh',
          onPressed: _retry,
        ),
      ],
      child: FutureBuilder<Map<String, String>>(
        future: _detailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: PremiumLoadingIndicator(size: 52));
          }
          if (snapshot.hasError) {
            return ToolMessageState(
              icon: Icons.cloud_off_rounded,
              title: 'Could not fetch IP details',
              message:
                  'Unable to fetch your public IP right now. '
                  'Check your internet connection and try again.',
              actionLabel: 'Try again',
              onAction: _retry,
            );
          }
          final details = snapshot.data ?? const <String, String>{};
          String value(String key) => details[key]?.trim().isNotEmpty == true
              ? details[key]!
              : '--';

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              NeumorphicSurface(
                radius: 26,
                depth: 6,
                color: AppColors.surfaceBright,
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    const Icon(
                      Icons.public_rounded,
                      color: AppColors.primary,
                      size: 40,
                    ),
                    const SizedBox(height: 10),
                    SelectableText(
                      value('ip'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    PremiumBadge(label: value('type')),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              InfoRowsCard(
                title: 'Connection details',
                rows: [
                  ('ISP', value('isp')),
                  ('Organization', value('org')),
                  ('City', value('city')),
                  ('Region', value('region')),
                  ('Country', value('country')),
                  ('Timezone', value('timezone')),
                ],
              ),
              const SizedBox(height: 16),
              GradientActionButton(
                label: 'Copy IP Address',
                icon: Icons.copy_rounded,
                height: 50,
                compact: true,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: value('ip')));
                  if (!context.mounted) return;
                  showToolMessage(context, 'IP address copied.');
                },
              ),
              const SizedBox(height: 12),
              const Text(
                'Your location from IP is approximate (city/region level) '
                'and may differ from your exact GPS position.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted, fontSize: 11),
              ),
            ],
          );
        },
      ),
    );
  }
}
