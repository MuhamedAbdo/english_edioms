import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:google_generative_ai/google_generative_ai.dart';

enum GeminiErrorKind {
  serviceBusy,
  usageLimitExceeded,
  configurationError,
  noInternet,
  connectionTimeout,
  invalidRequest,
  serviceUnavailable,
  contentRejected,
  emptyOrInvalidResponse,
  unknown,
}

class GeminiUserException implements Exception {
  const GeminiUserException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GeminiErrorClassifier {
  static GeminiErrorKind classify(Object error) {
    if (error is GeminiUserException) return GeminiErrorKind.unknown;
    if (error is GenerativeAIException) {
      final message = error.message.toLowerCase();
      if (_containsAny(message, const [
        'server overloaded',
        'service unavailable',
        'temporarily unavailable',
        'unavailable',
      ])) {
        return GeminiErrorKind.serviceBusy;
      }
      if (_containsAny(message, const [
        'resource_exhausted',
        'quota',
        'rate limit',
        'rate_limit',
        'too many requests',
      ])) {
        return GeminiErrorKind.usageLimitExceeded;
      }
      if (error is InvalidApiKey ||
          _containsAny(message, const [
            'api_key_invalid',
            'api key',
            'permission',
            'permission_denied',
            'unauthenticated',
          ])) {
        return GeminiErrorKind.configurationError;
      }
      if (_containsAny(message, const [
            'response was blocked',
            'candidate was blocked',
            'safety',
            'recitation',
            'prompt was blocked',
            'finish_reason',
          ]) ||
          message.contains('finishreason')) {
        return GeminiErrorKind.contentRejected;
      }
      final statusCode = _statusCodeFrom(message);
      if (statusCode == 401 || statusCode == 403) {
        return GeminiErrorKind.configurationError;
      }
      if (statusCode == 429) return GeminiErrorKind.usageLimitExceeded;
      if (statusCode == 400) return GeminiErrorKind.invalidRequest;
      if (statusCode == 404) return GeminiErrorKind.serviceUnavailable;
      if (statusCode == 503) return GeminiErrorKind.serviceBusy;
      return GeminiErrorKind.unknown;
    }

    if (error is SocketException ||
        error is HttpException ||
        error is TlsException) {
      return GeminiErrorKind.noInternet;
    }
    if (error is TimeoutException) {
      return GeminiErrorKind.connectionTimeout;
    }
    if (error is FormatException || error is JsonUnsupportedObjectError) {
      return GeminiErrorKind.emptyOrInvalidResponse;
    }

    return GeminiErrorKind.unknown;
  }

  static String userMessage(GeminiErrorKind kind) {
    return switch (kind) {
      GeminiErrorKind.serviceBusy =>
        'عذرًا، الخدمة مشغولة حاليًا بسبب كثرة المستخدمين. من فضلك انتظر قليلًا ثم حاول مرة أخرى.',
      GeminiErrorKind.usageLimitExceeded =>
        'لقد وصلنا إلى الحد المسموح من الاستخدام حاليًا. من فضلك انتظر قليلًا ثم حاول مرة أخرى.',
      GeminiErrorKind.configurationError =>
        'تعذّر الاتصال بالخدمة بسبب مشكلة في إعداداتها. يرجى المحاولة لاحقًا.',
      GeminiErrorKind.noInternet =>
        'لا يوجد اتصال بالإنترنت حاليًا. تحقق من اتصالك وحاول مرة أخرى.',
      GeminiErrorKind.connectionTimeout =>
        'استغرق الاتصال وقتًا أطول من المعتاد. تحقق من الإنترنت وحاول مرة أخرى.',
      GeminiErrorKind.invalidRequest =>
        'تعذّر تنفيذ طلبك. يرجى المحاولة مرة أخرى.',
      GeminiErrorKind.serviceUnavailable =>
        'الخدمة المطلوبة غير متاحة حاليًا. يرجى المحاولة لاحقًا.',
      GeminiErrorKind.contentRejected =>
        'تعذّر إنشاء النتيجة لهذا الطلب. يرجى تجربة عبارة أخرى.',
      GeminiErrorKind.emptyOrInvalidResponse =>
        'لم نتمكن من الحصول على نتيجة هذه المرة. يرجى المحاولة مرة أخرى.',
      GeminiErrorKind.unknown =>
        'حدث خطأ غير متوقع. نعتذر عن ذلك، يرجى المحاولة مرة أخرى بعد قليل.',
    };
  }

  static String userMessageFor(Object error) {
    if (error is GeminiUserException) return error.message;
    return userMessage(classify(error));
  }

  static int? _statusCodeFrom(String message) {
    final match = RegExp(
      "(?:status\\s*code|statuscode|code|\\[)\\s*[\"']?\\s*[:=]?\\s*[\"']?(\\d{3})",
      caseSensitive: false,
    ).firstMatch(message);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  static bool _containsAny(String value, List<String> terms) {
    return terms.any(value.contains);
  }
}
