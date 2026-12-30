import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:ten_sec_rush/ads.dart';

class OfflineAds extends BreakAds {
  int reloads = 0;
  @override
  void prepareReward(int id) {
    reloads++;
  }
}

class RewardStub extends Fake implements RewardedAd {
  @override
  FullScreenContentCallback<RewardedAd>? fullScreenContentCallback;
  late OnUserEarnedRewardCallback earn;
  int shown = 0, closed = 0;
  @override
  Future<void> show({
    required OnUserEarnedRewardCallback onUserEarnedReward,
  }) async {
    shown++;
    earn = onUserEarnedReward;
  }

  void dismiss() =>
      fullScreenContentCallback!.onAdDismissedFullScreenContent!(this);
  @override
  Future<void> dispose() async {
    closed++;
  }
}

class BreakStub extends Fake implements InterstitialAd {
  int shown = 0;
  @override
  Future<void> show() async {
    shown++;
  }
}

void main() {
  test(
    'offline: unavailable, skipped, earned, duplicate and stale callbacks',
    () {
      int grants = 0;
      final ads = OfflineAds()..refresh = () {};
      ads.watch(() => grants++);
      expect(grants, 0);
      for (final result in ['skip', 'earn', 'stale']) {
        final ad = RewardStub();
        ads.reward = ad;
        expect(ad.shown, 0);
        ads.watch(() => grants++);
        ads.watch(() => grants++);
        expect(ad.shown, 1);
        if (result != 'skip') ad.earn(ad, RewardItem(1, 'time'));
        if (result == 'stale') ads.generation++;
        ad.dismiss();
        ad.dismiss();
        expect(ad.closed, 1);
        expect(grants, result == 'skip' ? 0 : 1);
      }
      expect(ads.reloads, 2);
      ads.dispose();
    },
  );
  test('no SDK calls in internal build, no interstitial below both caps', () {
    expect(BreakAds.live, false);
    final ad = BreakStub();
    final ads = OfflineAds()
      ..full = ad
      ..rounds = 5;
    ads.breakTime();
    expect(ad.shown, 0);
    expect(ads.eligible(180), true);
    ads.rounds = 4;
    expect(ads.eligible(360), false);
    ads.rounds = 5;
    ads.lastBreak = -180;
    ads.requestingConsent = true;
    ads.breakTime();
    expect(ad.shown, 0);
    ads.requestingConsent = false;
    ads.breakTime();
    ads.breakTime();
    expect(ad.shown, 1);
    expect(ads.rounds, 0);
  });
}
