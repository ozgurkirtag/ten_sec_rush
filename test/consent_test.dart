import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// The plugin's platform interfaces are replaced before any SDK call.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ump/user_messaging_channel.dart';
import 'package:ten_sec_rush/ads.dart';

class FakeForm extends Fake implements UserMessagingChannel {
  bool allowed = false;
  FormError? error;
  @override
  Future<FormError?> loadAndShowConsentFormIfRequired() async => error;
  @override
  Future<FormError?> showPrivacyOptionsForm() async => error;
  @override
  Future<bool> canRequestAds() async => allowed;
  @override
  Future<PrivacyOptionsRequirementStatus>
  getPrivacyOptionsRequirementStatus() async =>
      PrivacyOptionsRequirementStatus.required;
}

class FakeSdk extends Fake implements AdInstanceManager {
  @override
  final channel = const MethodChannel('rush/offline-sdk');
  final calls = <String>[];
  @override
  Future<InitializationStatus> initialize() async {
    calls.add('init');
    return InitializationStatus({});
  }

  @override
  Future<void> loadBannerAd(BannerAd ad) async {
    calls.add('banner');
    ad.listener.onAdLoaded!(ad);
  }

  @override
  Future<void> loadInterstitialAd(InterstitialAd ad) async {
    calls.add('full');
    ad.adLoadCallback.onAdLoaded(ad);
  }

  @override
  Future<void> loadRewardedAd(RewardedAd ad) async {
    calls.add('reward');
    ad.rewardedAdLoadCallback.onAdLoaded(ad);
  }

  @override
  Future<void> disposeAd(Ad ad) async {}
}

void main() {
  testWidgets(
    'UMP error, denial, consent, revocation and three offline ad placements',
    (t) async {
      final prior = instanceManager;
      final existing = UserMessagingChannel.instance;
      final sdk = FakeSdk();
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        sdk.channel,
        (call) async => null,
      );
      final form = FakeForm();
      instanceManager = sdk;
      UserMessagingChannel.instance = form;
      addTearDown(() {
        instanceManager = prior;
        UserMessagingChannel.instance = existing;
      });
      final ads = BreakAds()..refresh = () {};
      form.error = FormError(errorCode: 1, message: 'offline');
      ads.pending = true;
      ads.onHome();
      await t.pump();
      expect(sdk.calls, isEmpty);
      form.error = null;
      ads.pending = true;
      ads.onHome();
      await t.pump();
      expect(ads.privacy, true);
      expect(sdk.calls, isEmpty);
      form.allowed = true;
      ads.options();
      await t.pump();
      expect(sdk.calls, ['init', 'banner', 'full', 'reward']);
      expect(ads.full, isNotNull);
      expect(ads.available, true);
      final slot = ads.footer() as SizedBox;
      expect(slot.width, 320);
      expect(slot.height, 50);
      expect(slot.child, isA<AdWidget>());
      form.allowed = false;
      ads.options();
      await t.pump();
      expect(ads.full, isNull);
      expect(ads.available, false);
      expect(ads.banner, isNull);
      expect(sdk.calls.length, 4);
      ads.dispose();
    },
  );
}
