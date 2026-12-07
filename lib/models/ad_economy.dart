import 'dart:convert';

/// Local-only ad / session economy (no backend).
class AdEconomy {
  final String lastResetDay;
  final int coinRewardedAdsToday;
  final int rewardedInterstitialToday;
  final int progressTowardAdFreeDay;
  final DateTime? adFreeUntil;
  final int gamesSinceRewardedInterstitial;
  final int gamesCompletedToday;
  final bool adsConsentAccepted;
  final DateTime? lastReviewPromptAt;
  final int sessionSecondsToday;
  final DateTime? lastFullScreenAdAt;

  const AdEconomy({
    required this.lastResetDay,
    this.coinRewardedAdsToday = 0,
    this.rewardedInterstitialToday = 0,
    this.progressTowardAdFreeDay = 0,
    this.adFreeUntil,
    this.gamesSinceRewardedInterstitial = 0,
    this.gamesCompletedToday = 0,
    this.adsConsentAccepted = false,
    this.lastReviewPromptAt,
    this.sessionSecondsToday = 0,
    this.lastFullScreenAdAt,
  });

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  AdEconomy forToday(DateTime now) {
    final key = dayKey(now);
    if (lastResetDay == key) return this;
    return AdEconomy(
      lastResetDay: key,
      coinRewardedAdsToday: 0,
      rewardedInterstitialToday: 0,
      progressTowardAdFreeDay: progressTowardAdFreeDay,
      adFreeUntil: adFreeUntil,
      gamesSinceRewardedInterstitial: 0,
      gamesCompletedToday: 0,
      adsConsentAccepted: adsConsentAccepted,
      lastReviewPromptAt: lastReviewPromptAt,
      sessionSecondsToday: 0,
      lastFullScreenAdAt: lastFullScreenAdAt,
    );
  }

  AdEconomy copyWith({
    String? lastResetDay,
    int? coinRewardedAdsToday,
    int? rewardedInterstitialToday,
    int? progressTowardAdFreeDay,
    DateTime? adFreeUntil,
    bool clearAdFreeUntil = false,
    int? gamesSinceRewardedInterstitial,
    int? gamesCompletedToday,
    bool? adsConsentAccepted,
    DateTime? lastReviewPromptAt,
    int? sessionSecondsToday,
    DateTime? lastFullScreenAdAt,
    bool clearLastFullScreenAdAt = false,
  }) {
    return AdEconomy(
      lastResetDay: lastResetDay ?? this.lastResetDay,
      coinRewardedAdsToday: coinRewardedAdsToday ?? this.coinRewardedAdsToday,
      rewardedInterstitialToday:
          rewardedInterstitialToday ?? this.rewardedInterstitialToday,
      progressTowardAdFreeDay:
          progressTowardAdFreeDay ?? this.progressTowardAdFreeDay,
      adFreeUntil: clearAdFreeUntil ? null : (adFreeUntil ?? this.adFreeUntil),
      gamesSinceRewardedInterstitial:
          gamesSinceRewardedInterstitial ?? this.gamesSinceRewardedInterstitial,
      gamesCompletedToday: gamesCompletedToday ?? this.gamesCompletedToday,
      adsConsentAccepted: adsConsentAccepted ?? this.adsConsentAccepted,
      lastReviewPromptAt: lastReviewPromptAt ?? this.lastReviewPromptAt,
      sessionSecondsToday: sessionSecondsToday ?? this.sessionSecondsToday,
      lastFullScreenAdAt: clearLastFullScreenAdAt
          ? null
          : (lastFullScreenAdAt ?? this.lastFullScreenAdAt),
    );
  }

  bool isAdFreeNow(DateTime now) {
    if (adFreeUntil == null) return false;
    return now.isBefore(adFreeUntil!);
  }

  Map<String, dynamic> toJson() => {
    'lastResetDay': lastResetDay,
    'coinRewardedAdsToday': coinRewardedAdsToday,
    'rewardedInterstitialToday': rewardedInterstitialToday,
    'progressTowardAdFreeDay': progressTowardAdFreeDay,
    'adFreeUntil': adFreeUntil?.toIso8601String(),
    'gamesSinceRewardedInterstitial': gamesSinceRewardedInterstitial,
    'gamesCompletedToday': gamesCompletedToday,
    'adsConsentAccepted': adsConsentAccepted,
    'lastReviewPromptAt': lastReviewPromptAt?.toIso8601String(),
    'sessionSecondsToday': sessionSecondsToday,
    'lastFullScreenAdAt': lastFullScreenAdAt?.toIso8601String(),
  };

  factory AdEconomy.fromJson(Map<String, dynamic> json) {
    DateTime? parse(String? s) => s == null ? null : DateTime.tryParse(s);
    return AdEconomy(
      lastResetDay: json['lastResetDay'] as String? ?? dayKey(DateTime.now()),
      coinRewardedAdsToday: json['coinRewardedAdsToday'] as int? ?? 0,
      rewardedInterstitialToday: json['rewardedInterstitialToday'] as int? ?? 0,
      progressTowardAdFreeDay: json['progressTowardAdFreeDay'] as int? ?? 0,
      adFreeUntil: parse(json['adFreeUntil'] as String?),
      gamesSinceRewardedInterstitial:
          json['gamesSinceRewardedInterstitial'] as int? ?? 0,
      gamesCompletedToday: json['gamesCompletedToday'] as int? ?? 0,
      adsConsentAccepted: json['adsConsentAccepted'] as bool? ?? false,
      lastReviewPromptAt: parse(json['lastReviewPromptAt'] as String?),
      sessionSecondsToday: json['sessionSecondsToday'] as int? ?? 0,
      lastFullScreenAdAt: parse(json['lastFullScreenAdAt'] as String?),
    );
  }

  static AdEconomy decode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return AdEconomy(lastResetDay: dayKey(DateTime.now()));
    }
    try {
      return AdEconomy.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return AdEconomy(lastResetDay: dayKey(DateTime.now()));
    }
  }

  String encode() => jsonEncode(toJson());
}
