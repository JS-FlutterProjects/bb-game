import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';
import 'game_screen.dart';

/// Candy Crush / Royal Match style interactive Saga Level Path Screen
class SagaMapScreen extends ConsumerStatefulWidget {
  const SagaMapScreen({super.key});

  @override
  ConsumerState<SagaMapScreen> createState() => _SagaMapScreenState();
}

class _SagaMapScreenState extends ConsumerState<SagaMapScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentLevel();
    });
  }

  void _scrollToCurrentLevel() {
    if (!_scrollController.hasClients) return;
    final saga = ref.read(sagaProvider);
    final targetIndex = (saga.highestUnlockedLevel - 1).clamp(0, 60);
    final targetOffset = (targetIndex * 110.0) - 200;
    if (targetOffset > 0) {
      _scrollController.animateTo(
        targetOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final saga = ref.watch(sagaProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentChapter = saga.currentChapter;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [
                    const Color(0xFF090D1E),
                    const Color(0xFF131738),
                    const Color(0xFF0A0F26),
                  ]
                : [
                    const Color(0xFFE0F2FE),
                    const Color(0xFFBAE6FD),
                    const Color(0xFFE0F2FE),
                  ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          bottom: true,
          top: true,
          child: Column(
            children: [
              // Header App Bar with Chapter details
              _buildHeader(currentChapter, saga, isDark),

              // Scrollable Level Road
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(top: 16, bottom: 40),
                  itemCount: 60, // 60 structured levels across 4 chapters
                  itemBuilder: (context, index) {
                    final levelNum = index + 1;
                    final node = SagaLevelNode.generate(
                      levelNum,
                      starRating: saga.levelStars[levelNum] ?? 0,
                      isUnlocked: levelNum <= saga.highestUnlockedLevel,
                    );
                    final isChapterStart =
                        levelNum == 1 ||
                        levelNum == 11 ||
                        levelNum == 26 ||
                        levelNum == 51;

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isChapterStart)
                          _buildChapterMilestoneHeader(
                            SagaChapters.getChapterForLevel(levelNum),
                            isDark,
                          ),
                        _buildLevelNode(node, index, isDark),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(SagaChapter chapter, SagaState saga, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF161C33) : Colors.white).withOpacity(
          0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'CHAPTER ${chapter.id}: ${chapter.title.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: chapter.primaryColor,
                          letterSpacing: 0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Text(
                  chapter.subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Trophy Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFFFF9100)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withOpacity(0.4),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.emoji_events, size: 16, color: Colors.white),
                const SizedBox(width: 4),
                Text(
                  '${saga.trophyPoints}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChapterMilestoneHeader(SagaChapter chapter, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            chapter.primaryColor.withOpacity(0.2),
            chapter.accentColor.withOpacity(0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: chapter.primaryColor.withOpacity(0.6),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: chapter.primaryColor.withOpacity(0.25),
              shape: BoxShape.circle,
            ),
            child: Image.asset(chapter.badgeAsset, width: 28, height: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CHAPTER ${chapter.id}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: chapter.primaryColor,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  chapter.title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Unlocks: ${chapter.unlockedBoosterTitle} at Lvl ${chapter.boosterUnlockLevel}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelNode(SagaLevelNode node, int index, bool isDark) {
    // Candy crush S-curve horizontal offset math
    final double curveOffset = (index % 4 == 1)
        ? 60.0
        : (index % 4 == 3)
        ? -60.0
        : 0.0;

    final isUnlocked = node.isUnlocked;
    final isCurrent = isUnlocked && !node.isCompleted;
    final chapter = SagaChapters.getChapterForLevel(node.levelNumber);

    return Transform.translate(
      offset: Offset(curveOffset, 0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: GestureDetector(
          onTap: () {
            if (isUnlocked) {
              _showLevelObjectiveModal(node, chapter, isDark);
            } else {
              EffectsService().selectionClick();
              ScaffoldMessenger.of(context).clearSnackBars();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Reach Level ${node.levelNumber} to unlock this arena!',
                  ),
                  duration: const Duration(seconds: 2),
                  backgroundColor: Colors.orange.shade800,
                ),
              );
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The circular node badge
              Container(
                width: isCurrent ? 74 : 64,
                height: isCurrent ? 74 : 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isUnlocked
                      ? LinearGradient(
                          colors: isCurrent
                              ? [Colors.amber.shade300, Colors.orange.shade600]
                              : chapter.borderGradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : LinearGradient(
                          colors: isDark
                              ? [
                                  const Color(0xFF2A2E42),
                                  const Color(0xFF1E2235),
                                ]
                              : [Colors.grey.shade400, Colors.grey.shade500],
                        ),
                  boxShadow: [
                    if (isUnlocked)
                      BoxShadow(
                        color:
                            (isCurrent ? Colors.orange : chapter.primaryColor)
                                .withOpacity(0.5),
                        blurRadius: isCurrent ? 14 : 8,
                        spreadRadius: isCurrent ? 3 : 1,
                        offset: const Offset(0, 4),
                      ),
                  ],
                  border: Border.all(
                    color: Colors.white.withOpacity(isUnlocked ? 0.9 : 0.25),
                    width: isCurrent ? 3 : 2,
                  ),
                ),
                child: Center(
                  child: isUnlocked
                      ? Text(
                          '${node.levelNumber}',
                          style: TextStyle(
                            fontSize: isCurrent ? 24 : 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            shadows: const [
                              Shadow(
                                color: Colors.black45,
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        )
                      : const Icon(Icons.lock, color: Colors.white54, size: 22),
                ),
              ),
              const SizedBox(height: 4),

              // Star rating indicator below node
              if (isUnlocked)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (starIdx) {
                    final filled = starIdx < node.starRating;
                    return Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: filled ? Colors.amber : Colors.white24,
                    );
                  }),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLevelObjectiveModal(
    SagaLevelNode node,
    SagaChapter chapter,
    bool isDark,
  ) {
    EffectsService().mediumImpact();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF151932) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: chapter.primaryColor.withOpacity(0.3),
                blurRadius: 30,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top drag notch
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 18),

              // Level Header & Title
              Text(
                'LEVEL ${node.levelNumber}',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: chapter.primaryColor,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                chapter.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              ),
              const SizedBox(height: 20),

              // Objective Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: chapter.primaryColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: chapter.primaryColor.withOpacity(0.35),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.track_changes_rounded,
                          color: Colors.orange,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'MISSION OBJECTIVE',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: chapter.primaryColor,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Clear ${node.targetLines} rows within ${node.maxMoves} moves',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '⭐ 3-Star Target: ${node.star3Score} pts',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Play Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ref
                        .read(sagaProvider.notifier)
                        .startLevel(node.levelNumber);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GameScreen(mode: GameModes.classic),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: chapter.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 6,
                    shadowColor: chapter.primaryColor.withOpacity(0.5),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.play_arrow_rounded, size: 28),
                      SizedBox(width: 8),
                      Text(
                        'START LEVEL',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
