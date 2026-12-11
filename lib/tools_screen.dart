import 'package:flutter/material.dart';

import 'ai_chat_screen.dart';
import 'app_theme.dart';
import 'check_ip_screen.dart';
import 'cnic_webview_screen.dart';
import 'country_code_screen.dart';
import 'device_info_screen.dart';
import 'info_screens.dart';
import 'live_location_screen.dart';
import 'paid_lookup_screen.dart';
import 'premium_ui.dart';
import 'saved_reports_screen.dart';
import 'sim_network_screen.dart';
import 'sim_search_screen.dart';
import 'speed_test_screen.dart';
import 'tool_widgets.dart';
import 'upgrade_screen.dart';

class _ToolEntry {
  const _ToolEntry(this.icon, this.title, this.subtitle, this.open);

  final IconData icon;
  final String title;
  final String subtitle;
  final WidgetBuilder open;
}

final _allTools = <_ToolEntry>[
  _ToolEntry(
    Icons.search_rounded,
    'Search Number',
    'Lookup mobile number ownership & operator details.',
    (_) => const SimSearchScreen(),
  ),
  _ToolEntry(
    Icons.credit_card_rounded,
    'Search By CNIC',
    'Find SIMs linked to a 13-digit CNIC.',
    (_) => const SimSearchScreen(initialTab: 1),
  ),
  _ToolEntry(
    Icons.place_rounded,
    'Live Location',
    'Your device GPS coordinates — copy, share, open in Maps.',
    (_) => const LiveLocationScreen(),
  ),
  _ToolEntry(
    Icons.speed_rounded,
    'Internet Speed Test',
    'Ping, download & upload speed.',
    (_) => const SpeedTestScreen(),
  ),
  _ToolEntry(
    Icons.public_rounded,
    'CNIC Web Portal',
    'Open cnic.sims.pk inside the app.',
    (_) => const CnicWebViewScreen(),
  ),
  _ToolEntry(
    Icons.language_rounded,
    'Check IP Address',
    'Public IP, ISP & approximate region.',
    (_) => const CheckIpScreen(),
  ),
  _ToolEntry(
    Icons.signal_cellular_alt_rounded,
    'SIM Network Type',
    'Operator by number prefix & this device\'s connection.',
    (_) => const SimNetworkScreen(),
  ),
  _ToolEntry(
    Icons.dialpad_rounded,
    'Check Country Code',
    'Country dialing code for any number.',
    (_) => const CountryCodeScreen(),
  ),
  _ToolEntry(
    Icons.smartphone_rounded,
    'Device Info',
    'Model, OS, hardware & battery specs.',
    (_) => const DeviceInfoScreen(),
  ),
  _ToolEntry(
    Icons.smart_toy_rounded,
    'AI Assistant',
    'Ask about packages, prices & codes.',
    (_) => const AiChatScreen(),
  ),
  _ToolEntry(
    Icons.support_agent_rounded,
    'Paid SIM Lookup',
    'Manual lookup delivered after payment approval.',
    (_) => const PaidLookupScreen(),
  ),
  _ToolEntry(
    Icons.workspace_premium_rounded,
    'Get Pro',
    'Unlimited searches with JazzCash / Easypaisa.',
    (_) => const UpgradeScreen(),
  ),
  _ToolEntry(
    Icons.folder_open_rounded,
    'Saved Reports',
    'Your saved SIM search PDF reports.',
    (_) => const SavedReportsScreen(),
  ),
  _ToolEntry(
    Icons.menu_book_rounded,
    'User Guide',
    'How every tool works.',
    (_) => const GuideScreen(),
  ),
];

void openTool(BuildContext context, WidgetBuilder builder) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: builder),
  );
}

/// Full tools hub (all SIM Owner–style features, in the Packages app).
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'SIM Tools',
      subtitle: 'Search, speed, location, IP & more',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 720
              ? 3
              : constraints.maxWidth >= 420
              ? 2
              : 1;
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 118,
            ),
            itemCount: _allTools.length,
            itemBuilder: (context, index) {
              final tool = _allTools[index];
              return _ToolTile(
                icon: tool.icon,
                title: tool.title,
                subtitle: tool.subtitle,
                onTap: () => openTool(context, tool.open),
              );
            },
          );
        },
      ),
    );
  }
}

/// Compact tools strip shown on the Home screen (quick access to the
/// four most-used tools plus the full hub).
class ToolsHomeSection extends StatelessWidget {
  const ToolsHomeSection({super.key});

  @override
  Widget build(BuildContext context) {
    final quick = [_allTools[0], _allTools[1], _allTools[3], _allTools[9]];
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 26, 18, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: PremiumSectionTitle(
                  title: 'SIM Tools',
                  subtitle: 'Owner search, speed test, AI & more',
                ),
              ),
              TextButton.icon(
                onPressed: () => openTool(
                  context,
                  (_) => const ToolsScreen(),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: const Text('All tools'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 640 ? 4 : 2;
              final toolWidth =
                  (constraints.maxWidth - 12 * (columns - 1)) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final tool in quick)
                    SizedBox(
                      width: toolWidth,
                      child: _ToolTile(
                        icon: tool.icon,
                        title: tool.title,
                        subtitle: tool.subtitle,
                        compact: true,
                        onTap: () => openTool(context, tool.open),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      radius: 22,
      depth: 5,
      color: AppColors.surfaceBright,
      padding: EdgeInsets.all(compact ? 13 : 16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NeumorphicInset(
            radius: 14,
            depth: 4,
            padding: const EdgeInsets.all(9),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: compact ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
