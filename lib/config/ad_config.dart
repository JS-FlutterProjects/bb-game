import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Production & platform-adaptive AdMob identifiers for Block Streak.
/// Seamlessly provides Android production IDs and iOS production IDs.
abstract final class AdConfig {
  // === Android Production IDs ===
  static const String androidAppId = 'ca-app-pub-5721278995377651~4705607356';
  static const String androidRewarded =
      'ca-app-pub-5721278995377651/4265120625';
  static const String androidRewardedInterstitial =
      'ca-app-pub-5721278995377651/3392525681';
  static const String androidBanner = 'ca-app-pub-5721278995377651/1221883251';

  // === iOS Production IDs ===
  static const String iosAppId = 'ca-app-pub-5721278995377651~3080863323';
  static const String iosRewarded = 'ca-app-pub-5721278995377651/3252253717';
  static const String iosRewardedInterstitial =
      'ca-app-pub-5721278995377651/5323883281';
  static const String iosBanner = 'ca-app-pub-5721278995377651/2164413651';

  // === Dynamic Platform Getters ===
  static String get appId {
    if (kIsWeb) return '';
    return Platform.isIOS ? iosAppId : androidAppId;
  }

  static String get rewarded {
    if (kIsWeb) return '';
    return Platform.isIOS ? iosRewarded : androidRewarded;
  }

  static String get rewardedInterstitial {
    if (kIsWeb) return '';
    return Platform.isIOS
        ? iosRewardedInterstitial
        : androidRewardedInterstitial;
  }

  static String get banner {
    if (kIsWeb) return '';
    return Platform.isIOS ? iosBanner : androidBanner;
  }

  /// Rewarded ads toward 24h ad-free experience.
  static const int adsRequiredForAdFreeDay = 10;

  /// Show rewarded interstitial after this many completed games (non-ad-free).
  static const int gamesBetweenRewardedInterstitial = 3;

  /// Max rewarded interstitials per calendar day.
  static const int maxRewardedInterstitialPerDay = 5;

  /// Minimum interval between interstitials in seconds (high-eCPM smart cap).
  static const int minSecondsBetweenInterstitials = 90;

  /// Coin rewarded ads per day scale with wealth (retention + fairness).
  static int maxCoinRewardedAdsForCoins(int coins) {
    if (coins < 400) return 24;
    if (coins < 2500) return 14;
    return 8;
  }

  static int coinRewardForAd({
    required int playerCoins,
    required int coinAdsAlreadyWatchedToday,
  }) {
    return 5;
  }

  static int bonusCoinsForRewardedInterstitial(int playerCoins) {
    return playerCoins < 500 ? 35 : 20;
  }
}
