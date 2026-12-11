import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

/// Two checks in one place (mirrors the SIM Owner app):
/// 1. Operator detection from a Pakistani mobile number prefix.
/// 2. This device's current connection type (Wi-Fi / mobile data / …).
class SimNetworkScreen extends StatefulWidget {
  const SimNetworkScreen({super.key});

  @override
  State<SimNetworkScreen> createState() => _SimNetworkScreenState();
}

class _SimNetworkScreenState extends State<SimNetworkScreen> {
  final _phoneController = TextEditingController();
  String? _operator;
  String? _errorMessage;
  List<ConnectivityResult> _connection = const [];

  @override
  void initState() {
    super.initState();
    _loadConnection();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadConnection() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (!mounted) return;
      setState(() => _connection = results);
    } catch (_) {
      // Connection type is best-effort; the prefix check still works.
    }
  }

  String _operatorFromPhone(String digits) {
    if (digits.length < 4) return 'Unknown Network';
    final prefix = digits.substring(0, 4);
    bool matches(String pattern) => RegExp(pattern).hasMatch(prefix);
    if (matches(r'^030[0-9]$') || matches(r'^032[0-9]$')) {
      return 'Jazz (Mobilink)';
    }
    if (matches(r'^031[0-9]$') || matches(r'^037[0-9]$')) return 'Zong';
    if (prefix == '0355') return 'SCOM';
    if (matches(r'^033[0-9]$')) return 'Ufone / ONIC';
    if (matches(r'^034[0-9]$')) return 'Telenor';
    return 'Unknown Network';
  }

  String _readableType(ConnectivityResult result) {
    switch (result) {
      case ConnectivityResult.mobile:
        return 'Mobile Data';
      case ConnectivityResult.wifi:
        return 'Wi-Fi';
      case ConnectivityResult.ethernet:
        return 'Ethernet';
      case ConnectivityResult.vpn:
        return 'VPN';
      case ConnectivityResult.bluetooth:
        return 'Bluetooth';
      case ConnectivityResult.other:
        return 'Other';
      case ConnectivityResult.none:
        return 'No Connection';
      case ConnectivityResult.satellite:
        return 'Satellite';
    }
  }

  void _detectOperator() {
    FocusScope.of(context).unfocus();
    final digits = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10) {
      setState(() {
        _operator = null;
        _errorMessage = 'Please enter a valid Pakistani mobile number.';
      });
      return;
    }
    setState(() {
      _errorMessage = null;
      _operator = _operatorFromPhone(digits);
    });
  }

  @override
  Widget build(BuildContext context) {
    final primary = _connection.isEmpty
        ? 'Unknown'
        : _readableType(_connection.first);

    return ToolPage(
      title: 'SIM Network Type',
      subtitle: 'Operator & connection check',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          const PremiumSectionTitle(
            title: 'Check operator by number',
            subtitle: 'Pakistani mobile prefixes (03xx)',
          ),
          const SizedBox(height: 12),
          PremiumTextField(
            controller: _phoneController,
            hintText: 'Enter mobile number (03xxxxxxxxx)',
            prefixIcon: Icons.phone_iphone_rounded,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _detectOperator(),
          ),
          const SizedBox(height: 14),
          GradientActionButton(
            label: 'Detect Network',
            icon: Icons.signal_cellular_alt_rounded,
            height: 52,
            compact: true,
            onPressed: _detectOperator,
          ),
          const SizedBox(height: 16),
          if (_errorMessage != null)
            ToolMessageState(
              icon: Icons.error_outline_rounded,
              title: 'Invalid number',
              message: _errorMessage!,
            )
          else if (_operator != null)
            InfoRowsCard(
              title: 'Result',
              rows: [
                ('Operator', _operator!),
                ('Number', _phoneController.text),
              ],
            ),
          const SizedBox(height: 22),
          const PremiumSectionTitle(
            title: 'This device connection',
            subtitle: 'How you are connected right now',
          ),
          const SizedBox(height: 12),
          InfoRowsCard(
            rows: [
              ('Connection', primary),
              (
                'All interfaces',
                _connection.isEmpty
                    ? '--'
                    : _connection.map(_readableType).join(', '),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Operator detection uses number prefixes only. The live radio '
            'technology (2G/3G/4G/5G) and signal strength cannot be read '
            'remotely by an app.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
