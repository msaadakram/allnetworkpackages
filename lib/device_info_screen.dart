import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

/// Device model, OS, hardware and live battery/connection info.
class DeviceInfoScreen extends StatefulWidget {
  const DeviceInfoScreen({super.key});

  @override
  State<DeviceInfoScreen> createState() => _DeviceInfoScreenState();
}

class _DeviceInfoScreenState extends State<DeviceInfoScreen> {
  final _deviceInfo = DeviceInfoPlugin();
  final _battery = Battery();

  bool _loading = true;
  String? _errorMessage;
  Map<String, String> _staticInfo = const {};
  Map<String, String> _liveInfo = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final info = <String, String>{};
      if (Platform.isAndroid) {
        final android = await _deviceInfo.androidInfo;
        info['Device'] = android.device;
        info['Model'] = android.model;
        info['Brand'] = android.brand;
        info['Manufacturer'] = android.manufacturer;
        info['OS'] =
            'Android ${android.version.release} (SDK ${android.version.sdkInt})';
        info['Hardware'] = android.hardware;
        info['CPU Cores'] = Platform.numberOfProcessors.toString();
        info['Hardware ID'] = android.id;
        info['IMEI'] = 'Restricted by Android privacy policy (Android 10+)';
      } else if (Platform.isIOS) {
        final ios = await _deviceInfo.iosInfo;
        info['Device'] = ios.name;
        info['Model'] = ios.model;
        info['Brand'] = 'Apple';
        info['OS'] = '${ios.systemName} ${ios.systemVersion}';
        info['Hardware'] = ios.utsname.machine;
        info['CPU Cores'] = Platform.numberOfProcessors.toString();
      } else {
        final device = await _deviceInfo.deviceInfo;
        info['Device'] = device.data['model']?.toString() ?? '-';
        info['OS'] = Platform.operatingSystemVersion;
        info['CPU Cores'] = Platform.numberOfProcessors.toString();
      }

      final level = await _battery.batteryLevel;
      final state = await _battery.batteryState;
      final connectivity = await Connectivity().checkConnectivity();
      final connection = connectivity.isEmpty
          ? 'Unknown'
          : connectivity.first.name;

      if (!mounted) return;
      setState(() {
        _staticInfo = info;
        _liveInfo = {
          'Battery': '$level% (${_batteryStateLabel(state)})',
          'Connection': connection,
        };
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Could not load device info. Please try again.';
      });
    }
  }

  String _batteryStateLabel(BatteryState state) {
    switch (state) {
      case BatteryState.charging:
        return 'Charging';
      case BatteryState.discharging:
        return 'Discharging';
      case BatteryState.full:
        return 'Full';
      case BatteryState.connectedNotCharging:
        return 'Connected, not charging';
      case BatteryState.unknown:
        return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'Device Info',
      subtitle: 'Model, OS, hardware & battery',
      actions: [
        PremiumIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'Refresh',
          onPressed: _loading ? null : _load,
        ),
      ],
      child: _loading
          ? const Center(child: PremiumLoadingIndicator(size: 52))
          : _errorMessage != null
          ? ToolMessageState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load device info',
              message: _errorMessage!,
              actionLabel: 'Try again',
              onAction: _load,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
              children: [
                InfoRowsCard(
                  title: 'Device',
                  rows: [
                    for (final entry in _staticInfo.entries)
                      (entry.key, entry.value),
                  ],
                ),
                const SizedBox(height: 14),
                InfoRowsCard(
                  title: 'Live status',
                  rows: [
                    for (final entry in _liveInfo.entries)
                      (entry.key, entry.value),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'IMEI and other identifiers are restricted by Android '
                  'and are never shown.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              ],
            ),
    );
  }
}
