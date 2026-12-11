import 'package:dio/dio.dart';

import 'backend_config.dart';
import 'client_identity.dart';

class AiChatMessage {
  final String role;
  final String content;

  const AiChatMessage({required this.role, required this.content});

  Map<String, dynamic> toJson() => {'role': role, 'content': content};

  factory AiChatMessage.fromJson(Map<String, dynamic> json) {
    return AiChatMessage(
      role: (json['role'] ?? 'assistant').toString(),
      content: (json['content'] ?? '').toString(),
    );
  }
}

class AiChatReply {
  final String reply;
  final String model;

  const AiChatReply({required this.reply, required this.model});
}

class AiChatException implements Exception {
  final String message;
  final String? code;

  const AiChatException(this.message, {this.code});

  bool get notConfigured => code == 'ai_not_configured';

  @override
  String toString() => message;
}

class AiChatApi {
  AiChatApi._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 20),
    ),
  );

  /// Sends the recent conversation to the backend, which proxies Groq.
  /// The Groq API key never exists in the APK.
  static Future<AiChatReply> send({
    required List<AiChatMessage> messages,
    Map<String, dynamic>? appContext,
  }) async {
    final deviceId = await ClientIdentity.deviceId();

    try {
      final payload = <String, dynamic>{
        'deviceId': deviceId,
        'messages': messages.map((message) => message.toJson()).toList(),
      };
      if (appContext != null) payload['appContext'] = appContext;

      final response = await _dio.post<dynamic>(
        '${BackendConfig.baseUrl}/api/chat',
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      final data = response.data;
      if (data is! Map) {
        throw const AiChatException('Unexpected response from the AI service.');
      }

      final body = Map<String, dynamic>.from(data);
      if (body['success'] != true) {
        throw AiChatException(
          (body['error'] ?? 'The AI could not answer. Please try again.')
              .toString(),
          code: body['code']?.toString(),
        );
      }

      final reply = (body['reply'] ?? '').toString().trim();
      if (reply.isEmpty) {
        throw const AiChatException('The AI returned an empty reply.');
      }

      return AiChatReply(
        reply: reply,
        model: (body['model'] ?? '').toString(),
      );
    } on DioException catch (error) {
      throw AiChatException(
        _messageFromDio(error),
        code: _codeFromDio(error),
      );
    }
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
        return 'The AI is taking too long to reply. Please try again.';
      case DioExceptionType.connectionError:
        return 'Could not reach the AI service. Check your internet connection.';
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        if (status == 429) {
          return 'Too many messages. Please wait a few minutes and try again.';
        }
        return 'The AI service returned an error. Please try again.';
      default:
        return 'AI request failed. Please try again.';
    }
  }
}
