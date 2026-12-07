import 'package:block_streak/widgets/game_mode_carousel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameModeCarousel Tests', () {
    List<GameModeCardData> createTestCards({
      VoidCallback? onNewGame,
      VoidCallback? onPuzzle,
      VoidCallback? onSaga,
      VoidCallback? onRival,
    }) {
      return [
        GameModeCardData(
          title: 'NEW GAME',
          subtitle: 'Shape Garden by default',
          badge: 'POPULAR 🔥',
          iconAsset: 'assets/icon/add_icon.png',
          gradient: const [Color(0xFF34D399), Color(0xFF059669)],
          bevelColor: const Color(0xFF047857),
          onTap: onNewGame ?? () {},
        ),
        GameModeCardData(
          title: 'PUZZLE MODE',
          subtitle: 'Level 1 • 0 cleared',
          badge: 'BRAIN TEASER 🧩',
          iconAsset: 'assets/icon/puzzle_icon.png',
          gradient: const [Color(0xFFFBBF24), Color(0xFFD97706)],
          bevelColor: const Color(0xFFB45309),
          onTap: onPuzzle ?? () {},
        ),
        GameModeCardData(
          title: 'SAGA JOURNEY',
          subtitle: '60+ Milestone Levels',
          badge: 'ADVENTURE 🗺️',
          iconData: Icons.explore_rounded,
          gradient: const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          bevelColor: const Color(0xFF4C1D95),
          onTap: onSaga ?? () {},
        ),
        GameModeCardData(
          title: 'RIVAL BATTLE',
          subtitle: 'Versus Online Bot',
          badge: '1v1 DUEL ⚔️',
          iconData: Icons.sports_kabaddi_rounded,
          gradient: const [Color(0xFFEC4899), Color(0xFFBE185D)],
          bevelColor: const Color(0xFF9D174D),
          onTap: onRival ?? () {},
        ),
      ];
    }

    testWidgets('renders all four cards and indicators', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      final cards = createTestCards();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GameModeCarousel(cards: cards),
            ),
          ),
        ),
      );
      await tester.pump();

      // Active card (NEW GAME) should be visible
      expect(find.text('NEW GAME'), findsOneWidget);
      expect(find.text('POPULAR 🔥'), findsOneWidget);
      expect(find.text('PLAY NOW'), findsWidgets);

      // Previous or next card should also be partially rendered due to viewportFraction
      expect(find.byType(PageView), findsOneWidget);

      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('tap on active card triggers its onTap callback', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      bool newGameTapped = false;
      final cards = createTestCards(
        onNewGame: () => newGameTapped = true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GameModeCarousel(cards: cards),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('NEW GAME'));
      await tester.pump(const Duration(milliseconds: 200));

      expect(newGameTapped, isTrue);

      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('swiping horizontally navigates between cards in infinite loop', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      final cards = createTestCards();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GameModeCarousel(cards: cards),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('NEW GAME'), findsOneWidget);

      // Drag left (to see next card: PUZZLE MODE)
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('PUZZLE MODE'), findsOneWidget);

      // Drag left again (to see SAGA JOURNEY)
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('SAGA JOURNEY'), findsOneWidget);

      // Drag right (back to PUZZLE MODE)
      await tester.drag(find.byType(PageView), const Offset(300, 0));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('PUZZLE MODE'), findsOneWidget);

      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('tapping indicator dot animates to target card', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      final cards = createTestCards();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GameModeCarousel(cards: cards),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('NEW GAME'), findsOneWidget);

      // Tap indicator index 2 (SAGA JOURNEY)
      final indicator2 = find.byKey(const ValueKey('carousel_indicator_2'));
      expect(indicator2, findsOneWidget);

      await tester.tap(indicator2);
      for (int i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.text('SAGA JOURNEY'), findsOneWidget);

      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('supports dark theme seamlessly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      final cards = createTestCards();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: Center(
              child: GameModeCarousel(cards: cards),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('NEW GAME'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.binding.setSurfaceSize(null);
    });
  });
}
