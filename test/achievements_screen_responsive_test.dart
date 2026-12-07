import 'package:block_streak/models/achievement.dart';
import 'package:block_streak/providers/player_provider.dart';
import 'package:block_streak/providers/providers.dart';
import 'package:block_streak/screens/achievements_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('achievement progress handles an unknown zero-threshold record', () {
    final achievement = Achievement(
      id: 'legacy',
      name: 'Unknown',
      description: '',
      iconName: 'emoji_events',
      coinReward: 0,
      requiredValue: 0,
    );

    expect(achievement.progressPercent, 0);
  });

  testWidgets('achievement status and stats fit a narrow phone screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final achievements = [
      Achievement(
        id: 'locked',
        name: 'Clear several rows',
        description: 'Clear rows to make progress toward this achievement.',
        iconName: 'emoji_events',
        coinReward: 20,
        requiredValue: 10,
        currentProgress: 3,
      ),
      Achievement(
        id: 'unlocked',
        name: 'First steps',
        description: 'Play your first game.',
        iconName: 'emoji_events',
        coinReward: 10,
        requiredValue: 1,
        currentProgress: 1,
        isUnlocked: true,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playerProvider.overrideWith((ref) => PlayerNotifier()),
          achievementsProvider.overrideWith((ref) => achievements),
          playerXpProvider.overrideWith((ref) => (10, 100, 0.1)),
        ],
        child: const MaterialApp(home: AchievementsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Achieved'), findsOneWidget);
    expect(find.text('Not achieved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
