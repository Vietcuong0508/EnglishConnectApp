import 'package:english_connect/core/enums/word_difficulty.dart';

class TopicModel {
  String id;
  String name;
  String description;
  String? imageUrl;
  List<UserWordModel>? listWord;

  TopicModel({
    required this.id,
    required this.name,
    required this.description,
    this.imageUrl,
    this.listWord,
  });

  factory TopicModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawName = json['name'];
    if (rawId == null || rawName is! String || rawName.trim().isEmpty) {
      throw const FormatException('Invalid TopicModel entry');
    }
    final rawDesc = json['description'];
    final rawImage = json['imageUrl'] ?? json['image'];
    final rawWords = json['listWord'];
    List<UserWordModel>? parsedWords;
    if (rawWords is List) {
      parsedWords = <UserWordModel>[];
      for (final item in rawWords) {
        if (item is Map) {
          try {
            parsedWords.add(
              UserWordModel.fromJson(Map<String, dynamic>.from(item)),
            );
          } catch (_) {
            // Skip individual corrupt word entry without discarding the topic.
          }
        }
      }
    }
    return TopicModel(
      id: rawId.toString(),
      name: rawName,
      description: rawDesc is String ? rawDesc : '',
      imageUrl: rawImage is String ? rawImage : null,
      listWord: parsedWords,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'imageUrl': imageUrl,
    'listWord': listWord?.map((x) => x.toJson()).toList(),
  };
}

class UserWordModel {
  int id;
  String word;
  String pronunciation;
  String meaning;
  String? image;
  WordDifficulty difficulty;
  String? example;

  UserWordModel({
    required this.id,
    required this.word,
    required this.pronunciation,
    required this.meaning,
    this.image,
    this.difficulty = WordDifficulty.medium,
    this.example,
  });

  factory UserWordModel.fromJson(Map<String, dynamic> json) {
    final rawWord = json["word"];
    if (rawWord is! String || rawWord.trim().isEmpty) {
      throw const FormatException('Invalid UserWordModel entry');
    }
    final rawId = json["id"];
    final parsedId =
        rawId is int
            ? rawId
            : (rawId is num ? rawId.toInt() : int.tryParse('$rawId') ?? 0);
    return UserWordModel(
      id: parsedId,
      word: rawWord,
      pronunciation: json["pronunciation"] is String
          ? json["pronunciation"] as String
          : '',
      meaning: json["meaning"] is String ? json["meaning"] as String : '',
      image: json["image"] is String ? json["image"] as String : null,
      difficulty: WordDifficultyExt.fromKey(
        json["difficulty"] is String ? json["difficulty"] as String : null,
        fallbackWord: rawWord,
      ),
      example: json["example"] is String ? json["example"] as String : null,
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "word": word,
    "pronunciation": pronunciation,
    "meaning": meaning,
    "image": image,
    "difficulty": difficulty.key,
    if (example != null) "example": example,
  };
}
