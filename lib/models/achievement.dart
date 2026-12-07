import 'package:flutter/material.dart';

/// Achievement badge that players can earn
class Achievement {
  final String id;
  final String name;
  final String description;
  final String iconName;
  final int coinReward;
  final int requiredValue; // Threshold to unlock
  final AchievementCategory category;
  final bool isSecret; // Hidden until achieved

  bool isUnlocked;
  int currentProgress;
  DateTime? unlockedAt;

  Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.iconName,
    required this.coinReward,
    required this.requiredValue,
    this.category = AchievementCategory.general,
    this.isSecret = false,
    this.isUnlocked = false,
    this.currentProgress = 0,
    this.unlockedAt,
  });

  /// Progress as percentage (0.0 to 1.0)
  double get progressPercent {
    if (requiredValue <= 0) return isUnlocked ? 1.0 : 0.0;
    return (currentProgress / requiredValue).clamp(0.0, 1.0);
  }

  /// Check if achievement should unlock
  bool checkUnlock() {
    if (isUnlocked) return false;
    if (currentProgress >= requiredValue) {
      isUnlocked = true;
      unlockedAt = DateTime.now();
      return true;
    }
    return false;
  }

  /// Update progress and check for unlock
  bool updateProgress(int newProgress) {
    if (isUnlocked) return false;
    currentProgress = newProgress;
    return checkUnlock();
  }

  /// Add to progress and check for unlock
  bool addProgress(int amount) {
    return updateProgress(currentProgress + amount);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'isUnlocked': isUnlocked,
    'currentProgress': currentProgress,
    'unlockedAt': unlockedAt?.toIso8601String(),
  };

  factory Achievement.fromJson(Map<String, dynamic> json) {
    // Find the template to get other fields
    final template = AchievementTemplates.all.firstWhere(
      (a) => a.id == json['id'],
      orElse: () => Achievement(
        id: json['id'],
        name: 'Unknown',
        description: '',
        iconName: 'emoji_events',
        coinReward: 0,
        requiredValue: 0,
      ),
    );

    return Achievement(
      id: json['id'],
      name: template.name,
      description: template.description,
      iconName: template.iconName,
      coinReward: template.coinReward,
      requiredValue: template.requiredValue,
      category: template.category,
      isSecret: template.isSecret,
      isUnlocked: json['isUnlocked'] ?? false,
      currentProgress: json['currentProgress'] ?? 0,
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.tryParse(json['unlockedAt'])
          : null,
    );
  }

  Achievement copyWith({
    bool? isUnlocked,
    int? currentProgress,
    DateTime? unlockedAt,
  }) {
    return Achievement(
      id: id,
      name: name,
      description: description,
      iconName: iconName,
      coinReward: coinReward,
      requiredValue: requiredValue,
      category: category,
      isSecret: isSecret,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      currentProgress: currentProgress ?? this.currentProgress,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }
}

enum AchievementCategory { score, combo, persistence, skill, social, general }

extension AchievementCategoryExtension on AchievementCategory {
  String get displayName {
    switch (this) {
      case AchievementCategory.score:
        return 'Score Master';
      case AchievementCategory.combo:
        return 'Combo King';
      case AchievementCategory.persistence:
        return 'Dedication';
      case AchievementCategory.skill:
        return 'Skill';
      case AchievementCategory.social:
        return 'Social';
      case AchievementCategory.general:
        return 'General';
    }
  }

  IconData get icon {
    switch (this) {
      case AchievementCategory.score:
        return Icons.emoji_events;
      case AchievementCategory.combo:
        return Icons.local_fire_department;
      case AchievementCategory.persistence:
        return Icons.schedule;
      case AchievementCategory.skill:
        return Icons.psychology;
      case AchievementCategory.social:
        return Icons.share;
      case AchievementCategory.general:
        return Icons.star;
    }
  }
}

/// Predefined achievement templates
class AchievementTemplates {
  // Score achievements
  static final bronzeScorer = Achievement(
    id: 'bronze_scorer',
    name: 'Bronze Scorer',
    description: 'Score 500 points in a single game',
    iconName: 'emoji_events',
    coinReward: 50,
    requiredValue: 500,
    category: AchievementCategory.score,
  );

  static final silverScorer = Achievement(
    id: 'silver_scorer',
    name: 'Silver Scorer',
    description: 'Score 1,000 points in a single game',
    iconName: 'emoji_events',
    coinReward: 100,
    requiredValue: 1000,
    category: AchievementCategory.score,
  );

  static final goldScorer = Achievement(
    id: 'gold_scorer',
    name: 'Gold Scorer',
    description: 'Score 2,000 points in a single game',
    iconName: 'emoji_events',
    coinReward: 200,
    requiredValue: 2000,
    category: AchievementCategory.score,
  );

  static final diamondScorer = Achievement(
    id: 'diamond_scorer',
    name: 'Diamond Scorer',
    description: 'Score 5,000 points in a single game',
    iconName: 'emoji_events',
    coinReward: 500,
    requiredValue: 5000,
    category: AchievementCategory.score,
  );

  static final crownMaster = Achievement(
    id: 'crown_master',
    name: 'Crown Master',
    description: 'Score 10,000 points in a single game',
    iconName: 'emoji_events',
    coinReward: 1000,
    requiredValue: 10000,
    category: AchievementCategory.score,
  );

  // Combo achievements
  static final onFire = Achievement(
    id: 'on_fire',
    name: 'On Fire!',
    description: 'Achieve a 3x combo',
    iconName: 'local_fire_department',
    coinReward: 50,
    requiredValue: 3,
    category: AchievementCategory.combo,
  );

  static final thunder = Achievement(
    id: 'thunder',
    name: 'Thunder Strike',
    description: 'Achieve a 5x combo',
    iconName: 'local_fire_department',
    coinReward: 100,
    requiredValue: 5,
    category: AchievementCategory.combo,
  );

  static final supernova = Achievement(
    id: 'supernova',
    name: 'Supernova',
    description: 'Achieve a 7x combo',
    iconName: 'local_fire_department',
    coinReward: 250,
    requiredValue: 7,
    category: AchievementCategory.combo,
  );

  static final godlike = Achievement(
    id: 'godlike',
    name: 'Godlike',
    description: 'Achieve a 10x combo',
    iconName: 'local_fire_department',
    coinReward: 500,
    requiredValue: 10,
    category: AchievementCategory.combo,
  );

  // Persistence achievements
  static final firstSteps = Achievement(
    id: 'first_steps',
    name: 'First Steps',
    description: 'Complete the tutorial and learn the basics',
    iconName: 'school',
    coinReward: 100,
    requiredValue: 1,
    category: AchievementCategory.general,
  );

  static final beginner = Achievement(
    id: 'beginner',
    name: 'Beginner',
    description: 'Complete your first game',
    iconName: 'sports_esports',
    coinReward: 50,
    requiredValue: 1,
    category: AchievementCategory.general,
  );

  static final regular = Achievement(
    id: 'regular',
    name: 'Regular Player',
    description: 'Play 50 games',
    iconName: 'schedule',
    coinReward: 100,
    requiredValue: 50,
    category: AchievementCategory.persistence,
  );

  static final veteran = Achievement(
    id: 'veteran',
    name: 'Veteran',
    description: 'Play 100 games',
    iconName: 'schedule',
    coinReward: 250,
    requiredValue: 100,
    category: AchievementCategory.persistence,
  );

  static final expert = Achievement(
    id: 'expert',
    name: 'Expert',
    description: 'Play 500 games',
    iconName: 'schedule',
    coinReward: 500,
    requiredValue: 500,
    category: AchievementCategory.persistence,
  );

  static final legend = Achievement(
    id: 'legend',
    name: 'Legend',
    description: 'Play 1,000 games',
    iconName: 'schedule',
    coinReward: 1000,
    requiredValue: 1000,
    category: AchievementCategory.persistence,
  );

  // Skill achievements
  static final perfectClear = Achievement(
    id: 'perfect_clear',
    name: 'Perfect Clear',
    description: 'Clear the entire board',
    iconName: 'task_alt',
    coinReward: 200,
    requiredValue: 1,
    category: AchievementCategory.skill,
  );

  static final puzzleMaster = Achievement(
    id: 'puzzle_master',
    name: 'Puzzle Master',
    description: 'Complete daily challenges 7 days in a row',
    iconName: 'calendar_today',
    coinReward: 300,
    requiredValue: 7,
    category: AchievementCategory.skill,
  );

  static final nightOwl = Achievement(
    id: 'night_owl',
    name: 'Night Owl',
    description: 'Play at 3 AM',
    iconName: 'nights_stay',
    coinReward: 50,
    requiredValue: 1,
    category: AchievementCategory.skill,
    isSecret: true,
  );

  static final dedicated = Achievement(
    id: 'dedicated',
    name: 'Dedicated',
    description: 'Maintain a 30-day login streak',
    iconName: 'emoji_events',
    coinReward: 500,
    requiredValue: 30,
    category: AchievementCategory.skill,
  );

  static final collector = Achievement(
    id: 'collector',
    name: 'Collector',
    description: 'Unlock all skins',
    iconName: 'palette',
    coinReward: 1000,
    requiredValue: 15, // Total skin count
    category: AchievementCategory.skill,
  );

  // Line clear achievements
  static final lineClearer = Achievement(
    id: 'line_clearer',
    name: 'Line Clearer',
    description: 'Clear 100 total lines',
    iconName: 'clear_all',
    coinReward: 100,
    requiredValue: 100,
    category: AchievementCategory.general,
  );

  static final masterClearer = Achievement(
    id: 'master_clearer',
    name: 'Master Clearer',
    description: 'Clear 1,000 total lines',
    iconName: 'clear_all',
    coinReward: 500,
    requiredValue: 1000,
    category: AchievementCategory.general,
  );

  static final List<Achievement> all = [
    firstSteps,
    bronzeScorer,
    silverScorer,
    goldScorer,
    diamondScorer,
    crownMaster,
    onFire,
    thunder,
    supernova,
    godlike,
    beginner,
    regular,
    veteran,
    expert,
    legend,
    perfectClear,
    puzzleMaster,
    nightOwl,
    dedicated,
    collector,
    lineClearer,
    masterClearer,
  ];

  /// Create fresh achievement instances for a new player
  static List<Achievement> createFresh() {
    return all
        .map(
          (a) => Achievement(
            id: a.id,
            name: a.name,
            description: a.description,
            iconName: a.iconName,
            coinReward: a.coinReward,
            requiredValue: a.requiredValue,
            category: a.category,
            isSecret: a.isSecret,
          ),
        )
        .toList();
  }
}
