import 'dart:developer' as developer;

import 'package:package_info_plus/package_info_plus.dart';

import 'storage_service.dart';

/// Result of [AppUpdateService.checkAndMigrate].
enum AppUpdateKind {
  /// Fresh install (no prior local version and no meaningful user data).
  firstInstall,

  /// Same version as last launch.
  unchanged,

  /// Binary/version upgraded; migrations may have run.
  upgraded,

  /// Had user data but no stored version (pre-tracking install).
  legacyUpgrade,
}

class AppUpdateResult {
  const AppUpdateResult({
    required this.kind,
    this.previousVersion,
    this.currentVersion,
    this.clearedContinueGame = false,
    this.clearedContinuePuzzle = false,
  });

  final AppUpdateKind kind;
  final String? previousVersion;
  final String? currentVersion;
  final bool clearedContinueGame;
  final bool clearedContinuePuzzle;

  bool get didUpgrade =>
      kind == AppUpdateKind.upgraded || kind == AppUpdateKind.legacyUpgrade;
}

/// Detects app upgrades and runs safe local-data migrations.
///
/// Store/APK updates already replace the binary and bundled assets. SharedPreferences
/// and other local files persist across upgrades — this service keeps that data
/// compatible with the new code without wiping scores/settings/unlocks.
class AppUpdateService {
  AppUpdateService({StorageService? storage})
    : _storage = storage ?? StorageService();

  final StorageService _storage;

  /// Keys that indicate a returning player (preserve these on upgrade).
  static const _progressHintKeys = [
    StorageKeys.playerProfile,
    StorageKeys.appSettings,
    StorageKeys.tutorialCompleted,
    StorageKeys.puzzleHighestLevel,
    StorageKeys.puzzleStars,
    StorageKeys.powerUpInventory,
    StorageKeys.gameHistory,
    StorageKeys.adEconomy,
  ];

  /// Call once early in startup (after [StorageService.initialize]).
  Future<AppUpdateResult> checkAndMigrate() async {
    await _storage.initialize();

    final info = await PackageInfo.fromPlatform();
    final current = _formatVersion(info.version, info.buildNumber);
    final previous = _storage.loadString(StorageKeys.installedAppVersion);

    if (previous == current) {
      return AppUpdateResult(
        kind: AppUpdateKind.unchanged,
        previousVersion: previous,
        currentVersion: current,
      );
    }

    if (previous == null) {
      final hasProgress = _hasProgressData();
      final sanitize = await _sanitizeSessionCaches();
      await _storage.saveString(StorageKeys.installedAppVersion, current);

      final kind = hasProgress
          ? AppUpdateKind.legacyUpgrade
          : AppUpdateKind.firstInstall;
      developer.log(
        'AppUpdateService: $kind → $current '
        '(clearedGame=${sanitize.clearedGame}, clearedPuzzle=${sanitize.clearedPuzzle})',
      );
      return AppUpdateResult(
        kind: kind,
        previousVersion: null,
        currentVersion: current,
        clearedContinueGame: sanitize.clearedGame,
        clearedContinuePuzzle: sanitize.clearedPuzzle,
      );
    }

    // Known upgrade path: migrate then record new version.
    final sanitize = await _runMigrations(from: previous, to: current);
    await _storage.saveString(StorageKeys.installedAppVersion, current);

    developer.log(
      'AppUpdateService: upgraded $previous → $current '
      '(clearedGame=${sanitize.clearedGame}, clearedPuzzle=${sanitize.clearedPuzzle})',
    );

    return AppUpdateResult(
      kind: AppUpdateKind.upgraded,
      previousVersion: previous,
      currentVersion: current,
      clearedContinueGame: sanitize.clearedGame,
      clearedContinuePuzzle: sanitize.clearedPuzzle,
    );
  }

  static String _formatVersion(String version, String buildNumber) =>
      '$version+$buildNumber';

  bool _hasProgressData() {
    for (final key in _progressHintKeys) {
      if (_storage.hasKey(key)) return true;
    }
    return false;
  }

  /// Version-specific hooks. Prefer migrate over wipe.
  Future<_SanitizeResult> _runMigrations({
    required String from,
    required String to,
  }) async {
    // Session caches (in-progress continue / puzzle) are the only data that
    // commonly breaks across schema changes. Scores and settings stay intact.
    return _sanitizeSessionCaches();
  }

  /// Drop continue-game / puzzle saves that cannot be decoded by current code.
  Future<_SanitizeResult> _sanitizeSessionCaches() async {
    var clearedGame = false;
    var clearedPuzzle = false;

    if (_storage.hasKey(StorageKeys.currentGame)) {
      if (!_isValidContinueGame(_storage.loadJson(StorageKeys.currentGame))) {
        await _storage.remove(StorageKeys.currentGame);
        clearedGame = true;
      }
    }

    if (_storage.hasKey(StorageKeys.currentPuzzle)) {
      if (!_isValidContinuePuzzle(
        _storage.loadJson(StorageKeys.currentPuzzle),
      )) {
        await _storage.remove(StorageKeys.currentPuzzle);
        clearedPuzzle = true;
      }
    }

    return _SanitizeResult(
      clearedGame: clearedGame,
      clearedPuzzle: clearedPuzzle,
    );
  }

  /// Structural check aligned with [GameNotifier.loadSavedGame].
  bool _isValidContinueGame(Map<String, dynamic>? data) {
    if (data == null) return false;
    final modeId = data['modeId'];
    if (modeId is! String || modeId.isEmpty) return false;
    final grid = data['grid'];
    if (grid is! List) return false;
    final pieces = data['availablePieces'];
    if (pieces != null && pieces is! List) return false;
    return true;
  }

  /// Structural check aligned with [PuzzleLevelState.fromJson].
  bool _isValidContinuePuzzle(Map<String, dynamic>? data) {
    if (data == null) return false;
    final level = data['level'];
    if (level is! Map) return false;
    final blocks = data['blocks'];
    if (blocks is! List) return false;
    final pattern = data['pattern'];
    if (pattern is! Map || pattern['cells'] is! List) return false;
    return true;
  }
}

class _SanitizeResult {
  const _SanitizeResult({
    required this.clearedGame,
    required this.clearedPuzzle,
  });

  final bool clearedGame;
  final bool clearedPuzzle;
}
