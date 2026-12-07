import 'dart:math';
import '../models/models.dart';
import 'storage_service.dart';

/// Types of daily challenges
enum ChallengeType {
  scoreTarget,
  linesCleared,
  blocksPlaced,
  gamesPlayed,
  comboCount,
  survivalTime,
  levelProgress,
  perfectGame,
}

/// Represents a daily challenge
class DailyChallenge {
  final String id;
  final String title;
  final String description;
  final ChallengeType type;
  final int targetValue;
  final int rewardCoins;
  final DateTime date;
  final GameMode? requiredMode;
  final bool completed;
  final int currentProgress;

  /// Prevents double-claiming the daily coin reward.
  final bool rewardClaimed;

  const DailyChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.targetValue,
    required this.rewardCoins,
    required this.date,
    this.requiredMode,
    this.completed = false,
    this.currentProgress = 0,
    this.rewardClaimed = false,
  });

  /// Get challenge progress percentage (0.0 to 1.0)
  double get progressPercent => (currentProgress / targetValue).clamp(0.0, 1.0);

  /// Check if challenge is completed
  bool get isCompleted => currentProgress >= targetValue || completed;

  /// Get display progress text
  String get progressText {
    final displayProgress = currentProgress > targetValue
        ? targetValue
        : currentProgress;
    return '$displayProgress / $targetValue';
  }

  DailyChallenge copyWith({
    int? currentProgress,
    bool? completed,
    bool? rewardClaimed,
  }) {
    return DailyChallenge(
      id: id,
      title: title,
      description: description,
      type: type,
      targetValue: targetValue,
      rewardCoins: rewardCoins,
      date: date,
      requiredMode: requiredMode,
      completed: completed ?? this.completed,
      currentProgress: currentProgress ?? this.currentProgress,
      rewardClaimed: rewardClaimed ?? this.rewardClaimed,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'type': type.name,
    'targetValue': targetValue,
    'rewardCoins': rewardCoins,
    'date': date.toIso8601String(),
    'requiredModeId': requiredMode?.id,
    'completed': completed,
    'currentProgress': currentProgress,
    'rewardClaimed': rewardClaimed,
  };

  factory DailyChallenge.fromJson(Map<String, dynamic> json) {
    return DailyChallenge(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      type: ChallengeType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => ChallengeType.levelProgress,
      ),
      targetValue: json['targetValue'] as int,
      rewardCoins: json['rewardCoins'] as int,
      date: DateTime.parse(json['date'] as String),
      requiredMode: json['requiredModeId'] != null
          ? GameModes.all.firstWhere((m) => m.id == json['requiredModeId'])
          : null,
      completed: json['completed'] as bool? ?? false,
      currentProgress: json['currentProgress'] as int? ?? 0,
      rewardClaimed: json['rewardClaimed'] as bool? ?? false,
    );
  }
}

/// Result of applying a challenge session to daily-challenge meta.
/// Coins must be granted through [PlayerNotifier] so Home/Profile stay in sync.
class ChallengeProgressResult {
  final DailyChallenge challenge;
  final int coinsAwarded;
  final bool justCompleted;

  const ChallengeProgressResult({
    required this.challenge,
    this.coinsAwarded = 0,
    this.justCompleted = false,
  });
}

/// Weekly challenge data
class WeeklyChallenge {
  final String id;
  final String title;
  final String description;
  final int targetValue;
  final int rewardCoins;
  final DateTime weekStart;
  int currentProgress;
  bool completed;

  WeeklyChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.targetValue,
    required this.rewardCoins,
    required this.weekStart,
    this.currentProgress = 0,
    this.completed = false,
  });

  double get progressPercent => (currentProgress / targetValue).clamp(0.0, 1.0);
  bool get isCompleted => currentProgress >= targetValue || completed;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'targetValue': targetValue,
    'rewardCoins': rewardCoins,
    'weekStart': weekStart.toIso8601String(),
    'currentProgress': currentProgress,
    'completed': completed,
  };

  factory WeeklyChallenge.fromJson(Map<String, dynamic> json) {
    return WeeklyChallenge(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      targetValue: json['targetValue'] as int,
      rewardCoins: json['rewardCoins'] as int,
      weekStart: DateTime.parse(json['weekStart'] as String),
      currentProgress: json['currentProgress'] as int? ?? 0,
      completed: json['completed'] as bool? ?? false,
    );
  }
}

/// Service for managing daily and weekly challenges
class DailyChallengeService {
  static final DailyChallengeService _instance =
      DailyChallengeService._internal();
  factory DailyChallengeService() => _instance;
  DailyChallengeService._internal();

  final StorageService _storage = StorageService();

  DailyChallenge? _currentChallenge;
  List<WeeklyChallenge> _weeklyChallenges = [];

  /// Get current daily challenge
  DailyChallenge? get currentChallenge => _currentChallenge;

  /// Get weekly challenges
  List<WeeklyChallenge> get weeklyChallenges => _weeklyChallenges;

  /// Initialize and load challenges
  Future<void> initialize() async {
    await _storage.initialize();
    // Keep in-memory progress if we already have today's challenge loaded
    // (avoids races where a mid-flight save is overwritten by a stale reload).
    if (!_hasTodaysChallengeLoaded()) {
      await _loadOrGenerateDailyChallenge();
    }
    await _loadOrGenerateWeeklyChallenges();
  }

  bool _hasTodaysChallengeLoaded() {
    final challenge = _currentChallenge;
    if (challenge == null) return false;
    if (challenge.type == ChallengeType.perfectGame) return false;
    return _localDayKey(challenge.date) == _localDayKey();
  }

  /// Daily boundary is the **device local** calendar date.
  static String localDayKey([DateTime? date]) {
    final d = date ?? DateTime.now();
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String _localDayKey([DateTime? date]) => localDayKey(date);

  static String _survivalDescription(int seconds) {
    final minutes = seconds ~/ 60;
    final rem = seconds % 60;
    if (minutes > 0 && rem == 0) {
      return 'Survive for $minutes ${minutes == 1 ? 'minute' : 'minutes'}';
    }
    if (minutes > 0) {
      return 'Survive for ${minutes}m ${rem}s';
    }
    return 'Survive for $seconds seconds';
  }

  /// Load or generate today's challenge
  Future<void> _loadOrGenerateDailyChallenge() async {
    final today = DateTime.now();
    final todayKey = _localDayKey(today);
    final savedDay = _storage.loadString(StorageKeys.dailyChallengeLastDate);
    final parsedSavedDay = savedDay == null
        ? null
        : DateTime.tryParse(savedDay);
    final savedDayKey = parsedSavedDay == null
        ? savedDay
        : _localDayKey(parsedSavedDay);
    final saved = _storage.loadJson(StorageKeys.dailyChallengeCurrent);

    if (saved != null && savedDayKey == todayKey) {
      final challenge = DailyChallenge.fromJson(saved);

      if (_localDayKey(challenge.date) == todayKey) {
        // Discard legacy perfectGame challenge immediately and regenerate
        if (challenge.type == ChallengeType.perfectGame) {
          _currentChallenge = _generateDailyChallenge(today);
          await _saveDailyChallenge();
          return;
        }

        final expected = _generateDailyChallenge(today);
        if (challenge.type == expected.type &&
            challenge.targetValue == expected.targetValue) {
          _currentChallenge = challenge;
          return;
        }
      }
    }

    // New local day (or stale type) — reset meta and drop yesterday's board.
    if (savedDayKey != todayKey) {
      await _storage.remove(StorageKeys.challengeGame);
      await _storage.setDailyChallengeCompleted(false);
    }

    _currentChallenge = _generateDailyChallenge(today);
    await _storage.saveString(StorageKeys.dailyChallengeLastDate, todayKey);
    await _saveDailyChallenge();
  }

  /// Generate a daily challenge for specific date
  DailyChallenge _generateDailyChallenge(DateTime date) {
    // Seed random with date for consistent challenge type AND values across app restarts
    final daySeed = date.year * 10000 + date.month * 100 + date.day;
    final seededRandom = Random(daySeed);

    final types = ChallengeType.values
        .where((t) => t != ChallengeType.perfectGame)
        .toList();
    final type = types[seededRandom.nextInt(types.length)];

    switch (type) {
      case ChallengeType.scoreTarget:
        final modes = [GameModes.classic, GameModes.woodoku, GameModes.zen];
        final mode = modes[seededRandom.nextInt(modes.length)];
        final target = 500 + seededRandom.nextInt(10) * 100; // 500-1500
        return DailyChallenge(
          id: 'score_${date.toIso8601String()}',
          title: 'Score Master',
          description: 'Score $target points in ${mode.name} mode',
          type: type,
          targetValue: target,
          rewardCoins: 5,
          date: date,
          requiredMode: mode,
        );

      case ChallengeType.linesCleared:
        final target = 5 + seededRandom.nextInt(10); // 5-15 lines
        return DailyChallenge(
          id: 'lines_${date.toIso8601String()}',
          title: 'Line Clearer',
          description: 'Clear $target lines in a single game',
          type: type,
          targetValue: target,
          rewardCoins: 5,
          date: date,
        );

      case ChallengeType.blocksPlaced:
        final target = 20 + seededRandom.nextInt(30); // 20-50 blocks
        return DailyChallenge(
          id: 'blocks_${date.toIso8601String()}',
          title: 'Block Builder',
          description: 'Place $target blocks',
          type: type,
          targetValue: target,
          rewardCoins: 5,
          date: date,
        );

      case ChallengeType.gamesPlayed:
        final target = 2 + seededRandom.nextInt(3); // 2-5 games
        return DailyChallenge(
          id: 'games_${date.toIso8601String()}',
          title: 'Dedicated Player',
          description: 'Play $target games',
          type: type,
          targetValue: target,
          rewardCoins: 5,
          date: date,
        );

      case ChallengeType.comboCount:
        final target = 3 + seededRandom.nextInt(5); // 3-8 combos
        return DailyChallenge(
          id: 'combo_${date.toIso8601String()}',
          title: 'Combo King',
          description: 'Get $target combos (clear multiple lines at once)',
          type: type,
          targetValue: target,
          rewardCoins: 5,
          date: date,
        );

      case ChallengeType.survivalTime:
        final target = 60 + seededRandom.nextInt(180); // 60-240 seconds
        return DailyChallenge(
          id: 'survival_${date.toIso8601String()}',
          title: 'Survivor',
          description: _survivalDescription(target),
          type: type,
          targetValue: target,
          rewardCoins: 5,
          date: date,
        );

      case ChallengeType.levelProgress:
      case ChallengeType.perfectGame:
        const target = 100; // 100 XP worth of pure skill level progress
        return DailyChallenge(
          id: 'level_${date.toIso8601String()}',
          title: 'Pure Skill',
          description:
              'Earn $target XP in level progress without using boosters',
          type: ChallengeType.levelProgress,
          targetValue: target,
          rewardCoins: 5,
          date: date,
        );
    }
  }

  /// Save current daily challenge
  Future<void> _saveDailyChallenge() async {
    if (_currentChallenge == null) return;
    final saved = await _storage.saveJson(
      StorageKeys.dailyChallengeCurrent,
      _currentChallenge!.toJson(),
    );
    if (!saved) {
      throw StateError('Could not save daily challenge progress.');
    }
  }

  /// Load or generate weekly challenges
  Future<void> _loadOrGenerateWeeklyChallenges() async {
    final saved = _storage.getWeeklyChallenges();
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));

    if (saved.isNotEmpty && saved['weekStart'] != null) {
      final savedWeekStart = DateTime.tryParse(saved['weekStart'] as String);

      if (savedWeekStart != null &&
          savedWeekStart.year == weekStart.year &&
          savedWeekStart.month == weekStart.month &&
          savedWeekStart.day == weekStart.day) {
        // Same week, load challenges
        final challenges = saved['challenges'] as List<dynamic>?;
        if (challenges != null) {
          _weeklyChallenges = challenges
              .map((c) => WeeklyChallenge.fromJson(c as Map<String, dynamic>))
              .toList();
          return;
        }
      }
    }

    // Generate new weekly challenges
    _weeklyChallenges = _generateWeeklyChallenges(weekStart);
    await _saveWeeklyChallenges();
  }

  /// Generate weekly challenges
  List<WeeklyChallenge> _generateWeeklyChallenges(DateTime weekStart) {
    return [
      WeeklyChallenge(
        id: 'weekly_score_${weekStart.toIso8601String()}',
        title: 'Weekly Score Master',
        description: 'Score 5000 points across all games this week',
        targetValue: 5000,
        rewardCoins: 300,
        weekStart: weekStart,
      ),
      WeeklyChallenge(
        id: 'weekly_lines_${weekStart.toIso8601String()}',
        title: 'Weekly Line Clearer',
        description: 'Clear 50 lines this week',
        targetValue: 50,
        rewardCoins: 250,
        weekStart: weekStart,
      ),
      WeeklyChallenge(
        id: 'weekly_games_${weekStart.toIso8601String()}',
        title: 'Weekly Gamer',
        description: 'Play 20 games this week',
        targetValue: 20,
        rewardCoins: 200,
        weekStart: weekStart,
      ),
    ];
  }

  /// Save weekly challenges
  Future<void> _saveWeeklyChallenges() async {
    await _storage.saveWeeklyChallenges({
      'weekStart': _weeklyChallenges.first.weekStart.toIso8601String(),
      'challenges': _weeklyChallenges.map((c) => c.toJson()).toList(),
    });
  }

  /// Apply isolated daily-challenge session stats to today's challenge meta.
  /// Career/regular games must not call this.
  ///
  /// [progressAnchor] is progress from earlier challenge sessions today,
  /// excluding this board's contribution (prevents double-count on resume).
  Future<ChallengeProgressResult> applySessionProgress({
    required int score,
    required int linesCleared,
    required int blocksPlaced,
    required int comboCount,
    required int gameDuration,
    required bool usedUndo,
    bool usedBooster = false,
    int xpEarned = 0,
    required bool completed,
    required int progressAnchor,
    GameMode? mode,
    bool sessionFinished = false,
  }) async {
    final current = _currentChallenge;
    if (current == null) {
      return ChallengeProgressResult(
        challenge: DailyChallenge(
          id: 'none',
          title: '',
          description: '',
          type: ChallengeType.blocksPlaced,
          targetValue: 1,
          rewardCoins: 0,
          date: DateTime.now(),
        ),
      );
    }

    var updated = current;
    if (updated.requiredMode != null && mode?.id != updated.requiredMode!.id) {
      return ChallengeProgressResult(challenge: updated);
    }

    var progress = updated.currentProgress;

    switch (updated.type) {
      case ChallengeType.scoreTarget:
        progress = score > progress ? score : progress;
        break;
      case ChallengeType.linesCleared:
        progress = linesCleared > progress ? linesCleared : progress;
        break;
      case ChallengeType.blocksPlaced:
        progress = max(progress, progressAnchor + blocksPlaced);
        break;
      case ChallengeType.gamesPlayed:
        if (sessionFinished &&
            (completed || blocksPlaced >= 10 || score >= 200)) {
          progress = max(progress, progressAnchor + 1);
        } else {
          progress = max(progress, progressAnchor);
        }
        break;
      case ChallengeType.comboCount:
        progress = max(
          progress,
          progressAnchor + (comboCount > 1 ? comboCount : 0),
        );
        break;
      case ChallengeType.survivalTime:
        progress = gameDuration > progress ? gameDuration : progress;
        break;
      case ChallengeType.levelProgress:
      case ChallengeType.perfectGame:
        // Pure skill level progress: Earn XP towards level progress without using any booster or undo!
        if (!usedBooster && !usedUndo) {
          progress = max(progress, progressAnchor + xpEarned);
        } else {
          progress = max(progress, progressAnchor);
        }
        break;
    }

    if (progress < 0) progress = 0;

    final reachedTarget = progress >= updated.targetValue;
    var coinsAwarded = 0;
    var justCompleted = false;

    if (reachedTarget && !updated.rewardClaimed) {
      updated = updated.copyWith(
        currentProgress: progress,
        completed: true,
        rewardClaimed: true,
      );
      coinsAwarded = updated.rewardCoins;
      justCompleted = true;
    } else if (updated.completed) {
      updated = updated.copyWith(currentProgress: progress);
    } else {
      updated = updated.copyWith(currentProgress: progress);
    }

    _currentChallenge = updated;
    await _saveDailyChallenge();
    if (justCompleted) {
      await _storage.setDailyChallengeCompleted(true);
    }
    return ChallengeProgressResult(
      challenge: updated,
      coinsAwarded: coinsAwarded,
      justCompleted: justCompleted,
    );
  }

  /// Legacy name used by older call sites — forwards to [applySessionProgress]
  /// with a zero anchor (do not use for resumable sessions).
  Future<ChallengeProgressResult> updateProgress({
    required int score,
    required int linesCleared,
    required int blocksPlaced,
    required int comboCount,
    required int gameDuration,
    required bool usedUndo,
    required bool completed,
    GameMode? mode,
  }) {
    return applySessionProgress(
      score: score,
      linesCleared: linesCleared,
      blocksPlaced: blocksPlaced,
      comboCount: comboCount,
      gameDuration: gameDuration,
      usedUndo: usedUndo,
      usedBooster: false,
      xpEarned: (score ~/ 10) + (linesCleared * 5),
      completed: completed,
      mode: mode,
      progressAnchor: _currentChallenge?.currentProgress ?? 0,
      sessionFinished: true,
    );
  }

  /// Update weekly challenge progress from **career** games only.
  /// Returns coins to grant via PlayerNotifier (0 if nothing newly completed).
  Future<int> updateWeeklyProgress({
    required int score,
    required int linesCleared,
    required bool gameCompleted,
  }) async {
    var weeklyCoins = 0;
    for (var i = 0; i < _weeklyChallenges.length; i++) {
      var challenge = _weeklyChallenges[i];

      switch (challenge.id.split('_')[1]) {
        case 'score':
          challenge.currentProgress += score;
          break;
        case 'lines':
          challenge.currentProgress += linesCleared;
          break;
        case 'games':
          if (gameCompleted || score >= 200 || linesCleared >= 3) {
            challenge.currentProgress += 1;
          }
          break;
      }

      if (challenge.currentProgress >= challenge.targetValue &&
          !challenge.completed) {
        challenge.completed = true;
        weeklyCoins += challenge.rewardCoins;
      }
    }

    await _saveWeeklyChallenges();
    return weeklyCoins;
  }

  /// Coins are granted by the caller via PlayerNotifier so XP/coins
  /// stay a single source of truth. Weekly quests return the amount.
  int takeWeeklyReward(int coins) => coins;

  /// Claim pending challenge rewards
  Future<int> claimPendingRewards() async {
    final pending = _storage.loadInt('bb_pending_challenge_rewards') ?? 0;
    if (pending > 0) {
      await _storage.saveInt('bb_pending_challenge_rewards', 0);
    }
    return pending;
  }

  /// Get challenge status for display
  Map<String, dynamic> getChallengeStatus() {
    return {
      'daily': _currentChallenge?.toJson(),
      'weekly': _weeklyChallenges.map((c) => c.toJson()).toList(),
      'pendingRewards': _storage.loadInt('bb_pending_challenge_rewards') ?? 0,
    };
  }

  /// Force regenerate today's challenge (for testing)
  Future<void> regenerateDailyChallenge() async {
    final today = DateTime.now();
    _currentChallenge = _generateDailyChallenge(today);
    await _storage.saveString(
      StorageKeys.dailyChallengeLastDate,
      _localDayKey(today),
    );
    await _saveDailyChallenge();
  }

  /// Test helper — drop in-memory challenge state.
  void debugReset() {
    _currentChallenge = null;
    _weeklyChallenges = [];
  }

  /// Test helper — set current challenge directly for unit testing.
  void debugSetChallenge(DailyChallenge? challenge) {
    _currentChallenge = challenge;
  }
}
