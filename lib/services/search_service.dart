import 'package:flutter/foundation.dart';
import 'package:english_idioms_app/models/global_idiom.dart';

class SearchService {
  static Future<List<GlobalIdiom>> searchIdioms(String query, List<GlobalIdiom> allIdioms) async {
    if (query.trim().isEmpty) return [];
    
    final params = {
      'query': query.toLowerCase().trim(),
      'idioms': allIdioms,
    };
    
    return await compute(_performSearch, params);
  }

  static List<GlobalIdiom> _performSearch(Map<String, dynamic> params) {
    final String query = params['query'];
    final List<GlobalIdiom> idioms = params['idioms'];
    
    List<Map<String, dynamic>> scoredItems = [];

    for (var globalIdiom in idioms) {
      final termEnLower = globalIdiom.idiom.phrase.toLowerCase();
      final meaningArLower = globalIdiom.idiom.meaningAr.toLowerCase();
      
      if (termEnLower.contains(query) || meaningArLower.contains(query)) {
        scoredItems.add({'idiom': globalIdiom, 'score': 1.0}); 
        continue;
      }

      final enScore = _calculateSimilarity(query, termEnLower);
      final arScore = _calculateSimilarity(query, meaningArLower);
      
      final maxScore = enScore > arScore ? enScore : arScore;
      
      if (maxScore > 0.6) {
        scoredItems.add({'idiom': globalIdiom, 'score': maxScore});
      }
    }

    scoredItems.sort((a, b) => b['score'].compareTo(a['score']));
    
    return scoredItems.map((e) => e['idiom'] as GlobalIdiom).toList();
  }

  static double _calculateSimilarity(String s1, String s2) {
    if (s1.isEmpty || s2.isEmpty) return 0.0;
    if (s1 == s2) return 1.0;
    
    int maxLength = s1.length > s2.length ? s1.length : s2.length;
    int distance = _levenshtein(s1, s2);
    return 1.0 - (distance / maxLength);
  }

  static int _levenshtein(String s, String t) {
    if (s == t) return 0;
    if (s.isEmpty) return t.length;
    if (t.isEmpty) return s.length;

    List<int> v0 = List<int>.generate(t.length + 1, (i) => i);
    List<int> v1 = List<int>.filled(t.length + 1, 0);

    for (int i = 0; i < s.length; i++) {
      v1[0] = i + 1;
      for (int j = 0; j < t.length; j++) {
        int cost = (s[i] == t[j]) ? 0 : 1;
        v1[j + 1] = [
          v1[j] + 1,
          v0[j + 1] + 1,
          v0[j] + cost
        ].reduce((a, b) => a < b ? a : b);
      }
      for (int j = 0; j < v0.length; j++) {
        v0[j] = v1[j];
      }
    }
    return v1[t.length];
  }
}
