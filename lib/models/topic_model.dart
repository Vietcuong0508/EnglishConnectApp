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

  factory TopicModel.fromJson(Map<String, dynamic> json) => TopicModel(
    id: json['id'],
    name: json['name'],
    description: json['description'],
    imageUrl: json['imageUrl'] ?? json['image'],
    listWord:
        json['listWord'] != null
            ? List<UserWordModel>.from(
              json['listWord'].map((x) => UserWordModel.fromJson(x)),
            )
            : null,
  );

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
    final word = json["word"] as String;
    return UserWordModel(
      id: json["id"],
      word: word,
      pronunciation: json["pronunciation"] ?? '',
      meaning: json["meaning"] ?? '',
      image: json["image"],
      difficulty: WordDifficultyExt.fromKey(
        json["difficulty"] as String?,
        fallbackWord: word,
      ),
      example: json["example"] as String?,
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
