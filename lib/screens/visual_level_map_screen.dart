import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/services.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../utils/app_theme.dart';
import 'puzzle_game_screen.dart';
import 'level_selection_screen.dart';

/// Episode theme configuration
class EpisodeTheme {
  final String name;
  final Color primaryColor;
  final Color secondaryColor;
  final String emoji;
  final Gradient backgroundGradient;

  const EpisodeTheme({
    required this.name,
    required this.primaryColor,
    required this.secondaryColor,
    required this.emoji,
    required this.backgroundGradient,
  });
}

/// Predefined episode themes — Block Streak
class EpisodeThemes {
  static const List<EpisodeTheme> all = [
    EpisodeTheme(
      name: 'Blocky Beginnings',
      primaryColor: Color(0xFFFF6B9D),
      secondaryColor: Color(0xFFFFC4E1),
      emoji: '🟦',
      backgroundGradient: LinearGradient(
        colors: [Color(0xFFFFE4F3), Color(0xFFFFD6E8)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
    EpisodeTheme(
      name: 'Crystal Clear',
      primaryColor: Color(0xFFFFD93D),
      secondaryColor: Color(0xFFFFF4B8),
      emoji: '💎',
      backgroundGradient: LinearGradient(
        colors: [Color(0xFFFFFBEB), Color(0xFFFFF5D6)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
    EpisodeTheme(
      name: 'Wood Block Woods',
      primaryColor: Color(0xFF6BCB77),
      secondaryColor: Color(0xFFB8F5C0),
      emoji: '🪵',
      backgroundGradient: LinearGradient(
        colors: [Color(0xFFE8F8E8), Color(0xFFD4F5D4)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
    EpisodeTheme(
      name: 'Neon Nights',
      primaryColor: Color(0xFF4D96FF),
      secondaryColor: Color(0xFFB8D9FF),
      emoji: '🌃',
      backgroundGradient: LinearGradient(
        colors: [Color(0xFFE8F4FF), Color(0xFFD6EBFF)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
    EpisodeTheme(
      name: 'Deep Space Blocks',
      primaryColor: Color(0xFF9B59B6),
      secondaryColor: Color(0xFFE8D5F2),
      emoji: '🌌',
      backgroundGradient: LinearGradient(
        colors: [Color(0xFFF5E8FF), Color(0xFFEBD4FF)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
    EpisodeTheme(
      name: 'Sunset Squares',
      primaryColor: Color(0xFFFF6B35),
      secondaryColor: Color(0xFFFFD4C4),
      emoji: '🌇',
      backgroundGradient: LinearGradient(
        colors: [Color(0xFFFFF0EB), Color(0xFFFFE4D9)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
    EpisodeTheme(
      name: 'Starlight Stacks',
      primaryColor: Color(0xFF6C5CE7),
      secondaryColor: Color(0xFFC8C1F8),
      emoji: '✨',
      backgroundGradient: LinearGradient(
        colors: [Color(0xFFEDE9FF), Color(0xFFE0DBFF)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
    EpisodeTheme(
      name: 'Golden Grid',
      primaryColor: Color(0xFFF39C12),
      secondaryColor: Color(0xFFFCE5B8),
      emoji: '👑',
      backgroundGradient: LinearGradient(
        colors: [Color(0xFFFFF9EB), Color(0xFFFFF3D6)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
  ];

  static EpisodeTheme getThemeForLevel(int levelNumber) {
    final episodeIndex = ((levelNumber - 1) ~/ 15) % all.length;
    return all[episodeIndex];
  }
}

/// Visual Level Map Screen - Candy Crush style
class VisualLevelMapScreen extends ConsumerStatefulWidget {
  const VisualLevelMapScreen({super.key});

  @override
  ConsumerState<VisualLevelMapScreen> createState() =>
      _VisualLevelMapScreenState();
}

class _VisualLevelMapScreenState extends ConsumerState<VisualLevelMapScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = true;
  double _currentScrollOffset = 0;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  void _loadProgress() {
    final player = ref.read(playerProvider);

    setState(() {
      _isLoading = false;
    });

    // Scroll to the current level after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentLevel(player.highestPuzzleLevelCompleted);
    });
  }

  void _scrollToCurrentLevel(int highestCompletedLevel) {
    if (!_scrollController.hasClients) return;

    final currentLevel = highestCompletedLevel + 1;
    // Each level node takes about 120px vertically in the path
    final offset = (currentLevel - 1) * 90.0;

    _scrollController.animateTo(
      offset.clamp(0.0, _scrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOutCubic,
    );
  }

  void _scrollToCurrent() {
    final player = ref.read(playerProvider);
    _scrollToCurrentLevel(player.highestPuzzleLevelCompleted);
    EffectsService().lightImpact();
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
    final currentLevel = highestCompletedLevel + 1;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : const Color(0xFFFFF8F0),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollUpdateNotification) {
                  setState(() {
                    _currentScrollOffset = notification.metrics.pixels;
                  });
                }
                return false;
              },
              child: CustomScrollView(
                controller: _scrollController,
                slivers: [
                  // App Bar
                  SliverAppBar(
                    expandedHeight: 180,
                    floating: false,
                    pinned: true,
                    backgroundColor: isDark
                        ? AppColors.backgroundDark
                        : const Color(0xFFFFF8F0),
                    title: Text(
                      'Puzzle Journey',
                      style: TextStyle(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: _buildHeaderBackground(highestCompletedLevel),
                    ),
                    leading: IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    actions: [
                      IconButton(
                        icon: Icon(
                          Icons.grid_view_rounded,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                        tooltip: 'Grid View',
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LevelSelectionScreen(),
                            ),
                          );
                        },
                      ),
                      // Current level indicator
                      Container(
                        margin: const EdgeInsets.only(
                          right: 16,
                          top: 8,
                          bottom: 8,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDark],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Level $currentLevel',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Level Path
                  SliverToBoxAdapter(
                    child: _buildLevelPath(
                      highestCompletedLevel,
                      player.puzzleLevelStars,
                    ),
                  ),

                  // Bottom padding
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
            ),
      floatingActionButton: _currentScrollOffset > 200
          ? FloatingActionButton.extended(
              onPressed: _scrollToCurrent,
              backgroundColor: AppColors.primary,
              icon: const Icon(Icons.location_on, color: Colors.white),
              label: const Text(
                'Current',
                style: TextStyle(color: Colors.white),
              ),
            )
          : null,
    );
  }

  Widget _buildHeaderBackground(int highestCompletedLevel) {
    final totalStars = _calculateTotalStars();
    final progress = (highestCompletedLevel / (highestCompletedLevel + 50))
        .clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.1),
            AppColors.primary.withOpacity(0.05),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
          child: Column(
            children: [
              // Stats row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildStatCard(
                    icon: Icons.check_circle,
                    value: '$highestCompletedLevel',
                    label: 'Completed',
                    color: Colors.green,
                  ),
                  const SizedBox(width: 16),
                  _buildStatCard(
                    icon: Icons.star,
                    value: '$totalStars',
                    label: 'Total Stars',
                    color: Colors.amber,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey.withOpacity(0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimaryLight,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  int _calculateTotalStars() {
    final player = ref.read(playerProvider);
    return player.puzzleLevelStars.values.fold(0, (sum, stars) => sum + stars);
  }

  Widget _buildLevelPath(
    int highestCompletedLevel,
    Map<int, int> puzzleLevelStars,
  ) {
    // Generate levels - show up to completed + 10
    final totalLevels = highestCompletedLevel + 10;
    final episodes = _groupLevelsIntoEpisodes(totalLevels);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: episodes.asMap().entries.map((entry) {
          final episodeIndex = entry.key;
          final episode = entry.value;
          final theme =
              EpisodeThemes.all[episodeIndex % EpisodeThemes.all.length];

          return _buildEpisode(
            episode: episode,
            theme: theme,
            highestCompletedLevel: highestCompletedLevel,
            puzzleLevelStars: puzzleLevelStars,
            episodeIndex: episodeIndex,
          );
        }).toList(),
      ),
    );
  }

  List<List<int>> _groupLevelsIntoEpisodes(int totalLevels) {
    final episodes = <List<int>>[];
    const levelsPerEpisode = 15;

    for (int i = 1; i <= totalLevels; i += levelsPerEpisode) {
      final end = (i + levelsPerEpisode - 1).clamp(i, totalLevels);
      episodes.add(List.generate(end - i + 1, (index) => i + index));
    }

    return episodes;
  }

  Widget _buildEpisode({
    required List<int> episode,
    required EpisodeTheme theme,
    required int highestCompletedLevel,
    required Map<int, int> puzzleLevelStars,
    required int episodeIndex,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          // Episode header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: theme.backgroundGradient,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.primaryColor.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    theme.emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Episode ${episodeIndex + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        theme.name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimaryLight,
                        ),
                      ),
                      Text(
                        'Levels ${episode.first}-${episode.last}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Winding path with level nodes
          _buildWindingPath(
            episode: episode,
            theme: theme,
            highestCompletedLevel: highestCompletedLevel,
            puzzleLevelStars: puzzleLevelStars,
          ),
        ],
      ),
    );
  }

  Widget _buildWindingPath({
    required List<int> episode,
    required EpisodeTheme theme,
    required int highestCompletedLevel,
    required Map<int, int> puzzleLevelStars,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final nodesPerRow = 3;
        final rows = (episode.length / nodesPerRow).ceil();

        return Column(
          children: List.generate(rows, (rowIndex) {
            final startIndex = rowIndex * nodesPerRow;
            final endIndex = (startIndex + nodesPerRow).clamp(
              startIndex,
              episode.length,
            );
            final rowLevels = episode.sublist(startIndex, endIndex);

            // Alternate direction for winding path effect
            final isEvenRow = rowIndex % 2 == 0;
            final levels = isEvenRow ? rowLevels : rowLevels.reversed.toList();

            return Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: levels.map((levelNumber) {
                  final isUnlocked = PuzzleLevelFactory.isLevelUnlocked(
                    levelNumber,
                    highestCompletedLevel,
                  );
                  final isCompleted = levelNumber <= highestCompletedLevel;
                  final isCurrent = levelNumber == highestCompletedLevel + 1;
                  final stars = puzzleLevelStars[levelNumber] ?? 0;

                  return _buildLevelNode(
                    levelNumber: levelNumber,
                    isUnlocked: isUnlocked,
                    isCompleted: isCompleted,
                    isCurrent: isCurrent,
                    stars: stars,
                    theme: theme,
                  );
                }).toList(),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildLevelNode({
    required int levelNumber,
    required bool isUnlocked,
    required bool isCompleted,
    required bool isCurrent,
    required int stars,
    required EpisodeTheme theme,
  }) {
    final level = PuzzleLevelFactory.generateLevel(levelNumber);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: isUnlocked ? () => _startLevel(level) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 85,
        height: isCompleted ? 112 : 108,
        child: Column(
          children: [
            // Level node
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isCompleted
                    ? LinearGradient(
                        colors: [Colors.green.shade400, Colors.green.shade600],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : isCurrent
                    ? LinearGradient(
                        colors: [
                          theme.primaryColor,
                          theme.primaryColor.withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : isUnlocked
                    ? LinearGradient(
                        colors: [
                          theme.secondaryColor,
                          theme.secondaryColor.withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: isUnlocked ? null : Colors.grey.shade300,
                boxShadow: isCurrent || isCompleted
                    ? [
                        BoxShadow(
                          color:
                              (isCompleted ? Colors.green : theme.primaryColor)
                                  .withOpacity(0.4),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ]
                    : isUnlocked
                    ? [
                        BoxShadow(
                          color: theme.primaryColor.withOpacity(0.2),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
                border: isCurrent
                    ? Border.all(color: Colors.white, width: 3)
                    : null,
              ),
              child: Center(
                child: isCompleted
                    ? const Icon(Icons.check, color: Colors.white, size: 32)
                    : !isUnlocked
                    ? const Icon(Icons.lock, color: Colors.grey, size: 24)
                    : Text(
                        '$levelNumber',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isCurrent ? Colors.white : theme.primaryColor,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 6),
            // Stars or difficulty indicator
            if (isCompleted)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (index) {
                  return Icon(
                    index < stars ? Icons.star : Icons.star_border,
                    size: 14,
                    color: index < stars ? Colors.amber : Colors.grey.shade400,
                  );
                }),
              )
            else if (isUnlocked)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  level.difficultyRating ~/ 2,
                  (_) => Icon(
                    Icons.circle,
                    size: 6,
                    color: theme.primaryColor.withOpacity(0.6),
                  ),
                ),
              ),
            const SizedBox(height: 2),
            Text(
              PuzzlePatternFactory.nameForLevel(levelNumber),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startLevel(PuzzleLevel level) async {
    EffectsService().mediumImpact();

    await ref.read(puzzleLevelProvider.notifier).clearSavedPuzzle();
    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PuzzleGameScreen(level: level)),
    ).then((_) {
      _loadProgress();
    });
  }
}
