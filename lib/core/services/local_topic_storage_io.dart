import 'dart:convert';
import 'dart:io';

import 'package:english_connect/models/model.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Reads and writes user-created topics on Mobile/Desktop using serialized atomic file I/O.
class LocalTopicStorage {
  static Future<void> _writeQueue = Future<void>.value();
  static int _tmpCounter = 0;

  static Future<List<TopicModel>> loadTopics() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/topics.json');
      if (!await file.exists()) return [];

      final localJson = await file.readAsString();
      final decoded = jsonDecode(localJson);
      if (decoded is! List) return [];

      final topics = <TopicModel>[];
      for (final item in decoded) {
        if (item is Map) {
          try {
            topics.add(TopicModel.fromJson(Map<String, dynamic>.from(item)));
          } catch (e) {
            debugPrint('Skipping corrupt local topic entry: $e');
          }
        }
      }
      return topics;
    } catch (e) {
      debugPrint('Error reading local topics file: $e');
      return [];
    }
  }

  static Future<void> saveTopics(List<TopicModel> topics) {
    final payload = jsonEncode(topics.map((e) => e.toJson()).toList());
    _writeQueue = _writeQueue.then((_) async {
      File? tempFile;
      try {
        final directory = await getApplicationDocumentsDirectory();
        final targetFile = File('${directory.path}/topics.json');
        final suffix = '${DateTime.now().microsecondsSinceEpoch}_${++_tmpCounter}';
        tempFile = File('${directory.path}/topics_$suffix.tmp');

        await tempFile.writeAsString(payload, flush: true);
        await tempFile.rename(targetFile.path);
        tempFile = null;
      } catch (e) {
        debugPrint('Error saving local topics file: $e');
      } finally {
        if (tempFile != null) {
          try {
            if (await tempFile.exists()) {
              await tempFile.delete();
            }
          } catch (_) {}
        }
      }
    });
    return _writeQueue;
  }
}
