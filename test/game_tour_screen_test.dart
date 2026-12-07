import 'package:block_streak/screens/game_tour_screen.dart';
import 'package:block_streak/services/storage_service.dart';
import 'package:block_streak/widgets/gameplay_coach_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService().initialize();
  });

  testWidgets('tour can be skipped and completion is saved', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const GameTourScreen()),
                    );
                  },
                  child: const Text('Open tour'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open tour'));
    await tester.pumpAndSettle();
    expect(find.text('Your game, your journey'), findsOneWidget);

    await tester.tap(find.text('Skip tour'));
    await tester.pumpAndSettle();

    expect(find.text('Open tour'), findsOneWidget);
    expect(StorageService().hasCompletedGameTour(), isTrue);
  });

  testWidgets('tour advances and can go back', (tester) async {
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp(home: const GameTourScreen())),
    );
    expect(find.text('Your game, your journey'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Classic modes'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Your game, your journey'), findsOneWidget);
  });

  testWidgets('first mode entry explains dragging and boosters once', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  await showGameplayCoachMark(
                    context: context,
                    modeId: 'game-classic',
                    modeName: 'Classic',
                    hasBoosters: true,
                  );
                },
                child: const Text('Open mode'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open mode'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.text('Drag a block from the tray and release it on the board.'),
      findsOneWidget,
    );
    expect(find.text('Using boosters'), findsOneWidget);

    await tester.ensureVisible(find.text('Let’s play'));
    await tester.pump();
    await tester.tap(find.text('Let’s play'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(StorageService().hasSeenGameplayCoachMark('game-classic'), isTrue);

    await tester.tap(find.text('Open mode'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Using boosters'), findsNothing);
  });
}
