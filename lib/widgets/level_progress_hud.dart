import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';

/// Top in-game animated Level Progress HUD showing real-time XP and level target
class LevelProgressHud extends ConsumerStatefulWidget {
  final VoidCallback? onLevelUp;

  const LevelProgressHud({super.key, this.onLevelUp});

  @override
  ConsumerState<LevelProgressHud> createState() => _LevelProgressHudState();
}

class _LevelProgressHudState extends ConsumerState<LevelProgressHud> {
  int? _previousLevel;

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerProvider);
    final xpData = ref.watch(playerXpProvider); // (xp, required, percent)
    final currentLevel = player.level;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Detect level up transition
    if (_previousLevel != null && currentLevel > _previousLevel!) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onLevelUp?.call();
      });
    }
    _previousLevel = currentLevel;

    final int xpRemaining = max(0, xpData.$2 - xpData.$1);
    final int percentInt = (xpData.$3 * 100).round().clamp(0, 100);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF192036) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.black12,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Level Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'LVL $currentLevel',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Progress Bar
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$percentInt%',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                    Text(
                      '$xpRemaining pts to Lvl ${currentLevel + 1}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white60 : Colors.black45,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Stack(
                    children: [
                      Container(
                        height: 6,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.08),
                      ),
                      TweenAnimationBuilder<double>(
                        // Reset animation on level-up so bar fills from 0
                        key: ValueKey(currentLevel),
                        tween: Tween<double>(
                          begin: 0.0,
                          end: xpData.$3.clamp(0.0, 1.0),
                        ),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        builder: (context, animatedProgress, _) {
                          return FractionallySizedBox(
                            widthFactor: animatedProgress,
                            child: Container(
                              height: 6,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.cyanAccent.shade400,
                                    Colors.blueAccent.shade400,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.cyanAccent.withValues(
                                      alpha: 0.5,
                                    ),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
