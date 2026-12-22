import 'dart:convert';
import 'package:http/http.dart' as http;

/// Simple Datamuse service for suggestions (no API key required)
class DatamuseService {
  static const _base = 'api.datamuse.com';
  static const int _maxPrefixLength = 50;
  static final http.Client _client = http.Client();

  /// Gợi ý theo prefix (autocomplete-like)
  /// Trả về list từ (strings)
  static Future<List<String>> suggestByPrefix(
    String prefix, {
    int max = 10,
    http.Client? client,
  }) async {
    final q = prefix.trim();
    if (q.isEmpty || q.length > _maxPrefixLength || max <= 0) return [];

    // MẸO: Vì chúng ta sẽ lọc bỏ các từ có dấu cách,
    // nên ta cần yêu cầu API trả về nhiều hơn số lượng cần thiết (ví dụ gấp đôi)
    // để sau khi lọc đi vẫn còn đủ số lượng hiển thị.
    final fetchLimit = (max * 2).clamp(1, 50);

    final uri = Uri.https(_base, '/sug', {'s': q, 'max': '$fetchLimit'});

    try {
      final httpClient = client ?? _client;
      final res = await httpClient
          .get(uri)
          .timeout(const Duration(seconds: 5));

      if (res.statusCode != 200) return [];

      final decoded = json.decode(res.body);
      if (decoded is! List) return [];

      final results = <String>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final rawWord = item['word'];
        if (rawWord is! String) continue;

        final w = rawWord.trim();
        if (w.isEmpty || w.contains(' ')) continue;

        results.add(w);
        if (results.length >= max) break;
      }
      return results;
    } catch (_) {
      return [];
    }
  }
}
