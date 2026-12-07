import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';
import 'storage_service.dart';

/// Service for social features like sharing scores and leaderboards
class SocialService {
  static final SocialService _instance = SocialService._internal();
  factory SocialService() => _instance;
  SocialService._internal();

  /// Share score via system share dialog
  Future<void> shareScore({
    required int score,
    required String modeName,
    required int level,
    int? rank,
    int? combo,
  }) async {
    final String message = _buildScoreMessage(
      score: score,
      modeName: modeName,
      level: level,
      rank: rank,
      combo: combo,
    );

    await Share.share(
      message,
      subject: 'Check out my Block Streak score!',
    );
  }

  /// Share score with screenshot
  Future<void> shareScoreWithScreenshot({
    required GlobalKey screenshotKey,
    required int score,
    required String modeName,
    required int level,
  }) async {
    try {
      // Capture screenshot
      final RenderRepaintBoundary boundary = screenshotKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final Uint8List pngBytes = byteData!.buffer.asUint8List();

      // Save to temp file
      final tempDir = await getTemporaryDirectory();
      final file = await File('${tempDir.path}/block_blast_score.png').create();
      await file.writeAsBytes(pngBytes);

      // Share with text
      final String message = _buildScoreMessage(
        score: score,
        modeName: modeName,
        level: level,
      );

      await Share.shareXFiles(
        [XFile(file.path)],
        text: message,
        subject: 'My Block Streak Score!',
      );
    } catch (e) {
      // Fallback to text-only share
      await shareScore(
        score: score,
        modeName: modeName,
        level: level,
      );
    }
  }

  /// Share achievement unlock
  Future<void> shareAchievement(Achievement achievement) async {
    final message = '🏆 Achievement Unlocked!\n'
        '${achievement.name}\n'
        '${achievement.description}\n'
        'Reward: ${achievement.coinReward} coins\n\n'
        'Can you beat my score in Block Streak?';

    await Share.share(
      message,
      subject: 'I unlocked ${achievement.name}!',
    );
  }

  /// Share level completion
  Future<void> shareLevelCompletion({
    required int levelNumber,
    required int stars,
    required String episodeName,
  }) async {
    final String starEmojis = '⭐' * stars;
    final String message = '🎉 Level Complete!\n'
        'Level $levelNumber - $episodeName\n'
        'Stars: $starEmojis\n\n'
        'Join me in Block Streak and see if you can do better!';

    await Share.share(
      message,
      subject: 'I completed Level $levelNumber!',
    );
  }

  /// Invite friends to play
  Future<void> inviteFriends() async {
    const String message = '🎮 Come play Block Streak with me!\n\n'
        'It\'s a fun and addictive block-fitting puzzle game. '
        'Match blocks, clear lines, and beat high scores!\n\n'
        'Download now and challenge me!';

    await Share.share(
      message,
      subject: 'Play Block Streak with me!',
    );
  }

  /// Build score share message
  String _buildScoreMessage({
    required int score,
    required String modeName,
    required int level,
    int? rank,
    int? combo,
  }) {
    final StringBuffer message = StringBuffer();
    
    message.writeln('🎮 Block Streak Score!');
    message.writeln();
    message.writeln('Score: $score');
    message.writeln('Mode: $modeName');
    message.writeln('Player Level: $level');
    
    if (combo != null && combo > 1) {
      message.writeln('Max Combo: $combo🔥');
    }
    
    if (rank != null) {
      message.writeln('Rank: #$rank');
    }
    
    message.writeln();
    message.writeln('Can you beat my score? Download Block Streak now!');
    
    return message.toString();
  }
}

/// Widget for creating shareable score cards
class ShareableScoreCard extends StatelessWidget {
  final int score;
  final String modeName;
  final int playerLevel;
  final int? highScore;
  final int? combo;
  final Color accentColor;

  const ShareableScoreCard({
    super.key,
    required this.score,
    required this.modeName,
    required this.playerLevel,
    this.highScore,
    this.combo,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              accentColor,
              accentColor.withOpacity(0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // App logo area
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(
                    'assets/icon/bsp_icon.png',
                    width: 24,
                    height: 24,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Block Streak',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Score
            Text(
              score.toString(),
              style: const TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const Text(
              'SCORE',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white70,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 16),
            // Mode and stats
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                modeName,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (combo != null && combo! > 1) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.local_fire_department, color: Colors.orange, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    '${combo}x Combo!',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            // Player info
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.person, color: Colors.white70, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        'Level $playerLevel',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                if (highScore != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.emoji_events, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Best: $highScore',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Local leaderboard entry (legacy - use enhanced_leaderboard_service.dart instead)
class SimpleLeaderboardEntry {
  final String name;
  final int score;
  final String modeId;
  final DateTime date;

  SimpleLeaderboardEntry({
    required this.name,
    required this.score,
    required this.modeId,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'score': score,
    'modeId': modeId,
    'date': date.toIso8601String(),
  };

  factory SimpleLeaderboardEntry.fromJson(Map<String, dynamic> json) => SimpleLeaderboardEntry(
    name: json['name'] ?? 'Player',
    score: json['score'] ?? 0,
    modeId: json['modeId'] ?? 'classic',
    date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
  );
}

/// Local leaderboard service (can be extended for online leaderboards)
class LeaderboardService {
  static const String _storageKey = 'bb_leaderboard';
  static const int _maxEntries = 50;

  /// Save a new score to the leaderboard
  Future<void> saveScore({
    required int score,
    required String modeId,
    String playerName = 'You',
  }) async {
    final storage = StorageService();
    await storage.initialize();

    final entries = await getScores(modeId);
    
    final newEntry = SimpleLeaderboardEntry(
      name: playerName,
      score: score,
      modeId: modeId,
      date: DateTime.now(),
    );

    entries.add(newEntry);
    
    // Sort by score descending and keep top entries
    entries.sort((a, b) => b.score.compareTo(a.score));
    final trimmedEntries = entries.take(_maxEntries).toList();

    // Save back
    final jsonList = trimmedEntries.map((e) => e.toJson()).toList();
    await storage.saveJson('${_storageKey}_$modeId', {'entries': jsonList});
  }

  /// Get scores for a specific mode
  Future<List<SimpleLeaderboardEntry>> getScores(String modeId) async {
    final storage = StorageService();
    await storage.initialize();

    final data = storage.loadJson('${_storageKey}_$modeId');
    if (data == null) return [];

    final entries = (data['entries'] as List<dynamic>?)
        ?.map((e) => SimpleLeaderboardEntry.fromJson(e as Map<String, dynamic>))
        .toList() ?? [];

    return entries;
  }

  /// Get player's rank for a score
  Future<int?> getRank(int score, String modeId) async {
    final entries = await getScores(modeId);
    entries.sort((a, b) => b.score.compareTo(a.score));
    
    final index = entries.indexWhere((e) => e.score == score);
    return index >= 0 ? index + 1 : null;
  }

  /// Get top N scores
  Future<List<SimpleLeaderboardEntry>> getTopScores(String modeId, {int count = 10}) async {
    final entries = await getScores(modeId);
    entries.sort((a, b) => b.score.compareTo(a.score));
    return entries.take(count).toList();
  }

  /// Clear all leaderboard data
  Future<void> clearAll() async {
    final storage = StorageService();
    await storage.initialize();

    for (final mode in GameModes.all) {
      await storage.remove('${_storageKey}_${mode.id}');
    }
  }
}
