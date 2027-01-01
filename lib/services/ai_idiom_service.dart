import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:english_idioms_app/models/idiom.dart';
import 'package:english_idioms_app/core/constants/api_constants.dart';
import 'package:english_idioms_app/services/gemini_error_classifier.dart';

class AiIdiomService {
  static Future<Idiom?> generateIdiom(String phrase) async {
    const apiKey = ApiConstants.geminiApiKey;
    if (apiKey == 'YOUR_GEMINI_API_KEY_HERE' || apiKey.isEmpty) {
      throw GeminiUserException(
        GeminiErrorClassifier.userMessage(GeminiErrorKind.configurationError),
      );
    }

    try {
      final model = GenerativeModel(
        model: 'gemini-3.6-flash',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
        ),
      );

      final prompt = '''
You are an expert English-Arabic dictionary assistant. Provide the details for the idiom or phrase: "$phrase".
Return ONLY a valid JSON object strictly matching this format:
{
  "term_en": "Phrase entered",
  "meaning_ar": "المعنى الاصطلاحي بالعربية",
  "literal_ar": "المعنى الحرفي بالعربية",
  "explanation_ar": "شرح بسيط وتوضيحي بالعربية",
  "example_en": "An example sentence in English using the idiom.",
  "example_ar": "ترجمة المثال بالعربية"
}
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      final responseText = response.text;
      if (responseText == null || responseText.trim().isEmpty) {
        throw const FormatException('Empty Gemini response');
      }
      final Map<String, dynamic> data = jsonDecode(responseText);
      return Idiom(
        phrase: data['term_en'] ?? phrase,
        meaningAr: data['meaning_ar'] ?? '',
        literalMeaningAr: data['literal_ar'],
        explanationAr: data['explanation_ar'] ?? '',
        exampleEn: data['example_en'] ?? '',
        exampleTranslationAr: data['example_ar'] ?? '',
      );
    } catch (error, stackTrace) {
      final userMessage = GeminiErrorClassifier.userMessageFor(error);
      debugPrint('Gemini request failed: ${error.runtimeType}: $error');
      debugPrint('Stacktrace: $stackTrace');
      throw GeminiUserException(userMessage);
    }
  }
}
