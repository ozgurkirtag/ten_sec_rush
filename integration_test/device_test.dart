import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/engine.dart';

import 'package:ten_sec_rush/ads.dart';
import 'package:ten_sec_rush/relax.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android gameplay', (tester) async {
    expect(BreakAds.live, false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setBool('tr', false);
    await tester.pumpWidget(Rush(prefs));
    final state = tester.state<RushState>(find.byType(Rush));
    Future<void> capture(String name) async {
      await tester.pump(const Duration(milliseconds: 150));
      debugPrint('RUSH_SCREEN $name');
      await tester.pump(const Duration(milliseconds: 1600));
    }

    await tester.pumpAndSettle();
    expect(BreakAds.testing, true);
    for (var i = 0; i < 20 && state.ads.banner == null; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    void adState() => debugPrint(
      'RUSH_CHECK SAMPLES banner=${state.ads.banner != null} interstitial=${state.ads.full != null} reward=${state.ads.available} error=${state.ads.diagnostic}',
    );
    adState();
    await capture('home');
    expect(state.ads.banner, isNotNull);
    expect(find.byType(SafeBanner), findsOneWidget);
    final footer = tester.getRect(find.byType(SafeBanner));
    debugPrint(
      'RUSH_CHECK slot=$footer banner=${state.ads.banner!.size.height}',
    );
    expect(
      footer.height,
      greaterThanOrEqualTo(state.ads.banner!.size.height + 16),
    );
    await tester.ensureVisible(find.text('Challenge'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Challenge'));
    await tester.pumpAndSettle();
    for (final m in Mode.values.take(5)) {
      final card = find.text(state.name(m)).last;
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pump();
      expect(state.page, 'guide');
      expect(state.r.mode, m);
      state.start();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 3200));
      await capture(m.name);
      expect(tester.getRect(find.byType(SafeBanner)), footer);
      final r = state.r;
      for (int i = 0; i < 100 && state.page == 'game'; i++) {
        if (state.ms >= r.ready &&
            (m != Mode.orbit ||
                (r.position(state.ms) - .5).abs() <= r.radius)) {
          if (m == Mode.math) {
            await tester.tap(find.text('${r.target}').last);
          } else {
            state.hit(r.target);
          }
          break;
        }
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(r.hits, greaterThan(0));
      for (int i = 0; i < 30 && state.page == 'game'; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(state.page, 'result');
      await tester.pumpAndSettle();
      await capture('result-${m.name}');
      await tester.ensureVisible(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(state.page, 'home');
      await tester.ensureVisible(find.text('Challenge'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Challenge'));
      await tester.pumpAndSettle();
      debugPrint('RUSH_CHECK ${m.name} ${r.score}');
    }
    state.play(Mode.rush);
    await tester.pump();
    for (int i = 0; i < 100 && state.page != 'result'; i++) {
      if (state.page == 'guide') state.start();
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(state.page, 'result');
    expect(state.queue, isEmpty);
    debugPrint('RUSH_CHECK Rush');
    state.newBlocks();
    await tester.pump();
    state.drop(true);
    await capture('blocks');
    expect(state.blocks.score, 6);
    state.newBall(12);
    await tester.pump();
    await capture('tilt');
    expect(tester.getRect(find.byType(SafeBanner)), footer);
    adState();
    debugPrint('RUSH_CHECK sensor=${state.sensor}');
    final start = state.tilt.pos;
    state.touching = true;
    state.force = const Vec(0, -.8);
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(state.tilt.pos.y, lessThan(start.y));
    state.go('home');
    await tester.pumpAndSettle();
    // Only in the emulator integration binary and only with sample units.
    expect(BreakAds.testing, true);
    expect(BreakAds.live, false);
    final ads = state.ads;
    expect(ads.full, isNotNull);
    expect(ads.available, true);
    ads.rounds = 5;
    ads.lastBreak = -180;
    ads.breakTime();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(seconds: 23));
    });
    await tester.pump();
    expect(state.page, 'home');
    final lives = state.wallet.lives;
    final watch = find.text('Watch ad • +1 life');
    await tester.ensureVisible(watch);
    await tester.pumpAndSettle();
    await tester.tap(watch);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(seconds: 55));
    });
    await tester.pump();
    debugPrint('RUSH_CHECK life before=$lives after=${state.wallet.lives}');
    expect(state.wallet.lives, lives + 1);
  }, timeout: const Timeout(Duration(minutes: 9)));
}
