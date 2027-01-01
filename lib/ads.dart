import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class BreakAds {
  static const live = kReleaseMode && bool.fromEnvironment('LIVE_ADS');
  static const testing = bool.fromEnvironment('TEST_ADS');
  static const active = live || testing;
  int width = 320, relaxRounds = 0;
  String diagnostic = '';
  int retries = 0;
  final retry = <String, Timer>{};
  String status(bool tr) => tr
      ? 'Reklam yüklenemedi. Oyun çevrimdışı da çalışır.'
      : 'Ad unavailable. You can keep playing offline.';
  void failed(String kind, int code, int id, VoidCallback action) {
    if (closed || generation != id) return;
    diagnostic = '$kind:$code';
    debugPrint('RushAds $diagnostic');
    retry[kind]?.cancel();
    retry[kind] = Timer(
      Duration(seconds: [30, 60, 120, 240][(retries++).clamp(0, 3)]),
      () {
        if (!closed && generation == id) action();
      },
    );
  }

  final clock = Stopwatch()..start();
  int rounds = 0, generation = 0;
  bool privacy = false, closed = false;
  BannerAd? banner;
  InterstitialAd? full;
  RewardedAd? reward;
  int lastBreak = 0;
  int rewardAt = 0;
  bool get available =>
      reward != null && clock.elapsed.inSeconds - rewardAt < 3000;
  void prepareReward(int id) {
    if (closed || generation != id) return;
    RewardedAd.load(
      adUnitId: testing
          ? 'ca-app-pub-3940256099942544/5224354917'
          : 'ca-app-pub-7094485651472008/8392370188',
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdFailedToLoad: (e) =>
            failed('reward', e.code, id, () => prepareReward(id)),
        onAdLoaded: (ad) {
          if (closed || generation != id) {
            ad.dispose();
            return;
          }
          if (testing) debugPrint('SAMPLE rewarded loaded');
          reward = ad;
          rewardAt = clock.elapsed.inSeconds;
          refresh();
        },
      ),
    );
  }

  void watch(VoidCallback proceed, {bool creditOnEarn = false}) {
    final ad = reward;
    if (ad == null || !available) return;
    final id = generation;
    reward = null;
    refresh();
    var earned = false, ended = false;
    void end() {
      if (ended) return;
      ended = true;
      ad.dispose();
      if (closed || generation != id) return;
      rounds = 0;
      relaxRounds = 0;
      lastBreak = clock.elapsed.inSeconds;
      prepareReward(id);
      if (earned && !creditOnEarn) proceed();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        if (testing) debugPrint("SAMPLE rewarded shown");
      },
      onAdDismissedFullScreenContent: (_) => end(),
      onAdFailedToShowFullScreenContent: (_, _) => end(),
    );
    ad
        .show(
          onUserEarnedReward: (_, _) {
            if (earned || ended || closed || generation != id) return;
            earned = true;
            if (testing) debugPrint('SAMPLE earned');
            if (creditOnEarn) proceed();
          },
        )
        .catchError((Object _) {
          end();
        });
  }

  late VoidCallback refresh;
  bool pending = false, requestingConsent = false;
  int loadedAt = 0;
  void onHome() {
    if (closed) return;
    if (reward != null && !available) {
      reward!.dispose();
      reward = null;
      prepareReward(generation);
    }
    if (!pending) return;
    pending = false;
    requestingConsent = true;
    ConsentForm.loadAndShowConsentFormIfRequired((error) {
      requestingConsent = false;
      if (!closed) {
        if (error == null) {
          load();
        } else {
          failed('form', error.errorCode, generation, () {
            pending = true;
            if (homeCheck()) onHome();
          });
        }
      }
    });
  }

  bool Function() homeCheck = () => false;
  void start(VoidCallback update, bool Function() home) {
    homeCheck = home;
    refresh = update;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android || !active) {
      return;
    }
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        pending = true;
        if (home()) onHome();
      },
      (e) => failed("ump", e.errorCode, generation, () => start(update, home)),
    );
  }

  void options() {
    clear();
    ConsentForm.showPrivacyOptionsForm((e) {
      if (e == null) load();
    });
  }

  Future<void> load() async {
    final id = ++generation;
    final info = ConsentInformation.instance;
    privacy =
        await info.getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
    refresh();
    if (!await info.canRequestAds()) return;
    try {
      await MobileAds.instance.initialize().timeout(
        const Duration(seconds: 35),
      );
    } catch (_) {
      failed('sdk', -1, id, load);
      return;
    }
    if (closed || generation != id) return;
    unawaited(loadBanner(id));
    preload(id);
    prepareReward(id);
  }

  Future<void> loadBanner(int id) async {
    if (width < 320 || closed || id != generation) return;
    AdSize size = AdSize.banner;
    if (active) {
      try {
        size =
            await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
              width,
            ) ??
            AdSize.banner;
      } on Exception {
        size = AdSize.banner;
      }
    }
    if (closed || id != generation) return;
    BannerAd(
      size: size,
      adUnitId: testing
          ? 'ca-app-pub-3940256099942544/6300978111'
          : 'ca-app-pub-7094485651472008/6547815794',
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (closed || generation != id) {
            ad.dispose();
            return;
          }
          if (testing) debugPrint('SAMPLE banner loaded');
          banner = ad as BannerAd;
          refresh();
        },
        onAdFailedToLoad: (ad, e) {
          ad.dispose();
          failed('banner', e.code, id, () => loadBanner(id));
        },
      ),
    ).load();
  }

  void preload(int id) {
    if (closed || generation != id) return;
    InterstitialAd.load(
      adUnitId: testing
          ? 'ca-app-pub-3940256099942544/1033173712'
          : 'ca-app-pub-7094485651472008/3454748591',
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdFailedToLoad: (e) =>
            failed('interstitial', e.code, id, () => preload(id)),
        onAdLoaded: (ad) {
          if (closed || generation != id) {
            ad.dispose();
            return;
          }
          loadedAt = clock.elapsed.inSeconds;
          full = ad;
          void end(InterstitialAd a) {
            a.dispose();
            preload(id);
          }

          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (_) {
              if (testing) debugPrint("SAMPLE interstitial shown");
            },
            onAdDismissedFullScreenContent: end,
            onAdFailedToShowFullScreenContent: (a, e) => end(a),
          );
        },
      ),
    );
  }

  bool eligible(int seconds) => rounds >= 5 && seconds >= 180;
  void breakTime({bool relax = false}) {
    final ad = full;
    if (closed ||
        pending ||
        requestingConsent ||
        ad == null ||
        (relax
            ? relaxRounds < 3 || clock.elapsed.inSeconds - lastBreak < 240
            : !eligible(clock.elapsed.inSeconds - lastBreak))) {
      return;
    }
    full = null;
    if (clock.elapsed.inSeconds - loadedAt >= 3000) {
      ad.dispose();
      preload(generation);
      return;
    }
    rounds = 0;
    relaxRounds = 0;
    // Keep the cache-age clock monotonic across interstitials.
    lastBreak = clock.elapsed.inSeconds;
    ad.show().catchError((Object _) {
      ad.dispose();
    });
  }

  Widget footer() => banner == null
      ? const SizedBox.shrink()
      : SizedBox(
          width: banner!.size.width.toDouble(),
          height: banner!.size.height.toDouble(),
          child: AdWidget(ad: banner!),
        );
  void clear() {
    generation++;
    for (final timer in retry.values) {
      timer.cancel();
    }
    retry.clear();
    banner?.dispose();
    reward?.dispose();
    reward = null;
    full?.dispose();
    banner = null;
    full = null;
  }

  void dispose() {
    closed = true;
    clear();
  }
}

class SafeBanner extends StatelessWidget {
  final BreakAds ads;
  const SafeBanner(this.ads, {super.key});
  @override
  Widget build(BuildContext context) {
    final available = MediaQuery.sizeOf(context);
    final height = available.height < 450
        ? 50.0
        : available.height < 720
        ? 64.0
        : 90.0;
    final ad = ads.banner;
    return SizedBox(
      height: height + 16,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: LayoutBuilder(
          builder: (_, constraints) {
            if (ad == null ||
                ad.size.height > height ||
                ad.size.width > constraints.maxWidth)
              return const SizedBox.shrink();
            return ads.footer();
          },
        ),
      ),
    );
  }
}
