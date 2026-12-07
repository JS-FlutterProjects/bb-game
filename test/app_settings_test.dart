import 'package:block_streak/models/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('new settings default to dark mode with visual effects disabled', () {
    const settings = AppSettings();

    expect(settings.theme, 'dark');
    expect(settings.showAnimations, isFalse);
    expect(settings.showParticles, isFalse);
  });

  test(
    'missing saved visual settings use defaults and explicit choices persist',
    () {
      final migrated = AppSettings.fromJson({});
      expect(migrated.theme, 'dark');
      expect(migrated.showAnimations, isFalse);
      expect(migrated.showParticles, isFalse);

      final saved = AppSettings.fromJson({
        'theme': 'light',
        'showAnimations': true,
        'showParticles': true,
      });
      expect(saved.theme, 'light');
      expect(saved.showAnimations, isTrue);
      expect(saved.showParticles, isTrue);
    },
  );
}
