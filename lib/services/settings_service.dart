import 'package:flutter/foundation.dart';
import '../models/models.dart';
import 'audio_service.dart';
import 'effects_service.dart';
import 'storage_service.dart';

/// Manages application settings including 1P/2P mode
class SettingsService extends ChangeNotifier {
  static final SettingsService _instance = SettingsService._internal();
  factory SettingsService() => _instance;
  SettingsService._internal();

  final StorageService _storage = StorageService();

  AppSettings _settings = const AppSettings();
  bool _isLoaded = false;

  // Getters
  AppSettings get settings => _settings;
  bool get isLoaded => _isLoaded;

  // Audio settings
  bool get soundEnabled => _settings.soundEnabled;
  bool get musicEnabled => _settings.musicEnabled;
  double get soundVolume => _settings.soundVolume;
  double get musicVolume => _settings.musicVolume;

  // Gameplay settings
  bool get vibrationEnabled => _settings.vibrationEnabled;
  bool get hintsEnabled => _settings.hintsEnabled;
  PlayerMode get playerMode => _settings.playerMode;
  bool get isTwoPlayerMode => _settings.isTwoPlayerMode;
  bool get showTutorial => _settings.showTutorial;

  // Visual settings
  String get theme => _settings.theme;
  bool get showAnimations => _settings.showAnimations;
  bool get showParticles => _settings.showParticles;

  // Notification settings
  bool get dailyRemindersEnabled => _settings.dailyRemindersEnabled;
  int? get reminderHour => _settings.reminderHour;
  bool get eventNotificationsEnabled => _settings.eventNotificationsEnabled;

  /// Initialize and load settings from storage
  Future<void> initialize() async {
    if (_isLoaded) return;

    await _storage.initialize();
    _settings = _storage.loadSettings();
    EffectsService().setVibrationEnabled(_settings.vibrationEnabled);
    _isLoaded = true;
    notifyListeners();
  }

  /// Save current settings to storage
  Future<void> _save() async {
    await _storage.saveSettings(_settings);
    notifyListeners();
  }

  // ==================== AUDIO SETTINGS ====================

  /// Toggle sound effects
  Future<void> setSoundEnabled(bool enabled) async {
    _settings = _settings.copyWith(soundEnabled: enabled);
    AudioService().setSoundEnabled(enabled);
    await _save();
  }

  /// Toggle background music
  Future<void> setMusicEnabled(bool enabled) async {
    _settings = _settings.copyWith(musicEnabled: enabled);
    await AudioService().setMusicEnabled(enabled);
    await _save();
  }

  /// Set sound effects volume
  Future<void> setSoundVolume(double volume) async {
    _settings = _settings.copyWith(soundVolume: volume);
    await AudioService().setSoundVolume(volume);
    await _save();
  }

  /// Set music volume
  Future<void> setMusicVolume(double volume) async {
    _settings = _settings.copyWith(musicVolume: volume);
    await AudioService().setMusicVolume(volume);
    await _save();
  }

  // ==================== GAMEPLAY SETTINGS ====================

  /// Toggle vibration
  Future<void> setVibrationEnabled(bool enabled) async {
    _settings = _settings.copyWith(vibrationEnabled: enabled);
    EffectsService().setVibrationEnabled(enabled);
    await _save();
  }

  /// Toggle hints
  Future<void> setHintsEnabled(bool enabled) async {
    _settings = _settings.copyWith(hintsEnabled: enabled);
    await _save();
  }

  /// Set player mode (Single or Two player)
  Future<void> setPlayerMode(PlayerMode mode) async {
    _settings = _settings.copyWith(playerMode: mode);
    await _save();
  }

  /// Toggle between single and two player mode
  Future<void> togglePlayerMode() async {
    final newMode = _settings.playerMode == PlayerMode.singlePlayer
        ? PlayerMode.twoPlayer
        : PlayerMode.singlePlayer;
    await setPlayerMode(newMode);
  }

  /// Mark tutorial as completed
  Future<void> setTutorialCompleted(bool completed) async {
    _settings = _settings.copyWith(showTutorial: !completed);
    await _save();
  }

  // ==================== VISUAL SETTINGS ====================

  /// Set theme (light/dark/system)
  Future<void> setTheme(String theme) async {
    _settings = _settings.copyWith(theme: theme);
    await _save();
  }

  /// Toggle animations
  Future<void> setAnimationsEnabled(bool enabled) async {
    _settings = _settings.copyWith(showAnimations: enabled);
    await _save();
  }

  /// Toggle particles
  Future<void> setParticlesEnabled(bool enabled) async {
    _settings = _settings.copyWith(showParticles: enabled);
    await _save();
  }

  // ==================== NOTIFICATION SETTINGS ====================

  /// Toggle daily reminders
  Future<void> setDailyRemindersEnabled(bool enabled, {int? hour}) async {
    _settings = _settings.copyWith(
      dailyRemindersEnabled: enabled,
      reminderHour: hour ?? _settings.reminderHour,
    );
    await _save();
  }

  /// Set reminder time
  Future<void> setReminderHour(int hour) async {
    _settings = _settings.copyWith(
      reminderHour: hour,
      dailyRemindersEnabled: true,
    );
    await _save();
  }

  /// Toggle event notifications
  Future<void> setEventNotificationsEnabled(bool enabled) async {
    _settings = _settings.copyWith(eventNotificationsEnabled: enabled);
    await _save();
  }

  // ==================== RESET ====================

  /// Reset all settings to defaults
  Future<void> resetToDefaults() async {
    _settings = const AppSettings();
    await _save();
    final audio = AudioService();
    audio.setSoundEnabled(_settings.soundEnabled);
    await audio.setMusicEnabled(_settings.musicEnabled);
    await audio.setSoundVolume(_settings.soundVolume);
    await audio.setMusicVolume(_settings.musicVolume);
    EffectsService().setVibrationEnabled(_settings.vibrationEnabled);
  }
}
