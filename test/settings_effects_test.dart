import 'package:block_streak/providers/settings_provider.dart';
import 'package:block_streak/services/effects_service.dart';
import 'package:block_streak/services/storage_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('vibration setting gates haptic feedback in real time', () async {
    final effects = EffectsService();
    var hapticCalls = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() {
      effects.setVibrationEnabled(true);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') hapticCalls++;
      return null;
    });

    effects.setVibrationEnabled(false);
    await effects.mediumImpact();
    await effects.selectionClick();
    expect(hapticCalls, 0);

    effects.setVibrationEnabled(true);
    await effects.heavyImpact();
    expect(hapticCalls, 1);
  });

  test('SettingsNotifier syncs vibration setting to EffectsService', () async {
    final storage = StorageService();
    await storage.initialize();
    final effects = EffectsService();
    final notifier = SettingsNotifier();

    addTearDown(() {
      effects.setVibrationEnabled(true);
    });

    await notifier.setVibrationEnabled(false);
    expect(notifier.state.vibrationEnabled, false);
    expect(effects.isVibrationEnabled, false);

    await notifier.setVibrationEnabled(true);
    expect(notifier.state.vibrationEnabled, true);
    expect(effects.isVibrationEnabled, true);
  });

  test('SettingsNotifier toggles hintsEnabled and updates hintsEnabledProvider', () async {
    final storage = StorageService();
    await storage.initialize();
    final notifier = SettingsNotifier();
    final container = ProviderContainer(
      overrides: [
        settingsProvider.overrideWith((ref) => notifier),
      ],
    );
    addTearDown(container.dispose);

    await notifier.setHintsEnabled(false);
    expect(container.read(hintsEnabledProvider), false);

    await notifier.setHintsEnabled(true);
    expect(container.read(hintsEnabledProvider), true);
  });
}
