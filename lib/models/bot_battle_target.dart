import 'dart:math';
import 'package:flutter/material.dart';

/// Available match target goal types for Versus Bot Rival
enum BattleTargetType {
  scoreRace,
  linesClear,
  timedBlitz,
  comboRush,
}

/// Dynamic Match Objective & Prize configuration for Bot Battle
class BotBattleTarget {
  final BattleTargetType type;
  final int targetValue;
  final int rewardCoins;
  final int rewardXp;
  final int rewardTrophies;

  const BotBattleTarget({
    required this.type,
    required this.targetValue,
    required this.rewardCoins,
    required this.rewardXp,
    required this.rewardTrophies,
  });

  String get title {
    switch (type) {
      case BattleTargetType.scoreRace:
        return 'Score Race';
      case BattleTargetType.linesClear:
        return 'Line Sprint';
      case BattleTargetType.timedBlitz:
        return 'Timed Blitz';
      case BattleTargetType.comboRush:
        return 'Combo Rush';
    }
  }

  String get description {
    switch (type) {
      case BattleTargetType.scoreRace:
        return 'First to reach $targetValue points';
      case BattleTargetType.linesClear:
        return 'First to clear $targetValue lines';
      case BattleTargetType.timedBlitz:
        final m = targetValue ~/ 60;
        final s = targetValue % 60;
        final timeStr = s == 0 ? '$m min' : '$m:${s.toString().padLeft(2, '0')}';
        return 'Highest score in $timeStr';
      case BattleTargetType.comboRush:
        return 'First to hit ${targetValue}x Combo';
    }
  }

  IconData get icon {
    switch (type) {
      case BattleTargetType.scoreRace:
        return Icons.emoji_events_rounded;
      case BattleTargetType.linesClear:
        return Icons.view_headline_rounded;
      case BattleTargetType.timedBlitz:
        return Icons.timer_rounded;
      case BattleTargetType.comboRush:
        return Icons.local_fire_department_rounded;
    }
  }

  Color get accentColor {
    switch (type) {
      case BattleTargetType.scoreRace:
        return const Color(0xFFFBBF24); // Amber gold
      case BattleTargetType.linesClear:
        return const Color(0xFF38BDF8); // Electric sky cyan
      case BattleTargetType.timedBlitz:
        return const Color(0xFFF43F5E); // Neon rose
      case BattleTargetType.comboRush:
        return const Color(0xFFEC4899); // Vibrant pink
    }
  }

  double calculateProgress(int score, int lines, int combo) {
    switch (type) {
      case BattleTargetType.scoreRace:
        return (score / targetValue).clamp(0.0, 1.0);
      case BattleTargetType.linesClear:
        return (lines / targetValue).clamp(0.0, 1.0);
      case BattleTargetType.timedBlitz:
        // Score compared to reasonable threshold or baseline
        return (score / 1000).clamp(0.0, 1.0);
      case BattleTargetType.comboRush:
        return (combo / targetValue).clamp(0.0, 1.0);
    }
  }

  String formatProgressText(int score, int lines, int combo) {
    switch (type) {
      case BattleTargetType.scoreRace:
        return '$score / $targetValue pts';
      case BattleTargetType.linesClear:
        return '$lines / $targetValue lines';
      case BattleTargetType.timedBlitz:
        return '$score pts';
      case BattleTargetType.comboRush:
        return '${combo}x / ${targetValue}x combo';
    }
  }

  /// Standard coin prize for every victory in Rival Battle
  static const int victoryRewardCoins = 10;

  static BotBattleTarget generateRandom({Random? customRandom}) {
    final random = customRandom ?? Random();
    final types = BattleTargetType.values;
    final type = types[random.nextInt(types.length)];

    switch (type) {
      case BattleTargetType.scoreRace:
        const targets = [600, 800, 1000, 1200, 1500];
        final val = targets[random.nextInt(targets.length)];
        return BotBattleTarget(
          type: type,
          targetValue: val,
          rewardCoins: victoryRewardCoins,
          rewardXp: 40 + (val ~/ 20),
          rewardTrophies: 25 + (val ~/ 100),
        );
      case BattleTargetType.linesClear:
        const targets = [6, 8, 10, 12, 15];
        final val = targets[random.nextInt(targets.length)];
        return BotBattleTarget(
          type: type,
          targetValue: val,
          rewardCoins: victoryRewardCoins,
          rewardXp: 40 + (val * 3),
          rewardTrophies: 25 + val,
        );
      case BattleTargetType.timedBlitz:
        // 90s (1.5 min), 120s (2 min), 180s (3 min)
        const times = [90, 120, 180];
        final val = times[random.nextInt(times.length)];
        return BotBattleTarget(
          type: type,
          targetValue: val,
          rewardCoins: victoryRewardCoins,
          rewardXp: 50 + (val ~/ 3),
          rewardTrophies: 30,
        );
      case BattleTargetType.comboRush:
        const targets = [3, 4, 5];
        final val = targets[random.nextInt(targets.length)];
        return BotBattleTarget(
          type: type,
          targetValue: val,
          rewardCoins: victoryRewardCoins,
          rewardXp: 50 + (val * 10),
          rewardTrophies: 30,
        );
    }
  }
}
