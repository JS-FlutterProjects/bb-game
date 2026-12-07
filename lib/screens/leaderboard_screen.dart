import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';
import '../utils/app_theme.dart';
import 'game_screen.dart';

/// Dynamic & Live-Feeling Leaderboard with Leagues and Filter Tabs
class LeaderboardScreen extends ConsumerStatefulWidget {
  final String? initialModeId;

  const LeaderboardScreen({super.key, this.initialModeId});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  String _selectedModeId = 'classic';
  LeaderboardFilterTab _selectedFilter = LeaderboardFilterTab.weekly;
  final EnhancedLeaderboardService _leaderboardService =
      EnhancedLeaderboardService();
  List<LeaderboardEntry> _entries = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedModeId = widget.initialModeId ?? 'classic';
    _initialize();
  }

  Future<void> _initialize() async {
    await _leaderboardService.initialize();
    _loadLeaderboard();
  }

  void _loadLeaderboard() {
    if (!mounted) return;
    final player = ref.read(playerProvider);
    final realScore =
        player.modeHighScores[_selectedModeId] ??
        (_selectedModeId == 'classic' ? player.highScore : 0);

    final entries = _leaderboardService.getLeaderboard(
      _selectedModeId,
      filter: _selectedFilter,
      currentRealPlayerScore: realScore,
      currentRealPlayerName: 'You',
    );
    setState(() {
      _entries = entries;
      _isLoading = false;
    });
  }

  void _onModeChanged(String modeId) {
    setState(() => _selectedModeId = modeId);
    _loadLeaderboard();
  }

  void _onFilterChanged(LeaderboardFilterTab filter) {
    EffectsService().selectionClick();
    setState(() => _selectedFilter = filter);
    _loadLeaderboard();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mode = GameModes.byId(_selectedModeId) ?? GameModes.classic;

    // Listen to real-time player score updates
    ref.listen(playerProvider, (prev, next) {
      _loadLeaderboard();
    });

    final playerEntry = _entries.where((e) => e.isPlayer).firstOrNull;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF090D1C)
          : const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'ARENA LEADERBOARDS',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            letterSpacing: 0.8,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        bottom: true,
        top: true,
        child: Column(
          children: [
            // Filter Tabs: Weekly League | All-Time Legends | Friends
            _buildFilterTabs(isDark),

            // Mode Selector (Classic, Wood Block, Gravity, etc.)
            _buildModeSelector(isDark),

            // Real-Time Arena Status Bar
            _buildLiveArenaBar(isDark),

            // User Live Ranking Card
            if (playerEntry != null)
              _buildLiveUserRankCard(playerEntry, isDark, mode),

            // Leaderboard Entries
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _entries.isEmpty
                  ? _buildEmptyState(isDark)
                  : _buildLeaderboardList(isDark, mode),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveArenaBar(bool isDark) {
    final mode = GameModes.byId(_selectedModeId) ?? GameModes.classic;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF101626) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Color(0xFF22C55E),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'LIVE ARENA • ${mode.name.toUpperCase()}',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Color(0xFF22C55E),
              letterSpacing: 0.6,
            ),
          ),
          const Spacer(),
          Text(
            _selectedFilter == LeaderboardFilterTab.weekly
                ? 'Weekly Reset: 3d 14h'
                : _selectedFilter == LeaderboardFilterTab.allTime
                ? 'All-Time Legends'
                : 'Rank Bracket',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161E34) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
      ),
      child: Row(
        children: [
          _buildTabPill('Weekly League', LeaderboardFilterTab.weekly, isDark),
          _buildTabPill('All-Time', LeaderboardFilterTab.allTime, isDark),
          _buildTabPill(
            'Rivals & Friends',
            LeaderboardFilterTab.friends,
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildTabPill(String label, LeaderboardFilterTab filter, bool isDark) {
    final isSelected = _selectedFilter == filter;
    return Expanded(
      child: GestureDetector(
        onTap: () => _onFilterChanged(filter),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
              color: isSelected
                  ? Colors.white
                  : (isDark ? Colors.white70 : Colors.black54),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeSelector(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: GameModes.all.where((m) => m.id != 'tutorial').map((mode) {
            final isSelected = mode.id == _selectedModeId;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(mode.name),
                selected: isSelected,
                onSelected: (_) => _onModeChanged(mode.id),
                selectedColor: mode.accentColor,
                backgroundColor: isDark
                    ? const Color(0xFF161E34)
                    : Colors.white,
                labelStyle: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : (isDark ? Colors.white70 : Colors.black87),
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                  fontSize: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildLiveUserRankCard(
    LeaderboardEntry player,
    bool isDark,
    GameMode mode,
  ) {
    final league = player.league;
    final rivalAhead = _entries
        .where((e) => e.rank == player.rank - 1)
        .firstOrNull;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E2E50), const Color(0xFF151E34)]
              : [const Color(0xFFE0F2FE), const Color(0xFFBAE6FD)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: league.color.withValues(alpha: 0.8),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: league.color.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: league.color.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: Text(
              '#${player.rank}',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                color: league.color,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Text(
                      'You (Personal Best)',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: league.color.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        league.displayName.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: league.color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Score: ${player.score} pts',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  rivalAhead != null
                      ? '🎯 Target: +${(rivalAhead.score - player.score) + 1} pts to overtake ${rivalAhead.name} (#${rivalAhead.rank})'
                      : (player.score > 0
                            ? '👑 ARENA LEADER • 1st Place!'
                            : '🎮 Play ${mode.name} to establish your rank!'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: rivalAhead != null
                        ? Colors.amber.shade400
                        : (player.score > 0
                              ? const Color(0xFF22C55E)
                              : Colors.cyanAccent),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => GameScreen(mode: mode)),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: mode.accentColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: mode.accentColor.withValues(alpha: 0.35),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.play_arrow_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 2),
                  Text(
                    'Play',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.emoji_events_outlined, size: 56, color: Colors.grey),
          const SizedBox(height: 12),
          Text(
            'No rank data yet!',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _loadLeaderboard,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Refresh Arena'),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardList(bool isDark, GameMode mode) {
    return RefreshIndicator(
      onRefresh: () async {
        _loadLeaderboard();
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        itemCount: _entries.length,
        itemBuilder: (context, index) {
          final entry = _entries[index];
          return _buildLeaderboardTile(entry, isDark, mode);
        },
      ),
    );
  }

  Widget _buildLeaderboardTile(
    LeaderboardEntry entry,
    bool isDark,
    GameMode mode,
  ) {
    final isTop3 = entry.rank <= 3;
    final isPlayer = entry.isPlayer;
    final league = entry.league;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isPlayer
            ? mode.accentColor.withValues(alpha: 0.15)
            : (isDark ? const Color(0xFF161E34) : Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPlayer
              ? mode.accentColor
              : (isDark
                    ? Colors.white10
                    : Colors.black.withValues(alpha: 0.06)),
          width: isPlayer ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          // Rank Badge
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isTop3
                  ? league.color.withValues(alpha: 0.2)
                  : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '${entry.rank}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  color: isTop3
                      ? league.color
                      : (isDark ? Colors.white60 : Colors.black45),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Avatar or Icon (Flag / Emoji)
          Text(
            entry.avatar ?? (entry.isPlayer ? '👑' : '🤖'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(width: 10),

          // Name and League
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.name,
                        style: TextStyle(
                          fontWeight: isPlayer
                              ? FontWeight.w900
                              : FontWeight.bold,
                          fontSize: 14,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isPlayer) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: mode.accentColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'YOU',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  league.displayName,
                  style: TextStyle(
                    fontSize: 10,
                    color: league.color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          // Score
          Text(
            '${entry.score}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: isTop3
                  ? league.color
                  : (isDark ? Colors.white : Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}
