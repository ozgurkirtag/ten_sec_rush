import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/engine.dart';
import 'package:ten_sec_rush/arcade.dart';
import 'package:ten_sec_rush/ads.dart';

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

    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    await capture('home');
    await tester.ensureVisible(find.text('Classic'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    for (final m in Mode.values.take(5)) {
      final card = find.text(state.name(m)).last;
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pump();
      expect(state.r.mode, m);
      await tester.pump(const Duration(milliseconds: 3200));
      await capture(m.name);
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
      await tester.ensureVisible(find.text('Classic'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();
      debugPrint('RUSH_CHECK ${m.name} ${r.score}');
    }
    state.play(Mode.rush);
    await tester.pump();
    for (int i = 0; i < 95 && state.page == 'game'; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(state.page, 'result');
    expect(state.queue, isEmpty);
    debugPrint('RUSH_CHECK Rush');
    for (final mode in Circuit.values) {
      state.launch(mode);
      await tester.pump();
      for (int i = 0; i < 50 && state.ms < 250; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final game = state.run!;
      if (game.danger) await tester.pump(const Duration(milliseconds: 220));
      state.strike(game, game.safe);
      expect(game.hits, 1);
      await capture(mode.name);
      state.go('home');
      await tester.pumpAndSettle();
    }
  }, timeout: const Timeout(Duration(minutes: 6)));
}
