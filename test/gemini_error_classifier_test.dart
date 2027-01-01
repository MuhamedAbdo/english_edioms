import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import 'package:english_idioms_app/services/gemini_error_classifier.dart';

void main() {
  test('classifies Gemini server overload message', () {
    final error = ServerException('Server Error [503]: service unavailable');

    expect(GeminiErrorClassifier.classify(error), GeminiErrorKind.serviceBusy);
  });

  test('classifies rate limit message', () {
    final error = ServerException('resource_exhausted: quota exceeded');

    expect(GeminiErrorClassifier.classify(error),
        GeminiErrorKind.usageLimitExceeded);
  });

  test('classifies invalid API key', () {
    final error = InvalidApiKey('API_KEY_INVALID');

    expect(GeminiErrorClassifier.classify(error),
        GeminiErrorKind.configurationError);
  });

  test('classifies 400 invalid request', () {
    final error =
        ServerException('{"error":{"code":400,"status":"INVALID_ARGUMENT"}}');

    expect(
        GeminiErrorClassifier.classify(error), GeminiErrorKind.invalidRequest);
  });

  test('classifies 404 service unavailable', () {
    final error =
        ServerException('{"error":{"code":404,"status":"NOT_FOUND"}}');

    expect(GeminiErrorClassifier.classify(error),
        GeminiErrorKind.serviceUnavailable);
  });

  test('classifies 503 service busy', () {
    final error =
        ServerException('{"error":{"code":503,"status":"UNAVAILABLE"}}');

    expect(GeminiErrorClassifier.classify(error), GeminiErrorKind.serviceBusy);
  });

  test('classifies 401 and 403 configuration errors', () {
    expect(
      GeminiErrorClassifier.classify(
        ServerException('{"error":{"code":401}}'),
      ),
      GeminiErrorKind.configurationError,
    );
    expect(
      GeminiErrorClassifier.classify(
        ServerException('{"error":{"code":403}}'),
      ),
      GeminiErrorKind.configurationError,
    );
  });

  test('classifies 429 usage limit', () {
    final error = ServerException('{"error":{"code":429}}');

    expect(GeminiErrorClassifier.classify(error),
        GeminiErrorKind.usageLimitExceeded);
  });

  test('classifies socket connection failure', () {
    const error = SocketException('Failed host lookup');

    expect(GeminiErrorClassifier.classify(error), GeminiErrorKind.noInternet);
  });

  test('classifies timeout', () {
    final error = TimeoutException('request timed out');

    expect(GeminiErrorClassifier.classify(error),
        GeminiErrorKind.connectionTimeout);
  });

  test('classifies blocked content', () {
    final error = GenerativeAIException('Candidate was blocked due to safety');

    expect(
        GeminiErrorClassifier.classify(error), GeminiErrorKind.contentRejected);
  });

  test('classifies malformed response', () {
    const error = FormatException('Unexpected character');

    expect(GeminiErrorClassifier.classify(error),
        GeminiErrorKind.emptyOrInvalidResponse);
  });

  test('classifies unknown error', () {
    final error = StateError('unexpected');

    expect(GeminiErrorClassifier.classify(error), GeminiErrorKind.unknown);
  });

  test('returns Arabic user message for every error kind', () {
    for (final kind in GeminiErrorKind.values) {
      final message = GeminiErrorClassifier.userMessage(kind);

      expect(message, isNotEmpty);
      expect(message.contains('Exception'), isFalse);
      expect(message.contains('StackTrace'), isFalse);
      expect(message.contains('http'), isFalse);
    }
  });
}
