import 'dart:math';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'storage_service.dart';

/// Competitive leagues for ranking prestige
enum LeaderboardLeague {
  bronze,
  silver,
  gold,
  diamond,
  grandmaster,
}

extension LeaderboardLeagueExt on LeaderboardLeague {
  String get displayName {
    switch (this) {
      case LeaderboardLeague.bronze:
        return 'Bronze League';
      case LeaderboardLeague.silver:
        return 'Silver League';
      case LeaderboardLeague.gold:
        return 'Gold League';
      case LeaderboardLeague.diamond:
        return 'Diamond League';
      case LeaderboardLeague.grandmaster:
        return 'Grandmaster Prestige';
    }
  }

  Color get color {
    switch (this) {
      case LeaderboardLeague.bronze:
        return const Color(0xFFCD7F32);
      case LeaderboardLeague.silver:
        return const Color(0xFFC0C0C0);
      case LeaderboardLeague.gold:
        return const Color(0xFFFFD700);
      case LeaderboardLeague.diamond:
        return const Color(0xFF00E5FF);
      case LeaderboardLeague.grandmaster:
        return const Color(0xFFFF1493);
    }
  }

  static LeaderboardLeague fromScore(int score) {
    if (score >= 5000) return LeaderboardLeague.grandmaster;
    if (score >= 2500) return LeaderboardLeague.diamond;
    if (score >= 1200) return LeaderboardLeague.gold;
    if (score >= 500) return LeaderboardLeague.silver;
    return LeaderboardLeague.bronze;
  }
}

/// Filter tabs for live-feeling leaderboard
enum LeaderboardFilterTab {
  weekly,
  allTime,
  friends,
}

/// Result of overtaking rivals when a new personal best is achieved
class OvertakeResult {
  final int overtakenCount;
  final int oldRank;
  final int newRank;
  final int rankPointsGained;

  const OvertakeResult({
    required this.overtakenCount,
    required this.oldRank,
    required this.newRank,
    required this.rankPointsGained,
  });
}

/// Represents a leaderboard entry
class LeaderboardEntry {
  final String id;
  final String name;
  final int score;
  final int rank;
  final DateTime date;
  final String? modeId;
  final bool isPlayer;
  final bool isAi;
  final String? avatar;
  final LeaderboardLeague league;

  const LeaderboardEntry({
    required this.id,
    required this.name,
    required this.score,
    required this.rank,
    required this.date,
    this.modeId,
    this.isPlayer = false,
    this.isAi = false,
    this.avatar,
    this.league = LeaderboardLeague.bronze,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'score': score,
        'rank': rank,
        'date': date.toIso8601String(),
        'modeId': modeId,
        'isPlayer': isPlayer,
        'isAi': isAi,
        'avatar': avatar,
        'league': league.name,
      };

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    final score = json['score'] as int;
    return LeaderboardEntry(
      id: json['id'] as String,
      name: json['name'] as String,
      score: score,
      rank: json['rank'] as int,
      date: DateTime.parse(json['date'] as String),
      modeId: json['modeId'] as String?,
      isPlayer: json['isPlayer'] as bool? ?? false,
      isAi: json['isAi'] as bool? ?? false,
      avatar: json['avatar'] as String?,
      league: json['league'] != null
          ? LeaderboardLeague.values.firstWhere(
              (e) => e.name == json['league'],
              orElse: () => LeaderboardLeagueExt.fromScore(score),
            )
          : LeaderboardLeagueExt.fromScore(score),
    );
  }
}

/// AI opponent data for simulated competition
class AiOpponent {
  final String id;
  final String name;
  final int skillLevel; // 1-10
  final String avatar;
  final List<int> typicalScores;

  const AiOpponent({
    required this.id,
    required this.name,
    required this.skillLevel,
    required this.avatar,
    required this.typicalScores,
  });

  int generateScore(String modeId) {
    final random = Random();
    final baseScore = typicalScores[random.nextInt(typicalScores.length)];
    final multiplier = switch (modeId) {
      'speed' => 0.8,
      'zen' => 1.2,
      'gravity' => 0.9,
      _ => 1.0,
    };
    final variance = (baseScore * 0.1 * (random.nextDouble() - 0.5)).round();
    return ((baseScore + variance) * multiplier).round();
  }
}

class AiOpponents {
  static const List<AiOpponent> all = [
    AiOpponent(
      id: 'ai_novice',
      name: 'Beginner Bob',
      skillLevel: 1,
      avatar: '🤖',
      typicalScores: [120, 240, 360, 480],
    ),
    AiOpponent(
      id: 'ai_casual',
      name: 'Casual Carla',
      skillLevel: 3,
      avatar: '🎮',
      typicalScores: [450, 620, 810, 950],
    ),
    AiOpponent(
      id: 'ai_regular',
      name: 'Regular Rob',
      skillLevel: 5,
      avatar: '🎯',
      typicalScores: [850, 1100, 1340, 1600],
    ),
    AiOpponent(
      id: 'ai_skilled',
      name: 'Skilled Sam',
      skillLevel: 7,
      avatar: '⚡',
      typicalScores: [1500, 2100, 2600, 3100],
    ),
    AiOpponent(
      id: 'ai_pro',
      name: 'Pro Player Pete',
      skillLevel: 9,
      avatar: '👑',
      typicalScores: [2800, 3700, 4600, 5200],
    ),
    AiOpponent(
      id: 'ai_master',
      name: 'Block Master Max',
      skillLevel: 10,
      avatar: '🏆',
      typicalScores: [5100, 6400, 7800, 9200],
    ),
    AiOpponent(
      id: 'ai_legend',
      name: 'Legendary Lisa',
      skillLevel: 10,
      avatar: '⭐',
      typicalScores: [8500, 10500, 13000, 16000],
    ),
  ];

  static List<AiOpponent> getForScoreRange(int score) {
    if (score < 500) return [all[0], all[1]];
    if (score < 1200) return [all[0], all[1], all[2]];
    if (score < 2500) return [all[1], all[2], all[3]];
    if (score < 4000) return [all[2], all[3], all[4]];
    if (score < 7000) return [all[3], all[4], all[5]];
    return [all[4], all[5], all[6]];
  }
}

/// Dynamic & live-feeling leaderboard service
class EnhancedLeaderboardService {
  static final EnhancedLeaderboardService _instance =
      EnhancedLeaderboardService._internal();
  factory EnhancedLeaderboardService() => _instance;
  EnhancedLeaderboardService._internal();

  final StorageService _storage = StorageService();
  final Random _random = Random();

  static const int maxEntriesPerMode = 30;
  static const int aiOpponentCount = 12;

  Future<void> initialize() async {
    await _storage.initialize();
  }

  /// Add a new score and calculate live overtakes
  Future<(LeaderboardEntry entry, OvertakeResult? overtake)> addScore({
    required int score,
    required String modeId,
    required String playerName,
    String? playerId,
  }) async {
    final key = 'bb_leaderboard_$modeId';
    var entries = _loadEntries(key);
    if (entries.isEmpty || entries.where((e) => e.isAi).length < 10) {
      entries = _seedInitialRivalsForMode(modeId, existing: entries);
    }

    final existingIndex = entries.indexWhere((e) => e.isPlayer);
    final pid = playerId ?? 'player_main';
    final oldRank = existingIndex >= 0 ? existingIndex + 1 : entries.length + 1;
    final oldScore = existingIndex >= 0 ? entries[existingIndex].score : 0;

    if (existingIndex >= 0) {
      if (score > entries[existingIndex].score) {
        entries[existingIndex] = LeaderboardEntry(
          id: pid,
          name: playerName,
          score: score,
          rank: 0,
          date: DateTime.now(),
          modeId: modeId,
          isPlayer: true,
          avatar: '👑',
          league: LeaderboardLeagueExt.fromScore(score),
        );
      }
    } else {
      entries.add(LeaderboardEntry(
        id: pid,
        name: playerName,
        score: score,
        rank: 0,
        date: DateTime.now(),
        modeId: modeId,
        isPlayer: true,
        avatar: '👑',
        league: LeaderboardLeagueExt.fromScore(score),
      ));
    }

    _ensureAiOpponents(entries, score, modeId);
    entries.sort((a, b) => b.score.compareTo(a.score));

    final rankedEntries = _updateRanks(entries);
    await _saveEntries(key, rankedEntries);

    final playerEntry = rankedEntries.firstWhere((e) => e.isPlayer);
    final newRank = playerEntry.rank;

    OvertakeResult? overtake;
    if (score > oldScore && newRank < oldRank) {
      final overtaken = oldRank - newRank;
      overtake = OvertakeResult(
        overtakenCount: overtaken,
        oldRank: oldRank,
        newRank: newRank,
        rankPointsGained: overtaken * 40,
      );
    }

    return (playerEntry, overtake);
  }

  /// Get leaderboard with filter tabs (Weekly, All-Time, Friends) and real-time player data
  List<LeaderboardEntry> getLeaderboard(
    String modeId, {
    LeaderboardFilterTab filter = LeaderboardFilterTab.weekly,
    bool includeAi = true,
    int? currentRealPlayerScore,
    String? currentRealPlayerName,
  }) {
    final key = 'bb_leaderboard_$modeId';
    var entries = _loadEntries(key);

    // Auto-seed realistic global rivals if none exist for this mode
    if (entries.isEmpty || entries.where((e) => e.isAi).length < 10) {
      entries = _seedInitialRivalsForMode(modeId, existing: entries);
      _saveEntries(key, entries);
    }

    // Integrate real-time player data from player profile
    if (currentRealPlayerScore != null) {
      final pid = 'player_main';
      final existingIndex = entries.indexWhere((e) => e.isPlayer);
      final pName = currentRealPlayerName ?? 'You';

      if (existingIndex >= 0) {
        final existing = entries[existingIndex];
        final effectiveScore = max(existing.score, currentRealPlayerScore);
        entries[existingIndex] = LeaderboardEntry(
          id: pid,
          name: pName,
          score: effectiveScore,
          rank: 0,
          date: DateTime.now(),
          modeId: modeId,
          isPlayer: true,
          avatar: '👑',
          league: LeaderboardLeagueExt.fromScore(effectiveScore),
        );
      } else {
        entries.add(LeaderboardEntry(
          id: pid,
          name: pName,
          score: currentRealPlayerScore,
          rank: 0,
          date: DateTime.now(),
          modeId: modeId,
          isPlayer: true,
          avatar: '👑',
          league: LeaderboardLeagueExt.fromScore(currentRealPlayerScore),
        ));
      }

      entries.sort((a, b) => b.score.compareTo(a.score));
      entries = _updateRanks(entries);
      _saveEntries(key, entries);
    }

    if (!includeAi) {
      entries = entries.where((e) => !e.isAi).toList();
    }

    List<LeaderboardEntry> filteredEntries;
    switch (filter) {
      case LeaderboardFilterTab.weekly:
        // Weekly League: Active competitors within the week + player
        final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
        filteredEntries = entries
            .where((e) => e.isPlayer || e.date.isAfter(sevenDaysAgo))
            .toList();
        if (filteredEntries.length < 10) {
          filteredEntries = entries.take(15).toList();
        }
        break;

      case LeaderboardFilterTab.allTime:
        // All-Time Hall of Fame
        filteredEntries = entries;
        break;

      case LeaderboardFilterTab.friends:
        // Rivals & Friends bracket: centered around the player's current rank
        final playerIdx = entries.indexWhere((e) => e.isPlayer);
        if (playerIdx >= 0 && entries.length > 10) {
          final start = max(0, playerIdx - 4);
          final end = min(entries.length, start + 10);
          filteredEntries = entries.sublist(start, end);
        } else {
          filteredEntries = entries.take(10).toList();
        }
        break;
    }

    return filteredEntries;
  }

  /// Seed realistic global rivals for each mode with calibrated score curves
  List<LeaderboardEntry> _seedInitialRivalsForMode(
    String modeId, {
    List<LeaderboardEntry>? existing,
  }) {
    final entries = existing != null ? List<LeaderboardEntry>.from(existing) : <LeaderboardEntry>[];
    final existingIds = entries.map((e) => e.id).toSet();

    final baseScore = switch (modeId) {
      'woodoku' => 7150,
      'gravity' => 5950,
      'zen' => 9600,
      'speed' => 4200,
      _ => 7850, // classic
    };

    final roster = [
      ('Chloe_Puzzle', '🇨🇦', 1.00, 1),
      ('Alex_Pro99', '🇺🇸', 0.93, 1),
      ('Elena_Master', '🇩🇪', 0.86, 2),
      ('Kenji_Blocks', '🇯🇵', 0.80, 2),
      ('Lucas_Grid', '🇧🇷', 0.72, 3),
      ('Maya_Streak', '🇬🇧', 0.65, 3),
      ('Sophia_Nova', '🇫🇷', 0.58, 4),
      ('Apex_Striker', '🇦🇺', 0.52, 4),
      ('Liam_Matrix', '🇮🇹', 0.46, 5),
      ('Aria_Quantum', '🇰🇷', 0.40, 5),
      ('Dante_Blaster', '🇪🇸', 0.35, 6),
      ('ZenGamer', '🇮🇳', 0.30, 6),
      ('Freja_Nordic', '🇸🇪', 0.25, 2),
      ('Oliver_Drop', '🇨🇦', 0.20, 3),
      ('Chen_Puzzle', '🇨🇳', 0.16, 4),
      ('Mateo_Zen', '🇲🇽', 0.12, 5),
      ('Viktor_Score', '🇵🇱', 0.09, 1),
      ('Zara_Blocks', '🇿🇦', 0.06, 2),
    ];

    for (int i = 0; i < roster.length; i++) {
      final (name, flag, factor, daysAgo) = roster[i];
      final id = 'rival_${modeId}_$i';
      if (existingIds.contains(id)) continue;

      final jitter = (_random.nextInt(35) - 17);
      final score = ((baseScore * factor) + jitter).round();
      final date = DateTime.now().subtract(Duration(days: daysAgo, hours: _random.nextInt(20)));

      entries.add(LeaderboardEntry(
        id: id,
        name: name,
        score: max(120, score),
        rank: 0,
        date: date,
        modeId: modeId,
        isAi: true,
        avatar: flag,
        league: LeaderboardLeagueExt.fromScore(score),
      ));
    }

    entries.sort((a, b) => b.score.compareTo(a.score));
    return _updateRanks(entries);
  }

  void _ensureAiOpponents(
      List<LeaderboardEntry> entries, int playerScore, String modeId) {
    final aiCount = entries.where((e) => e.isAi).length;
    final needed = aiOpponentCount - aiCount;
    if (needed <= 0) return;

    final usedScores = entries.map((e) => e.score).toSet();
    final opponents = AiOpponents.getForScoreRange(playerScore);

    for (int i = 0; i < needed; i++) {
      final opponent = opponents[_random.nextInt(opponents.length)];
      var aiScore = opponent.generateScore(modeId);

      var attempts = 0;
      while (usedScores.contains(aiScore) && attempts < 50) {
        aiScore += _random.nextInt(15) + 1;
        attempts++;
      }
      usedScores.add(aiScore);

      entries.add(LeaderboardEntry(
        id: '${opponent.id}_${DateTime.now().millisecondsSinceEpoch}_$i',
        name: opponent.name,
        score: aiScore,
        rank: 0,
        date: DateTime.now().subtract(Duration(days: _random.nextInt(6))),
        modeId: modeId,
        isAi: true,
        avatar: opponent.avatar,
        league: LeaderboardLeagueExt.fromScore(aiScore),
      ));
    }
  }

  List<LeaderboardEntry> _updateRanks(List<LeaderboardEntry> entries) {
    if (entries.length > maxEntriesPerMode) {
      final player = entries.where((e) => e.isPlayer).firstOrNull;
      var trimmed = entries.sublist(0, maxEntriesPerMode);
      if (player != null && !trimmed.contains(player)) {
        trimmed[trimmed.length - 1] = player;
      }
      entries = trimmed;
    }

    return entries.asMap().entries.map((e) {
      return LeaderboardEntry(
        id: e.value.id,
        name: e.value.name,
        score: e.value.score,
        rank: e.key + 1,
        date: e.value.date,
        modeId: e.value.modeId,
        isPlayer: e.value.isPlayer,
        isAi: e.value.isAi,
        avatar: e.value.avatar,
        league: e.value.league,
      );
    }).toList();
  }

  List<LeaderboardEntry> _loadEntries(String key) {
    final json = _storage.loadString(key);
    if (json == null) return [];
    try {
      final list = jsonDecode(json) as List<dynamic>;
      return list
          .map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveEntries(String key, List<LeaderboardEntry> entries) async {
    final json = jsonEncode(entries.map((e) => e.toJson()).toList());
    await _storage.saveString(key, json);
  }
}
