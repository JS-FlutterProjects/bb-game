import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/game_provider.dart';
import 'package:block_streak/services/storage_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    // Ensure StorageService picks up the mock prefs for this test process.
    final storage = StorageService();
    await storage.initialize();
    await storage.remove(StorageKeys.currentGame);
  });

  test('saveGame overwrites prior continue save with latest session', () async {
    final notifier = GameNotifier();

    notifier.startGame(GameModes.classic);
    await notifier.saveGame();
    expect(await notifier.hasSavedGame(), isTrue);

    // Simulate a second mid-game session without relying on Home clear.
    notifier.startGame(GameModes.zen);
    await notifier.saveGame();

    final loaded = await notifier.loadSavedGame();
    expect(loaded, isTrue);
    expect(notifier.state?.mode.id, GameModes.zen.id);
  });

  test('clearSavedGame then new save is the only continue target', () async {
    final notifier = GameNotifier();

    notifier.startGame(GameModes.classic);
    await notifier.saveGame();

    await notifier.clearSavedGame();
    expect(await notifier.hasSavedGame(), isFalse);

    notifier.startGame(GameModes.speed);
    await notifier.saveGame();

    final loaded = await notifier.loadSavedGame();
    expect(loaded, isTrue);
    expect(notifier.state?.mode.id, GameModes.speed.id);
  });

  test('endGame clears continue save', () async {
    final notifier = GameNotifier();

    notifier.startGame(GameModes.classic);
    await notifier.saveGame();
    expect(await notifier.hasSavedGame(), isTrue);

    await notifier.endGame(completed: true, gameDuration: 1);
    expect(await notifier.hasSavedGame(), isFalse);
    expect(notifier.state, isNull);
  });
}
