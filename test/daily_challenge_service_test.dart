import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/services/services.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.initialize();
    await storage.saveString(
      StorageKeys.dailyChallengeLastDate,
      DailyChallengeService.localDayKey(),
    );
    DailyChallengeService().debugReset();
  });

  group('Daily Challenge - Level Progress (Booster-Free Challenge)', () {
    test('Legacy perfectGame type deserializes cleanly to levelProgress', () {
      final json = {
        'id': 'legacy_test',
        'title': 'Perfectionist',
        'description': 'Legacy description',
        'type': 'perfectGame',
        'targetValue': 100,
        'rewardCoins': 5,
        'date': DateTime.now().toIso8601String(),
        'completed': false,
        'currentProgress': 0,
        'rewardClaimed': false,
      };

      final challenge = DailyChallenge.fromJson(json);
      expect(challenge.type, equals(ChallengeType.perfectGame));
      expect(challenge.targetValue, 100);
    });

    test(
      'Unknown type falls back safely to levelProgress without exception',
      () {
        final json = {
          'id': 'unknown_test',
          'title': 'Test',
          'description': 'Test',
          'type': 'non_existent_type',
          'targetValue': 100,
          'rewardCoins': 5,
          'date': DateTime.now().toIso8601String(),
        };

        final challenge = DailyChallenge.fromJson(json);
        expect(challenge.type, equals(ChallengeType.levelProgress));
      },
    );

    test(
      'levelProgress challenge completes live during infinite play without requiring Game Over',
      () async {
        final service = DailyChallengeService();
        await service.initialize();

        // Setup a levelProgress challenge directly
        final testChallenge = DailyChallenge(
          id: 'test_level_prog',
          title: 'Pure Skill',
          description: 'Earn 100 XP in level progress without using boosters',
          type: ChallengeType.levelProgress,
          targetValue: 100,
          rewardCoins: 5,
          date: DateTime.now(),
        );

        service.debugSetChallenge(testChallenge);

        // Session 1: Mid-game placement (sessionFinished: false, completed: false)
        // Earned 45 XP without boosters or undos
        final res1 = await service.applySessionProgress(
          score: 450,
          linesCleared: 0,
          blocksPlaced: 12,
          comboCount: 1,
          gameDuration: 60,
          usedUndo: false,
          usedBooster: false,
          xpEarned: 45,
          completed: false, // NOT game over! Infinite game continues
          progressAnchor: 0,
          sessionFinished: false,
        );

        expect(res1.challenge.currentProgress, equals(45));
        expect(res1.challenge.isCompleted, isFalse);
        expect(res1.justCompleted, isFalse);

        // Session 1 continued: Earned another 60 XP (total 105 XP >= 100 target)
        final res2 = await service.applySessionProgress(
          score: 1050,
          linesCleared: 3,
          blocksPlaced: 25,
          comboCount: 2,
          gameDuration: 120,
          usedUndo: false,
          usedBooster: false,
          xpEarned: 105,
          completed: false, // Still NOT game over!
          progressAnchor: 0,
          sessionFinished: false,
        );

        // Successfully completed live without dying!
        expect(res2.challenge.currentProgress, equals(105));
        expect(res2.challenge.isCompleted, isTrue);
        expect(res2.justCompleted, isTrue);
        expect(res2.coinsAwarded, equals(5));
      },
    );

    test(
      'Using a booster invalidates XP for the booster-free challenge',
      () async {
        final service = DailyChallengeService();
        await service.initialize();

        final testChallenge = DailyChallenge(
          id: 'test_booster_guard',
          title: 'Pure Skill',
          description: 'Earn 100 XP in level progress without using boosters',
          type: ChallengeType.levelProgress,
          targetValue: 100,
          rewardCoins: 5,
          date: DateTime.now(),
        );

        service.debugSetChallenge(testChallenge);

        // Session with booster used!
        final res = await service.applySessionProgress(
          score: 1500,
          linesCleared: 10,
          blocksPlaced: 30,
          comboCount: 3,
          gameDuration: 150,
          usedUndo: false,
          usedBooster: true, // Player used a Bomb/Hammer/Laser/Shuffle
          xpEarned: 150,
          completed: false,
          progressAnchor: 0,
          sessionFinished: false,
        );

        // Progress remains 0 because boosters were used
        expect(res.challenge.currentProgress, equals(0));
        expect(res.challenge.isCompleted, isFalse);
        expect(res.justCompleted, isFalse);
      },
    );

    test(
      'Using an undo invalidates XP for the booster-free challenge',
      () async {
        final service = DailyChallengeService();
        await service.initialize();

        final testChallenge = DailyChallenge(
          id: 'test_undo_guard',
          title: 'Pure Skill',
          description: 'Earn 100 XP in level progress without using boosters',
          type: ChallengeType.levelProgress,
          targetValue: 100,
          rewardCoins: 5,
          date: DateTime.now(),
        );

        service.debugSetChallenge(testChallenge);

        // Session with undo used
        final res = await service.applySessionProgress(
          score: 1500,
          linesCleared: 10,
          blocksPlaced: 30,
          comboCount: 3,
          gameDuration: 150,
          usedUndo: true,
          usedBooster: false,
          xpEarned: 150,
          completed: false,
          progressAnchor: 0,
          sessionFinished: false,
        );

        expect(res.challenge.currentProgress, equals(0));
        expect(res.challenge.isCompleted, isFalse);
      },
    );

    test('completion persists its reward and grants it only once', () async {
      final service = DailyChallengeService();
      await service.initialize();
      final challenge = DailyChallenge(
        id: 'test_reward_once',
        title: 'Block Builder',
        description: 'Place one block',
        type: ChallengeType.blocksPlaced,
        targetValue: 1,
        rewardCoins: 25,
        date: DateTime.now(),
      );
      service.debugSetChallenge(challenge);

      final results = await Future.wait([
        service.applySessionProgress(
          score: 10,
          linesCleared: 0,
          blocksPlaced: 1,
          comboCount: 0,
          gameDuration: 1,
          usedUndo: false,
          completed: false,
          progressAnchor: 0,
        ),
        service.applySessionProgress(
          score: 10,
          linesCleared: 0,
          blocksPlaced: 1,
          comboCount: 0,
          gameDuration: 1,
          usedUndo: false,
          completed: false,
          progressAnchor: 0,
        ),
      ]);
      final totalCoinsAwarded = results.fold<int>(
        0,
        (total, result) => total + result.coinsAwarded,
      );

      final storage = StorageService();
      expect(results.where((result) => result.justCompleted), hasLength(1));
      expect(totalCoinsAwarded, 25);
      expect(results.last.challenge.rewardClaimed, isTrue);
      expect(
        storage.loadString(StorageKeys.dailyChallengeLastDate),
        DailyChallengeService.localDayKey(),
      );
      expect(
        storage.loadJson(StorageKeys.dailyChallengeCurrent)?['rewardClaimed'],
        isTrue,
      );
      expect(storage.isDailyChallengeCompleted(), isTrue);
    });

    test(
      'Saved legacy perfectGame challenge is automatically migrated on initialize()',
      () async {
        final storage = StorageService();
        final now = DateTime.now();
        final todayKey = DailyChallengeService.localDayKey(now);

        // Save a legacy perfectGame challenge for today
        final legacyJson = {
          'id': 'legacy_today',
          'title': 'Perfectionist',
          'description': 'Complete a game with no undos used',
          'type': 'perfectGame',
          'targetValue': 1,
          'rewardCoins': 5,
          'date': now.toIso8601String(),
          'completed': false,
          'currentProgress': 0,
          'rewardClaimed': false,
        };

        await storage.saveString(StorageKeys.dailyChallengeLastDate, todayKey);
        await storage.saveJson(StorageKeys.dailyChallengeCurrent, legacyJson);

        final service = DailyChallengeService();
        await service.initialize();

        // Current challenge must have been migrated away from perfectGame
        expect(service.currentChallenge, isNotNull);
        expect(
          service.currentChallenge!.type,
          isNot(equals(ChallengeType.perfectGame)),
        );
      },
    );
  });
}
