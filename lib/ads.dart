import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class BreakAds {
  static const live = kReleaseMode && bool.fromEnvironment('LIVE_ADS');
  final clock = Stopwatch()..start();
  int rounds = 0, generation = 0;
  bool privacy = false, closed = false;
  BannerAd? banner;
  InterstitialAd? full;
  late VoidCallback refresh;
  bool pending = false;
  int loadedAt = 0;
  void onHome() {
    if (!pending || closed) return;
    pending = false;
    ConsentForm.loadAndShowConsentFormIfRequired((error) {
      if (error == null && !closed) load();
    });
  }

  void start(VoidCallback update, bool Function() home) {
    refresh = update;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android || !live)
      return;
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        pending = true;
        if (home()) onHome();
      },
      (_) {},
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
    await MobileAds.instance.initialize();
    if (closed || generation != id) return;
    BannerAd(
      size: AdSize.banner,
      adUnitId: 'ca-app-pub-7094485651472008/6547815794',
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (closed || generation != id) {
            ad.dispose();
            return;
          }
          banner = ad as BannerAd;
          refresh();
        },
        onAdFailedToLoad: (ad, e) => ad.dispose(),
      ),
    ).load();
    preload(id);
  }

  void preload(int id) {
    if (closed || generation != id) return;
    InterstitialAd.load(
      adUnitId: 'ca-app-pub-7094485651472008/3454748591',
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdFailedToLoad: (_) {},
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
            onAdDismissedFullScreenContent: end,
            onAdFailedToShowFullScreenContent: (a, e) => end(a),
          );
        },
      ),
    );
  }

  bool eligible(int seconds) => rounds >= 5 && seconds >= 180;
  void breakTime() {
    final ad = full;
    if (ad == null || !eligible(clock.elapsed.inSeconds)) return;
    full = null;
    if (clock.elapsed.inSeconds - loadedAt >= 3000) {
      ad.dispose();
      preload(generation);
      return;
    }
    rounds = 0;
    clock.reset();
    ad.show();
  }

  Widget footer() => banner == null
      ? const SizedBox.shrink()
      : SizedBox(width: 320, height: 50, child: AdWidget(ad: banner!));
  void clear() {
    generation++;
    banner?.dispose();
    full?.dispose();
    banner = null;
    full = null;
  }

  void dispose() {
    closed = true;
    clear();
  }
}
