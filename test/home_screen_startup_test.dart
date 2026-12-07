import 'package:block_streak/models/player_profile.dart';
import 'package:block_streak/screens/home_screen.dart';
import 'package:block_streak/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'login streak update waits until HomeScreen has finished its first build',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.initialize();
      await storage.setTutorialCompleted(true);
      await storage.setGameTourCompleted(true);
      await storage.savePlayerProfile(PlayerProfile(gamesPlayed: 3));
      await tester.binding.setSurfaceSize(const Size(1280, 900));

      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: HomeScreen())),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.binding.setSurfaceSize(null);
    },
  );
}
