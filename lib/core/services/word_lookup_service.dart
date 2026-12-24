import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Service for translating English words to rich Vietnamese meanings and fetching IPA phonetics.
///
/// Translation pipeline (free, no billing/API key required):
/// 1. Optional custom HTTPS backend (`--dart-define=TRANSLATE_API_URL=https://...`).
/// 2. Google Translate public dictionary endpoint (`translate.googleapis.com`, `dt=t&dt=bd`)
///    which returns both primary translation AND multiple bilingual dictionary meanings.
/// 3. Fallback to MyMemory HTTPS API (`api.mymemory.translated.net`) aggregating
///    distinct non-echo Vietnamese translations from `responseData` + `matches`.
class WordLookupService {
  WordLookupService._internal();
  static final WordLookupService instance = WordLookupService._internal();

  static const String _googleTranslateHost = 'translate.googleapis.com';
  static const String _myMemoryHost = 'api.mymemory.translated.net';
  static const String _myMemoryEmail = String.fromEnvironment(
    'MYMEMORY_EMAIL',
    defaultValue: '',
  );
  static const String _customTranslateBaseUrl = String.fromEnvironment(
    'TRANSLATE_API_URL',
    defaultValue: '',
  );
  static const String _translateApiToken = String.fromEnvironment(
    'TRANSLATE_API_TOKEN',
    defaultValue: '',
  );
  static const String _dictionaryHost = 'api.dictionaryapi.dev';
  static const int _maxQueryLength = 100;
  static const int _maxCacheEntries = 100;
  static const int _maxMeaningsPerWord = 5;

  final http.Client _client = http.Client();
  final Map<String, String> _translationCache = {};
  final Map<String, String> _pronunciationCache = {};

  @visibleForTesting
  void clearCache() {
    _translationCache.clear();
    _pronunciationCache.clear();
  }

  void _putCache(Map<String, String> cache, String key, String value) {
    if (cache.length >= _maxCacheEntries && !cache.containsKey(key)) {
      cache.remove(cache.keys.first);
    }
    cache[key] = value;
  }

  String _decodeHtmlEntities(String input) {
    return input
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&quot;', '"')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&');
  }

  bool _isUsefulTranslation(String candidate, String original) {
    final cleaned = candidate.trim();
    if (cleaned.isEmpty) return false;
    if (cleaned.toUpperCase().startsWith('MYMEMORY WARNING:')) return false;
    // Reject verbatim echoes of the English input word (e.g., "brother" -> "brother").
    if (cleaned.toLowerCase() == original.trim().toLowerCase()) return false;
    return true;
  }

  Future<String?> fetchTranslation(
    String text, {
    http.Client? client,
    String? customTranslateUrl,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.length > _maxQueryLength) return null;

    final cacheKey = trimmed.toLowerCase();
    final cached = _translationCache[cacheKey];
    if (cached != null) return cached;

    final httpClient = client ?? _client;
    final overrideUrl = (customTranslateUrl ?? _customTranslateBaseUrl).trim();

    try {
      String? translated;
      if (overrideUrl.isNotEmpty) {
        translated = await _fetchFromCustomBackend(
          trimmed,
          overrideUrl,
          httpClient,
        );
      } else {
        translated = await _fetchFromGoogleDictionary(trimmed, httpClient);
        translated ??= await _fetchFromMyMemory(trimmed, httpClient);
      }

      if (translated != null && translated.isNotEmpty) {
        _putCache(_translationCache, cacheKey, translated);
        return translated;
      }
    } catch (e) {
      debugPrint('Translate Error: $e');
    }
    return null;
  }

  /// Fetches primary + multi-meaning dictionary translations (e.g. "anh trai, em trai, anh em").
  Future<String?> _fetchFromGoogleDictionary(
    String text,
    http.Client client,
  ) async {
    try {
      final uri = Uri(
        scheme: 'https',
        host: _googleTranslateHost,
        path: '/translate_a/single',
        queryParameters: {
          'client': 'gtx',
          'sl': 'en',
          'tl': 'vi',
          'dt': ['t', 'bd'],
          'q': text,
        },
      );
      final res = await client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(res.body);
      if (decoded is! List || decoded.isEmpty) return null;

      final meanings = <String>[];
      final seen = <String>{};

      void addMeaning(String raw) {
        final cleaned = _decodeHtmlEntities(raw).trim();
        if (!_isUsefulTranslation(cleaned, text)) return;
        final key = cleaned.toLowerCase();
        if (seen.add(key)) {
          meanings.add(cleaned);
        }
      }

      // 1. Primary translation segments (index 0)
      final sentences = decoded[0];
      if (sentences is List) {
        final buffer = StringBuffer();
        for (final seg in sentences) {
          if (seg is List && seg.isNotEmpty && seg[0] is String) {
            buffer.write(seg[0] as String);
          }
        }
        if (buffer.isNotEmpty) {
          addMeaning(buffer.toString());
        }
      }

      // 2. Bilingual dictionary entries with full synonyms/meanings (index 1)
      if (decoded.length > 1 && decoded[1] is List) {
        final dictGroups = decoded[1] as List;
        for (final group in dictGroups) {
          if (group is! List || group.length < 2) continue;
          final terms = group[1];
          if (terms is List) {
            for (final term in terms) {
              if (term is String) {
                addMeaning(term);
                if (meanings.length >= _maxMeaningsPerWord) break;
              }
            }
          }
          if (meanings.length >= _maxMeaningsPerWord) break;
        }
      }

      if (meanings.isEmpty) return null;
      return meanings.take(_maxMeaningsPerWord).join(', ');
    } catch (_) {
      return null;
    }
  }

  /// Fallback translation using MyMemory, aggregating distinct non-echo Vietnamese matches.
  Future<String?> _fetchFromMyMemory(String text, http.Client client) async {
    try {
      final params = <String, String>{'q': text, 'langpair': 'en|vi'};
      if (_myMemoryEmail.isNotEmpty) {
        params['de'] = _myMemoryEmail;
      }

      final uri = Uri.https(_myMemoryHost, '/get', params);
      final res = await client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(res.body);
      if (decoded is! Map) return null;

      final status = decoded['responseStatus'];
      if (status != 200 && status != '200') return null;

      final meanings = <String>[];
      final seen = <String>{};

      void addCandidate(String raw) {
        final cleaned = _decodeHtmlEntities(raw).trim();
        if (!_isUsefulTranslation(cleaned, text)) return;
        // Skip noisy full-sentence TM entries when translating a short word.
        if (text.length <= 20 && cleaned.length > 40) return;
        final key = cleaned.toLowerCase();
        if (seen.add(key)) {
          meanings.add(cleaned);
        }
      }

      final responseData = decoded['responseData'];
      if (responseData is Map && responseData['translatedText'] is String) {
        addCandidate(responseData['translatedText'] as String);
      }

      final matches = decoded['matches'];
      if (matches is List) {
        for (final m in matches) {
          if (m is! Map) continue;
          final raw = m['translation'];
          if (raw is String) {
            addCandidate(raw);
            if (meanings.length >= _maxMeaningsPerWord) break;
          }
        }
      }

      if (meanings.isEmpty) return null;
      return meanings.take(_maxMeaningsPerWord).join(', ');
    } catch (_) {
      return null;
    }
  }

  Future<String?> _fetchFromCustomBackend(
    String text,
    String baseUrl,
    http.Client client,
  ) async {
    final baseUri = Uri.tryParse(baseUrl);
    if (baseUri == null || baseUri.scheme != 'https' || baseUri.host.isEmpty) {
      return null;
    }

    final uri = baseUri.replace(
      queryParameters: {...baseUri.queryParameters, 'q': text},
    );
    final headers = <String, String>{};
    if (_translateApiToken.isNotEmpty && baseUrl == _customTranslateBaseUrl) {
      headers['X-Api-Key'] = _translateApiToken;
    }

    final res = await client
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) return null;

    final decoded = jsonDecode(res.body);
    if (decoded is Map && decoded['result'] is String) {
      final translated = _decodeHtmlEntities(decoded['result'] as String).trim();
      if (_isUsefulTranslation(translated, text)) return translated;
    }
    return null;
  }

  Future<String?> fetchPronunciation(String word, {http.Client? client}) async {
    final trimmed = word.trim();
    if (trimmed.isEmpty || trimmed.length > _maxQueryLength) return null;

    final cacheKey = trimmed.toLowerCase();
    final cached = _pronunciationCache[cacheKey];
    if (cached != null) return cached;

    try {
      final uri = Uri(
        scheme: 'https',
        host: _dictionaryHost,
        pathSegments: ['api', 'v2', 'entries', 'en', trimmed],
      );
      final httpClient = client ?? _client;
      final res = await httpClient
          .get(uri)
          .timeout(const Duration(seconds: 5));

      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is! List || decoded.isEmpty) return null;

      final entry = decoded.first;
      if (entry is! Map<String, dynamic>) return null;

      final phonetics = entry['phonetics'];
      if (phonetics is List) {
        for (final p in phonetics) {
          if (p is Map && p['text'] is String) {
            final value = (p['text'] as String).trim();
            if (value.isNotEmpty) {
              _putCache(_pronunciationCache, cacheKey, value);
              return value;
            }
          }
        }
      }

      final fallback = entry['phonetic'];
      if (fallback is String && fallback.trim().isNotEmpty) {
        final value = fallback.trim();
        _putCache(_pronunciationCache, cacheKey, value);
        return value;
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
