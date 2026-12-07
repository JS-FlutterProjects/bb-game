import 'package:block_streak/config/ad_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Android requests use the configured production ad units in every build mode',
    () {
      expect(AdConfig.banner, AdConfig.androidBanner);
      expect(AdConfig.rewarded, AdConfig.androidRewarded);
      expect(
        AdConfig.rewardedInterstitial,
        AdConfig.androidRewardedInterstitial,
      );
    },
  );
}
