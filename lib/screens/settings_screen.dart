import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';
import '../utils/app_theme.dart';
import '../utils/slide_route.dart';
import 'tutorial_screen.dart';
import 'game_tour_screen.dart';
import 'leaderboard_screen.dart';
import 'stats_screen.dart';
import 'auth_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final player = ref.watch(playerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
          'Settings',
          style: TextStyle(
            color: isDark
                ? AppColors.textPrimaryDark
                : AppColors.textPrimaryLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Player Mode Section
            _buildSection('Player Mode', isDark),
            _buildPlayerModeCard(context, ref, settings.playerMode),
            const SizedBox(height: 24),

            // Audio Section
            _buildSection('Audio', isDark),
            _buildSwitchTile(
              context: context,
              icon: Icons.volume_up,
              title: 'Sound Effects',
              subtitle: 'Block placement and clear sounds',
              value: settings.soundEnabled,
              onChanged: (value) => settingsNotifier.setSoundEnabled(value),
            ),
            _buildSliderTile(
              context: context,
              title: 'Sound Volume',
              value: settings.soundVolume,
              onChanged: settings.soundEnabled
                  ? (value) => settingsNotifier.setSoundVolume(value)
                  : null,
            ),
            _buildSwitchTile(
              context: context,
              icon: Icons.music_note,
              title: 'Background Music',
              subtitle: 'Music during gameplay',
              value: settings.musicEnabled,
              onChanged: (value) => settingsNotifier.setMusicEnabled(value),
            ),
            _buildSliderTile(
              context: context,
              title: 'Music Volume',
              value: settings.musicVolume,
              onChanged: settings.musicEnabled
                  ? (value) => settingsNotifier.setMusicVolume(value)
                  : null,
            ),
            const SizedBox(height: 24),

            // Gameplay Section
            _buildSection('Gameplay', isDark),
            _buildSwitchTile(
              context: context,
              icon: Icons.vibration,
              title: 'Vibration',
              subtitle:
                  'Tactile haptic feedback on piece drops, line clears, and buttons',
              value: settings.vibrationEnabled,
              onChanged: (value) async {
                await settingsNotifier.setVibrationEnabled(value);
                if (value) {
                  EffectsService().mediumImpact();
                }
              },
            ),
            _buildSwitchTile(
              context: context,
              icon: Icons.lightbulb,
              title: 'Hints',
              subtitle:
                  'Show move suggestions when idle and highlight puzzle targets',
              value: settings.hintsEnabled,
              onChanged: (value) => settingsNotifier.setHintsEnabled(value),
            ),
            _buildSwitchTile(
              context: context,
              icon: Icons.contrast,
              title: 'Color-safe blocks',
              subtitle: 'Higher-contrast palette for color vision',
              value: settings.colorblindHighContrast,
              onChanged: (value) =>
                  settingsNotifier.setColorblindHighContrast(value),
            ),
            _buildActionTile(
              context: context,
              icon: Icons.school,
              title: 'Replay Tutorial',
              subtitle: 'Learn how to play again',
              color: AppColors.primary,
              onTap: () => _showReplayTutorialDialog(context, ref),
            ),
            _buildActionTile(
              context: context,
              icon: Icons.explore,
              title: 'Replay Game Tour',
              subtitle: 'Explore game modes, goals, and features',
              color: AppColors.primary,
              onTap: () => _replayGameTour(context),
            ),
            const SizedBox(height: 24),

            _buildSection('Privacy', isDark),
            _buildActionTile(
              context: context,
              icon: Icons.privacy_tip_outlined,
              title: 'Privacy options',
              subtitle: 'Review ad privacy and consent choices',
              color: AppColors.primary,
              onTap: () => _showPrivacyOptions(context),
            ),
            const SizedBox(height: 24),

            // Visual Section
            _buildSection('Visual', isDark),
            _buildThemeSelector(context, ref, settings.theme),
            _buildSwitchTile(
              context: context,
              icon: Icons.animation,
              title: 'Animations',
              subtitle: 'Enable visual effects',
              value: settings.showAnimations,
              onChanged: (value) =>
                  settingsNotifier.setAnimationsEnabled(value),
            ),
            _buildSwitchTile(
              context: context,
              icon: Icons.bubble_chart,
              title: 'Particles',
              subtitle: 'Particle effects on clears',
              value: settings.showParticles,
              onChanged: (value) => settingsNotifier.setParticlesEnabled(value),
            ),
            const SizedBox(height: 24),

            // Stats Section
            _buildSection('Stats', isDark),
            _buildStatTile(
              context: context,
              icon: Icons.games,
              title: 'Games Played',
              value: '${player.gamesPlayed}',
            ),
            _buildStatTile(
              context: context,
              icon: Icons.score,
              title: 'High Score',
              value: '${player.highScore}',
            ),
            _buildStatTile(
              context: context,
              icon: Icons.clear_all,
              title: 'Lines Cleared',
              value: '${player.totalLinesCleared}',
            ),
            _buildStatTile(
              context: context,
              icon: Icons.local_fire_department,
              title: 'Login Streak',
              value: '${player.currentStreak} days',
            ),
            const SizedBox(height: 12),
            _buildActionTile(
              context: context,
              icon: Icons.emoji_events,
              title: 'Leaderboards',
              subtitle: 'View rankings and compete with AI players',
              color: AppColors.primary,
              onTap: () {
                Navigator.push(
                  context,
                  SlideFromRightRoute(page: const LeaderboardScreen()),
                );
              },
            ),
            const SizedBox(height: 8),
            _buildActionTile(
              context: context,
              icon: Icons.analytics_outlined,
              title: 'Detailed Statistics',
              subtitle: 'View play time, mode records & retention',
              color: AppColors.accentGreen,
              onTap: () {
                Navigator.push(
                  context,
                  SlideFromRightRoute(page: const StatsScreen()),
                );
              },
            ),
            const SizedBox(height: 24),

            // Cloud Save & Account
            _buildSection('Cloud Save & Account', isDark),
            _buildActionTile(
              context: context,
              icon: Icons.cloud_sync_rounded,
              title: 'Account & Cloud Backup',
              subtitle: 'Apple, Google, Facebook & Guest Cloud Sync',
              color: const Color(0xFF0284C7),
              onTap: () {
                Navigator.push(
                  context,
                  SlideFromRightRoute(page: const AuthScreen()),
                );
              },
            ),
            const SizedBox(height: 24),

            // Danger Zone
            _buildSection('Danger Zone', isDark),
            _buildActionTile(
              context: context,
              icon: Icons.refresh,
              title: 'Reset Settings',
              subtitle: 'Restore default settings',
              color: Colors.orange,
              onTap: () => _showResetSettingsDialog(context, ref),
            ),
            const SizedBox(height: 32),

            // Version
            Center(
              child: Text(
                'Block Streak',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.textTertiaryLight,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isDark ? AppColors.primaryLight : AppColors.primary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildPlayerModeCard(
    BuildContext context,
    WidgetRef ref,
    PlayerMode currentMode,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return Material(
      color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
      ),
      child: Column(
        children: [
          _buildPlayerModeOption(
            context: context,
            mode: PlayerMode.singlePlayer,
            currentMode: currentMode,
            onTap: () =>
                settingsNotifier.setPlayerMode(PlayerMode.singlePlayer),
          ),
          Divider(
            height: 1,
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
            indent: 56,
          ),
          _buildPlayerModeOption(
            context: context,
            mode: PlayerMode.twoPlayer,
            currentMode: currentMode,
            onTap: () => settingsNotifier.setPlayerMode(PlayerMode.twoPlayer),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerModeOption({
    required BuildContext context,
    required PlayerMode mode,
    required PlayerMode currentMode,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = mode == currentMode;

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.2)
              : isDark
              ? AppColors.cardDark
              : Colors.grey.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          mode.icon,
          color: isSelected ? AppColors.primary : Colors.grey,
        ),
      ),
      title: Text(
        mode.displayName,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isDark
              ? AppColors.textPrimaryDark
              : AppColors.textPrimaryLight,
        ),
      ),
      subtitle: Text(
        mode.description,
        style: TextStyle(
          fontSize: 12,
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: AppColors.primary)
          : null,
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
        ),
        child: SwitchListTile(
          secondary: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.grey.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: value ? AppColors.primary : Colors.grey),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: isDark
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
          value: value,
          activeThumbColor: AppColors.primary,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildSliderTile({
    required BuildContext context,
    required String title,
    required double value,
    required ValueChanged<double>? onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${(value * 100).toInt()}%',
                style: TextStyle(
                  color: onChanged != null ? AppColors.primary : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            min: 0,
            max: 1,
            divisions: 10,
            activeColor: onChanged != null ? AppColors.primary : Colors.grey,
            inactiveColor: onChanged != null
                ? AppColors.primary.withValues(alpha: 0.3)
                : Colors.grey.withValues(alpha: 0.3),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildThemeSelector(
    BuildContext context,
    WidgetRef ref,
    String currentTheme,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsNotifier = ref.read(settingsProvider.notifier);

    final themes = [
      ('Light', 'light', Icons.wb_sunny),
      ('Dark', 'dark', Icons.nights_stay),
      ('System', 'system', Icons.settings_suggest),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Theme',
            style: TextStyle(
              color: isDark
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: themes.map((theme) {
              final isSelected = theme.$2 == currentTheme;
              return Expanded(
                child: GestureDetector(
                  onTap: () => settingsNotifier.setTheme(theme.$2),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.2)
                          : isDark
                          ? AppColors.cardDark
                          : Colors.grey.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          theme.$3,
                          color: isSelected ? AppColors.primary : Colors.grey,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          theme.$1,
                          style: TextStyle(
                            fontSize: 12,
                            color: isSelected
                                ? AppColors.primary
                                : isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String value,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
        ),
        child: ListTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.grey.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: isDark
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
            ),
          ),
          trailing: Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
        ),
        child: ListTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color),
          ),
          title: Text(
            title,
            style: TextStyle(color: color, fontWeight: FontWeight.w500),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }

  void _showResetSettingsDialog(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark
            ? AppColors.surfaceDark
            : AppColors.surfaceLight,
        title: Text(
          'Reset Settings?',
          style: TextStyle(
            color: isDark
                ? AppColors.textPrimaryDark
                : AppColors.textPrimaryLight,
          ),
        ),
        content: Text(
          'This will restore all settings to their default values. Your game progress will not be affected.',
          style: TextStyle(
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(settingsProvider.notifier).resetToDefaults();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings reset to defaults'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Text('Reset', style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );
  }

  void _showReplayTutorialDialog(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark
            ? AppColors.surfaceDark
            : AppColors.surfaceLight,
        title: Text(
          'Replay Tutorial?',
          style: TextStyle(
            color: isDark
                ? AppColors.textPrimaryDark
                : AppColors.textPrimaryLight,
          ),
        ),
        content: Text(
          'This will take you through the tutorial again. Your game progress will not be affected.',
          style: TextStyle(
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              // Reset tutorial completion flag
              final storage = StorageService();
              await storage.initialize();
              await storage.setTutorialCompleted(false);
              if (!context.mounted) return;
              // Navigate to tutorial
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TutorialScreen()),
              );
            },
            child: const Text(
              'Start Tutorial',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _replayGameTour(BuildContext context) async {
    final storage = StorageService();
    await storage.initialize();
    final saved = await storage.setGameTourCompleted(false);
    if (!context.mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not reset the game tour.')),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GameTourScreen()),
    );
  }

  Future<void> _showPrivacyOptions(BuildContext context) async {
    final shown = await BlockStreakAdManager.instance.showPrivacyOptionsForm();
    if (!context.mounted || shown) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Privacy options are not required or available right now.',
        ),
      ),
    );
  }
}
