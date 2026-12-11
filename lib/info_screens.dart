import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

/// First-launch public-data disclaimer (shown once, then remembered),
/// mirroring the SIM Owner Details app's guard.
abstract final class ToolDisclaimer {
  static const _shownKey = 'tool_disclaimer_shown_v1';

  static Future<bool> hasBeenShown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_shownKey) ?? false;
    } catch (_) {
      // No persistent store available (e.g. some test environments):
      // treat as already shown so the app flow is never blocked.
      return true;
    }
  }

  static Future<void> markAsShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_shownKey, true);
  }

  static Future<void> showIfNeeded(BuildContext context) async {
    if (await hasBeenShown() || !context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Please read — public data'),
        content: const SingleChildScrollView(
          child: Text(
            'SIM search results come from third-party / public-record '
            'databases and are provided for information only. They may be '
            'incomplete or outdated.\n\n'
            'Please verify details before relying on them, and never use '
            'this information to harass, defraud or misuse anyone\'s data. '
            'By continuing you accept this disclaimer.\n\n'
            'Location, IP, speed, device and network tools only show '
            'information about this device and connection.',
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () async {
              await markAsShown();
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: const Text('I understand'),
          ),
        ],
      ),
    );
  }
}

class _GuideEntry {
  const _GuideEntry(this.title, this.body);
  final String title;
  final String body;
}

const _guideEntries = [
  _GuideEntry(
    'Search by mobile number',
    'Open SIM Tools → Search Number, type the number (03xxxxxxxxx) and tap '
        'Search. The result shows the registered owner name, CNIC, network, '
        'address, city and province when available. You can call, copy, '
        'share or save a PDF report of the result.',
  ),
  _GuideEntry(
    'Search by CNIC',
    'In the same screen, switch to the "By CNIC" tab and enter the '
        '13-digit CNIC (without dashes). Linked SIMs registered against '
        'that CNIC are listed.',
  ),
  _GuideEntry(
    'Paid SIM lookup',
    'If a number is not in the database, open Paid SIM Lookup, create a '
        'request, send the fee with JazzCash or Easypaisa, upload the '
        'payment screenshot, and the verified details will appear '
        'in the request once approved.',
  ),
  _GuideEntry(
    'Today\'s packages',
    'Browse every Jazz, Warid, Ufone, Telenor, Zong and PTCL offer on the '
        'home screen, search by name or activation code, save favourites, '
        'and subscribe with one tap (USSD/SMS). Packages work offline.',
  ),
  _GuideEntry(
    'Live location',
    'Shows your own device GPS coordinates after you grant the location '
        'permission. Copy or share them, or open the position in Maps. '
        'This cannot locate any other person or number.',
  ),
  _GuideEntry(
    'Internet speed test',
    'Measures ping, download and upload speed against our speed servers. '
        'Run it a couple of times for a stable reading; results vary with '
        'signal and network load.',
  ),
  _GuideEntry(
    'Check IP, network & country code',
    'Check IP shows your public IP, ISP and approximate region. SIM '
        'Network Type detects the operator from a Pakistani number prefix '
        'and shows this device\'s connection type. Country Code identifies '
        'the dialling code of any international number.',
  ),
  _GuideEntry(
    'Device info & CNIC portal',
    'Device Info summarises this phone\'s model, OS, hardware and battery. '
        'The CNIC Web Portal opens cnic.sims.pk inside the app.',
  ),
  _GuideEntry(
    'AI assistant & Get Pro',
    'The AI assistant answers questions about packages, prices and codes. '
        'Get Pro (JazzCash/Easypaisa) unlocks unlimited searches and '
        'priority lookups after payment verification.',
  ),
];

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'User Guide',
      subtitle: 'How every tool works',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          for (final entry in _guideEntries) ...[
            NeumorphicSurface(
              radius: 23,
              depth: 5,
              color: AppColors.surfaceBright,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    entry.body,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          const Text(
            'All Network Packages — Call, SMS and internet offers from '
            'every major Pakistani network, plus SIM tools.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
