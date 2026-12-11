import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import 'app_actions.dart';
import 'app_theme.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

/// Your own device's live GPS position: fetch, copy and share it.
class LiveLocationScreen extends StatefulWidget {
  const LiveLocationScreen({super.key});

  @override
  State<LiveLocationScreen> createState() => _LiveLocationScreenState();
}

class _LiveLocationScreenState extends State<LiveLocationScreen> {
  bool _locating = false;
  double? _latitude;
  double? _longitude;
  String? _errorMessage;

  Future<bool> _ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      setState(
        () => _errorMessage =
            'Location services are disabled on your device. '
            'Turn on device location and try again.',
      );
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      setState(
        () => _errorMessage =
            'Location permission denied. Please allow permission to continue.',
      );
      return false;
    }
    if (permission == LocationPermission.deniedForever) {
      setState(
        () => _errorMessage =
            'Location permission is permanently denied. Open app settings '
            'and allow location permission.',
      );
      await Geolocator.openAppSettings();
      return false;
    }
    return true;
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _latitude = null;
      _longitude = null;
      _errorMessage = null;
    });
    try {
      if (!await _ensurePermission()) return;
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'Could not fetch location. Make sure location is on and try again.',
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  String get _coordsText =>
      'Lat: ${_latitude!.toStringAsFixed(6)}\nLng: ${_longitude!.toStringAsFixed(6)}';

  String get _mapsUrl =>
      'https://www.google.com/maps/search/?api=1&query=$_latitude,$_longitude';

  Future<void> _copyCoords() async {
    if (_latitude == null || _longitude == null) return;
    await Clipboard.setData(ClipboardData(text: _coordsText));
    if (!mounted) return;
    showToolMessage(context, 'Coordinates copied.');
  }

  Future<void> _share() async {
    if (_latitude == null || _longitude == null) return;
    try {
      await AppActions.share(
        'My Location',
        'My live location:\n$_coordsText\n$_mapsUrl',
      );
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'Sharing is not available right now.');
    }
  }

  Future<void> _openMaps() async {
    if (_latitude == null || _longitude == null) return;
    try {
      await AppActions.openUrl(_mapsUrl);
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'No maps app was found.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPosition = _latitude != null && _longitude != null;
    return ToolPage(
      title: 'Live Location',
      subtitle: 'Your device GPS position',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          const Text(
            'Tap the button below to read your current GPS coordinates. '
            'Nothing is sent anywhere unless you choose to share it.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          GradientActionButton(
            label: _locating ? 'Locating…' : 'Get My Location',
            icon: Icons.my_location_rounded,
            height: 54,
            compact: true,
            onPressed: _locating ? null : _locate,
          ),
          const SizedBox(height: 18),
          if (_locating)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Center(child: PremiumLoadingIndicator(size: 52)),
            )
          else if (_errorMessage != null)
            ToolMessageState(
              icon: Icons.location_off_rounded,
              title: 'Location unavailable',
              message: _errorMessage!,
              actionLabel: 'Try again',
              onAction: _locate,
            )
          else if (hasPosition)
            InfoRowsCard(
              title: 'Current position',
              rows: [
                ('Latitude', _latitude!.toStringAsFixed(6)),
                ('Longitude', _longitude!.toStringAsFixed(6)),
                ('Accuracy', 'High (GPS)'),
              ],
            )
          else
            const ToolMessageState(
              icon: Icons.place_outlined,
              title: 'No location yet',
              message: 'Your coordinates will appear here after you tap '
                  '"Get My Location".',
            ),
          if (hasPosition) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GradientActionButton(
                    label: 'Open Maps',
                    icon: Icons.map_rounded,
                    height: 50,
                    compact: true,
                    onPressed: _openMaps,
                  ),
                ),
                const SizedBox(width: 10),
                PremiumIconButton(
                  icon: Icons.copy_rounded,
                  tooltip: 'Copy coordinates',
                  onPressed: _copyCoords,
                ),
                const SizedBox(width: 10),
                PremiumIconButton(
                  icon: Icons.share_rounded,
                  tooltip: 'Share location',
                  onPressed: _share,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
