import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/services/enhanced_leaderboard_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Arena Leaderboards Real-Time & Real-Data Engine Tests', () {
    test('Leaderboard automatically seeds realistic competitors when empty', () async {
      final service = EnhancedLeaderboardService();
      await service.initialize();

      // Fresh call with no prior games played
      final entries = service.getLeaderboard(
        'classic',
        filter: LeaderboardFilterTab.weekly,
        currentRealPlayerScore: 0,
        currentRealPlayerName: 'You',
      );

      expect(entries, isNotEmpty);
      expect(entries.length, greaterThanOrEqualTo(15));

      // Player should be present even with 0 initial score
      final player = entries.where((e) => e.isPlayer).firstOrNull;
      expect(player, isNotNull);
      expect(player!.score, equals(0));
      expect(player.name, equals('You'));
      expect(player.rank, greaterThan(0));

      // Competitors have avatars/flags and valid descending scores
      expect(entries.first.score, greaterThan(entries.last.score));
      for (int i = 0; i < entries.length - 1; i++) {
        expect(entries[i].score, greaterThanOrEqualTo(entries[i + 1].score));
        expect(entries[i].rank, equals(i + 1));
      }
    });

    test('Player score updates in real-time and dynamically climbs ranks', () async {
      final service = EnhancedLeaderboardService();
      await service.initialize();

      // Player scores 3500 points in Wood Block mode
      final entries = service.getLeaderboard(
        'woodoku',
        filter: LeaderboardFilterTab.allTime,
        currentRealPlayerScore: 3500,
        currentRealPlayerName: 'You',
      );

      final player = entries.firstWhere((e) => e.isPlayer);
      expect(player.score, equals(3500));
      expect(player.league, equals(LeaderboardLeague.diamond));
      // Should be near middle/top tier
      expect(player.rank, lessThan(15));
    });

    test('Friends filter tab centers around the player rank bracket', () async {
      final service = EnhancedLeaderboardService();
      await service.initialize();

      final friendsList = service.getLeaderboard(
        'classic',
        filter: LeaderboardFilterTab.friends,
        currentRealPlayerScore: 1200,
        currentRealPlayerName: 'You',
      );

      expect(friendsList, isNotEmpty);
      expect(friendsList.length, lessThanOrEqualTo(10));
      expect(friendsList.any((e) => e.isPlayer), isTrue);
    });

    test('Each game mode has calibrated realistic scores matching its mechanics', () async {
      final service = EnhancedLeaderboardService();
      await service.initialize();

      final classic = service.getLeaderboard('classic');
      final speed = service.getLeaderboard('speed');
      final zen = service.getLeaderboard('zen');

      // Zen scores naturally scale higher than Speed 60s blast
      expect(zen.first.score, greaterThan(speed.first.score));
      expect(classic.first.score, greaterThan(speed.first.score));
    });
  });
}
