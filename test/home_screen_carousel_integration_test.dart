import 'package:block_streak/models/models.dart';
import 'package:block_streak/screens/home_screen.dart';
import 'package:block_streak/screens/visual_level_map_screen.dart';
import 'package:block_streak/screens/saga_map_screen.dart';
import 'package:block_streak/screens/bot_battle_screen.dart';
import 'package:block_streak/services/storage_service.dart';
import 'package:block_streak/widgets/game_mode_carousel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('HomeScreen GameModeCarousel Integration Tests', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({
        StorageKeys.tutorialCompleted: true,
        StorageKeys.gameTourCompleted: true,
        StorageKeys.gameplayCoachMarksSeen: ['classic', 'thematic', 'puzzle'],
        StorageKeys.dailyLoginBonusDay: AdEconomy.dayKey(DateTime.now()),
      });
      final storage = StorageService();
      await storage.initialize();
      await storage.setTutorialCompleted(true);
      await storage.setGameTourCompleted(true);
      await storage.setDailyLoginBonusDay(AdEconomy.dayKey(DateTime.now()));
      await storage.saveJson(StorageKeys.reviewPromptState, {
        'local_player': {'reviewed': true}
      });
      await storage.savePlayerProfile(PlayerProfile(
        level: 5,
        highestPuzzleLevelCompleted: 3,
        gamesPlayed: 1,
      ));
    });

    testWidgets('HomeScreen renders GameModeCarousel centered with all game modes', (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // GameModeCarousel should exist on the HomeScreen
      expect(find.byType(GameModeCarousel), findsOneWidget);

      // Centered initial card is NEW GAME
      expect(find.text('NEW GAME'), findsOneWidget);

      // Carousel indicators should be present
      expect(find.byKey(const ValueKey('carousel_indicator_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('carousel_indicator_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('carousel_indicator_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('carousel_indicator_3')), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('Tapping NEW GAME card opens mode selection bottom sheet', (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('NEW GAME'), findsOneWidget);

      // Tap NEW GAME card
      await tester.tap(find.text('NEW GAME'), warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Should open the mode selection bottom sheet
      expect(find.text('Select Game Mode'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('Swiping to PUZZLE MODE and tapping navigates to VisualLevelMapScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Drag left to switch to PUZZLE MODE
      await tester.drag(find.byType(PageView), const Offset(-310, 0));
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.text('PUZZLE MODE'), findsOneWidget);

      // Tap PUZZLE MODE card
      await tester.tap(find.text('PUZZLE MODE'), warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Should push VisualLevelMapScreen
      expect(find.byType(VisualLevelMapScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('Swiping to SAGA JOURNEY and tapping navigates to SagaMapScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Drag left twice to switch to SAGA JOURNEY
      await tester.drag(find.byType(PageView), const Offset(-310, 0));
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.drag(find.byType(PageView), const Offset(-310, 0));
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.text('SAGA JOURNEY'), findsOneWidget);

      // Tap SAGA JOURNEY card
      await tester.tap(find.text('SAGA JOURNEY'), warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Should push SagaMapScreen
      expect(find.byType(SagaMapScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('Swiping to RIVAL BATTLE and tapping navigates to BotBattleScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Drag right once to loop wrap to RIVAL BATTLE
      await tester.drag(find.byType(PageView), const Offset(310, 0));
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.text('RIVAL BATTLE'), findsOneWidget);

      // Tap RIVAL BATTLE card
      await tester.tap(find.text('RIVAL BATTLE'), warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Should push BotBattleScreen
      expect(find.byType(BotBattleScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.binding.setSurfaceSize(null);
    });
  });
}
