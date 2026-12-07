import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/services.dart';

/// Settings state notifier
class SettingsNotifier extends StateNotifier<AppSettings> {
  final StorageService _storage = StorageService();
  bool _isInitialized = false;

  SettingsNotifier() : super(const AppSettings()) {
    _initialize();
  }

  bool get isInitialized => _isInitialized;

  Future<void> _initialize() async {
    await _storage.initialize();
    state = _storage.loadSettings();
    EffectsService().setVibrationEnabled(state.vibrationEnabled);
    _isInitialized = true;
  }

  Future<void> _save() async {
    await _storage.saveSettings(state);
  }

  // Audio settings
  Future<void> setSoundEnabled(bool enabled) async {
    state = state.copyWith(soundEnabled: enabled);
    AudioService().setSoundEnabled(enabled);
    await _save();
  }

  Future<void> setMusicEnabled(bool enabled) async {
    state = state.copyWith(musicEnabled: enabled);
    await AudioService().setMusicEnabled(enabled);
    await _save();
  }

  Future<void> setSoundVolume(double volume) async {
    state = state.copyWith(soundVolume: volume);
    await AudioService().setSoundVolume(volume);
    await _save();
  }

  Future<void> setMusicVolume(double volume) async {
    state = state.copyWith(musicVolume: volume);
    await AudioService().setMusicVolume(volume);
    await _save();
  }

  // Gameplay settings
  Future<void> setVibrationEnabled(bool enabled) async {
    state = state.copyWith(vibrationEnabled: enabled);
    EffectsService().setVibrationEnabled(enabled);
    await _save();
  }

  Future<void> setHintsEnabled(bool enabled) async {
    state = state.copyWith(hintsEnabled: enabled);
    await _save();
  }

  Future<void> setColorblindHighContrast(bool enabled) async {
    state = state.copyWith(colorblindHighContrast: enabled);
    await _save();
  }

  /// Set player mode (Single or Two player)
  Future<void> setPlayerMode(PlayerMode mode) async {
    state = state.copyWith(playerMode: mode);
    await _save();
  }

  /// Toggle between single and two player
  Future<void> togglePlayerMode() async {
    final newMode = state.playerMode == PlayerMode.singlePlayer
        ? PlayerMode.twoPlayer
        : PlayerMode.singlePlayer;
    await setPlayerMode(newMode);
  }

  Future<void> setTutorialCompleted(bool completed) async {
    state = state.copyWith(showTutorial: !completed);
    await _save();
  }

  // Visual settings
  Future<void> setTheme(String theme) async {
    state = state.copyWith(theme: theme);
    await _save();
  }

  Future<void> setAnimationsEnabled(bool enabled) async {
    state = state.copyWith(showAnimations: enabled);
    await _save();
  }

  Future<void> setParticlesEnabled(bool enabled) async {
    state = state.copyWith(showParticles: enabled);
    await _save();
  }

  // Notification settings
  Future<void> setDailyRemindersEnabled(bool enabled, {int? hour}) async {
    state = state.copyWith(
      dailyRemindersEnabled: enabled,
      reminderHour: hour ?? state.reminderHour,
    );
    await _save();
  }

  Future<void> setReminderHour(int hour) async {
    state = state.copyWith(reminderHour: hour, dailyRemindersEnabled: true);
    await _save();
  }

  Future<void> setEventNotificationsEnabled(bool enabled) async {
    state = state.copyWith(eventNotificationsEnabled: enabled);
    await _save();
  }

  /// Reset all settings to defaults
  Future<void> resetToDefaults() async {
    state = const AppSettings();
    final audio = AudioService();
    audio.setSoundEnabled(state.soundEnabled);
    await audio.setMusicEnabled(state.musicEnabled);
    await audio.setSoundVolume(state.soundVolume);
    await audio.setMusicVolume(state.musicVolume);
    EffectsService().setVibrationEnabled(state.vibrationEnabled);
    await _save();
  }
}

/// Provider for app settings
final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((
  ref,
) {
  return SettingsNotifier();
});

/// Provider for sound enabled
final soundEnabledProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).soundEnabled;
});

/// Provider for music enabled
final musicEnabledProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).musicEnabled;
});

/// Provider for player mode
final playerModeProvider = Provider<PlayerMode>((ref) {
  return ref.watch(settingsProvider).playerMode;
});

/// Provider for is two player mode
final isTwoPlayerProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).isTwoPlayerMode;
});

/// Provider for theme
final themeProvider = Provider<String>((ref) {
  return ref.watch(settingsProvider).theme;
});

/// Provider for hints enabled
final hintsEnabledProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).hintsEnabled;
});

/// Provider for vibration enabled
final vibrationEnabledProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).vibrationEnabled;
});
