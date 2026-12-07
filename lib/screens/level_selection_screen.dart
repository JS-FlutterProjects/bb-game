import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../utils/app_theme.dart';
import 'puzzle_game_screen.dart';
import 'visual_level_map_screen.dart';

class LevelSelectionScreen extends ConsumerStatefulWidget {
  const LevelSelectionScreen({super.key});

  @override
  ConsumerState<LevelSelectionScreen> createState() =>
      _LevelSelectionScreenState();
}

class _LevelSelectionScreenState extends ConsumerState<LevelSelectionScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  void _loadProgress() {
    // Get progress from player profile
    final player = ref.read(playerProvider);

    setState(() {
      _isLoading = false;
    });

    // Scroll to the current level
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentLevel(player.highestPuzzleLevelCompleted);
    });
  }

  void _scrollToCurrentLevel(int highestCompletedLevel) {
    if (!_scrollController.hasClients) return;

    final currentLevel = highestCompletedLevel + 1;
    final row = (currentLevel - 1) ~/ 4;
    final offset = row * 100.0;

    _scrollController.animateTo(
      offset.clamp(0.0, _scrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final player = ref.watch(playerProvider);
    final highestCompletedLevel = player.highestPuzzleLevelCompleted;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : AppColors.backgroundLight,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark
                ? AppColors.textPrimaryDark
                : AppColors.textPrimaryLight,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Puzzle Levels',
          style: TextStyle(
            color: isDark
                ? AppColors.textPrimaryDark
                : AppColors.textPrimaryLight,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              Icons.map_rounded,
              color: isDark
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
            ),
            tooltip: 'Map View',
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const VisualLevelMapScreen()),
              );
            },
          ),
          // Current progress indicator
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Level ${highestCompletedLevel + 1}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _buildLevelGrid(
                isDark,
                highestCompletedLevel,
                player.puzzleLevelStars,
              ),
      ),
    );
  }

  Widget _buildLevelGrid(
    bool isDark,
    int highestCompletedLevel,
    Map<int, int> puzzleLevelStars,
  ) {
    // Generate levels up to highest completed + 10 (show upcoming levels)
    final totalLevels = highestCompletedLevel + 10;

    return Column(
      children: [
        // Progress indicator
        _buildProgressHeader(isDark, highestCompletedLevel),

        // Level grid
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GridView.builder(
              controller: _scrollController,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 0.8,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: totalLevels,
              itemBuilder: (context, index) {
                final levelNumber = index + 1;
                final isUnlocked = PuzzleLevelFactory.isLevelUnlocked(
                  levelNumber,
                  highestCompletedLevel,
                );
                final isCompleted = levelNumber <= highestCompletedLevel;
                final stars = puzzleLevelStars[levelNumber] ?? 0;

                return _buildLevelCard(
                  levelNumber: levelNumber,
                  isUnlocked: isUnlocked,
                  isCompleted: isCompleted,
                  stars: stars,
                  isDark: isDark,
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressHeader(bool isDark, int highestCompletedLevel) {
    final progress = highestCompletedLevel > 0
        ? (highestCompletedLevel / (highestCompletedLevel + 50))
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Progress',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              Text(
                '$highestCompletedLevel Levels Completed',
                style: TextStyle(
                  fontSize: 14,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: isDark
                  ? AppColors.cardDark
                  : Colors.grey.withOpacity(0.3),
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Complete levels to unlock more!',
            style: TextStyle(
              fontSize: 12,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelCard({
    required int levelNumber,
    required bool isUnlocked,
    required bool isCompleted,
    required int stars,
    required bool isDark,
  }) {
    final level = PuzzleLevelFactory.generateLevel(levelNumber);
    final difficultyColor = PuzzleLevelFactory.getDifficultyColor(levelNumber);

    return GestureDetector(
      onTap: isUnlocked ? () => _startLevel(level) : null,
      child: Container(
        decoration: BoxDecoration(
          gradient: isUnlocked
              ? LinearGradient(
                  colors: [
                    isCompleted
                        ? Colors.green.withOpacity(0.8)
                        : difficultyColor.withOpacity(0.9),
                    isCompleted
                        ? Colors.green.withOpacity(0.6)
                        : difficultyColor.withOpacity(0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isUnlocked ? null : Colors.grey.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
          boxShadow: isUnlocked
              ? [
                  BoxShadow(
                    color: (isCompleted ? Colors.green : difficultyColor)
                        .withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Stack(
          children: [
            // Level content
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$levelNumber',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: isUnlocked ? Colors.white : Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${level.gridSize}x${level.gridSize} • ${PuzzlePatternFactory.nameForLevel(levelNumber)}',
                    style: TextStyle(
                      fontSize: 10,
                      color: isUnlocked
                          ? Colors.white.withOpacity(0.9)
                          : Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (isCompleted)
                    const Icon(
                      Icons.check_circle,
                      color: Colors.white,
                      size: 20,
                    )
                  else if (isUnlocked)
                    Icon(
                      Icons.play_circle_fill,
                      color: Colors.white.withOpacity(0.9),
                      size: 20,
                    ),
                ],
              ),
            ),

            // Lock overlay for locked levels
            if (!isUnlocked)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(Icons.lock, color: Colors.white, size: 24),
                  ),
                ),
              ),

            // Star rating indicator for completed levels
            if (isCompleted)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      3,
                      (index) => Icon(
                        index < stars ? Icons.star : Icons.star_border,
                        size: 8,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              )
            // Difficulty indicator for unlocked but not completed
            else if (isUnlocked)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      level.difficultyRating ~/ 2,
                      (_) =>
                          const Icon(Icons.star, size: 8, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _startLevel(PuzzleLevel level) async {
    // Clear any saved puzzle state
    await ref.read(puzzleLevelProvider.notifier).clearSavedPuzzle();
    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PuzzleGameScreen(level: level)),
    ).then((_) {
      // Refresh progress when returning
      _loadProgress();
    });
  }
}
