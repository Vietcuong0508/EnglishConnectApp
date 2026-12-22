import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Service for translating English words to Vietnamese and fetching IPA phonetics.
///
/// Uses the free, keyless MyMemory HTTPS API by default (no Firebase/billing required).
/// Optionally supports:
/// - `--dart-define=MYMEMORY_EMAIL=you@example.com` (raises MyMemory free tier to 50k chars/day)
/// - `--dart-define=TRANSLATE_API_URL=https://...` & `--dart-define=TRANSLATE_API_TOKEN=...`
///   to route through a custom HTTPS translation backend instead.
class WordLookupService {
  WordLookupService._internal();
  static final WordLookupService instance = WordLookupService._internal();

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
      final String? translated =
          overrideUrl.isNotEmpty
              ? await _fetchFromCustomBackend(trimmed, overrideUrl, httpClient)
              : await _fetchFromMyMemory(trimmed, httpClient);

      if (translated != null && translated.isNotEmpty) {
        _putCache(_translationCache, cacheKey, translated);
        return translated;
      }
    } catch (e) {
      debugPrint('Translate Error: $e');
    }
    return null;
  }

  Future<String?> _fetchFromMyMemory(String text, http.Client client) async {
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

    final responseData = decoded['responseData'];
    if (responseData is! Map) return null;

    final rawTranslated = responseData['translatedText'];
    if (rawTranslated is! String) return null;

    final cleaned = _decodeHtmlEntities(rawTranslated).trim();
    if (cleaned.isEmpty ||
        cleaned.toUpperCase().startsWith('MYMEMORY WARNING:')) {
      return null;
    }
    return cleaned;
  }

  Future<String?> _fetchFromCustomBackend(
    String text,
    String baseUrl,
    http.Client client,
  ) async {
    final baseUri = Uri.tryParse(baseUrl);
    if (baseUri == null || baseUri.scheme != 'https') {
      return null;
    }

    final uri = baseUri.replace(
      queryParameters: {...baseUri.queryParameters, 'q': text},
    );
    final headers = <String, String>{};
    if (_translateApiToken.isNotEmpty) {
      headers['X-Api-Key'] = _translateApiToken;
    }

    final res = await client
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) return null;

    final decoded = jsonDecode(res.body);
    if (decoded is Map && decoded['result'] is String) {
      final translated = (decoded['result'] as String).trim();
      if (translated.isNotEmpty) return translated;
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
      final uri = Uri.https(
        _dictionaryHost,
        '/api/v2/entries/en/${Uri.encodeComponent(trimmed)}',
      );
      final httpClient = client ?? _client;
      final res = await httpClient
          .get(uri)
          .timeout(const Duration(seconds: 5));

      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(res.body);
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
