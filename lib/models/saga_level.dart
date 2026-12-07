import 'package:flutter/material.dart';

/// Represents a Saga Chapter / Arena milestone in the game
@immutable
class SagaChapter {
  final int id;
  final String title;
  final String subtitle;
  final int startLevel;
  final int endLevel;
  final String unlockedBoosterTitle;
  final String unlockedBoosterKey; // 'bomb', 'laser', 'wildcard', 'master'
  final int boosterUnlockLevel;
  final Color primaryColor;
  final Color accentColor;
  final List<Color> borderGradient;
  final String boardEffect; // 'standard', 'electric_edges', 'crystal_amethyst', 'master_gold'
  final String badgeAsset;

  const SagaChapter({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.startLevel,
    required this.endLevel,
    required this.unlockedBoosterTitle,
    required this.unlockedBoosterKey,
    required this.boosterUnlockLevel,
    required this.primaryColor,
    required this.accentColor,
    required this.borderGradient,
    required this.boardEffect,
    required this.badgeAsset,
  });

  bool containsLevel(int level) => level >= startLevel && level <= endLevel;
}

/// Predefined Saga Chapters according to design specs
class SagaChapters {
  // Chapter 1: Neon Apprentice (Levels 1–10)
  static const SagaChapter chapter1 = SagaChapter(
    id: 1,
    title: 'Neon Apprentice',
    subtitle: 'Master the basics of block puzzle mastery',
    startLevel: 1,
    endLevel: 10,
    unlockedBoosterTitle: 'Bomb Booster',
    unlockedBoosterKey: 'bomb',
    boosterUnlockLevel: 3,
    primaryColor: Color(0xFF00E5FF),
    accentColor: Color(0xFF00B0FF),
    borderGradient: [Color(0xFF00E5FF), Color(0xFF2979FF)],
    boardEffect: 'standard',
    badgeAsset: 'assets/icon/level_icon.png',
  );

  // Chapter 2: Cyber Master (Levels 11–25)
  static const SagaChapter chapter2 = SagaChapter(
    id: 2,
    title: 'Cyber Master',
    subtitle: 'Electric edges & high voltage line clears',
    startLevel: 11,
    endLevel: 25,
    unlockedBoosterTitle: 'Lightning Laser',
    unlockedBoosterKey: 'laser',
    boosterUnlockLevel: 15,
    primaryColor: Color(0xFF7C4DFF),
    accentColor: Color(0xFF651FFF),
    borderGradient: [Color(0xFF00E5FF), Color(0xFF7C4DFF), Color(0xFFFF007F)],
    boardEffect: 'electric_edges',
    badgeAsset: 'assets/icon/star_icon.png',
  );

  // Chapter 3: Crystal Sovereign (Levels 26–50)
  static const SagaChapter chapter3 = SagaChapter(
    id: 3,
    title: 'Crystal Sovereign',
    subtitle: 'Deep amethyst crystals & prismatic wildcards',
    startLevel: 26,
    endLevel: 50,
    unlockedBoosterTitle: 'Prismatic Wildcard',
    unlockedBoosterKey: 'wildcard',
    boosterUnlockLevel: 30,
    primaryColor: Color(0xFFE040FB),
    accentColor: Color(0xFFAA00FF),
    borderGradient: [Color(0xFFE040FB), Color(0xFF7C4DFF), Color(0xFF00E5FF)],
    boardEffect: 'crystal_amethyst',
    badgeAsset: 'assets/icon/diamond_icon.png',
  );

  // Grandmaster Prestige (Level 51+)
  static const SagaChapter grandmaster = SagaChapter(
    id: 4,
    title: 'Grandmaster Prestige',
    subtitle: 'Competitive Master League & legendary animated frame',
    startLevel: 51,
    endLevel: 9999,
    unlockedBoosterTitle: 'Prestige Crown Booster',
    unlockedBoosterKey: 'master',
    boosterUnlockLevel: 51,
    primaryColor: Color(0xFFFFD700),
    accentColor: Color(0xFFFF9100),
    borderGradient: [Color(0xFFFFD700), Color(0xFFFF6D00), Color(0xFFFFD700)],
    boardEffect: 'master_gold',
    badgeAsset: 'assets/icon/trophy_icon.png',
  );

  static const List<SagaChapter> all = [
    chapter1,
    chapter2,
    chapter3,
    grandmaster,
  ];

  static SagaChapter chapterForLevel(int level) => getChapterForLevel(level);
  static SagaLevelNode generateLevel(int level) => SagaLevelNode.generate(level);

  static SagaChapter getChapterForLevel(int level) {
    for (final chapter in all) {
      if (chapter.containsLevel(level)) return chapter;
    }
    return grandmaster;
  }
}

/// A specific level node in the Saga Path
@immutable
class SagaLevelNode {
  final int levelNumber;
  final int chapterId;
  final int targetScore;
  final int targetLines;
  final int maxMoves;
  final int star1Score;
  final int star2Score;
  final int star3Score;
  final int starRating; // 0, 1, 2, or 3
  final bool isUnlocked;
  final bool isCompleted;
  final String objectiveDescription;

  const SagaLevelNode({
    required this.levelNumber,
    required this.chapterId,
    required this.targetScore,
    required this.targetLines,
    required this.maxMoves,
    required this.star1Score,
    required this.star2Score,
    required this.star3Score,
    this.starRating = 0,
    this.isUnlocked = false,
    this.isCompleted = false,
    required this.objectiveDescription,
  });

  SagaLevelNode copyWith({
    int? starRating,
    bool? isUnlocked,
    bool? isCompleted,
  }) {
    return SagaLevelNode(
      levelNumber: levelNumber,
      chapterId: chapterId,
      targetScore: targetScore,
      targetLines: targetLines,
      maxMoves: maxMoves,
      star1Score: star1Score,
      star2Score: star2Score,
      star3Score: star3Score,
      starRating: starRating ?? this.starRating,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      isCompleted: isCompleted ?? this.isCompleted,
      objectiveDescription: objectiveDescription,
    );
  }

  /// Factory to generate level configurations procedurally up to 100+
  static SagaLevelNode generate(int level, {int starRating = 0, bool isUnlocked = false}) {
    final chapter = SagaChapters.getChapterForLevel(level);
    
    // Balanced curve
    final targetLines = (8 + (level * 0.8)).round().clamp(6, 45);
    final maxMoves = (12 + (level * 0.6)).round().clamp(10, 40);
    final targetScore = targetLines * 40 + (level * 25);
    
    final star1 = targetScore;
    final star2 = (targetScore * 1.4).round();
    final star3 = (targetScore * 1.9).round();

    return SagaLevelNode(
      levelNumber: level,
      chapterId: chapter.id,
      targetScore: targetScore,
      targetLines: targetLines,
      maxMoves: maxMoves,
      star1Score: star1,
      star2Score: star2,
      star3Score: star3,
      starRating: starRating,
      isUnlocked: isUnlocked,
      isCompleted: starRating > 0,
      objectiveDescription: 'Clear $targetLines lines within $maxMoves moves',
    );
  }

  int get targetMoves => maxMoves;
  int get threeStarScore => star3Score;
  int get twoStarScore => star2Score;

  Map<String, dynamic> toJson() => {
        'levelNumber': levelNumber,
        'chapterId': chapterId,
        'starRating': starRating,
        'isUnlocked': isUnlocked,
        'isCompleted': isCompleted,
      };
}

typedef SagaProgressionTaxonomy = SagaChapters;
typedef SagaLevel = SagaLevelNode;
