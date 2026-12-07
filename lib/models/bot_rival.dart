import 'dart:math';

/// A humanized AI rival for the Versus Bot Battle Mode
class BotRival {
  final String id;
  final String username;
  final String countryFlag;
  final String avatarAsset;
  final int trophyRating;
  final double blunderRate; // Chance to make suboptimal move
  final int minPacingMs;
  final int maxPacingMs;

  const BotRival({
    required this.id,
    required this.username,
    required this.countryFlag,
    required this.avatarAsset,
    required this.trophyRating,
    this.blunderRate = 0.15,
    this.minPacingMs = 800,
    this.maxPacingMs = 1500,
  });

  static final List<String> _names = [
    'Alex_Pro99',
    'ElenaBlockMaster',
    'ZenGamer',
    'Lucas_Grid',
    'Maya_Streak',
    'KenjiBlocks',
    'Sophia_Nova',
    'Apex_Striker',
    'Chloe_Puzzle',
    'Liam_Matrix',
    'Aria_Quantum',
    'Dante_Blaster',
  ];

  static final List<String> _flags = [
    '🇺🇸', '🇬🇧', '🇯🇵', '🇩🇪', '🇨🇦', '🇫🇷', '🇧🇷', '🇦🇺', '🇰🇷', '🇪🇸', '🇮🇳', '🇮🇹'
  ];

  static final List<String> _avatars = [
    'assets/icon/profile_icon.png',
    'assets/icon/trophy_icon.png',
    'assets/icon/star_icon.png',
    'assets/icon/flame_icon.png',
    'assets/icon/gift_icon.png',
    'assets/icon/diamond_icon.png',
  ];

  /// Generate a realistic random humanized opponent near player's trophies
  static BotRival generateRandom({int playerTrophies = 500}) {
    final random = Random();
    final name = _names[random.nextInt(_names.length)];
    final flag = _flags[random.nextInt(_flags.length)];
    final avatar = _avatars[random.nextInt(_avatars.length)];
    final trophyDelta = random.nextInt(120) - 50; // -50 to +70
    final trophies = max(100, playerTrophies + trophyDelta);

    return BotRival(
      id: 'bot_${DateTime.now().millisecondsSinceEpoch}_${random.nextInt(1000)}',
      username: name,
      countryFlag: flag,
      avatarAsset: avatar,
      trophyRating: trophies,
      blunderRate: 0.12 + (random.nextDouble() * 0.08),
      minPacingMs: 850 + random.nextInt(200),
      maxPacingMs: 1300 + random.nextInt(300),
    );
  }
}
