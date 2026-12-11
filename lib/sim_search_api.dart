import 'dart:convert';

import 'package:dio/dio.dart';

import 'backend_config.dart';

class SimSearchRecord {
  final String name;
  final String cnic;
  final String number;
  final String company;
  final String address;
  final String city;
  final String province;
  final double? latitude;
  final double? longitude;

  const SimSearchRecord({
    required this.name,
    required this.cnic,
    required this.number,
    required this.company,
    required this.address,
    required this.city,
    required this.province,
    this.latitude,
    this.longitude,
  });

  String get displayName => name.isEmpty ? '-' : name.toUpperCase();

  SimSearchRecord copyWith({
    String? name,
    String? cnic,
    String? number,
    String? company,
    String? address,
    String? city,
    String? province,
    double? latitude,
    double? longitude,
  }) {
    return SimSearchRecord(
      name: name ?? this.name,
      cnic: cnic ?? this.cnic,
      number: number ?? this.number,
      company: company ?? this.company,
      address: address ?? this.address,
      city: city ?? this.city,
      province: province ?? this.province,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  factory SimSearchRecord.fromJson(Map<String, dynamic> json) {
    String read(List<String> keys) {
      for (final key in keys) {
        final value = json[key];
        if (value != null && value.toString().trim().isNotEmpty) {
          return value.toString().trim();
        }
      }
      return '';
    }

    double? readDouble(List<String> keys) {
      for (final key in keys) {
        final value = json[key];
        if (value == null) continue;
        if (value is num) return value.toDouble();
        final parsed = double.tryParse(value.toString().trim());
        if (parsed != null) return parsed;
      }
      return null;
    }

    return SimSearchRecord(
      name: read(['name', 'fullName', 'ownerName']),
      cnic: read(['cnic', 'id', 'idCard']),
      number: read(['number', 'phone', 'mobile']),
      company: read(['company', 'operator', 'network']),
      address: read(['address', 'location']),
      city: read(['city']),
      province: read(['province', 'state']),
      latitude: readDouble(['latitude', 'lat']),
      longitude: readDouble(['longitude', 'lng', 'lon']),
    );
  }
}

class SimSearchResponse {
  final bool success;
  final String source;
  final String searchType;
  final String query;
  final String cnic;
  final List<SimSearchRecord> data;

  const SimSearchResponse({
    required this.success,
    required this.source,
    required this.searchType,
    required this.query,
    required this.cnic,
    required this.data,
  });

  int get totalRecords => normalizedData.length;

  List<SimSearchRecord> get normalizedData {
    final output = <SimSearchRecord>[];
    for (final record in data) {
      final numbers = _extractNumbers(record.number);
      if (numbers.isEmpty) {
        output.add(record);
        continue;
      }

      for (final number in numbers) {
        output.add(record.copyWith(number: number));
      }
    }
    return output;
  }

  static List<String> _extractNumbers(String raw) {
    final input = raw.trim();
    if (input.isEmpty) return const <String>[];

    final parts = input
        .split(RegExp(r'[\n,;/|]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (parts.length <= 1) {
      return <String>[input];
    }

    return parts;
  }

  factory SimSearchResponse.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final list = rawData is List
        ? rawData
              .whereType<Map>()
              .map(
                (e) => SimSearchRecord.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
        : <SimSearchRecord>[];

    return SimSearchResponse(
      success: json['success'] == true,
      source: (json['source'] ?? json['provider'] ?? '').toString(),
      searchType: (json['searchType'] ?? json['search_type'] ?? '').toString(),
      query: (json['query'] ?? json['q'] ?? '').toString(),
      cnic: (json['cnic'] ?? '').toString(),
      data: list,
    );
  }
}

class SimSearchApi {
  SimSearchApi._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(minutes: 1),
      receiveTimeout: const Duration(minutes: 1),
      sendTimeout: const Duration(minutes: 1),
    ),
  );

  static Future<SimSearchResponse> search(String query) async {
    final resp = await _dio.get(
      '${BackendConfig.baseUrl}/api/search',
      queryParameters: {'q': query},
    );

    dynamic raw = resp.data;
    if (raw is String) {
      raw = jsonDecode(raw);
    }

    if (raw is! Map) {
      throw Exception('Unexpected API response format');
    }

    final body = Map<String, dynamic>.from(raw);
    final parsed = SimSearchResponse.fromJson(body);

    if (!parsed.success) {
      final apiError = (body['error'] ?? body['message'] ?? 'Search failed')
          .toString();
      throw Exception(apiError);
    }

    return parsed;
  }
}
