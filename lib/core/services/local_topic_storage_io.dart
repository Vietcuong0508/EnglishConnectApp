import 'dart:convert';
import 'dart:io';

import 'package:english_connect/models/model.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Reads and writes user-created topics on Mobile/Desktop using atomic file I/O.
class LocalTopicStorage {
  static Future<List<TopicModel>> loadTopics() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/topics.json');
      if (!await file.exists()) return [];

      final localJson = await file.readAsString();
      final decoded = jsonDecode(localJson);
      if (decoded is! List) return [];

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(TopicModel.fromJson)
          .toList();
    } catch (e) {
      debugPrint('Error reading local topics file: $e');
      return [];
    }
  }

  static Future<void> saveTopics(List<TopicModel> topics) async {
    final directory = await getApplicationDocumentsDirectory();
    final targetFile = File('${directory.path}/topics.json');
    final tempFile = File('${directory.path}/topics.json.tmp');

    final jsonString = jsonEncode(topics.map((e) => e.toJson()).toList());
    await tempFile.writeAsString(jsonString, flush: true);
    await tempFile.rename(targetFile.path);
  }
}
