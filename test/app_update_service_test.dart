import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/services/app_update_service.dart';
import 'package:block_streak/services/storage_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Block Streak',
      packageName: 'com.jstudio.block_streak',
      version: '3.0.0',
      buildNumber: '30',
      buildSignature: '',
    );
    final storage = StorageService();
    await storage.initialize();
    await storage.clearAll();
  });

  test('first install records version and leaves empty caches alone', () async {
    final result = await AppUpdateService().checkAndMigrate();

    expect(result.kind, AppUpdateKind.firstInstall);
    expect(result.currentVersion, '3.0.0+30');
    expect(result.clearedContinueGame, isFalse);

    final storage = StorageService();
    expect(storage.loadString(StorageKeys.installedAppVersion), '3.0.0+30');
  });

  test('unchanged version skips migration', () async {
    final storage = StorageService();
    await storage.saveString(StorageKeys.installedAppVersion, '3.0.0+30');

    final result = await AppUpdateService().checkAndMigrate();

    expect(result.kind, AppUpdateKind.unchanged);
    expect(result.clearedContinueGame, isFalse);
  });

  test('upgrade clears corrupt continue-game but keeps profile', () async {
    final storage = StorageService();
    await storage.saveString(StorageKeys.installedAppVersion, '2.9.0+29');
    await storage.saveString(StorageKeys.playerProfile, '{"level":2}');
    await storage.saveJson(StorageKeys.currentGame, {'broken': true});

    final result = await AppUpdateService().checkAndMigrate();

    expect(result.kind, AppUpdateKind.upgraded);
    expect(result.previousVersion, '2.9.0+29');
    expect(result.currentVersion, '3.0.0+30');
    expect(result.clearedContinueGame, isTrue);
    expect(storage.hasKey(StorageKeys.playerProfile), isTrue);
    expect(storage.hasKey(StorageKeys.currentGame), isFalse);
    expect(storage.loadString(StorageKeys.installedAppVersion), '3.0.0+30');
  });

  test('upgrade keeps valid continue-game save', () async {
    final storage = StorageService();
    await storage.saveString(StorageKeys.installedAppVersion, '2.9.0+29');
    await storage.saveJson(StorageKeys.currentGame, {
      'modeId': 'classic',
      'grid': [
        [null, 1],
        [2, null],
      ],
      'availablePieces': [null, null, null],
      'score': 40,
    });

    final result = await AppUpdateService().checkAndMigrate();

    expect(result.kind, AppUpdateKind.upgraded);
    expect(result.clearedContinueGame, isFalse);
    expect(storage.hasKey(StorageKeys.currentGame), isTrue);
  });

  test(
    'upgrade clears legacy puzzle saves without a picture pattern',
    () async {
      final storage = StorageService();
      await storage.saveString(StorageKeys.installedAppVersion, '2.9.0+29');
      await storage.saveJson(StorageKeys.currentPuzzle, {
        'level': {'levelNumber': 1},
        'blocks': [],
      });

      final result = await AppUpdateService().checkAndMigrate();

      expect(result.clearedContinuePuzzle, isTrue);
      expect(storage.hasKey(StorageKeys.currentPuzzle), isFalse);
    },
  );

  test('legacy install with progress is treated as legacyUpgrade', () async {
    final storage = StorageService();
    await storage.saveString(StorageKeys.playerProfile, '{"level":5}');
    await storage.saveJson(StorageKeys.currentPuzzle, {'broken': true});

    final result = await AppUpdateService().checkAndMigrate();

    expect(result.kind, AppUpdateKind.legacyUpgrade);
    expect(result.clearedContinuePuzzle, isTrue);
    expect(storage.hasKey(StorageKeys.playerProfile), isTrue);
  });

  test(
    'game tour completion is stored independently from tutorial status',
    () async {
      final storage = StorageService();
      await storage.setTutorialCompleted(true);

      expect(storage.hasCompletedGameTour(), isFalse);
      await storage.setGameTourCompleted(true);

      expect(storage.isTutorialCompleted(), isTrue);
      expect(storage.hasCompletedGameTour(), isTrue);
    },
  );

  test('gameplay coach marks are stored separately per mode', () async {
    final storage = StorageService();

    expect(storage.hasSeenGameplayCoachMark('game-classic'), isFalse);
    await storage.setGameplayCoachMarkSeen('game-classic');

    expect(storage.hasSeenGameplayCoachMark('game-classic'), isTrue);
    expect(storage.hasSeenGameplayCoachMark('game-woodoku'), isFalse);
  });

  test(
    'pending first-launch tour survives tutorial completion until finished',
    () async {
      final storage = StorageService();
      await storage.setGameTourPending(true);
      await storage.setTutorialCompleted(true);

      expect(storage.isGameTourPending(), isTrue);
      expect(storage.hasCompletedGameTour(), isFalse);

      await storage.setGameTourCompleted(true);
      await storage.setGameTourPending(false);

      expect(storage.isGameTourPending(), isFalse);
      expect(storage.hasCompletedGameTour(), isTrue);
    },
  );
}
