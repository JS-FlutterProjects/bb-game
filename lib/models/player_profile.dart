import 'dart:math' as math;
import 'achievement.dart';

/// Player profile with progression data
class PlayerProfile {
  int level;
  int xp; // XP within current level
  int totalXp; // Lifetime XP
  int gamesPlayed;
  int highScore;
  int totalLinesCleared;
  int totalBlocksPlaced;
  int coins;
  int currentStreak; // Login streak
  int longestStreak;
  DateTime? lastLoginDate;
  List<String> unlockedSkins;
  List<String> unlockedBackgrounds;
  String currentSkin;
  String currentBackground;
  List<Achievement> achievements;
  Map<String, int> modeHighScores; // Per-mode high scores
  Map<String, int> modeGamesPlayed; // Per-mode games played

  // Puzzle mode progress
  int highestPuzzleLevelCompleted;
  Map<int, int> puzzleLevelStars; // Level number -> star rating (1-3)
  int totalPuzzleScore;

  PlayerProfile({
    this.level = 0,
    this.xp = 0,
    this.totalXp = 0,
    this.gamesPlayed = 0,
    this.highScore = 0,
    this.totalLinesCleared = 0,
    this.totalBlocksPlaced = 0,
    this.coins = 100, // Starting coins
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastLoginDate,
    List<String>? unlockedSkins,
    List<String>? unlockedBackgrounds,
    this.currentSkin = 'default',
    this.currentBackground = 'classic',
    List<Achievement>? achievements,
    Map<String, int>? modeHighScores,
    Map<String, int>? modeGamesPlayed,
    this.highestPuzzleLevelCompleted = 0,
    Map<int, int>? puzzleLevelStars,
    this.totalPuzzleScore = 0,
  })  : unlockedSkins = unlockedSkins != null ? List<String>.from(unlockedSkins) : ['default'],
        unlockedBackgrounds = unlockedBackgrounds != null ? List<String>.from(unlockedBackgrounds) : ['classic'],
        achievements = achievements != null ? List<Achievement>.from(achievements) : [],
        modeHighScores = modeHighScores != null ? Map<String, int>.from(modeHighScores) : {},
        modeGamesPlayed = modeGamesPlayed != null ? Map<String, int>.from(modeGamesPlayed) : {},
        puzzleLevelStars = puzzleLevelStars != null ? Map<int, int>.from(puzzleLevelStars) : {};

  /// XP required for next level with smooth bite-sized small levels progression
  int get xpForNextLevel {
    if (level <= 0) return 100;
    if (level == 1) return 150;
    if (level == 2) return 220;
    if (level == 3) return 300;
    if (level == 4) return 400;
    if (level == 5) return 520;
    if (level == 6) return 650;
    if (level == 7) return 800;
    if (level == 8) return 980;
    if (level == 9) return 1200;
    return 1200 + (level - 9) * 250;
  }

  /// Progress to next level (0.0 to 1.0)
  double get levelProgress {
    final req = xpForNextLevel;
    if (req <= 0) return 0.0;
    return (xp / req).clamp(0.0, 1.0);
  }

  /// Add XP and check for level up
  LevelResult addXp(int amount) {
    xp += amount;
    totalXp += amount;
    var levelsGained = 0;

    while (xp >= xpForNextLevel) {
      xp -= xpForNextLevel;
      level++;
      levelsGained++;
    }

    return LevelResult(
      levelsGained: levelsGained,
      newLevel: level,
      overflowXp: xp,
    );
  }

  /// Update login streak
  StreakUpdate updateLoginStreak() {
    final today = DateTime.now();
    final lastLogin = lastLoginDate;

    if (lastLogin == null) {
      currentStreak = 1;
      lastLoginDate = today;
      return StreakUpdate(1, true, false);
    }

    final todayMidnight = DateTime(today.year, today.month, today.day);
    final lastLoginMidnight = DateTime(lastLogin.year, lastLogin.month, lastLogin.day);
    final difference = todayMidnight.difference(lastLoginMidnight).inDays;

    if (difference == 0) {
      // Already logged in today
      return StreakUpdate(currentStreak, false, false);
    } else if (difference == 1) {
      // Consecutive day
      currentStreak++;
      if (currentStreak > longestStreak) {
        longestStreak = currentStreak;
      }
      lastLoginDate = today;
      return StreakUpdate(currentStreak, true, currentStreak % 7 == 0);
    } else {
      // Streak broken
      currentStreak = 1;
      lastLoginDate = today;
      return StreakUpdate(1, true, false);
    }
  }

  /// Record a game completion
  void recordGame({
    required String modeId,
    required int score,
    required int linesCleared,
    required int blocksPlaced,
  }) {
    gamesPlayed++;
    totalLinesCleared += linesCleared;
    totalBlocksPlaced += blocksPlaced;

    // Update high score
    if (score > highScore) {
      highScore = score;
    }

    // Update mode-specific stats
    modeHighScores[modeId] = math.max(score, modeHighScores[modeId] ?? 0);
    modeGamesPlayed[modeId] = (modeGamesPlayed[modeId] ?? 0) + 1;
  }

  /// Record a puzzle level completion
  void recordPuzzleLevelCompletion({
    required int levelNumber,
    required int score,
    required int starRating,
  }) {
    // Update highest completed level
    if (levelNumber > highestPuzzleLevelCompleted) {
      highestPuzzleLevelCompleted = levelNumber;
    }

    // Store best star rating for this level
    final currentStars = puzzleLevelStars[levelNumber] ?? 0;
    if (starRating > currentStars) {
      puzzleLevelStars = {...puzzleLevelStars, levelNumber: starRating};
    }

    // Update total puzzle score
    totalPuzzleScore += score;
  }

  /// Add coins
  void addCoins(int amount) {
    coins += amount;
  }

  /// Spend coins (returns false if insufficient)
  bool spendCoins(int amount) {
    if (coins < amount) return false;
    coins -= amount;
    return true;
  }

  /// Unlock a skin
  bool unlockSkin(String skinId, int cost) {
    if (unlockedSkins.contains(skinId)) return true;
    if (!spendCoins(cost)) return false;
    unlockedSkins = [...unlockedSkins, skinId];
    return true;
  }

  /// Unlock a background
  bool unlockBackground(String bgId, int cost) {
    if (unlockedBackgrounds.contains(bgId)) return true;
    if (!spendCoins(cost)) return false;
    unlockedBackgrounds = [...unlockedBackgrounds, bgId];
    return true;
  }

  /// Check if a mode is unlocked
  bool isModeUnlocked(int modeUnlockLevel) => level >= modeUnlockLevel;

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
        'level': level,
        'xp': xp,
        'totalXp': totalXp,
        'gamesPlayed': gamesPlayed,
        'highScore': highScore,
        'totalLinesCleared': totalLinesCleared,
        'totalBlocksPlaced': totalBlocksPlaced,
        'coins': coins,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        'lastLoginDate': lastLoginDate?.toIso8601String(),
        'unlockedSkins': unlockedSkins,
        'unlockedBackgrounds': unlockedBackgrounds,
        'currentSkin': currentSkin,
        'currentBackground': currentBackground,
        'achievements': achievements.map((a) => a.toJson()).toList(),
        'modeHighScores': modeHighScores,
        'modeGamesPlayed': modeGamesPlayed,
        'highestPuzzleLevelCompleted': highestPuzzleLevelCompleted,
        'puzzleLevelStars': puzzleLevelStars.map((k, v) => MapEntry(k.toString(), v)),
        'totalPuzzleScore': totalPuzzleScore,
      };

  /// Create from JSON
  factory PlayerProfile.fromJson(Map<String, dynamic> json) {
    return PlayerProfile(
      level: json['level'] ?? 0,
      xp: json['xp'] ?? 0,
      totalXp: json['totalXp'] ?? 0,
      gamesPlayed: json['gamesPlayed'] ?? 0,
      highScore: json['highScore'] ?? 0,
      totalLinesCleared: json['totalLinesCleared'] ?? 0,
      totalBlocksPlaced: json['totalBlocksPlaced'] ?? 0,
      coins: json['coins'] ?? 100,
      currentStreak: json['currentStreak'] ?? 0,
      longestStreak: json['longestStreak'] ?? 0,
      lastLoginDate: json['lastLoginDate'] != null
          ? DateTime.tryParse(json['lastLoginDate'])
          : null,
      unlockedSkins: List<String>.from(json['unlockedSkins'] ?? ['default']),
      unlockedBackgrounds:
          List<String>.from(json['unlockedBackgrounds'] ?? ['classic']),
      currentSkin: json['currentSkin'] ?? 'default',
      currentBackground: json['currentBackground'] ?? 'classic',
      achievements: (json['achievements'] as List<dynamic>?)
              ?.map((a) => Achievement.fromJson(a))
              .toList() ??
          [],
      modeHighScores: Map<String, int>.from(json['modeHighScores'] ?? {}),
      modeGamesPlayed: Map<String, int>.from(json['modeGamesPlayed'] ?? {}),
      highestPuzzleLevelCompleted: json['highestPuzzleLevelCompleted'] ?? 0,
      puzzleLevelStars: (json['puzzleLevelStars'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(int.parse(k), v as int),
          ) ??
          {},
      totalPuzzleScore: json['totalPuzzleScore'] ?? 0,
    );
  }

  /// Create a copy with modifications
  PlayerProfile copyWith({
    int? level,
    int? xp,
    int? totalXp,
    int? gamesPlayed,
    int? highScore,
    int? totalLinesCleared,
    int? totalBlocksPlaced,
    int? coins,
    int? currentStreak,
    int? longestStreak,
    DateTime? lastLoginDate,
    List<String>? unlockedSkins,
    List<String>? unlockedBackgrounds,
    String? currentSkin,
    String? currentBackground,
    List<Achievement>? achievements,
    Map<String, int>? modeHighScores,
    Map<String, int>? modeGamesPlayed,
    int? highestPuzzleLevelCompleted,
    Map<int, int>? puzzleLevelStars,
    int? totalPuzzleScore,
  }) {
    return PlayerProfile(
      level: level ?? this.level,
      xp: xp ?? this.xp,
      totalXp: totalXp ?? this.totalXp,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      highScore: highScore ?? this.highScore,
      totalLinesCleared: totalLinesCleared ?? this.totalLinesCleared,
      totalBlocksPlaced: totalBlocksPlaced ?? this.totalBlocksPlaced,
      coins: coins ?? this.coins,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastLoginDate: lastLoginDate ?? this.lastLoginDate,
      unlockedSkins: unlockedSkins ?? this.unlockedSkins,
      unlockedBackgrounds: unlockedBackgrounds ?? this.unlockedBackgrounds,
      currentSkin: currentSkin ?? this.currentSkin,
      currentBackground: currentBackground ?? this.currentBackground,
      achievements: achievements ?? this.achievements,
      modeHighScores: modeHighScores ?? this.modeHighScores,
      modeGamesPlayed: modeGamesPlayed ?? this.modeGamesPlayed,
      highestPuzzleLevelCompleted: highestPuzzleLevelCompleted ?? this.highestPuzzleLevelCompleted,
      puzzleLevelStars: puzzleLevelStars ?? this.puzzleLevelStars,
      totalPuzzleScore: totalPuzzleScore ?? this.totalPuzzleScore,
    );
  }
}

/// Result of adding XP
class LevelResult {
  final int levelsGained;
  final int newLevel;
  final int overflowXp;

  const LevelResult({
    required this.levelsGained,
    required this.newLevel,
    required this.overflowXp,
  });

  bool get didLevelUp => levelsGained > 0;
}

/// Streak update result
class StreakUpdate {
  final int currentStreak;
  final bool isNewLogin;
  final bool isWeeklyMilestone;

  const StreakUpdate(this.currentStreak, this.isNewLogin, this.isWeeklyMilestone);
}


