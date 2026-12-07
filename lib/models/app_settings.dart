import 'game_mode.dart';

/// Application settings stored locally
class AppSettings {
  // Audio settings
  final bool soundEnabled;
  final bool musicEnabled;
  final double soundVolume; // 0.0 to 1.0
  final double musicVolume; // 0.0 to 1.0

  // Gameplay settings
  final bool vibrationEnabled;
  final bool hintsEnabled;
  final PlayerMode playerMode; // Single or Two player
  final bool showTutorial;

  // Visual settings
  final String theme; // 'light', 'dark', 'system'
  final bool showAnimations;
  final bool showParticles;

  // Notification settings
  final bool dailyRemindersEnabled;
  final int? reminderHour; // 0-23, null if disabled
  final bool eventNotificationsEnabled;

  // Privacy / accessibility
  final bool analyticsEnabled;
  final bool colorblindHighContrast;

  const AppSettings({
    this.soundEnabled = true,
    this.musicEnabled = true,
    this.soundVolume = 0.8,
    this.musicVolume = 0.5,
    this.vibrationEnabled = true,
    this.hintsEnabled = true,
    this.playerMode = PlayerMode.singlePlayer,
    this.showTutorial = true,
    this.theme = 'dark',
    this.showAnimations = false,
    this.showParticles = false,
    this.dailyRemindersEnabled = false,
    this.reminderHour,
    this.eventNotificationsEnabled = true,
    this.analyticsEnabled = true,
    this.colorblindHighContrast = false,
  });

  /// Get theme mode for Flutter
  String get effectiveTheme {
    if (theme == 'system') return 'system';
    return theme;
  }

  /// Check if player is in two-player mode
  bool get isTwoPlayerMode => playerMode == PlayerMode.twoPlayer;

  Map<String, dynamic> toJson() => {
    'soundEnabled': soundEnabled,
    'musicEnabled': musicEnabled,
    'soundVolume': soundVolume,
    'musicVolume': musicVolume,
    'vibrationEnabled': vibrationEnabled,
    'hintsEnabled': hintsEnabled,
    'playerMode': playerMode.name,
    'showTutorial': showTutorial,
    'theme': theme,
    'showAnimations': showAnimations,
    'showParticles': showParticles,
    'dailyRemindersEnabled': dailyRemindersEnabled,
    'reminderHour': reminderHour,
    'eventNotificationsEnabled': eventNotificationsEnabled,
    'analyticsEnabled': analyticsEnabled,
    'colorblindHighContrast': colorblindHighContrast,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      soundEnabled: json['soundEnabled'] ?? true,
      musicEnabled: json['musicEnabled'] ?? true,
      soundVolume: json['soundVolume']?.toDouble() ?? 0.8,
      musicVolume: json['musicVolume']?.toDouble() ?? 0.5,
      vibrationEnabled: json['vibrationEnabled'] ?? true,
      hintsEnabled: json['hintsEnabled'] ?? true,
      playerMode: PlayerMode.values.firstWhere(
        (e) => e.name == json['playerMode'],
        orElse: () => PlayerMode.singlePlayer,
      ),
      showTutorial: json['showTutorial'] ?? true,
      theme: json['theme'] ?? 'dark',
      showAnimations: json['showAnimations'] ?? false,
      showParticles: json['showParticles'] ?? false,
      dailyRemindersEnabled: json['dailyRemindersEnabled'] ?? false,
      reminderHour: json['reminderHour'],
      eventNotificationsEnabled: json['eventNotificationsEnabled'] ?? true,
      analyticsEnabled: json['analyticsEnabled'] ?? true,
      colorblindHighContrast: json['colorblindHighContrast'] ?? false,
    );
  }

  AppSettings copyWith({
    bool? soundEnabled,
    bool? musicEnabled,
    double? soundVolume,
    double? musicVolume,
    bool? vibrationEnabled,
    bool? hintsEnabled,
    PlayerMode? playerMode,
    bool? showTutorial,
    String? theme,
    bool? showAnimations,
    bool? showParticles,
    bool? dailyRemindersEnabled,
    int? reminderHour,
    bool? eventNotificationsEnabled,
    bool? analyticsEnabled,
    bool? colorblindHighContrast,
  }) {
    return AppSettings(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      musicEnabled: musicEnabled ?? this.musicEnabled,
      soundVolume: soundVolume ?? this.soundVolume,
      musicVolume: musicVolume ?? this.musicVolume,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      hintsEnabled: hintsEnabled ?? this.hintsEnabled,
      playerMode: playerMode ?? this.playerMode,
      showTutorial: showTutorial ?? this.showTutorial,
      theme: theme ?? this.theme,
      showAnimations: showAnimations ?? this.showAnimations,
      showParticles: showParticles ?? this.showParticles,
      dailyRemindersEnabled:
          dailyRemindersEnabled ?? this.dailyRemindersEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      eventNotificationsEnabled:
          eventNotificationsEnabled ?? this.eventNotificationsEnabled,
      analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
      colorblindHighContrast:
          colorblindHighContrast ?? this.colorblindHighContrast,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings &&
          runtimeType == other.runtimeType &&
          soundEnabled == other.soundEnabled &&
          musicEnabled == other.musicEnabled &&
          soundVolume == other.soundVolume &&
          musicVolume == other.musicVolume &&
          vibrationEnabled == other.vibrationEnabled &&
          hintsEnabled == other.hintsEnabled &&
          playerMode == other.playerMode &&
          showTutorial == other.showTutorial &&
          theme == other.theme &&
          showAnimations == other.showAnimations &&
          showParticles == other.showParticles &&
          dailyRemindersEnabled == other.dailyRemindersEnabled &&
          reminderHour == other.reminderHour &&
          eventNotificationsEnabled == other.eventNotificationsEnabled &&
          analyticsEnabled == other.analyticsEnabled &&
          colorblindHighContrast == other.colorblindHighContrast;

  @override
  int get hashCode => Object.hash(
    soundEnabled,
    musicEnabled,
    soundVolume,
    musicVolume,
    vibrationEnabled,
    hintsEnabled,
    playerMode,
    showTutorial,
    theme,
    showAnimations,
    showParticles,
    dailyRemindersEnabled,
    reminderHour,
    eventNotificationsEnabled,
    analyticsEnabled,
    colorblindHighContrast,
  );
}
