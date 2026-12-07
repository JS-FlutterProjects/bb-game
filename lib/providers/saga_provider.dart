import 'dart:convert';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/services.dart';
import 'player_provider.dart';

/// State of Saga Progression & Active Level
class SagaState {
  final int highestUnlockedLevel;
  final Map<int, int> levelStars; // level -> stars
  final int activeLevelNumber;
  final int movesRemaining;
  final int linesClearedInSession;
  final int scoreInSession;
  final int trophyPoints;
  final bool isLevelWon;
  final bool isLevelFailed;
  final bool isMilestoneLevelUp;
  final String? milestoneRewardMessage;

  const SagaState({
    this.highestUnlockedLevel = 1,
    this.levelStars = const {},
    this.activeLevelNumber = 1,
    this.movesRemaining = 20,
    this.linesClearedInSession = 0,
    this.scoreInSession = 0,
    this.trophyPoints = 0,
    this.isLevelWon = false,
    this.isLevelFailed = false,
    this.isMilestoneLevelUp = false,
    this.milestoneRewardMessage,
  });

  SagaState copyWith({
    int? highestUnlockedLevel,
    Map<int, int>? levelStars,
    int? activeLevelNumber,
    int? movesRemaining,
    int? linesClearedInSession,
    int? scoreInSession,
    int? trophyPoints,
    bool? isLevelWon,
    bool? isLevelFailed,
    bool? isMilestoneLevelUp,
    String? milestoneRewardMessage,
  }) {
    return SagaState(
      highestUnlockedLevel: highestUnlockedLevel ?? this.highestUnlockedLevel,
      levelStars: levelStars ?? this.levelStars,
      activeLevelNumber: activeLevelNumber ?? this.activeLevelNumber,
      movesRemaining: movesRemaining ?? this.movesRemaining,
      linesClearedInSession: linesClearedInSession ?? this.linesClearedInSession,
      scoreInSession: scoreInSession ?? this.scoreInSession,
      trophyPoints: trophyPoints ?? this.trophyPoints,
      isLevelWon: isLevelWon ?? this.isLevelWon,
      isLevelFailed: isLevelFailed ?? this.isLevelFailed,
      isMilestoneLevelUp: isMilestoneLevelUp ?? this.isMilestoneLevelUp,
      milestoneRewardMessage:
          milestoneRewardMessage ?? this.milestoneRewardMessage,
    );
  }

  SagaChapter get currentChapter =>
      SagaProgressionTaxonomy.chapterForLevel(highestUnlockedLevel);
}

class SagaNotifier extends StateNotifier<SagaState> {
  final Ref ref;
  final StorageService _storage = StorageService();

  SagaNotifier(this.ref) : super(const SagaState()) {
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    await _storage.initialize();
    final highest = _storage.loadInt(StorageKeys.sagaHighestLevel) ?? 1;
    final trophies = _storage.loadInt('bb_saga_trophies') ?? 0;
    final starsRaw = _storage.loadString(StorageKeys.sagaLevelStars);

    Map<int, int> loadedStars = {};
    if (starsRaw != null && starsRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(starsRaw) as Map<String, dynamic>;
        loadedStars = decoded.map((k, v) => MapEntry(int.parse(k), v as int));
      } catch (_) {}
    }

    state = state.copyWith(
      highestUnlockedLevel: highest,
      levelStars: loadedStars,
      trophyPoints: trophies,
    );
  }

  /// Start playing a specific level
  void startLevel(int levelNumber) {
    final level = SagaProgressionTaxonomy.generateLevel(levelNumber);
    state = state.copyWith(
      activeLevelNumber: levelNumber,
      movesRemaining: level.targetMoves,
      linesClearedInSession: 0,
      scoreInSession: 0,
      isLevelWon: false,
      isLevelFailed: false,
      isMilestoneLevelUp: false,
      milestoneRewardMessage: null,
    );
  }

  /// Record a placed piece & decrement moves
  void onMoveUsed({required int linesCleared, required int scoreGain}) {
    if (state.isLevelWon || state.isLevelFailed) return;

    final newMoves = state.movesRemaining - 1;
    final newLines = state.linesClearedInSession + linesCleared;
    final newScore = state.scoreInSession + scoreGain;
    final level = SagaProgressionTaxonomy.generateLevel(state.activeLevelNumber);

    bool won = false;
    bool failed = false;

    // Check win condition
    if (newLines >= level.targetLines) {
      won = true;
    } else if (newMoves <= 0) {
      failed = true;
    }

    state = state.copyWith(
      movesRemaining: newMoves,
      linesClearedInSession: newLines,
      scoreInSession: newScore,
      isLevelWon: won,
      isLevelFailed: failed,
    );

    if (won) {
      _handleLevelVictory(level, newScore);
    }
  }

  Future<void> _handleLevelVictory(SagaLevel level, int finalScore) async {
    int starsEarned = 1;
    if (finalScore >= level.threeStarScore) {
      starsEarned = 3;
    } else if (finalScore >= level.twoStarScore) {
      starsEarned = 2;
    }

    final currentStars = state.levelStars[level.levelNumber] ?? 0;
    final updatedStars = Map<int, int>.from(state.levelStars);
    if (starsEarned > currentStars) {
      updatedStars[level.levelNumber] = starsEarned;
    }

    final nextLevel = state.highestUnlockedLevel <= level.levelNumber
        ? level.levelNumber + 1
        : state.highestUnlockedLevel;

    final trophyDelta = starsEarned * 15;
    final newTrophies = state.trophyPoints + trophyDelta;

    // Check for chapter / booster milestones
    bool milestoneReached = false;
    String? fanfareMsg;

    if (nextLevel > state.highestUnlockedLevel) {
      if (nextLevel == 3) {
        fanfareMsg = 'LEVEL 3 REACHED! Bomb Booster Unlocked!';
        milestoneReached = true;
      } else if (nextLevel == 11) {
        fanfareMsg = 'CHAPTER 2: CYBER MASTER! Electric Grid Shaders Unlocked!';
        milestoneReached = true;
      } else if (nextLevel == 15) {
        fanfareMsg = 'LEVEL 15 REACHED! Lightning Laser Booster Unlocked!';
        milestoneReached = true;
      } else if (nextLevel == 26) {
        fanfareMsg = 'CHAPTER 3: CRYSTAL SOVEREIGN! Amethyst Crystal Skin!';
        milestoneReached = true;
      } else if (nextLevel == 30) {
        fanfareMsg = 'LEVEL 30 REACHED! Prismatic Wildcard Unlocked!';
        milestoneReached = true;
      } else if (nextLevel == 51) {
        fanfareMsg = 'GRANDMASTER PRESTIGE REACHED! Master Avatar Frame Unlocked!';
        milestoneReached = true;
      } else if (nextLevel % 5 == 0) {
        fanfareMsg = 'LEVEL $nextLevel REACHED! +50 Coins & +1 Shuffle Booster!';
        milestoneReached = true;
      }
    }

    // Award player coins & powerups
    await ref.read(playerProvider.notifier).addCoins(50);
    await _storage.addPowerUp('shuffle', 1);

    state = state.copyWith(
      highestUnlockedLevel: nextLevel,
      levelStars: updatedStars,
      trophyPoints: newTrophies,
      isMilestoneLevelUp: milestoneReached,
      milestoneRewardMessage: fanfareMsg,
    );

    // Persist
    await _storage.saveInt(StorageKeys.sagaHighestLevel, nextLevel);
    await _storage.saveInt('bb_saga_trophies', newTrophies);
    final jsonStr = jsonEncode(
      updatedStars.map((k, v) => MapEntry(k.toString(), v)),
    );
    await _storage.saveString(StorageKeys.sagaLevelStars, jsonStr);
  }

  /// Add or subtract trophy points directly (e.g. from Bot Rival battles)
  Future<void> addTrophies(int delta) async {
    final newTrophies = max(0, state.trophyPoints + delta);
    state = state.copyWith(trophyPoints: newTrophies);
    await _storage.saveInt('bb_saga_trophies', newTrophies);
  }
}

final sagaProvider = StateNotifierProvider<SagaNotifier, SagaState>((ref) {
  return SagaNotifier(ref);
});
