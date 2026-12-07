import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../utils/game_theme_config.dart';

/// Player profile state notifier
class PlayerNotifier extends StateNotifier<PlayerProfile> {
  final StorageService _storage = StorageService();
  bool _isInitialized = false;
  final Completer<void> _initCompleter = Completer<void>();

  PlayerNotifier() : super(PlayerProfile()) {
    _initialize();
  }

  bool get isInitialized => _isInitialized;
  Future<void> get initialized => _initCompleter.future;

  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await _initCompleter.future;
    }
  }

  Future<void> _initialize() async {
    await _storage.initialize();

    final saved = _storage.loadPlayerProfile();
    if (saved != null) {
      if (saved.gamesPlayed == 0 && (saved.level == 1 || saved.xp > 0)) {
        state = saved.copyWith(level: 0, xp: 0, totalXp: 0);
        await _save();
      } else {
        state = saved;
      }
    } else {
      // Create new profile with fresh achievements starting at Level 0 with 0% progress
      state = PlayerProfile(
        level: 0,
        xp: 0,
        coins: 100,
        achievements: AchievementTemplates.createFresh(),
      );
      await _save();
    }

    _applyLevelThemeUnlocks(state);
    await _save();
    _isInitialized = true;
    if (!_initCompleter.isCompleted) {
      _initCompleter.complete();
    }
  }

  Future<void> _save() async {
    await _storage.savePlayerProfile(state);
  }

  /// Add XP and handle level ups
  Future<LevelResult> addXp(int amount) async {
    await _ensureInitialized();
    // Copy first so in-place mutation cannot leak across screens.
    final next = state.copyWith();
    final result = next.addXp(amount);
    _applyLevelThemeUnlocks(next);
    state = next;
    await _save();
    return result;
  }

  /// Record a completed **career/regular** game.
  /// Daily-challenge sessions must not call this.
  Future<void> recordGame({
    required String modeId,
    required int score,
    required int linesCleared,
    required int blocksPlaced,
    required int xpEarned,
    int maxCombo = 0,
    bool perfectClear = false,
  }) async {
    await _ensureInitialized();
    if (modeId == GameModes.tutorial.id) return;

    final next = state.copyWith();
    final newModeHighScores = Map<String, int>.from(next.modeHighScores);
    final newModeGamesPlayed = Map<String, int>.from(next.modeGamesPlayed);

    newModeHighScores[modeId] = score > (newModeHighScores[modeId] ?? 0)
        ? score
        : newModeHighScores[modeId] ?? score;
    newModeGamesPlayed[modeId] = (newModeGamesPlayed[modeId] ?? 0) + 1;

    final careerBest = [
      score,
      next.highScore,
      newModeHighScores[modeId] ?? 0,
    ].reduce((a, b) => a > b ? a : b);

    next.gamesPlayed += 1;
    next.highScore = careerBest;
    next.totalLinesCleared += linesCleared;
    next.totalBlocksPlaced += blocksPlaced;
    next.modeHighScores = newModeHighScores;
    next.modeGamesPlayed = newModeGamesPlayed;
    next.addXp(xpEarned);
    state = next;

    await _checkAchievements(
      score,
      linesCleared,
      blocksPlaced,
      maxCombo,
      perfectClear,
    );

    await _save();

    // Rankings use career high scores only (local now, same payload for remote later).
    final leaderboard = EnhancedLeaderboardService();
    await leaderboard.initialize();
    await leaderboard.addScore(score: score, modeId: modeId, playerName: 'You');
  }

  /// Check and update achievements
  Future<void> _checkAchievements(
    int score,
    int linesCleared,
    int blocksPlaced, [
    int maxCombo = 0,
    bool perfectClear = false,
  ]) async {
    final updatedAchievements = <Achievement>[];

    for (final achievement in state.achievements) {
      var updated = achievement;

      // Update progress based on achievement type
      switch (achievement.id) {
        case 'bronze_scorer':
        case 'silver_scorer':
        case 'gold_scorer':
        case 'diamond_scorer':
        case 'crown_master':
          updated = updated.copyWith(
            currentProgress: score > updated.currentProgress
                ? score
                : updated.currentProgress,
          );
          break;
        case 'beginner':
        case 'regular':
        case 'veteran':
        case 'expert':
        case 'legend':
          updated = updated.copyWith(currentProgress: state.gamesPlayed);
          break;
        case 'line_clearer':
        case 'master_clearer':
          updated = updated.copyWith(currentProgress: state.totalLinesCleared);
          break;
        case 'on_fire':
        case 'thunder':
        case 'supernova':
        case 'godlike':
          updated = updated.copyWith(
            currentProgress: maxCombo > updated.currentProgress
                ? maxCombo
                : updated.currentProgress,
          );
          break;
        case 'perfect_clear':
          if (perfectClear) {
            updated = updated.copyWith(currentProgress: 1);
          }
          break;
        case 'puzzle_master':
          updated = updated.copyWith(
            currentProgress:
                state.highestPuzzleLevelCompleted > updated.currentProgress
                ? state.highestPuzzleLevelCompleted
                : updated.currentProgress,
          );
          break;
        case 'night_owl':
          final is3AM = DateTime.now().hour == 3;
          if (is3AM) {
            updated = updated.copyWith(currentProgress: 1);
          }
          break;
        case 'dedicated':
          updated = updated.copyWith(
            currentProgress: state.currentStreak > updated.currentProgress
                ? state.currentStreak
                : updated.currentProgress,
          );
          break;
        case 'collector':
          updated = updated.copyWith(
            currentProgress: state.unlockedSkins.length,
          );
          break;
      }

      // Check if unlocked
      final newlyUnlocked = updated.checkUnlock();
      if (newlyUnlocked) {
        // Award coins
        state = state.copyWith(coins: state.coins + updated.coinReward);
      }

      updatedAchievements.add(updated);
    }

    state = state.copyWith(achievements: updatedAchievements);
  }

  /// Update login streak
  Future<StreakUpdate> updateLoginStreak() async {
    final result = state.updateLoginStreak();
    state = state.copyWith(
      currentStreak: state.currentStreak,
      longestStreak: state.longestStreak,
      lastLoginDate: state.lastLoginDate,
    );

    // Bonus coins for weekly milestone
    if (result.isWeeklyMilestone) {
      state = state.copyWith(coins: state.coins + 200);
    }

    await _save();
    return result;
  }

  /// Add coins
  Future<void> addCoins(int amount) async {
    state = state.copyWith(coins: state.coins + amount);
    await _save();
  }

  /// Unlock a specific achievement by ID
  Future<bool> unlockAchievement(String achievementId) async {
    final updatedAchievements = <Achievement>[];
    bool newlyUnlocked = false;

    for (final achievement in state.achievements) {
      var updated = achievement;

      if (achievement.id == achievementId && !achievement.isUnlocked) {
        updated = achievement.copyWith(
          currentProgress: achievement.requiredValue,
          isUnlocked: true,
          unlockedAt: DateTime.now(),
        );
        newlyUnlocked = true;

        // Award coins for the achievement
        state = state.copyWith(coins: state.coins + updated.coinReward);
      }

      updatedAchievements.add(updated);
    }

    if (newlyUnlocked) {
      state = state.copyWith(achievements: updatedAchievements);
      await _save();
    }

    return newlyUnlocked;
  }

  /// Spend coins (returns false if insufficient)
  Future<bool> spendCoins(int amount) async {
    if (state.coins < amount) return false;
    state = state.copyWith(coins: state.coins - amount);
    await _save();
    return true;
  }

  /// Unlock a skin
  Future<bool> unlockSkin(String skinId, int cost) async {
    if (state.unlockedSkins.contains(skinId)) return true;
    if (!await spendCoins(cost)) return false;

    state = state.copyWith(unlockedSkins: [...state.unlockedSkins, skinId]);
    await _save();
    return true;
  }

  /// Set current skin
  Future<void> setCurrentSkin(String skinId) async {
    if (!state.unlockedSkins.contains(skinId)) return;
    state = state.copyWith(currentSkin: skinId);
    await _save();
  }

  void _applyLevelThemeUnlocks(PlayerProfile profile) {
    final unlocked = List<String>.from(profile.unlockedSkins);
    for (final theme in [
      GameThemeConfig.royalPrism,
      GameThemeConfig.celestialAurora,
    ]) {
      if (profile.level >= theme.unlockLevel && !unlocked.contains(theme.id)) {
        unlocked.add(theme.id);
      }
    }
    profile.unlockedSkins = unlocked;
  }

  /// Unlock a background
  Future<bool> unlockBackground(String bgId, int cost) async {
    if (state.unlockedBackgrounds.contains(bgId)) return true;
    if (!await spendCoins(cost)) return false;

    state = state.copyWith(
      unlockedBackgrounds: [...state.unlockedBackgrounds, bgId],
    );
    await _save();
    return true;
  }

  /// Set current background
  Future<void> setCurrentBackground(String bgId) async {
    if (!state.unlockedBackgrounds.contains(bgId)) return;
    state = state.copyWith(currentBackground: bgId);
    await _save();
  }

  /// Check if a game mode is unlocked
  bool isModeUnlocked(int requiredLevel) => state.level >= requiredLevel;

  /// Get high score for a specific mode
  int getModeHighScore(String modeId) => state.modeHighScores[modeId] ?? 0;

  /// Record a puzzle level completion
  Future<void> recordPuzzleLevelCompletion({
    required int levelNumber,
    required int score,
    required int starRating,
    required int linesCleared,
    required int blocksPlaced,
  }) async {
    await _ensureInitialized();
    // Record in player profile (mutates state's puzzle fields)
    state.recordPuzzleLevelCompletion(
      levelNumber: levelNumber,
      score: score,
      starRating: starRating,
    );

    // Properly trigger Riverpod update by assigning a new instance and update general stats
    state = state.copyWith(
      gamesPlayed: state.gamesPlayed + 1,
      totalLinesCleared: state.totalLinesCleared + linesCleared,
      totalBlocksPlaced: state.totalBlocksPlaced + blocksPlaced,
      highestPuzzleLevelCompleted: state.highestPuzzleLevelCompleted,
      puzzleLevelStars: Map<int, int>.from(state.puzzleLevelStars),
      totalPuzzleScore: state.totalPuzzleScore,
    );

    // Check achievements
    await _checkAchievements(score, linesCleared, blocksPlaced);

    // Save the updated profile
    await _save();

    // Also save highest level separately for quick access
    final storage = StorageService();
    await storage.saveInt(
      StorageKeys.puzzleHighestLevel,
      state.highestPuzzleLevelCompleted,
    );
  }

  /// Get highest completed puzzle level
  int get highestPuzzleLevelCompleted => state.highestPuzzleLevelCompleted;

  /// Get star rating for a specific puzzle level
  int getPuzzleLevelStars(int levelNumber) =>
      state.puzzleLevelStars[levelNumber] ?? 0;

  /// Reset all progress (debug/testing only)
  Future<void> reset() async {
    state = PlayerProfile(
      level: 0,
      xp: 0,
      coins: 100,
      achievements: AchievementTemplates.createFresh(),
    );
    await _save();
  }
}

/// Provider for player profile
final playerProvider = StateNotifierProvider<PlayerNotifier, PlayerProfile>((
  ref,
) {
  return PlayerNotifier();
});

/// Provider for current level
final playerLevelProvider = Provider<int>((ref) {
  return ref.watch(playerProvider).level;
});

/// Provider for current XP progress
final playerXpProvider = Provider<(int xp, int required, double percent)>((
  ref,
) {
  final profile = ref.watch(playerProvider);
  final required = profile.xpForNextLevel;
  final percent = profile.levelProgress;
  return (profile.xp, required, percent);
});

/// Provider for coins
final playerCoinsProvider = Provider<int>((ref) {
  return ref.watch(playerProvider).coins;
});

/// Provider for high score
final playerHighScoreProvider = Provider<int>((ref) {
  return ref.watch(playerProvider).highScore;
});

/// Provider for unlocked game modes
final unlockedModesProvider = Provider<List<GameMode>>((ref) {
  final level = ref.watch(playerLevelProvider);
  return GameModes.availableForLevel(level);
});

/// Provider for achievements
final achievementsProvider = Provider<List<Achievement>>((ref) {
  return ref.watch(playerProvider).achievements;
});

/// Provider for unlocked achievements only
final unlockedAchievementsProvider = Provider<List<Achievement>>((ref) {
  return ref.watch(achievementsProvider).where((a) => a.isUnlocked).toList();
});
