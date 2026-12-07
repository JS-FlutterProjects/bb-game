import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

/// Keys for SharedPreferences storage
class StorageKeys {
  // Player data
  static const String playerProfile = 'bb_player_profile';
  static const String appSettings = 'bb_app_settings';

  // Daily systems
  static const String lastLoginDate = 'bb_last_login_date';
  static const String dailyChallenge = 'bb_daily_challenge';
  static const String dailyRewardsClaimed = 'bb_daily_rewards_claimed';
  static const String loginStreak = 'bb_login_streak';

  // Game state — two independent slots (career vs daily challenge)
  static const String currentGame = 'bb_current_game';
  static const String challengeGame = 'bb_challenge_game';
  static const String gameHistory = 'bb_game_history';
  static const String currentPuzzle = 'bb_current_puzzle';

  // Tutorial
  static const String tutorialCompleted = 'bb_tutorial_completed';
  static const String gameTourCompleted = 'bb_game_tour_completed';
  static const String gameTourPending = 'bb_game_tour_pending';
  static const String gameplayCoachMarksSeen = 'bb_gameplay_coach_marks_seen';

  // Puzzle mode progress
  static const String puzzleHighestLevel = 'bb_puzzle_highest_level';
  static const String puzzleStars = 'bb_puzzle_stars';

  // Power-ups inventory
  static const String powerUpInventory = 'bb_power_up_inventory';
  static const String milestoneLevels = 'bb_milestone_levels_v1';

  // Two player mode
  static const String twoPlayerHistory = 'bb_two_player_history';

  // Daily challenge tracking
  static const String dailyChallengeLastDate = 'bb_daily_challenge_last_date';
  static const String dailyChallengeCompleted = 'bb_daily_challenge_completed';
  static const String dailyChallengeCurrent = 'bb_daily_challenge_current';
  static const String weeklyChallenges = 'bb_weekly_challenges';

  /// Ad economy, session caps, ad-free window (local only).
  static const String adEconomy = 'bs_ad_economy_v1';

  /// yyyy-MM-dd when daily login bonus sheet was last shown/claimed.
  static const String dailyLoginBonusDay = 'bs_daily_login_bonus_day';

  /// yyyy-MM-dd when the gift icon daily reward was claimed.
  static const String dailyGiftClaimDay = 'bs_daily_gift_claim_day';

  /// Per-player schedule and acknowledgement state for review invitations.
  static const String reviewPromptState = 'bs_review_prompt_state_v1';

  /// Last successfully launched app version (`version+buildNumber`).
  static const String installedAppVersion = 'bs_installed_app_version';

  // Auth & Cloud Save
  static const String authUser = 'bb_auth_user';
  static const String cloudBackup = 'bb_cloud_backup';

  // Saga Level Progression
  static const String sagaProgress = 'bb_saga_progress';
  static const String sagaHighestChapter = 'bb_saga_highest_chapter';
  static const String sagaHighestLevel = 'bb_saga_highest_level';
  static const String sagaLevelStars = 'bb_saga_level_stars';

  // Private constructor to prevent instantiation
  StorageKeys._();
}

/// Handles all local storage operations using SharedPreferences
class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  SharedPreferences? _prefs;

  /// Initialize the storage service
  Future<void> initialize() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// Ensure initialized
  SharedPreferences get _ensurePrefs {
    if (_prefs == null) {
      throw StateError(
        'StorageService not initialized. Call initialize() first.',
      );
    }
    return _prefs!;
  }

  // ==================== PLAYER PROFILE ====================

  /// Save player profile
  Future<bool> savePlayerProfile(PlayerProfile profile) async {
    final json = jsonEncode(profile.toJson());
    return await _ensurePrefs.setString(StorageKeys.playerProfile, json);
  }

  /// Load player profile
  PlayerProfile? loadPlayerProfile() {
    final json = _ensurePrefs.getString(StorageKeys.playerProfile);
    if (json == null) return null;

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return PlayerProfile.fromJson(map);
    } catch (e) {
      return null;
    }
  }

  /// Create or reset player profile
  Future<PlayerProfile> createNewPlayerProfile() async {
    final profile = PlayerProfile(
      level: 0,
      xp: 0,
      coins: 100,
      unlockedSkins: const ['default'],
      unlockedBackgrounds: const ['classic'],
      achievements: AchievementTemplates.createFresh(),
    );
    await savePlayerProfile(profile);
    return profile;
  }

  // ==================== APP SETTINGS ====================

  /// Save app settings
  Future<bool> saveSettings(AppSettings settings) async {
    final json = jsonEncode(settings.toJson());
    return await _ensurePrefs.setString(StorageKeys.appSettings, json);
  }

  /// Load app settings
  AppSettings loadSettings() {
    final json = _ensurePrefs.getString(StorageKeys.appSettings);
    if (json == null) return const AppSettings();

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return AppSettings.fromJson(map);
    } catch (e) {
      return const AppSettings();
    }
  }

  // ==================== AD ECONOMY (LOCAL) ====================

  static final StreamController<AdEconomy> _adEconomyController =
      StreamController<AdEconomy>.broadcast();
  static Stream<AdEconomy> get adEconomyStream => _adEconomyController.stream;

  AdEconomy loadAdEconomy() {
    final raw = _ensurePrefs.getString(StorageKeys.adEconomy);
    final decoded = AdEconomy.decode(raw);
    final now = DateTime.now();
    if (decoded.lastResetDay != AdEconomy.dayKey(now)) {
      final rolled = decoded.forToday(now);
      _ensurePrefs.setString(StorageKeys.adEconomy, rolled.encode());
      _adEconomyController.add(rolled);
      return rolled;
    }
    return decoded;
  }

  Future<void> saveAdEconomy(AdEconomy economy) async {
    await _ensurePrefs.setString(StorageKeys.adEconomy, economy.encode());
    _adEconomyController.add(economy);
  }

  Future<void> appendSessionSeconds(int deltaSeconds) async {
    if (deltaSeconds <= 0) return;
    await initialize();
    var e = loadAdEconomy();
    e = e.copyWith(sessionSecondsToday: e.sessionSecondsToday + deltaSeconds);
    await saveAdEconomy(e);
  }

  String? getDailyLoginBonusDay() {
    return _ensurePrefs.getString(StorageKeys.dailyLoginBonusDay);
  }

  Future<bool> setDailyGiftClaimDay(String dayKey) async {
    return await _ensurePrefs.setString(StorageKeys.dailyGiftClaimDay, dayKey);
  }

  String? getDailyGiftClaimDay() {
    return _ensurePrefs.getString(StorageKeys.dailyGiftClaimDay);
  }

  Future<void> setDailyLoginBonusDay(String day) async {
    await _ensurePrefs.setString(StorageKeys.dailyLoginBonusDay, day);
  }

  // ==================== DAILY SYSTEMS ====================

  /// Get last login date
  DateTime? getLastLoginDate() {
    final iso = _ensurePrefs.getString(StorageKeys.lastLoginDate);
    if (iso == null) return null;
    return DateTime.tryParse(iso);
  }

  /// Set last login date
  Future<bool> setLastLoginDate(DateTime date) async {
    return await _ensurePrefs.setString(
      StorageKeys.lastLoginDate,
      date.toIso8601String(),
    );
  }

  /// Get login streak
  int getLoginStreak() {
    return _ensurePrefs.getInt(StorageKeys.loginStreak) ?? 0;
  }

  /// Set login streak
  Future<bool> setLoginStreak(int streak) async {
    return await _ensurePrefs.setInt(StorageKeys.loginStreak, streak);
  }

  /// Get claimed daily rewards for current period
  Map<String, dynamic> getDailyRewardsClaimed() {
    final json = _ensurePrefs.getString(StorageKeys.dailyRewardsClaimed);
    if (json == null) return {};

    try {
      return jsonDecode(json) as Map<String, dynamic>;
    } catch (e) {
      return {};
    }
  }

  /// Save claimed daily rewards
  Future<bool> saveDailyRewardsClaimed(Map<String, dynamic> data) async {
    final json = jsonEncode(data);
    return await _ensurePrefs.setString(StorageKeys.dailyRewardsClaimed, json);
  }

  // ==================== TUTORIAL ====================

  /// Check if tutorial has been completed
  bool isTutorialCompleted() {
    return _ensurePrefs.getBool(StorageKeys.tutorialCompleted) ?? false;
  }

  /// Mark tutorial as completed
  Future<bool> setTutorialCompleted(bool completed) async {
    return await _ensurePrefs.setBool(StorageKeys.tutorialCompleted, completed);
  }

  bool hasCompletedGameTour() {
    return _ensurePrefs.getBool(StorageKeys.gameTourCompleted) ?? false;
  }

  Future<bool> setGameTourCompleted(bool completed) async {
    return await _ensurePrefs.setBool(StorageKeys.gameTourCompleted, completed);
  }

  bool isGameTourPending() {
    return _ensurePrefs.getBool(StorageKeys.gameTourPending) ?? false;
  }

  Future<bool> setGameTourPending(bool pending) async {
    return await _ensurePrefs.setBool(StorageKeys.gameTourPending, pending);
  }

  bool hasSeenGameplayCoachMark(String modeId) {
    final seenModes =
        _ensurePrefs.getStringList(StorageKeys.gameplayCoachMarksSeen) ?? [];
    return seenModes.contains(modeId);
  }

  Future<bool> setGameplayCoachMarkSeen(String modeId) async {
    final seenModes =
        _ensurePrefs.getStringList(StorageKeys.gameplayCoachMarksSeen) ?? [];
    if (seenModes.contains(modeId)) return true;
    return await _ensurePrefs.setStringList(
      StorageKeys.gameplayCoachMarksSeen,
      [...seenModes, modeId],
    );
  }

  // ==================== POWER-UPS ====================

  static const Map<String, int> defaultPowerUpInventory = {
    'hammer': 3,
    'clearRow': 2,
    'clearCol': 2,
    'shuffle': 2,
    'bomb': 3,
    'lightning': 2,
  };

  /// Get power-up inventory
  Map<String, int> getPowerUpInventory() {
    final json = _ensurePrefs.getString(StorageKeys.powerUpInventory);
    if (json == null) {
      return Map<String, int>.from(defaultPowerUpInventory);
    }

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final result = Map<String, int>.from(defaultPowerUpInventory);
      for (final entry in map.entries) {
        if (entry.value is int) {
          result[entry.key] = entry.value as int;
        }
      }
      return result;
    } catch (e) {
      return Map<String, int>.from(defaultPowerUpInventory);
    }
  }

  /// Save power-up inventory
  Future<bool> savePowerUpInventory(Map<String, int> inventory) async {
    final json = jsonEncode(inventory);
    return await _ensurePrefs.setString(StorageKeys.powerUpInventory, json);
  }

  /// Add power-ups to inventory
  Future<bool> addPowerUps(String type, int amount) async {
    final inventory = getPowerUpInventory();
    inventory[type] = (inventory[type] ?? 0) + amount;
    return await savePowerUpInventory(inventory);
  }

  /// Add a single power-up to inventory (alias)
  Future<bool> addPowerUp(String type, int amount) async {
    return addPowerUps(type, amount);
  }

  /// Consume a power-up
  Future<bool> consumePowerUp(String type) async {
    final inventory = getPowerUpInventory();
    final current = inventory[type] ?? 0;
    if (current <= 0) return false;

    inventory[type] = current - 1;
    return await savePowerUpInventory(inventory);
  }

  Set<int> getMilestoneLevels() {
    final stored = _ensurePrefs.getStringList(StorageKeys.milestoneLevels);
    if (stored == null) return <int>{};
    return stored.map(int.tryParse).whereType<int>().toSet();
  }

  Future<bool> markMilestoneLevel(int level) async {
    if (level < 0) {
      throw ArgumentError.value(level, 'level', 'Must not be negative.');
    }
    final levels = getMilestoneLevels()..add(level);
    final sorted = levels.toList()..sort();
    return _ensurePrefs.setStringList(
      StorageKeys.milestoneLevels,
      sorted.map((level) => level.toString()).toList(growable: false),
    );
  }

  // ==================== TWO PLAYER MODE ====================

  /// Load two player game history
  List<Map<String, dynamic>> loadTwoPlayerHistory() {
    final json = _ensurePrefs.getString(StorageKeys.twoPlayerHistory);
    if (json == null) return [];

    try {
      final list = jsonDecode(json) as List<dynamic>;
      return list.map((e) => e as Map<String, dynamic>).toList();
    } catch (e) {
      return [];
    }
  }

  /// Save two player game history
  Future<bool> saveTwoPlayerHistory(List<Map<String, dynamic>> history) async {
    final json = jsonEncode(history);
    return await _ensurePrefs.setString(StorageKeys.twoPlayerHistory, json);
  }

  // ==================== DAILY CHALLENGES ====================

  /// Get last daily challenge date
  DateTime? getDailyChallengeLastDate() {
    final iso = _ensurePrefs.getString(StorageKeys.dailyChallengeLastDate);
    if (iso == null) return null;
    return DateTime.tryParse(iso);
  }

  /// Set last daily challenge date
  Future<bool> setDailyChallengeLastDate(DateTime date) async {
    return await _ensurePrefs.setString(
      StorageKeys.dailyChallengeLastDate,
      date.toIso8601String(),
    );
  }

  /// Check if daily challenge is completed today
  bool isDailyChallengeCompleted() {
    final completed =
        _ensurePrefs.getBool(StorageKeys.dailyChallengeCompleted) ?? false;
    final lastDate = getDailyChallengeLastDate();

    if (lastDate == null) return false;

    final today = DateTime.now();
    return completed &&
        lastDate.year == today.year &&
        lastDate.month == today.month &&
        lastDate.day == today.day;
  }

  /// Set daily challenge completion status
  Future<bool> setDailyChallengeCompleted(bool completed) async {
    return await _ensurePrefs.setBool(
      StorageKeys.dailyChallengeCompleted,
      completed,
    );
  }

  /// Get weekly challenges progress
  Map<String, dynamic> getWeeklyChallenges() {
    final json = _ensurePrefs.getString(StorageKeys.weeklyChallenges);
    if (json == null) return {};

    try {
      return jsonDecode(json) as Map<String, dynamic>;
    } catch (e) {
      return {};
    }
  }

  /// Save weekly challenges progress
  Future<bool> saveWeeklyChallenges(Map<String, dynamic> data) async {
    final json = jsonEncode(data);
    return await _ensurePrefs.setString(StorageKeys.weeklyChallenges, json);
  }

  // ==================== GENERIC STORAGE ====================

  /// Save any JSON-serializable object
  Future<bool> saveJson(String key, Map<String, dynamic> data) async {
    final json = jsonEncode(data);
    return await _ensurePrefs.setString(key, json);
  }

  /// Load any JSON object
  Map<String, dynamic>? loadJson(String key) {
    final json = _ensurePrefs.getString(key);
    if (json == null) return null;

    try {
      return jsonDecode(json) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Save a string value
  Future<bool> saveString(String key, String value) async {
    return await _ensurePrefs.setString(key, value);
  }

  /// Load a string value
  String? loadString(String key) {
    return _ensurePrefs.getString(key);
  }

  /// Save an integer value
  Future<bool> saveInt(String key, int value) async {
    return await _ensurePrefs.setInt(key, value);
  }

  /// Load an integer value
  int? loadInt(String key) {
    return _ensurePrefs.getInt(key);
  }

  /// Save a boolean value
  Future<bool> saveBool(String key, bool value) async {
    return await _ensurePrefs.setBool(key, value);
  }

  /// Load a boolean value
  bool? loadBool(String key) {
    return _ensurePrefs.getBool(key);
  }

  /// Save a double value
  Future<bool> saveDouble(String key, double value) async {
    return await _ensurePrefs.setDouble(key, value);
  }

  /// Load a double value
  double? loadDouble(String key) {
    return _ensurePrefs.getDouble(key);
  }

  /// Remove a key
  Future<bool> remove(String key) async {
    return await _ensurePrefs.remove(key);
  }

  /// Clear all data (use with caution!)
  Future<bool> clearAll() async {
    return await _ensurePrefs.clear();
  }

  /// Check if a key exists
  bool hasKey(String key) {
    return _ensurePrefs.containsKey(key);
  }

  /// Get all keys
  Set<String> getAllKeys() {
    return _ensurePrefs.getKeys();
  }
}
