import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// AppLocalizations handles loading and providing localized strings
/// Supports English (en) and Urdu (ur) languages
class AppLocalizations {
  final Locale locale;
  late Map<String, String> _localizedStrings;

  AppLocalizations(this.locale) {
    _localizedStrings = {};
  }

  /// Helper method to get the current AppLocalizations instance
  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  /// Load the localized strings from JSON file
  Future<bool> load() async {
    try {
      String jsonString = await rootBundle.loadString(
        'lib/l10n/${locale.languageCode}.json',
      );
      Map<String, dynamic> jsonMap = json.decode(jsonString);
      
      _localizedStrings = jsonMap.map((key, value) {
        return MapEntry(key, value.toString());
      });
      
      return true;
    } catch (e) {
      // Fallback to English if translation file not found
      if (locale.languageCode != 'en') {
        try {
          String jsonString = await rootBundle.loadString('lib/l10n/en.json');
          Map<String, dynamic> jsonMap = json.decode(jsonString);
          _localizedStrings = jsonMap.map((key, value) {
            return MapEntry(key, value.toString());
          });
        } catch (fallbackError) {
          debugPrint('Fallback also failed: $fallbackError');
        }
      }
      return true;
    }
  }

  /// Translate a key to the current locale's string
  String translate(String key) {
    return _localizedStrings[key] ?? key;
  }

  /// Get text direction (always LTR for English)
  TextDirection get textDirection => TextDirection.ltr;

  /// Supported locales
  static const List<Locale> supportedLocales = [
    Locale('en', 'US'),
    Locale('en'),
  ];

  // Game-related getters
  String get welcomeToBrainStorming => translate('welcomeToBrainStorming');
  String get matchColorfulTiles => translate('matchColorfulTiles');
  String get howToSwap => translate('howToSwap');
  String get tapOneTileThenAdjacent => translate('tapOneTileThenAdjacent');
  String get makeMatches => translate('makeMatches');
  String get matchThreeOrMore => translate('matchThreeOrMore');
  String get startPlaying => translate('startPlaying');
  String get dontShowAgain => translate('dontShowAgain');
  String get chooseYourTheme => translate('chooseYourTheme');
  String get selectEmojiStyle => translate('selectEmojiStyle');
  String get fruits => translate('fruits');
  String get classicFruitEmojis => translate('classicFruitEmojis');
  String get selected => translate('selected');
  String get emojis => translate('emojis');
  String get socialMediaFavorites => translate('socialMediaFavorites');
  String get brainStorming => translate('brainStorming');
  String get noMatchesAvailable => translate('noMatchesAvailable');
  String get game => translate('game');
  String get playGame => translate('playGame');
  String get scoreGame => translate('scoreGame');
  String get highScore => translate('highScore');
  String get newHighScore => translate('newHighScore');
  String get level => translate('level');
  String get combo => translate('combo');
  String get pause => translate('pause');
  String get resume => translate('resume');
  String get restart => translate('restart');
  String get quit => translate('quit');
  String get gameOver => translate('gameOver');
  String get playAgain => translate('playAgain');
  String get ok => translate('ok');
  String get cancel => translate('cancel');
}

/// Localizations delegate for AppLocalizations
class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'ur'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    final localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}
