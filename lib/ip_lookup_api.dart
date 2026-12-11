import 'package:dio/dio.dart';

class IpLookupApi {
  IpLookupApi._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 12),
      sendTimeout: const Duration(seconds: 10),
    ),
  );

  static Future<Map<String, String>> fetchMyIpDetails() async {
    final errors = <String>[];

    try {
      final details = await _fromIpWhoIs();
      if (details['ip']?.isNotEmpty == true) return details;
    } catch (e) {
      errors.add('ipwho.is: $e');
    }

    try {
      final details = await _fromIpApiCo();
      if (details['ip']?.isNotEmpty == true) return details;
    } catch (e) {
      errors.add('ipapi.co: $e');
    }

    try {
      final details = await _fromIpifyOnly();
      if (details['ip']?.isNotEmpty == true) return details;
    } catch (e) {
      errors.add('ipify: $e');
    }

    throw Exception(
      'Unable to fetch your public IP right now. Please check internet and try again.',
    );
  }

  static Future<Map<String, String>> _fromIpWhoIs() async {
    final resp = await _dio.get('https://ipwho.is/');
    if (resp.data is! Map) {
      throw Exception('Unexpected response format');
    }

    final json = Map<String, dynamic>.from(resp.data as Map);
    if (json['success'] == false) {
      throw Exception((json['message'] ?? 'Provider error').toString());
    }

    final ip = (json['ip'] ?? '').toString().trim();
    final city = (json['city'] ?? '').toString().trim();
    final region = (json['region'] ?? '').toString().trim();
    final country = (json['country'] ?? '').toString().trim();
    final timezoneMap = json['timezone'] is Map
        ? Map<String, dynamic>.from(json['timezone'] as Map)
        : <String, dynamic>{};
    final connectionMap = json['connection'] is Map
        ? Map<String, dynamic>.from(json['connection'] as Map)
        : <String, dynamic>{};

    final timezone = (timezoneMap['id'] ?? '').toString().trim();
    final isp = (connectionMap['isp'] ?? '').toString().trim();
    final org = (connectionMap['org'] ?? connectionMap['domain'] ?? '')
        .toString()
        .trim();

    return {
      'ip': ip,
      'isp': isp,
      'org': org,
      'city': city,
      'region': region,
      'country': country,
      'timezone': timezone,
      'type': _detectIpType(ip),
    };
  }

  static Future<Map<String, String>> _fromIpApiCo() async {
    final resp = await _dio.get('https://ipapi.co/json/');
    if (resp.data is! Map) {
      throw Exception('Unexpected response format');
    }

    final json = Map<String, dynamic>.from(resp.data as Map);
    if (json['error'] == true) {
      throw Exception((json['reason'] ?? 'Provider error').toString());
    }

    final ip = (json['ip'] ?? '').toString().trim();
    final city = (json['city'] ?? '').toString().trim();
    final region = (json['region'] ?? '').toString().trim();
    final country = (json['country_name'] ?? json['country'] ?? '')
        .toString()
        .trim();
    final timezone = (json['timezone'] ?? '').toString().trim();
    final org = (json['org'] ?? '').toString().trim();

    return {
      'ip': ip,
      'isp': org,
      'org': org,
      'city': city,
      'region': region,
      'country': country,
      'timezone': timezone,
      'type': _detectIpType(ip),
    };
  }

  static Future<Map<String, String>> _fromIpifyOnly() async {
    final resp = await _dio.get(
      'https://api64.ipify.org',
      queryParameters: {'format': 'json'},
    );
    if (resp.data is! Map) {
      throw Exception('Unexpected response format');
    }

    final json = Map<String, dynamic>.from(resp.data as Map);
    final ip = (json['ip'] ?? '').toString().trim();
    if (ip.isEmpty) {
      throw Exception('Empty IP response');
    }

    return {
      'ip': ip,
      'isp': '-',
      'org': '-',
      'city': '-',
      'region': '-',
      'country': '-',
      'timezone': '-',
      'type': _detectIpType(ip),
    };
  }

  static String _detectIpType(String ip) => ip.contains(':') ? 'IPv6' : 'IPv4';
}
