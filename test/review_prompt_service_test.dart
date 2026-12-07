import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/services/review_prompt_service.dart';
import 'package:block_streak/services/storage_service.dart';

void main() {
  late ReviewPromptService service;
  final firstSeen = DateTime(2025, 1, 1);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.initialize();
    await storage.clearAll();
    service = ReviewPromptService(storage: storage);
  });

  test('waits seven days and requires a minimum play milestone', () async {
    expect(
      await service.shouldPrompt(
        gamesPlayed: 2,
        userId: 'player-a',
        now: firstSeen,
      ),
      isFalse,
    );
    expect(
      await service.shouldPrompt(
        gamesPlayed: 3,
        userId: 'player-a',
        now: firstSeen.add(const Duration(days: 6)),
      ),
      isFalse,
    );
    expect(
      await service.shouldPrompt(
        gamesPlayed: 3,
        userId: 'player-a',
        now: firstSeen.add(const Duration(days: 7)),
      ),
      isTrue,
    );
  });

  test('review acknowledgement is isolated to the current player', () async {
    await service.shouldPrompt(
      gamesPlayed: 3,
      userId: 'player-a',
      now: firstSeen,
    );
    await service.markReviewed(userId: 'player-a');
    await service.shouldPrompt(
      gamesPlayed: 3,
      userId: 'player-b',
      now: firstSeen,
    );

    expect(
      await service.shouldPrompt(
        gamesPlayed: 3,
        userId: 'player-a',
        now: firstSeen.add(const Duration(days: 8)),
      ),
      isFalse,
    );
    expect(
      await service.shouldPrompt(
        gamesPlayed: 3,
        userId: 'player-b',
        now: firstSeen.add(const Duration(days: 8)),
      ),
      isTrue,
    );
  });

  test('a reminder snooze delays the next invitation for seven days', () async {
    await service.shouldPrompt(
      gamesPlayed: 3,
      userId: 'player-a',
      now: firstSeen,
    );
    final firstPrompt = firstSeen.add(const Duration(days: 7));
    await service.markPrompted(userId: 'player-a', now: firstPrompt);

    expect(
      await service.shouldPrompt(
        gamesPlayed: 3,
        userId: 'player-a',
        now: firstPrompt.add(const Duration(days: 6)),
      ),
      isFalse,
    );
    expect(
      await service.shouldPrompt(
        gamesPlayed: 3,
        userId: 'player-a',
        now: firstPrompt.add(const Duration(days: 7)),
      ),
      isTrue,
    );
  });
}
