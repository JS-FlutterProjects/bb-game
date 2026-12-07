import 'package:flutter/material.dart';
import '../services/services.dart';

class ShareScoreButton extends StatelessWidget {
  final int score;
  final String modeName;
  final int playerLevel;
  final int? highScore;
  final int? combo;
  final Color accentColor;

  const ShareScoreButton({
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
    return IconButton(
      onPressed: () => _shareScore(context),
      icon: Icon(Icons.share_rounded, color: accentColor),
      tooltip: 'Share Score',
    );
  }

  Future<void> _shareScore(BuildContext context) async {
    await SocialService().shareScore(
      score: score,
      modeName: modeName,
      level: playerLevel,
      rank: highScore != null && score >= highScore! ? 1 : null,
      combo: combo,
    );
  }
}
