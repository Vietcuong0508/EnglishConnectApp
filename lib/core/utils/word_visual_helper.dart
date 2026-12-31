import 'package:flutter/material.dart';

/// Represents a visual memory cue (bespoke AI illustration or expressive symbol + color palette) for a vocabulary word.
class WordVisual {
  final String symbol;
  final Color primaryColor;
  final Color secondaryColor;
  final bool isColorSwatch;
  final String? assetPath;

  const WordVisual({
    required this.symbol,
    required this.primaryColor,
    required this.secondaryColor,
    this.isColorSwatch = false,
    this.assetPath,
  });
}

/// Maps all 480 built-in vocabulary words (plus smart fallbacks for custom words)
/// to vivid associative imagery, bespoke AI flashcards, and color palettes to boost visual memory.
class WordVisualHelper {
  /// Returns true when [word] has an explicit curated visual entry (not a generic fallback).
  static bool hasExactVisual(String word) =>
      _exactVisuals.containsKey(word.trim().toLowerCase());

  /// Returns true when [word] has a bespoke studio AI flashcard illustration bundled in assets.
  static bool hasAiIllustration(String word) =>
      _exactVisuals[word.trim().toLowerCase()]?.assetPath != null;

  /// All built-in word keys that ship with a dedicated studio AI flashcard illustration.
  static Set<String> get aiIllustratedWords => {
    for (final entry in _exactVisuals.entries)
      if (entry.value.assetPath != null) entry.key,
  };

  static WordVisual forWord(String word, {String? meaning}) {
    final key = word.trim().toLowerCase();
    final exact = _exactVisuals[key];
    if (exact != null) return exact;

    final m = (meaning ?? '').toLowerCase();
    if (m.contains('màu') || m.contains('color')) {
      return const WordVisual(
        symbol: '🎨',
        primaryColor: Color(0xFFEC4899),
        secondaryColor: Color(0xFF8B5CF6),
      );
    }
    if (m.contains('con ') || m.contains('chim') || m.contains('cá')) {
      return const WordVisual(
        symbol: '🐾',
        primaryColor: Color(0xFFF59E0B),
        secondaryColor: Color(0xFFD97706),
      );
    }
    if (m.contains('quả') || m.contains('trái')) {
      return const WordVisual(
        symbol: '🍓',
        primaryColor: Color(0xFF10B981),
        secondaryColor: Color(0xFF059669),
      );
    }
    if (m.contains('xe') || m.contains('tàu') || m.contains('máy bay')) {
      return const WordVisual(
        symbol: '🚀',
        primaryColor: Color(0xFF0EA5E9),
        secondaryColor: Color(0xFF2563EB),
      );
    }
    if (m.contains('món') || m.contains('ăn') || m.contains('uống')) {
      return const WordVisual(
        symbol: '🍽️',
        primaryColor: Color(0xFFF97316),
        secondaryColor: Color(0xFFEA580C),
      );
    }

    // Deterministic pleasant visual badge for any custom user word
    final hash = key.codeUnits.fold<int>(
      0,
      (acc, c) => (acc * 31 + c) & 0x7fffffff,
    );
    const fallbacks = [
      WordVisual(
        symbol: '✨',
        primaryColor: Color(0xFF6366F1),
        secondaryColor: Color(0xFF8B5CF6),
      ),
      WordVisual(
        symbol: '💡',
        primaryColor: Color(0xFFF59E0B),
        secondaryColor: Color(0xFFEA580C),
      ),
      WordVisual(
        symbol: '📖',
        primaryColor: Color(0xFF0EA5E9),
        secondaryColor: Color(0xFF0284C7),
      ),
      WordVisual(
        symbol: '🌟',
        primaryColor: Color(0xFF10B981),
        secondaryColor: Color(0xFF059669),
      ),
      WordVisual(
        symbol: '🎯',
        primaryColor: Color(0xFFEC4899),
        secondaryColor: Color(0xFFDB2777),
      ),
    ];
    return fallbacks[hash.abs() % fallbacks.length];
  }

  static WordVisual _animal(String emoji, {String? asset}) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFFF59E0B),
    secondaryColor: const Color(0xFFEA580C),
    assetPath: asset,
  );

  static WordVisual _swatch(Color hex, [String emoji = '🎨']) => WordVisual(
    symbol: emoji,
    primaryColor: hex,
    secondaryColor: Color.lerp(hex, Colors.black, 0.22) ?? hex,
    isColorSwatch: true,
  );

  static WordVisual _emotion(String emoji, [Color? accent]) => WordVisual(
    symbol: emoji,
    primaryColor: accent ?? const Color(0xFFEC4899),
    secondaryColor: Color.lerp(
      accent ?? const Color(0xFFEC4899),
      const Color(0xFF7C3AED),
      0.35,
    )!,
  );

  static WordVisual _food(String emoji, {String? asset}) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFFF97316),
    secondaryColor: const Color(0xFFDC2626),
    assetPath: asset,
  );

  static WordVisual _fruit(String emoji, {String? asset}) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF22C55E),
    secondaryColor: const Color(0xFF16A34A),
    assetPath: asset,
  );

  static WordVisual _job(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF3B82F6),
    secondaryColor: const Color(0xFF1D4ED8),
  );

  static WordVisual _tech(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF6366F1),
    secondaryColor: const Color(0xFF4338CA),
  );

  static WordVisual _travel(String emoji, {String? asset}) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF06B6D4),
    secondaryColor: const Color(0xFF0284C7),
    assetPath: asset,
  );

  static WordVisual _vehicle(String emoji, {String? asset}) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF0EA5E9),
    secondaryColor: const Color(0xFF2563EB),
    assetPath: asset,
  );

  static WordVisual _verb(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF8B5CF6),
    secondaryColor: const Color(0xFF6D28D9),
  );

  static WordVisual _nature(String emoji, {String? asset}) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF10B981),
    secondaryColor: const Color(0xFF047857),
    assetPath: asset,
  );

  static WordVisual _home(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFFD97706),
    secondaryColor: const Color(0xFFB45309),
  );

  static WordVisual _school(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF2563EB),
    secondaryColor: const Color(0xFF1E40AF),
  );

  static WordVisual _health(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFFEF4444),
    secondaryColor: const Color(0xFFDC2626),
  );

  static WordVisual _sport(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF0EA5E9),
    secondaryColor: const Color(0xFF0369A1),
  );

  static WordVisual _clothes(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFFEC4899),
    secondaryColor: const Color(0xFFBE185D),
  );

  static final Map<String, WordVisual> _exactVisuals = {
    // 1. ANIMALS (30)
    'dog': _animal('🐶'),
    'cat': _animal('🐱'),
    'bird': _animal('🐦'),
    'duck': _animal('🦆'),
    'bear': _animal('🐻'),
    'frog': _animal('🐸'),
    'lion': _animal('🦁'),
    'goat': _animal('🐐'),
    'wolf': _animal('🐺'),
    'deer': _animal('🦌'),
    'tiger': _animal('🐯'),
    'rabbit': _animal('🐰'),
    'monkey': _animal('🐵'),
    'turtle': _animal('🐢'),
    'parrot': _animal('🦜'),
    'spider': _animal('🕷️'),
    'dolphin': _animal('🐬', asset: 'assets/images/words/dolphin.jpg'),
    'giraffe': _animal('🦒'),
    'penguin': _animal('🐧'),
    'cheetah': _animal('🐆'),
    'elephant': _animal('🐘'),
    'squirrel': _animal('🐿️'),
    'kangaroo': _animal('🦘'),
    'crocodile': _animal('🐊'),
    'flamingo': _animal('🦩', asset: 'assets/images/words/flamingo.jpg'),
    'chameleon': _animal('🦎', asset: 'assets/images/words/chameleon.jpg'),
    'hedgehog': _animal('🦔'),
    'octopus': _animal('🐙'),
    'peacock': _animal('🦚'),
    'antelope': _animal('🦌'),

    // 2. COLORS (30) — True color swatches so learners visually see the exact shade!
    'red': _swatch(const Color(0xFFEF4444)),
    'blue': _swatch(const Color(0xFF2563EB)),
    'pink': _swatch(const Color(0xFFF472B6)),
    'gold': _swatch(const Color(0xFFEAB308), '✨'),
    'gray': _swatch(const Color(0xFF6B7280)),
    'cyan': _swatch(const Color(0xFF06B6D4)),
    'navy': _swatch(const Color(0xFF1E3A8A)),
    'teal': _swatch(const Color(0xFF0D9488)),
    'jade': _swatch(const Color(0xFF00A86B), '💎'),
    'mint': _swatch(const Color(0xFF6EE7B7)),
    'green': _swatch(const Color(0xFF16A34A)),
    'white': _swatch(const Color(0xFFF8FAFC)),
    'black': _swatch(const Color(0xFF111827)),
    'brown': _swatch(const Color(0xFF92400E)),
    'cream': _swatch(const Color(0xFFFEF3C7)),
    'coral': _swatch(const Color(0xFFFF7F50)),
    'beige': _swatch(const Color(0xFFD6C7A9)),
    'ivory': _swatch(const Color(0xFFFFFFF0)),
    'amber': _swatch(const Color(0xFFF59E0B), '🔶'),
    'silver': _swatch(const Color(0xFFCBD5E1), '🪙'),
    'yellow': _swatch(const Color(0xFFFACC15)),
    'orange': _swatch(const Color(0xFFF97316)),
    'purple': _swatch(const Color(0xFF9333EA)),
    'violet': _swatch(const Color(0xFF7C3AED)),
    'maroon': _swatch(const Color(0xFF800020)),
    'indigo': _swatch(const Color(0xFF4338CA)),
    'crimson': _swatch(const Color(0xFFDC143C)),
    'scarlet': _swatch(const Color(0xFFFF2400)),
    'emerald': _swatch(const Color(0xFF10B981), '💎'),
    'turquoise': _swatch(const Color(0xFF2DD4BF), '💎'),

    // 3. EMOTIONS (30)
    'glad': _emotion('😊', const Color(0xFFF59E0B)),
    'kind': _emotion('🤗', const Color(0xFFEC4899)),
    'calm': _emotion('😌', const Color(0xFF06B6D4)),
    'bold': _emotion('😎', const Color(0xFFEF4444)),
    'shy': _emotion('😳', const Color(0xFFF472B6)),
    'warm': _emotion('🥰', const Color(0xFFF97316)),
    'wise': _emotion('🦉', const Color(0xFF6366F1)),
    'safe': _emotion('🛡️', const Color(0xFF10B981)),
    'fair': _emotion('⚖️', const Color(0xFF3B82F6)),
    'neat': _emotion('✨', const Color(0xFF14B8A6)),
    'happy': _emotion('😄', const Color(0xFFEAB308)),
    'brave': _emotion('🦁', const Color(0xFFEA580C)),
    'proud': _emotion('🏅', const Color(0xFFF59E0B)),
    'smart': _emotion('🧠', const Color(0xFF6366F1)),
    'loyal': _emotion('🤝', const Color(0xFF2563EB)),
    'funny': _emotion('😂', const Color(0xFFF97316)),
    'eager': _emotion('🤩', const Color(0xFFEAB308)),
    'quiet': _emotion('🤫', const Color(0xFF64748B)),
    'honest': _emotion('💎', const Color(0xFF0EA5E9)),
    'gentle': _emotion('🕊️', const Color(0xFF14B8A6)),
    'curious': _emotion('🧐', const Color(0xFF8B5CF6)),
    'patient': _emotion('⏳', const Color(0xFF0D9488)),
    'sincere': _emotion('💖', const Color(0xFFEC4899)),
    'vibrant': _emotion('🌈', const Color(0xFFF43F5E)),
    'anxious': _emotion('😰', const Color(0xFF64748B)),
    'grateful': _emotion('🙏', const Color(0xFFF59E0B)),
    'creative': _emotion('🎨', const Color(0xFF8B5CF6)),
    'generous': _emotion('🎁', const Color(0xFF10B981)),
    'confident': _emotion('💪', const Color(0xFF2563EB)),
    'resilient': _emotion('🌱', const Color(0xFF16A34A)),

    // 4. FOOD (30)
    'rice': _food('🍚'),
    'soup': _food('🍲'),
    'cake': _food('🎂'),
    'milk': _food('🥛'),
    'meat': _food('🍖'),
    'salt': _food('🧂'),
    'corn': _food('🌽'),
    'pork': _food('🥓'),
    'beef': _food('🥩'),
    'bean': _food('🫘'),
    'bread': _food('🍞'),
    'pasta': _food('🍝'),
    'pizza': _food('🍕'),
    'salad': _food('🥗'),
    'steak': _food('🥩'),
    'sugar': _food('🍬'),
    'honey': _food('🍯'),
    'juice': _food('🧃'),
    'curry': _food('🍛'),
    'toast': _food('🥪'),
    'noodle': _food('🍜'),
    'cheese': _food('🧀'),
    'butter': _food('🧈'),
    'coffee': _food('☕'),
    'yogurt': _food('🍦'),
    'cookie': _food('🍪'),
    'muffin': _food('🧁'),
    'omelet': _food('🍳'),
    'dessert': _food('🍰'),
    'beverage': _food('🥤'),

    // 5. FRUITS (30)
    'pear': _fruit('🍐'),
    'plum': _fruit('🫐'),
    'lime': _fruit('🍋‍🟩'),
    'kiwi': _fruit('🥝'),
    'date': _fruit('🌴'),
    'fig': _fruit('🍐'),
    'apple': _fruit('🍎', asset: 'assets/images/words/apple.jpg'),
    'mango': _fruit('🥭'),
    'peach': _fruit('🍑'),
    'grape': _fruit('🍇'),
    'lemon': _fruit('🍋'),
    'melon': _fruit('🍈'),
    'berry': _fruit('🍓'),
    'guava': _fruit('🍐'),
    'olive': _fruit('🫒'),
    'cherry': _fruit('🍒'),
    'banana': _fruit('🍌'),
    'papaya': _fruit('🥭'),
    'lychee': _fruit('🍒'),
    'pomelo': _fruit('🍊'),
    'avocado': _fruit('🥑', asset: 'assets/images/words/avocado.jpg'),
    'apricot': _fruit('🍑'),
    'coconut': _fruit('🥥'),
    'durian': _fruit('🍈', asset: 'assets/images/words/durian.jpg'),
    'kumquat': _fruit('🍊'),
    'pineapple': _fruit('🍍', asset: 'assets/images/words/pineapple.jpg'),
    'blueberry': _fruit('🫐'),
    'raspberry': _fruit('🍓'),
    'tangerine': _fruit('🍊'),
    'pomegranate': _fruit('🌺'),

    // 6. JOBS (30)
    'chef': _job('👨‍🍳'),
    'cook': _job('🍳'),
    'host': _job('🎤'),
    'nurse': _job('👩‍⚕️'),
    'pilot': _job('👨‍✈️'),
    'actor': _job('🎭'),
    'judge': _job('👨‍⚖️'),
    'guard': _job('💂'),
    'baker': _job('🥖'),
    'coach': _job('🏋️'),
    'doctor': _job('🩺'),
    'driver': _job('🚕'),
    'farmer': _job('👨‍🌾'),
    'singer': _job('👩‍🎤'),
    'writer': _job('✍️'),
    'lawyer': _job('⚖️'),
    'tailor': _job('🧵'),
    'barber': _job('💈'),
    'teacher': _job('👩‍🏫'),
    'dentist': _job('🦷'),
    'painter': _job('👨‍🎨'),
    'plumber': _job('🔧'),
    'surgeon': _job('🏥'),
    'chemist': _job('🧪'),
    'captain': _job('⚓'),
    'engineer': _job('👷'),
    'architect': _job('📐'),
    'journalist': _job('📰'),
    'pharmacist': _job('💊'),
    'scientist': _job('🔬'),

    // 7. TECHNOLOGY (30)
    'app': _tech('📱'),
    'web': _tech('🌐'),
    'bot': _tech('🤖'),
    'bug': _tech('🐛'),
    'code': _tech('💻'),
    'data': _tech('📊'),
    'file': _tech('📁'),
    'link': _tech('🔗'),
    'wifi': _tech('📶'),
    'chip': _tech('🎛️'),
    'cloud': _tech('☁️'),
    'email': _tech('📧'),
    'input': _tech('⌨️'),
    'login': _tech('🔑'),
    'mouse': _tech('🖱️'),
    'pixel': _tech('🟦'),
    'robot': _tech('🤖'),
    'token': _tech('🪙'),
    'virus': _tech('🦠'),
    'screen': _tech('🖥️'),
    'browser': _tech('🧭'),
    'circuit': _tech('⚡'),
    'console': _tech('🎮'),
    'digital': _tech('💾'),
    'encrypt': _tech('🔐'),
    'network': _tech('🕸️'),
    'privacy': _tech('🛡️'),
    'quantum': _tech('⚛️'),
    'upgrade': _tech('⬆️'),
    'algorithm': _tech('⚙️'),

    // 8. TRAVEL (30)
    'map': _travel('🗺️'),
    'zoo': _travel('🦁'),
    'gym': _travel('🏋️'),
    'mall': _travel('🛍️'),
    'park': _travel('🏞️'),
    'port': _travel('⚓'),
    'road': _travel('🛣️'),
    'town': _travel('🏘️'),
    'city': _travel('🏙️'),
    'lake': _travel('🏞️'),
    'hotel': _travel('🏨'),
    'beach': _travel('🏖️'),
    'tower': _travel('🗼'),
    'coast': _travel('🌊'),
    'plaza': _travel('🏛️'),
    'trail': _travel('🥾'),
    'cabin': _travel('🏕️'),
    'guide': _travel('🧭'),
    'ticket': _travel('🎫'),
    'island': _travel('🏝️'),
    'airport': _travel('🛫'),
    'station': _travel('🚉'),
    'harbour': _travel('⛵'),
    'stadium': _travel('🏟️'),
    'museum': _travel('🏛️'),
    'embassy': _travel('🏢'),
    'compass': _travel('🧭', asset: 'assets/images/words/compass.jpg'),
    'passport': _travel('🛂'),
    'luggage': _travel('🧳'),
    'horizon': _travel('🌅'),

    // 9. VEHICLES (30)
    'car': _vehicle('🚗'),
    'bus': _vehicle('🚌'),
    'van': _vehicle('🚐'),
    'cab': _vehicle('🚕'),
    'jet': _vehicle('✈️'),
    'ship': _vehicle('🚢'),
    'boat': _vehicle('⛵'),
    'bike': _vehicle('🚲'),
    'tram': _vehicle('🚊'),
    'raft': _vehicle('🛶'),
    'train': _vehicle('🚆'),
    'truck': _vehicle('🚚'),
    'plane': _vehicle('✈️'),
    'ferry': _vehicle('⛴️'),
    'yacht': _vehicle('🛥️'),
    'metro': _vehicle('🚇'),
    'canoe': _vehicle('🛶'),
    'kayak': _vehicle('🚣'),
    'wagon': _vehicle('🚃'),
    'moped': _vehicle('🛵'),
    'bicycle': _vehicle('🚲'),
    'scooter': _vehicle('🛴'),
    'tractor': _vehicle('🚜'),
    'trolley': _vehicle('🚎'),
    'trailer': _vehicle('🚛'),
    'cruiser': _vehicle('🛳️'),
    'airship': _vehicle('🎈'),
    'ambulance': _vehicle('🚑'),
    'submarine': _vehicle('🚢', asset: 'assets/images/words/submarine.jpg'),
    'helicopter': _vehicle('🚁', asset: 'assets/images/words/helicopter.jpg'),

    // 10. VERBS (30)
    'run': _verb('🏃'),
    'eat': _verb('🍽️'),
    'buy': _verb('🛒'),
    'pay': _verb('💳'),
    'fly': _verb('🦅'),
    'read': _verb('📖'),
    'walk': _verb('🚶'),
    'jump': _verb('🦘'),
    'swim': _verb('🏊'),
    'help': _verb('🤝'),
    'build': _verb('🏗️'),
    'catch': _verb('🧤'),
    'clean': _verb('🧹'),
    'climb': _verb('🧗'),
    'dance': _verb('💃'),
    'drive': _verb('🚗'),
    'enjoy': _verb('🎉'),
    'learn': _verb('🎓'),
    'share': _verb('🤲'),
    'solve': _verb('🧩'),
    'achieve': _verb('🏆'),
    'adapt': _verb('🦎'),
    'analyze': _verb('🔍'),
    'balance': _verb('⚖️'),
    'compare': _verb('📊'),
    'connect': _verb('🔗'),
    'create': _verb('🎨'),
    'explore': _verb('🧭'),
    'improve': _verb('📈'),
    'inspire': _verb('💡'),

    // 11. NATURE (30)
    'sun': _nature('☀️'),
    'moon': _nature('🌕'),
    'star': _nature('⭐'),
    'rain': _nature('🌧️'),
    'snow': _nature('❄️'),
    'wind': _nature('💨'),
    'tree': _nature('🌳'),
    'leaf': _nature('🍃'),
    'rock': _nature('🪨'),
    'sand': _nature('🏖️'),
    'river': _nature('🏞️'),
    'ocean': _nature('🌊'),
    'storm': _nature('⛈️'),
    'earth': _nature('🌍'),
    'plant': _nature('🪴'),
    'grass': _nature('🌿'),
    'flower': _nature('🌸'),
    'forest': _nature('🌲'),
    'desert': _nature('🏜️'),
    'valley': _nature('⛰️'),
    'volcano': _nature('🌋', asset: 'assets/images/words/volcano.jpg'),
    'glacier': _nature('🧊'),
    'canyon': _nature('🏔️'),
    'meadow': _nature('🌼'),
    'thunder': _nature('⚡'),
    'rainbow': _nature('🌈'),
    'eclipse': _nature('🌑'),
    'monsoon': _nature('☔'),
    'waterfall': _nature('💦'),
    'atmosphere': _nature('🌌'),

    // 12. HOME (30)
    'bed': _home('🛏️'),
    'cup': _home('☕'),
    'key': _home('🔑'),
    'rug': _home('🧶'),
    'lamp': _home('💡'),
    'door': _home('🚪'),
    'desk': _home('🖥️'),
    'sofa': _home('🛋️'),
    'sink': _home('🚰'),
    'wall': _home('🧱'),
    'chair': _home('🪑'),
    'table': _home('🪵'),
    'clock': _home('🕰️'),
    'shelf': _home('📚'),
    'towel': _home('🧻'),
    'spoon': _home('🥄'),
    'plate': _home('🍽️'),
    'knife': _home('🔪'),
    'pillow': _home('🛌'),
    'mirror': _home('🪞'),
    'blanket': _home('🛏️'),
    'curtain': _home('🪟'),
    'kitchen': _home('🍳'),
    'balcony': _home('🏡'),
    'cabinet': _home('🗄️'),
    'chimney': _home('🏠'),
    'cushion': _home('🛋️'),
    'lantern': _home('🏮'),
    'wardrobe': _home('🚪'),
    'furniture': _home('🪑'),

    // 13. SCHOOL (30)
    'pen': _school('🖊️'),
    'book': _school('📘'),
    'exam': _school('📝'),
    'quiz': _school('❓'),
    'note': _school('🗒️'),
    'page': _school('📄'),
    'math': _school('🧮'),
    'rule': _school('📜'),
    'glue': _school('🧴'),
    'bell': _school('🔔'),
    'class': _school('🏫'),
    'board': _school('🧑‍🏫'),
    'ruler': _school('📏'),
    'grade': _school('💯'),
    'study': _school('📖'),
    'paper': _school('📃'),
    'essay': _school('✍️'),
    'pencil': _school('✏️'),
    'lesson': _school('🎓'),
    'campus': _school('🏛️'),
    'library': _school('📚'),
    'science': _school('🔬'),
    'history': _school('🏺'),
    'diploma': _school('🎓'),
    'lecture': _school('🎙️'),
    'grammar': _school('🔤'),
    'notebook': _school('📓'),
    'backpack': _school('🎒'),
    'textbook': _school('📗'),
    'scholarship': _school('🏅'),

    // 14. HEALTH (30)
    'eye': _health('👁️'),
    'ear': _health('👂'),
    'arm': _health('💪'),
    'leg': _health('🦵'),
    'hand': _health('✋'),
    'foot': _health('🦶'),
    'head': _health('🗣️'),
    'skin': _health('🧴'),
    'bone': _health('🦴'),
    'rest': _health('😌'),
    'heart': _health('❤️'),
    'brain': _health('🧠'),
    'tooth': _health('🦷'),
    'blood': _health('🩸'),
    'sleep': _health('😴'),
    'fever': _health('🤒'),
    'cough': _health('😷'),
    'pulse': _health('💓'),
    'muscle': _health('💪'),
    'clinic': _health('🏥'),
    'vitamin': _health('🍊'),
    'therapy': _health('🧘'),
    'allergy': _health('🤧'),
    'symptom': _health('🩺'),
    'hygiene': _health('🧼'),
    'vaccine': _health('💉'),
    'capsule': _health('💊'),
    'medicine': _health('🩹'),
    'exercise': _health('🏃'),
    'nutrition': _health('🥗'),

    // 15. SPORTS (30)
    'ball': _sport('⚽'),
    'goal': _sport('🥅'),
    'race': _sport('🏁'),
    'team': _sport('🤝'),
    'kick': _sport('👟'),
    'pass': _sport('🏀'),
    'win': _sport('🥇'),
    'golf': _sport('⛳'),
    'yoga': _sport('🧘'),
    'dive': _sport('🤿'),
    'match': _sport('🏟️'),
    'score': _sport('🔢'),
    'track': _sport('🏃'),
    'court': _sport('🎾'),
    'medal': _sport('🏅'),
    'chess': _sport('♟️'),
    'skate': _sport('⛸️'),
    'boxer': _sport('🥊'),
    'tennis': _sport('🎾'),
    'soccer': _sport('⚽'),
    'archery': _sport('🏹'),
    'cycling': _sport('🚴'),
    'surfing': _sport('🏄'),
    'rowing': _sport('🚣'),
    'referee': _sport('📯'),
    'trophy': _sport('🏆'),
    'marathon': _sport('🎽'),
    'champion': _sport('👑'),
    'badminton': _sport('🏸'),
    'volleyball': _sport('🏐'),

    // 16. CLOTHES (30)
    'hat': _clothes('👒'),
    'cap': _clothes('🧢'),
    'tie': _clothes('👔'),
    'belt': _clothes('👖'),
    'coat': _clothes('🧥'),
    'shoe': _clothes('👞'),
    'sock': _clothes('🧦'),
    'suit': _clothes('🤵'),
    'ring': _clothes('💍'),
    'vest': _clothes('🦺'),
    'shirt': _clothes('👕'),
    'pants': _clothes('👖'),
    'dress': _clothes('👗'),
    'skirt': _clothes('👚'),
    'scarf': _clothes('🧣'),
    'glove': _clothes('🧤'),
    'boots': _clothes('🥾'),
    'jeans': _clothes('👖'),
    'watch': _clothes('⌚'),
    'jacket': _clothes('🧥'),
    'sweater': _clothes('🧶'),
    'uniform': _clothes('🥋'),
    'pajamas': _clothes('🛌'),
    'sandals': _clothes('🩴'),
    'earring': _clothes('💎'),
    'sneaker': _clothes('👟'),
    'slipper': _clothes('🥿'),
    'necklace': _clothes('📿'),
    'umbrella': _clothes('☂️'),
    'cardigan': _clothes('🧥'),
  };
}
