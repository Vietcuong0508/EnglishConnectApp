import 'dart:convert';

import 'package:english_connect/models/model.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reads and writes user-created topics on Web using SharedPreferences (localStorage).
class LocalTopicStorage {
  static const String _storageKey = 'local_topics_json';

  static Future<List<TopicModel>> loadTopics() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final localJson = prefs.getString(_storageKey);
      if (localJson == null || localJson.isEmpty) return [];

      final decoded = jsonDecode(localJson);
      if (decoded is! List) return [];

      final topics = <TopicModel>[];
      for (final item in decoded) {
        if (item is Map) {
          try {
            topics.add(TopicModel.fromJson(Map<String, dynamic>.from(item)));
          } catch (e) {
            debugPrint('Skipping corrupt web topic entry: $e');
          }
        }
      }
      return topics;
    } catch (e) {
      debugPrint('Error reading web local topics: $e');
      return [];
    }
  }

  static Future<void> saveTopics(List<TopicModel> topics) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(topics.map((e) => e.toJson()).toList());
      await prefs.setString(_storageKey, jsonString);
    } catch (e) {
      debugPrint('Error saving web local topics: $e');
    }
  }
}
