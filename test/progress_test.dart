import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/engine.dart';

void main() {
  Future<RushState> open(WidgetTester t) async {
    SharedPreferences.setMockInitialValues({
      'intro': true,
      'bestScore': 98,
      'totalScore': 412,
      'sound': false,
      'haptic': false,
    });
    final p = await SharedPreferences.getInstance();
    await t.pumpWidget(Rush(p));
    return t.state<RushState>(find.byType(Rush));
  }

  testWidgets('daily paid once, record retained and legacy intact', (t) async {
    final s = await open(t);
    for (final points in [40, 50, 5]) {
      s.play(s.daily);
      await t.pump();
      s.r.score = points;
      await t.pump(const Duration(seconds: 13));
      await t.pumpAndSettle();
    }
    expect(s.done, true);
    expect(s.xp, 97);
    expect(s.read(s.best(s.daily)), 50);
    expect(s.read('bestScore'), 98);
    expect(s.read('totalScore'), 412);
  });
  testWidgets(
    'same Rush sequence for a friend and cancellation in background',
    (t) async {
      final s = await open(t);
      s.play(Mode.rush);
      final sequence = [s.r.mode, ...s.queue];
      s.play(Mode.rush, challenge: 25);
      expect([s.r.mode, ...s.queue], sequence);
      await t.pump();
      await t.pump(const Duration(milliseconds: 2999));
      s.hit(0);
      expect(s.r.hits, 0);
      expect(s.r.mistakes, 0);
      s.didChangeAppLifecycleState(AppLifecycleState.paused);
      await t.pump(const Duration(seconds: 60));
      expect(s.page, 'home');
      expect(s.xp, 0);
    },
  );
  testWidgets('One extra round, separate from ranked scores', (t) async {
    final s = await open(t);
    s.play(Mode.values.first);
    await t.pump();
    s.r.score = 30;
    await t.pump(const Duration(seconds: 13));
    s.bonusRound();
    await t.pump();
    s.r.score = 40;
    await t.pump(const Duration(seconds: 13));
    expect(s.total, 70);
    expect(s.read(s.best(s.selected)), 30);
    expect(s.xp, 35);
    s.bonusRound();
    expect(s.page, 'result');
    s.play(s.selected, challenge: 30);
    await t.pump();
    await t.pump(const Duration(seconds: 13));
    s.bonusRound();
    expect(s.page, 'result');
  });
  testWidgets('compact portrait and tablet boards', (t) async {
    final s = await open(t);
    t.view.devicePixelRatio = 1;
    for (final size in [const Size(320, 568), const Size(800, 1024)]) {
      t.view.physicalSize = size;
      for (final mode in Mode.values.take(5)) {
        s.play(mode);
        await t.pump();
        await t.pump(const Duration(milliseconds: 3700));
        s.go('home');
        await t.pumpAndSettle();
      }
    }
  });
}
