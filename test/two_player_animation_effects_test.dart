import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/providers.dart';
import 'package:block_streak/screens/two_player_game_screen.dart';
import 'package:block_streak/services/storage_service.dart';
import 'package:block_streak/widgets/floating_combo_badge.dart';
import 'package:block_streak/widgets/screen_shake_wrapper.dart';
import 'package:block_streak/widgets/tactile_particle_overlay.dart';

class FakeSettingsNotifier extends SettingsNotifier {
  FakeSettingsNotifier(AppSettings initialSettings) : super() {
    state = initialSettings;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.initialize();
  });

  group('Two Player DopamineEvent factories', () {
    test('DopamineEvent.forTwoPlayer generates correct P1 vs P2 branding', () {
      // P1 Single Clear
      final p1Clear = DopamineEvent.forTwoPlayer(
        playerNumber: 1,
        linesCleared: 1,
        scoreDelta: 10,
        combo: 1,
      );
      expect(p1Clear.praise, contains('P1'));
      expect(p1Clear.gradientColors.first, const Color(0xFF3B82F6)); // Blue
      expect(p1Clear.icon, Icons.star_rounded);

      // P2 Double Clear
      final p2Double = DopamineEvent.forTwoPlayer(
        playerNumber: 2,
        linesCleared: 2,
        scoreDelta: 25,
        combo: 1,
      );
      expect(p2Double.praise, contains('P2'));
      expect(p2Double.praise, contains('DOUBLE CLEAR'));
      expect(p2Double.gradientColors.first, const Color(0xFFEF4444)); // Red
      expect(p2Double.icon, Icons.flash_on_rounded);

      // P1 Triple Smash
      final p1Triple = DopamineEvent.forTwoPlayer(
        playerNumber: 1,
        linesCleared: 3,
        scoreDelta: 40,
        combo: 2,
      );
      expect(p1Triple.praise, contains('TRIPLE SMASH'));
      expect(p1Triple.gradientColors.first, const Color(0xFF3B82F6));

      // P2 Quad Obliteration
      final p2Quad = DopamineEvent.forTwoPlayer(
        playerNumber: 2,
        linesCleared: 4,
        scoreDelta: 60,
        combo: 3,
      );
      expect(p2Quad.praise, contains('QUAD OBLITERATION'));
      expect(p2Quad.gradientColors.first, const Color(0xFFEF4444));

      // P1 Streak
      final p1Streak = DopamineEvent.forTwoPlayer(
        playerNumber: 1,
        linesCleared: 1,
        scoreDelta: 15,
        combo: 3,
      );
      expect(p1Streak.praise, contains('STREAK x3'));
      expect(p1Streak.icon, Icons.bolt_rounded);
    });

    test('DopamineEvent.twoPlayerVictory produces celebratory winner events', () {
      final p1Win = DopamineEvent.twoPlayerVictory(winningPlayer: 1);
      expect(p1Win.praise, 'PLAYER 1 WINS! 🏆');
      expect(p1Win.gradientColors, contains(const Color(0xFF3B82F6)));

      final p2Win = DopamineEvent.twoPlayerVictory(winningPlayer: 2);
      expect(p2Win.praise, 'PLAYER 2 WINS! 🏆');
      expect(p2Win.gradientColors, contains(const Color(0xFFEF4444)));

      final draw = DopamineEvent.twoPlayerVictory(winningPlayer: 0);
      expect(draw.praise, contains('DRAW'));
    });
  });

  group('TwoPlayerGameScreen Animation Widgets', () {
    testWidgets('Renders ScreenShakeWrapper and TactileParticleOverlay', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith((ref) => FakeSettingsNotifier(const AppSettings(
                  showAnimations: true,
                  showParticles: true,
                  soundEnabled: false,
                  vibrationEnabled: false,
                ))),
          ],
          child: const MaterialApp(
            home: TwoPlayerGameScreen(mode: GameModes.classic),
          ),
        ),
      );

      // Pump post-frame callback where _startGame runs
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify ScreenShakeWrapper is in widget tree
      expect(find.byType(ScreenShakeWrapper), findsOneWidget);

      // Verify TactileParticleOverlay is in widget tree
      expect(find.byType(TactileParticleOverlay), findsOneWidget);

      // Verify animated player headers exist
      expect(find.text('Player 1'), findsOneWidget);
      expect(find.text('Player 2'), findsOneWidget);
    });

    testWidgets('Displays streak badge when a player achieves a combo', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer(
        overrides: [
          settingsProvider.overrideWith((ref) => FakeSettingsNotifier(const AppSettings(
                showAnimations: true,
                showParticles: true,
                soundEnabled: false,
                vibrationEnabled: false,
              ))),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: TwoPlayerGameScreen(mode: GameModes.classic),
          ),
        ),
      );

      // Pump post-frame callback
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Simulate a streak for Player 1
      final currentState = container.read(twoPlayerProvider)!;
      container.read(twoPlayerProvider.notifier).state =
          currentState.copyWith(player1Combos: 3);

      await tester.pump();

      // Check if x3⚡ streak badge is rendered in Player 1 header
      expect(find.text('x3⚡'), findsOneWidget);
    });
  });
}
