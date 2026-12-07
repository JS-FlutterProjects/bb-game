import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/services/enhanced_leaderboard_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Leaderboard test', () async {
    final service = EnhancedLeaderboardService();
    await service.initialize();

    print('--- Adding first score 500 ---');
    await service.addScore(score: 500, modeId: 'classic', playerName: 'You');

    var entries = service.getLeaderboard('classic');
    print('Entries after first score:');
    for (var entry in entries) {
      print('Rank: ${entry.rank}, Name: ${entry.name}, Score: ${entry.score}, isPlayer: ${entry.isPlayer}, isAi: ${entry.isAi}');
    }

    print('--- Adding second score 600 ---');
    await service.addScore(score: 600, modeId: 'classic', playerName: 'You');

    entries = service.getLeaderboard('classic');
    print('Entries after second score:');
    for (var entry in entries) {
      print('Rank: ${entry.rank}, Name: ${entry.name}, Score: ${entry.score}, isPlayer: ${entry.isPlayer}, isAi: ${entry.isAi}');
    }
  });
}
