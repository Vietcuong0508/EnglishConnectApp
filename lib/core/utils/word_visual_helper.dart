import 'package:flutter/material.dart';

/// Represents a visual memory cue (expressive symbol + color palette) for a vocabulary word.
class WordVisual {
  final String symbol;
  final Color primaryColor;
  final Color secondaryColor;
  final bool isColorSwatch;

  const WordVisual({
    required this.symbol,
    required this.primaryColor,
    required this.secondaryColor,
    this.isColorSwatch = false,
  });
}

/// Maps all 300 built-in vocabulary words (plus smart fallbacks for custom words)
/// to vivid associative imagery and color palettes to boost visual memory.
class WordVisualHelper {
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
    final hash = key.codeUnits.fold<int>(0, (acc, c) => acc * 31 + c);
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

  static WordVisual _animal(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFFF59E0B),
    secondaryColor: const Color(0xFFEA580C),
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

  static WordVisual _food(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFFF97316),
    secondaryColor: const Color(0xFFDC2626),
  );

  static WordVisual _fruit(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF22C55E),
    secondaryColor: const Color(0xFF16A34A),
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

  static WordVisual _travel(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF06B6D4),
    secondaryColor: const Color(0xFF0284C7),
  );

  static WordVisual _vehicle(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF0EA5E9),
    secondaryColor: const Color(0xFF2563EB),
  );

  static WordVisual _verb(String emoji) => WordVisual(
    symbol: emoji,
    primaryColor: const Color(0xFF8B5CF6),
    secondaryColor: const Color(0xFF6D28D9),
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
    'dolphin': _animal('🐬'),
    'giraffe': _animal('🦒'),
    'penguin': _animal('🐧'),
    'cheetah': _animal('🐆'),
    'elephant': _animal('🐘'),
    'squirrel': _animal('🐿️'),
    'kangaroo': _animal('🦘'),
    'crocodile': _animal('🐊'),
    'flamingo': _animal('🦩'),
    'chameleon': _animal('🦎'),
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
    'lime': _fruit('🍋'),
    'kiwi': _fruit('🥝'),
    'date': _fruit('🌴'),
    'fig': _fruit('🍈'),
    'apple': _fruit('🍎'),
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
    'avocado': _fruit('🥑'),
    'apricot': _fruit('🍑'),
    'coconut': _fruit('🥥'),
    'durian': _fruit('🍈'),
    'kumquat': _fruit('🍊'),
    'pineapple': _fruit('🍍'),
    'blueberry': _fruit('🫐'),
    'raspberry': _fruit('🍓'),
    'tangerine': _fruit('🍊'),
    'pomegranate': _fruit('🍎'),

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
    'chip': _tech('🖥️'),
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
    'compass': _travel('🧭'),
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
    'submarine': _vehicle('🚤'),
    'helicopter': _vehicle('🚁'),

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
  };
}
