import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Anonymous, persistent device identity used for paid Pro entitlements.
///
/// It contains no personal data and is only sent to our backend so a payment
/// can be linked to the installation that created the order.
class ClientIdentity {
  ClientIdentity._();

  static const String _key = 'client_device_id_v1';
  static String? _cached;

  static Future<String> deviceId() async {
    final cached = _cached;
    if (cached != null) return cached;

    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_key);

    if (id == null || !RegExp(r'^[A-Za-z0-9_-]{8,128}$').hasMatch(id)) {
      id = _generate();
      await prefs.setString(_key, id);
    }

    _cached = id;
    return id;
  }

  static String _generate() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return 'dev_$hex';
  }
}
