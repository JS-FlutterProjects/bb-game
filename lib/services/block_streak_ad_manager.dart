import 'dart:async';
import 'dart:developer' as dev;
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import '../models/models.dart';
import 'att_service.dart';
import 'storage_service.dart';

/// Central AdMob orchestration: preload, caps, ad-free day, premium prompts.
class BlockStreakAdManager {
  BlockStreakAdManager._();
  static final BlockStreakAdManager instance = BlockStreakAdManager._();

  final StorageService _storage = StorageService();

  RewardedAd? _rewarded;
  RewardedInterstitialAd? _rewardedInterstitial;
  bool _loadingRewarded = false;
  bool _loadingRi = false;
  int _rewardedLoadFailures = 0;
  int _rewardedInterstitialLoadFailures = 0;
  Timer? _rewardedRetryTimer;
  Timer? _rewardedInterstitialRetryTimer;
  Future<void> _economyWriteQueue = Future<void>.value();

  bool get isWeb => kIsWeb;

  Future<void> ensureSdkAndPreload() async {
    if (isWeb) return;
    await _storage.initialize();
    final canRequestAds = await _requestConsent();
    if (!canRequestAds) {
      dev.log('Ads not requested because UMP consent is unavailable.');
      return;
    }
    if (!kIsWeb && Platform.isIOS) {
      try {
        await AttService.instance.requestConsentIfNeeded();
      } catch (e) {
        dev.log('ATT consent non-critical error: $e');
      }
    }
    if (!kReleaseMode) {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          testDeviceIds: const ['31BE6060F8263674DD3ECBBAC1CE6A81'],
        ),
      );
    }
    await MobileAds.instance.initialize();
    _preloadRewarded();
    _preloadRewardedInterstitial();
  }

  Future<bool> _requestConsent() async {
    final consentInformation = ConsentInformation.instance;
    final updateResult = Completer<FormError?>();
    var updateSucceeded = false;
    consentInformation.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        updateSucceeded = true;
        if (!updateResult.isCompleted) updateResult.complete(null);
      },
      (error) {
        if (!updateResult.isCompleted) updateResult.complete(error);
      },
    );

    FormError? updateError;
    try {
      updateError = await updateResult.future.timeout(
        const Duration(seconds: 12),
      );
    } on TimeoutException {
      dev.log('UMP consent info update timed out; checking cached consent.');
    }
    if (updateError != null) {
      dev.log('UMP consent info update failed: $updateError');
    } else if (updateSucceeded) {
      FormError? formError;
      await ConsentForm.loadAndShowConsentFormIfRequired((error) {
        formError = error;
      });
      if (formError != null) dev.log('UMP consent form failed: $formError');
    }

    return consentInformation.canRequestAds();
  }

  Future<bool> showPrivacyOptionsForm() async {
    final requirement = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    if (requirement != PrivacyOptionsRequirementStatus.required) return false;

    FormError? formError;
    await ConsentForm.showPrivacyOptionsForm((error) {
      formError = error;
    });
    if (formError != null) {
      dev.log('UMP privacy options form failed: $formError');
      return false;
    }
    return true;
  }

  bool isAdFreeNow() {
    final e = _storage.loadAdEconomy();
    return e.isAdFreeNow(DateTime.now());
  }

  int adFreeProgress() => _storage.loadAdEconomy().progressTowardAdFreeDay;

  Future<void> _updateAdEconomy(AdEconomy Function(AdEconomy) update) {
    final operation = _economyWriteQueue.then((_) async {
      await _storage.initialize();
      final economy = _storage.loadAdEconomy();
      await _storage.saveAdEconomy(update(economy));
    });
    _economyWriteQueue = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        dev.log(
          'Ad economy update failed',
          error: error,
          stackTrace: stackTrace,
        );
      },
    );
    return operation;
  }

  Future<void> _recordFullScreenAdShown() {
    return _updateAdEconomy(
      (economy) => economy.copyWith(lastFullScreenAdAt: DateTime.now()),
    );
  }

  /// Call once when a game ends (game over overlay).
  Future<void> onGameCompleted() {
    return _updateAdEconomy(
      (economy) => economy.copyWith(
        gamesCompletedToday: economy.gamesCompletedToday + 1,
        gamesSinceRewardedInterstitial:
            economy.gamesSinceRewardedInterstitial + 1,
      ),
    );
  }

  /// After game over, when player returns home — optional rewarded interstitial.
  /// Smart Interstitial Capping: minimum cooldown of 3 runs and >= 90s between impressions.
  Future<void> maybeShowPostGameRewardedInterstitial(
    BuildContext context, {
    required Future<void> Function(int coins) grantCoins,
  }) async {
    if (isWeb || !context.mounted) return;
    if (isAdFreeNow()) return;

    await _economyWriteQueue;
    if (!context.mounted) return;
    var e = _storage.loadAdEconomy();
    if (e.gamesSinceRewardedInterstitial <
        AdConfig.gamesBetweenRewardedInterstitial) {
      return;
    }
    if (e.rewardedInterstitialToday >= AdConfig.maxRewardedInterstitialPerDay) {
      return;
    }

    final lastFullScreenAdAt = e.lastFullScreenAdAt;
    if (lastFullScreenAdAt != null &&
        DateTime.now().difference(lastFullScreenAdAt).inSeconds <
            AdConfig.minSecondsBetweenInterstitials) {
      return;
    }

    var ad = _rewardedInterstitial;
    if (ad == null) {
      _preloadRewardedInterstitial();
      final ok = await _waitForRi(const Duration(seconds: 10));
      ad = _rewardedInterstitial;
      if (!ok || ad == null) return;
    }

    final playerCoins = _readCoinsApprox();
    final bonus = AdConfig.bonusCoinsForRewardedInterstitial(playerCoins);

    if (!context.mounted) return;
    final go = await _showPremiumOfferSheet(
      context: context,
      title: 'Bonus reward',
      subtitle:
          'Optional video — small coin bonus and progress toward an ad-free day.',
      primaryLabel: 'Watch video',
      accent: const Color(0xFF7C4DFF),
      chipText: '+$bonus coins',
    );
    if (go != true || !context.mounted) return;

    _rewardedInterstitial = null;

    final done = Completer<void>();
    var earned = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        unawaited(_recordFullScreenAdShown());
      },
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (a, err) {
        dev.log('RI failed to show: $err');
        a.dispose();
        if (!done.isCompleted) done.complete();
      },
    );

    await ad.show(
      onUserEarnedReward: (a, reward) {
        earned = true;
        dev.log('RI reward ${reward.amount} ${reward.type}');
      },
    );
    await done.future.timeout(const Duration(seconds: 120), onTimeout: () {});

    await _updateAdEconomy((economy) {
      var updated = economy.copyWith(
        rewardedInterstitialToday: economy.rewardedInterstitialToday + 1,
        gamesSinceRewardedInterstitial: 0,
      );
      if (earned) updated = _grantAdFreeProgress(updated);
      return updated;
    });
    if (earned) await grantCoins(bonus);
    _preloadRewardedInterstitial();
  }

  /// Plays a Rewarded Interstitial Ad once (e.g. for Double Victory Coins in Rival Battle).
  /// Enforces a strict timeout (default 4 seconds) to prevent hangs on slow or absent network.
  /// Only tries once and returns true if user completed the ad and earned the reward.
  Future<bool> showRewardedInterstitialOnce({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    if (isWeb) return false;
    await _storage.initialize();

    var ad = _rewardedInterstitial;
    if (ad == null) {
      _preloadRewardedInterstitial();
      final loaded = await _waitForRi(timeout);
      ad = _rewardedInterstitial;
      if (!loaded || ad == null) {
        // Fallback: if rewarded interstitial is unavailable, try standard rewarded ad if ready
        if (_rewarded != null) {
          return showReviveRewardedAd();
        }
        return false;
      }
    }

    _rewardedInterstitial = null;

    final completer = Completer<bool>();
    var earned = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        unawaited(_recordFullScreenAdShown());
      },
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!completer.isCompleted) completer.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, err) {
        dev.log('Rewarded interstitial failed to show: $err');
        a.dispose();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (a, reward) {
          earned = true;
          dev.log(
            'Rewarded interstitial earned: ${reward.amount} ${reward.type}',
          );
        },
      );
    } catch (e) {
      dev.log('Error showing rewarded interstitial: $e');
      ad.dispose();
      return false;
    }

    final result = await completer.future.timeout(
      const Duration(seconds: 120),
      onTimeout: () => earned,
    );

    await _updateAdEconomy((economy) {
      var updated = economy.copyWith(
        rewardedInterstitialToday: economy.rewardedInterstitialToday + 1,
        gamesSinceRewardedInterstitial: 0,
      );
      if (earned) updated = _grantAdFreeProgress(updated);
      return updated;
    });

    _preloadRewardedInterstitial();
    return result;
  }

  /// Show Rewarded Ad to Revive player and continue streak.
  /// Returns true if player completed ad view and earned revive.
  Future<bool> showReviveRewardedAd({BuildContext? context}) async {
    if (isWeb) return false;
    await _storage.initialize();

    if (_rewarded == null) {
      _preloadRewarded();
      final ok = await _waitForRewarded(const Duration(seconds: 8));
      if (!ok || _rewarded == null) {
        if (context != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Revive ad is loading — please try again in a moment.',
              ),
            ),
          );
        }
        return false;
      }
    }

    final ad = _rewarded!;
    _rewarded = null;

    final completer = Completer<bool>();
    var earned = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        unawaited(_recordFullScreenAdShown());
      },
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!completer.isCompleted) completer.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, err) {
        dev.log('Revive rewarded ad failed: $err');
        a.dispose();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    await ad.show(
      onUserEarnedReward: (a, reward) {
        earned = true;
      },
    );

    final result = await completer.future.timeout(
      const Duration(seconds: 120),
      onTimeout: () => earned,
    );

    _preloadRewarded();
    return result;
  }

  int _readCoinsApprox() {
    final p = _storage.loadPlayerProfile();
    return p?.coins ?? 0;
  }

  AdEconomy _grantAdFreeProgress(AdEconomy e) {
    var p = e.progressTowardAdFreeDay + 1;
    DateTime? until = e.adFreeUntil;
    if (p >= AdConfig.adsRequiredForAdFreeDay) {
      until = DateTime.now().add(const Duration(hours: 24));
      p = 0;
    }
    return e.copyWith(progressTowardAdFreeDay: p, adFreeUntil: until);
  }

  /// Returns coins granted when the user completes a rewarded view, else null.
  Future<int?> showRewardedCoinsFlow({
    required BuildContext context,
    required Future<void> Function(int coins) onGrantCoins,
    int? rewardOverride,
    String title = 'Free coins',
    String primaryLabel = 'Watch & earn',
    String? subtitle,
  }) async {
    if (isWeb) return null;
    if (rewardOverride != null && rewardOverride <= 0) {
      throw ArgumentError.value(
        rewardOverride,
        'rewardOverride',
        'Reward must be positive.',
      );
    }
    await _storage.initialize();

    if (!context.mounted) return null;
    if (isAdFreeNow()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ad-free time is active — enjoy!')),
      );
      return null;
    }

    var economy = _storage.loadAdEconomy();
    final coins = _readCoinsApprox();
    final cap = AdConfig.maxCoinRewardedAdsForCoins(coins);
    if (economy.coinRewardedAdsToday >= cap) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Daily ad coin limit reached ($cap for your balance). Try again tomorrow!',
            ),
          ),
        );
      }
      return null;
    }

    final reward =
        rewardOverride ??
        AdConfig.coinRewardForAd(
          playerCoins: coins,
          coinAdsAlreadyWatchedToday: economy.coinRewardedAdsToday,
        );

    final go = await _showPremiumOfferSheet(
      context: context,
      title: title,
      subtitle:
          subtitle ??
          'Today: ${economy.coinRewardedAdsToday}/$cap videos • Ad-free day progress: ${economy.progressTowardAdFreeDay}/${AdConfig.adsRequiredForAdFreeDay}',
      primaryLabel: primaryLabel,
      accent: const Color(0xFFFFB300),
      chipText: '+$reward coins',
    );
    if (go != true || !context.mounted) return null;

    if (_rewarded == null) {
      _preloadRewarded();
      final ok = await _waitForRewarded(const Duration(seconds: 14));
      if (!ok || _rewarded == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Ad not ready — try again shortly.')),
          );
        }
        return null;
      }
    }

    final ad = _rewarded!;
    _rewarded = null;

    final completer = Completer<bool>();
    var earned = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        unawaited(_recordFullScreenAdShown());
      },
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!completer.isCompleted) completer.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, err) {
        dev.log('Rewarded failed: $err');
        a.dispose();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    await ad.show(
      onUserEarnedReward: (a, reward) {
        earned = true;
        dev.log('Rewarded ${reward.amount} ${reward.type}');
      },
    );

    final result = await completer.future.timeout(
      const Duration(seconds: 120),
      onTimeout: () => earned,
    );

    if (result) {
      await _updateAdEconomy((current) {
        var updated = current.copyWith(
          coinRewardedAdsToday: current.coinRewardedAdsToday + 1,
        );
        updated = _grantAdFreeProgress(updated);
        return updated;
      });
      await onGrantCoins(reward);
    }

    _preloadRewarded();
    return result ? reward : null;
  }

  Future<bool> _waitForRewarded(Duration timeout) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      if (_rewarded != null) return true;
      await Future<void>.delayed(const Duration(milliseconds: 320));
    }
    return _rewarded != null;
  }

  Future<bool> _waitForRi(Duration timeout) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      if (_rewardedInterstitial != null) return true;
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    return _rewardedInterstitial != null;
  }

  void _preloadRewarded() {
    if (isWeb || _loadingRewarded) return;
    if (_rewarded != null) return;
    if (_rewardedRetryTimer?.isActive ?? false) return;
    _loadingRewarded = true;
    RewardedAd.load(
      adUnitId: AdConfig.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          _loadingRewarded = false;
          _rewardedLoadFailures = 0;
        },
        onAdFailedToLoad: (err) {
          dev.log('Rewarded ad unavailable: $err');
          _loadingRewarded = false;
          _rewardedLoadFailures++;
          final delaySeconds = math.min(
            30 * (1 << (_rewardedLoadFailures - 1).clamp(0, 6)),
            1800,
          );
          _rewardedRetryTimer?.cancel();
          _rewardedRetryTimer = Timer(
            Duration(seconds: delaySeconds),
            _preloadRewarded,
          );
        },
      ),
    );
  }

  void _preloadRewardedInterstitial() {
    if (isWeb || _loadingRi) return;
    if (_rewardedInterstitial != null) return;
    if (_rewardedInterstitialRetryTimer?.isActive ?? false) return;
    _loadingRi = true;
    RewardedInterstitialAd.load(
      adUnitId: AdConfig.rewardedInterstitial,
      request: const AdRequest(),
      rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedInterstitial = ad;
          _loadingRi = false;
          _rewardedInterstitialLoadFailures = 0;
        },
        onAdFailedToLoad: (err) {
          dev.log('Rewarded interstitial unavailable: $err');
          _loadingRi = false;
          _rewardedInterstitialLoadFailures++;
          final delaySeconds = math.min(
            30 * (1 << (_rewardedInterstitialLoadFailures - 1).clamp(0, 6)),
            1800,
          );
          _rewardedInterstitialRetryTimer?.cancel();
          _rewardedInterstitialRetryTimer = Timer(
            Duration(seconds: delaySeconds),
            _preloadRewardedInterstitial,
          );
        },
      ),
    );
  }

  Future<bool?> _showPremiumOfferSheet({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String primaryLabel,
    required Color accent,
    required String chipText,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottom),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF1E2433),
                  Color.lerp(const Color(0xFF1E2433), accent, 0.12)!,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withOpacity(0.35),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.play_circle_fill_rounded,
                          color: accent,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.78),
                      height: 1.35,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.workspace_premium_rounded,
                          color: accent,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          chipText,
                          style: TextStyle(
                            color: accent.withOpacity(0.95),
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(
                            'Not now',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.65),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.black87,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            primaryLabel,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
