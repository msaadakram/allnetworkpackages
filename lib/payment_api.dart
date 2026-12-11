import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'backend_config.dart';
import 'client_identity.dart';

class PaymentPlan {
  final String id;
  final String title;
  final String description;
  final int amountPkr;
  final int days;

  const PaymentPlan({
    required this.id,
    required this.title,
    required this.description,
    required this.amountPkr,
    required this.days,
  });

  factory PaymentPlan.fromJson(Map<String, dynamic> json) {
    return PaymentPlan(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Pro').toString(),
      description: (json['description'] ?? '').toString(),
      amountPkr: _toInt(json['amountPkr']),
      days: _toInt(json['days']),
    );
  }
}

class PaymentMethod {
  final String id;
  final String name;
  final String number;
  final String accountName;

  const PaymentMethod({
    required this.id,
    required this.name,
    required this.number,
    required this.accountName,
  });

  factory PaymentMethod.fromJson(Map<String, dynamic> json) {
    return PaymentMethod(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      number: (json['number'] ?? '').toString(),
      accountName: (json['accountName'] ?? '').toString(),
    );
  }
}

class PaymentConfig {
  final String currency;
  final List<PaymentPlan> plans;
  final List<PaymentMethod> methods;
  final List<String> instructions;
  final int orderTtlMinutes;

  const PaymentConfig({
    required this.currency,
    required this.plans,
    required this.methods,
    required this.instructions,
    required this.orderTtlMinutes,
  });

  bool get canPay => plans.isNotEmpty && methods.isNotEmpty;

  PaymentPlan? planById(String id) {
    for (final plan in plans) {
      if (plan.id == id) return plan;
    }
    return null;
  }

  PaymentMethod? methodById(String id) {
    for (final method in methods) {
      if (method.id == id) return method;
    }
    return null;
  }

  factory PaymentConfig.fromJson(Map<String, dynamic> json) {
    final rawPlans = json['plans'];
    final rawMethods = json['methods'];
    final rawInstructions = json['instructions'];

    return PaymentConfig(
      currency: (json['currency'] ?? 'PKR').toString(),
      plans: rawPlans is List
          ? rawPlans
                .whereType<Map>()
                .map(
                  (item) => PaymentPlan.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .where((plan) => plan.id.isNotEmpty && plan.amountPkr > 0)
                .toList()
          : const <PaymentPlan>[],
      methods: rawMethods is List
          ? rawMethods
                .whereType<Map>()
                .map(
                  (item) => PaymentMethod.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .where((method) => method.id.isNotEmpty && method.number.isNotEmpty)
                .toList()
          : const <PaymentMethod>[],
      instructions: rawInstructions is List
          ? rawInstructions.map((item) => item.toString()).toList()
          : const <String>[],
      orderTtlMinutes: _toInt(json['orderTtlMinutes'], fallback: 120),
    );
  }
}

class PaymentReceiptSummary {
  final bool checked;
  final bool looksLikePayment;
  final bool amountMatches;
  final int confidence;
  final int? amountPkr;
  final String wallet;
  final String transactionId;
  final String dateText;
  final String reason;
  final DateTime? uploadedAt;

  const PaymentReceiptSummary({
    required this.checked,
    required this.looksLikePayment,
    required this.amountMatches,
    required this.confidence,
    required this.amountPkr,
    required this.wallet,
    required this.transactionId,
    required this.dateText,
    required this.reason,
    required this.uploadedAt,
  });

  static PaymentReceiptSummary? maybeFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    return PaymentReceiptSummary(
      checked: json['checked'] == true,
      looksLikePayment: json['looksLikePayment'] == true,
      amountMatches: json['amountMatches'] == true,
      confidence: _toInt(json['confidence']),
      amountPkr: json['amountPkr'] == null ? null : _toInt(json['amountPkr']),
      wallet: (json['wallet'] ?? '').toString(),
      transactionId: (json['transactionId'] ?? '').toString(),
      dateText: (json['dateText'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      uploadedAt: _toDate(json['uploadedAt']),
    );
  }
}

class PaymentOrder {
  final String id;
  final String orderCode;
  final String planId;
  final String planTitle;
  final int amountPkr;
  final int days;
  final String method;
  final String methodName;
  final String status;
  final String transactionId;
  final String payerNumber;
  final String adminNote;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final DateTime? expiresAt;
  final DateTime? createdAt;
  final bool entitlementGranted;
  final PaymentReceiptSummary? receipt;
  final bool hasReceipt;
  final int receiptAttempts;

  const PaymentOrder({
    required this.id,
    required this.orderCode,
    required this.planId,
    required this.planTitle,
    required this.amountPkr,
    required this.days,
    required this.method,
    required this.methodName,
    required this.status,
    required this.transactionId,
    required this.payerNumber,
    required this.adminNote,
    required this.submittedAt,
    required this.reviewedAt,
    required this.expiresAt,
    required this.createdAt,
    required this.entitlementGranted,
    required this.receipt,
    required this.hasReceipt,
    required this.receiptAttempts,
  });

  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isExpired => status == 'expired';
  bool get isWaiting => status == 'pending' || status == 'submitted';
  bool get isSubmitted => status == 'submitted';

  factory PaymentOrder.fromJson(Map<String, dynamic> json) {
    return PaymentOrder(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      orderCode: (json['orderCode'] ?? '').toString(),
      planId: (json['planId'] ?? '').toString(),
      planTitle: (json['planTitle'] ?? 'Pro').toString(),
      amountPkr: _toInt(json['amountPkr']),
      days: _toInt(json['days']),
      method: (json['method'] ?? '').toString(),
      methodName: (json['methodName'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      transactionId: (json['transactionId'] ?? '').toString(),
      payerNumber: (json['payerNumber'] ?? '').toString(),
      adminNote: (json['adminNote'] ?? '').toString(),
      submittedAt: _toDate(json['submittedAt']),
      reviewedAt: _toDate(json['reviewedAt']),
      expiresAt: _toDate(json['expiresAt']),
      createdAt: _toDate(json['createdAt']),
      entitlementGranted: json['entitlementGranted'] == true,
      receipt: PaymentReceiptSummary.maybeFromJson(json['receipt']),
      hasReceipt: json['hasReceipt'] == true,
      receiptAttempts: _toInt(json['receiptAttempts']),
    );
  }
}

class PaymentEntitlement {
  final bool proActive;
  final DateTime? proExpiresAt;
  final DateTime? serverTime;

  const PaymentEntitlement({
    required this.proActive,
    required this.proExpiresAt,
    required this.serverTime,
  });

  factory PaymentEntitlement.fromJson(Map<String, dynamic> json) {
    return PaymentEntitlement(
      proActive: json['proActive'] == true,
      proExpiresAt: _toDate(json['proExpiresAt']),
      serverTime: _toDate(json['serverTime']),
    );
  }
}

class PaymentApiException implements Exception {
  final String message;
  final String? code;

  const PaymentApiException(this.message, {this.code});

  @override
  String toString() => message;
}

class PaymentReceiptResult {
  final bool accepted;
  final String message;
  final PaymentOrder? order;
  final PaymentReceiptSummary? receipt;

  const PaymentReceiptResult({
    required this.accepted,
    required this.message,
    required this.order,
    required this.receipt,
  });
}

class PaymentApi {
  PaymentApi._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 45),
      sendTimeout: const Duration(seconds: 20),
    ),
  );

  static Future<PaymentConfig> config() async {
    try {
      final response = await _dio.get<dynamic>(
        '${BackendConfig.baseUrl}/api/payments/config',
      );
      final body = _asMap(response.data);
      if (body['success'] != true) {
        throw PaymentApiException(
          (body['error'] ?? 'Could not load payment options.').toString(),
        );
      }
      return PaymentConfig.fromJson(body);
    } on DioException catch (error) {
      throw PaymentApiException(_messageFromDio(error));
    }
  }

  static Future<PaymentOrder> createOrder({
    required String planId,
    required String method,
  }) async {
    final deviceId = await ClientIdentity.deviceId();
    try {
      final response = await _dio.post<dynamic>(
        '${BackendConfig.baseUrl}/api/payments/create',
        data: {'deviceId': deviceId, 'planId': planId, 'method': method},
        options: Options(contentType: Headers.jsonContentType),
      );
      final body = _asMap(response.data);
      final order = body['order'];
      if (body['success'] != true || order is! Map) {
        throw PaymentApiException(
          (body['error'] ?? 'Could not create the payment order.').toString(),
          code: body['code']?.toString(),
        );
      }
      return PaymentOrder.fromJson(Map<String, dynamic>.from(order));
    } on DioException catch (error) {
      throw PaymentApiException(
        _messageFromDio(error),
        code: _codeFromDio(error),
      );
    }
  }

  static Future<PaymentOrder> submit({
    required String orderCode,
    required String transactionId,
    String payerNumber = '',
    String note = '',
  }) async {
    final deviceId = await ClientIdentity.deviceId();
    try {
      final response = await _dio.post<dynamic>(
        '${BackendConfig.baseUrl}/api/payments/submit',
        data: {
          'deviceId': deviceId,
          'orderCode': orderCode,
          'transactionId': transactionId,
          'payerNumber': payerNumber,
          'note': note,
        },
        options: Options(contentType: Headers.jsonContentType),
      );
      final body = _asMap(response.data);
      final order = body['order'];
      if (body['success'] != true || order is! Map) {
        throw PaymentApiException(
          (body['error'] ?? 'Could not submit the payment.').toString(),
          code: body['code']?.toString(),
        );
      }
      return PaymentOrder.fromJson(Map<String, dynamic>.from(order));
    } on DioException catch (error) {
      throw PaymentApiException(
        _messageFromDio(error),
        code: _codeFromDio(error),
      );
    }
  }

  static Future<PaymentOrder> status(String orderCode) async {
    final deviceId = await ClientIdentity.deviceId();
    try {
      final response = await _dio.get<dynamic>(
        '${BackendConfig.baseUrl}/api/payments/status',
        queryParameters: {'orderCode': orderCode, 'deviceId': deviceId},
      );
      final body = _asMap(response.data);
      final order = body['order'];
      if (body['success'] != true || order is! Map) {
        throw PaymentApiException(
          (body['error'] ?? 'Could not check the payment status.').toString(),
        );
      }
      return PaymentOrder.fromJson(Map<String, dynamic>.from(order));
    } on DioException catch (error) {
      throw PaymentApiException(_messageFromDio(error));
    }
  }

  static Future<PaymentEntitlement> entitlement() async {
    final deviceId = await ClientIdentity.deviceId();
    try {
      final response = await _dio.get<dynamic>(
        '${BackendConfig.baseUrl}/api/payments/entitlement',
        queryParameters: {'deviceId': deviceId},
      );
      final body = _asMap(response.data);
      if (body['success'] != true) {
        throw PaymentApiException(
          (body['error'] ?? 'Could not load your Pro status.').toString(),
        );
      }
      return PaymentEntitlement.fromJson(body);
    } on DioException catch (error) {
      throw PaymentApiException(_messageFromDio(error));
    }
  }

  static Future<PaymentReceiptResult> uploadReceipt({
    required String orderCode,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (bytes.isEmpty) {
      throw const PaymentApiException('The selected image is empty.');
    }
    if (bytes.length > 3 * 1024 * 1024) {
      throw const PaymentApiException(
        'The screenshot is too large. Please choose an image under 3 MB.',
      );
    }

    final deviceId = await ClientIdentity.deviceId();
    try {
      final response = await _dio.post<dynamic>(
        '${BackendConfig.baseUrl}/api/payments/receipt',
        data: {
          'deviceId': deviceId,
          'orderCode': orderCode,
          'imageBase64': base64Encode(bytes),
          'mimeType': mimeType,
        },
        options: Options(
          contentType: Headers.jsonContentType,
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      final body = _asMap(response.data);
      if (body['success'] != true) {
        throw PaymentApiException(
          (body['error'] ?? 'Could not upload the receipt.').toString(),
          code: body['code']?.toString(),
        );
      }
      return PaymentReceiptResult(
        accepted: body['accepted'] == true,
        message: (body['message'] ?? '').toString(),
        order: body['order'] is Map
            ? PaymentOrder.fromJson(
                Map<String, dynamic>.from(body['order'] as Map),
              )
            : null,
        receipt: PaymentReceiptSummary.maybeFromJson(body['receipt']),
      );
    } on DioException catch (error) {
      throw PaymentApiException(
        _messageFromDio(error),
        code: _codeFromDio(error),
      );
    }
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
        return 'Could not reach the payment server. Check your internet connection.';
      case DioExceptionType.badResponse:
        return 'The payment server returned an error. Please try again.';
      default:
        return 'Payment request failed. Please try again.';
    }
  }
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

DateTime? _toDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
