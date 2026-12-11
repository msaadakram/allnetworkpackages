import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'backend_config.dart';
import 'client_identity.dart';

class LookupPaymentMethod {
  final String id;
  final String name;
  final String number;
  final String accountName;

  const LookupPaymentMethod({
    required this.id,
    required this.name,
    required this.number,
    required this.accountName,
  });

  factory LookupPaymentMethod.fromJson(Map<String, dynamic> json) {
    return LookupPaymentMethod(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      number: (json['number'] ?? '').toString(),
      accountName: (json['accountName'] ?? '').toString(),
    );
  }
}

class LookupPaymentInfo {
  final int amountPkr;
  final int etaHours;
  final List<LookupPaymentMethod> methods;
  final List<String> instructions;

  const LookupPaymentInfo({
    required this.amountPkr,
    required this.etaHours,
    required this.methods,
    required this.instructions,
  });

  bool get canPay => methods.isNotEmpty;

  static LookupPaymentInfo? maybeFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final methods = json['methods'];
    return LookupPaymentInfo(
      amountPkr: _toInt(json['amountPkr'], fallback: 500),
      etaHours: _toInt(json['etaHours'], fallback: 5),
      methods: methods is List
          ? methods
                .whereType<Map>()
                .map(
                  (item) => LookupPaymentMethod.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .where((method) => method.number.isNotEmpty)
                .toList()
          : const <LookupPaymentMethod>[],
      instructions: json['instructions'] is List
          ? (json['instructions'] as List)
                .map((item) => item.toString())
                .toList()
          : const <String>[],
    );
  }
}

class LookupOwnerData {
  final String name;
  final String cnic;
  final String operator;
  final String address;
  final String city;
  final String province;
  final String notes;

  const LookupOwnerData({
    required this.name,
    required this.cnic,
    required this.operator,
    required this.address,
    required this.city,
    required this.province,
    required this.notes,
  });

  bool get hasData =>
      name.isNotEmpty ||
      cnic.isNotEmpty ||
      operator.isNotEmpty ||
      address.isNotEmpty ||
      city.isNotEmpty ||
      province.isNotEmpty ||
      notes.isNotEmpty;

  factory LookupOwnerData.fromJson(Map<String, dynamic> json) {
    return LookupOwnerData(
      name: (json['name'] ?? '').toString(),
      cnic: (json['cnic'] ?? '').toString(),
      operator: (json['operator'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      province: (json['province'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
    );
  }
}

class LookupReceiptSummary {
  final bool checked;
  final bool looksLikePayment;
  final bool amountMatches;
  final int confidence;
  final int? amountPkr;
  final String wallet;
  final String transactionId;
  final String reason;
  final DateTime? uploadedAt;

  const LookupReceiptSummary({
    required this.checked,
    required this.looksLikePayment,
    required this.amountMatches,
    required this.confidence,
    required this.amountPkr,
    required this.wallet,
    required this.transactionId,
    required this.reason,
    required this.uploadedAt,
  });

  static LookupReceiptSummary? maybeFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    return LookupReceiptSummary(
      checked: json['checked'] == true,
      looksLikePayment: json['looksLikePayment'] == true,
      amountMatches: json['amountMatches'] == true,
      confidence: _toInt(json['confidence']),
      amountPkr: json['amountPkr'] == null ? null : _toInt(json['amountPkr']),
      wallet: (json['wallet'] ?? '').toString(),
      transactionId: (json['transactionId'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      uploadedAt: _toDate(json['uploadedAt']),
    );
  }
}

class LookupRequest {
  final String id;
  final String lookupCode;
  final String simNumber;
  final int amountPkr;
  final String status;
  final int etaHours;
  final LookupOwnerData? ownerData;
  final String adminNote;
  final LookupReceiptSummary? receipt;
  final DateTime? verifiedAt;
  final DateTime? deliveredAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const LookupRequest({
    required this.id,
    required this.lookupCode,
    required this.simNumber,
    required this.amountPkr,
    required this.status,
    required this.etaHours,
    required this.ownerData,
    required this.adminNote,
    required this.receipt,
    required this.verifiedAt,
    required this.deliveredAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isAwaitingReceipt => status == 'awaiting_receipt';
  bool get isPendingReview => status == 'pending_review';
  bool get isVerified => status == 'verified';
  bool get isDelivered => status == 'delivered';
  bool get isRejected => status == 'rejected';
  bool get isOpen => isAwaitingReceipt || isPendingReview || isVerified;

  factory LookupRequest.fromJson(Map<String, dynamic> json) {
    return LookupRequest(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      lookupCode: (json['lookupCode'] ?? '').toString(),
      simNumber: (json['simNumber'] ?? '').toString(),
      amountPkr: _toInt(json['amountPkr'], fallback: 500),
      status: (json['status'] ?? 'awaiting_receipt').toString(),
      etaHours: _toInt(json['etaHours'], fallback: 5),
      ownerData: json['ownerData'] is Map
          ? LookupOwnerData.fromJson(
              Map<String, dynamic>.from(json['ownerData'] as Map),
            )
          : null,
      adminNote: (json['adminNote'] ?? '').toString(),
      receipt: LookupReceiptSummary.maybeFromJson(json['receipt']),
      verifiedAt: _toDate(json['verifiedAt']),
      deliveredAt: _toDate(json['deliveredAt']),
      createdAt: _toDate(json['createdAt']),
      updatedAt: _toDate(json['updatedAt']),
    );
  }
}

class LookupListResult {
  final List<LookupRequest> requests;
  final LookupPaymentInfo? payment;

  const LookupListResult({required this.requests, required this.payment});
}

class LookupCreateResult {
  final LookupRequest request;
  final LookupPaymentInfo? payment;
  final bool existing;

  const LookupCreateResult({
    required this.request,
    required this.payment,
    required this.existing,
  });
}

class LookupReceiptResult {
  final bool accepted;
  final String message;
  final LookupRequest? request;
  final LookupReceiptSummary? receipt;

  const LookupReceiptResult({
    required this.accepted,
    required this.message,
    required this.request,
    required this.receipt,
  });
}

class LookupApiException implements Exception {
  final String message;
  final String? code;

  const LookupApiException(this.message, {this.code});

  bool get paymentsUnavailable => code == 'payments_unavailable';

  @override
  String toString() => message;
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

DateTime? _toDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

class LookupApi {
  LookupApi._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 90),
      sendTimeout: const Duration(seconds: 30),
    ),
  );

  static Future<LookupListResult> list() async {
    final deviceId = await ClientIdentity.deviceId();
    try {
      final response = await _dio.get<dynamic>(
        '${BackendConfig.baseUrl}/api/lookup',
        queryParameters: {'deviceId': deviceId},
      );
      final body = _asMap(response.data);
      if (body['success'] != true) {
        throw LookupApiException(
          (body['error'] ?? 'Could not load your lookup requests.').toString(),
          code: body['code']?.toString(),
        );
      }

      final rawRequests = body['requests'];
      return LookupListResult(
        requests: rawRequests is List
            ? rawRequests
                  .whereType<Map>()
                  .map(
                    (item) => LookupRequest.fromJson(
                      Map<String, dynamic>.from(item),
                    ),
                  )
                  .where((request) => request.id.isNotEmpty)
                  .toList()
            : const <LookupRequest>[],
        payment: LookupPaymentInfo.maybeFromJson(body['payment']),
      );
    } on DioException catch (error) {
      throw LookupApiException(_messageFromDio(error), code: _codeFromDio(error));
    }
  }

  static Future<LookupCreateResult> create(String simNumber) async {
    final deviceId = await ClientIdentity.deviceId();
    try {
      final response = await _dio.post<dynamic>(
        '${BackendConfig.baseUrl}/api/lookup',
        data: {'deviceId': deviceId, 'simNumber': simNumber},
        options: Options(contentType: Headers.jsonContentType),
      );
      final body = _asMap(response.data);
      if (body['success'] != true || body['request'] is! Map) {
        throw LookupApiException(
          (body['error'] ?? 'Could not start the paid lookup.').toString(),
          code: body['code']?.toString(),
        );
      }
      return LookupCreateResult(
        request: LookupRequest.fromJson(
          Map<String, dynamic>.from(body['request'] as Map),
        ),
        payment: LookupPaymentInfo.maybeFromJson(body['payment']),
        existing: body['existing'] == true,
      );
    } on DioException catch (error) {
      throw LookupApiException(_messageFromDio(error), code: _codeFromDio(error));
    }
  }

  static Future<LookupReceiptResult> uploadReceipt({
    required String requestId,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (bytes.isEmpty) {
      throw const LookupApiException('The selected image is empty.');
    }
    if (bytes.length > 3 * 1024 * 1024) {
      throw const LookupApiException(
        'The screenshot is too large. Please choose an image under 3 MB.',
      );
    }

    final deviceId = await ClientIdentity.deviceId();
    try {
      final response = await _dio.post<dynamic>(
        '${BackendConfig.baseUrl}/api/lookup/$requestId/receipt',
        data: {
          'deviceId': deviceId,
          'imageBase64': base64Encode(bytes),
          'mimeType': mimeType,
        },
        options: Options(contentType: Headers.jsonContentType),
      );
      final body = _asMap(response.data);
      if (body['success'] != true) {
        throw LookupApiException(
          (body['error'] ?? 'Could not upload the receipt.').toString(),
          code: body['code']?.toString(),
        );
      }
      return LookupReceiptResult(
        accepted: body['accepted'] == true,
        message: (body['message'] ?? '').toString(),
        request: body['request'] is Map
            ? LookupRequest.fromJson(
                Map<String, dynamic>.from(body['request'] as Map),
              )
            : null,
        receipt: LookupReceiptSummary.maybeFromJson(body['receipt']),
      );
    } on DioException catch (error) {
      throw LookupApiException(_messageFromDio(error), code: _codeFromDio(error));
    }
  }

  static String detectMime(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    throw const LookupApiException(
      'Please choose a JPG, PNG or WEBP payment screenshot.',
    );
  }

  static Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  static String? _codeFromDio(DioException error) {
    final data = error.response?.data;
    if (data is Map) return data['code']?.toString();
    return null;
  }

  static String _messageFromDio(DioException error) {
    final data = error.response?.data;
    if (data is Map) {
      final message = data['error'] ?? data['message'];
      if (message != null && message.toString().trim().isNotEmpty) {
        return message.toString().trim();
      }
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The server is taking too long. Please try again.';
      case DioExceptionType.connectionError:
        return 'Could not reach the server. Check your internet connection.';
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        if (status == 429) {
          return 'Too many requests. Please wait a few minutes and try again.';
        }
        return 'The server returned an error. Please try again.';
      default:
        return 'Request failed. Please try again.';
    }
  }
}
