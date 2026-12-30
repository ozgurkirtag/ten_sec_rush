import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/arcade.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(800, 1050),
    const Size(640, 320),
  ]) {
    testWidgets('offline migration, draft, ghost, daily and repeat $size', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      SharedPreferences.setMockInitialValues({
        'intro': true,
        'xp': 410,
        'skin': 2,
        'best.rush': 162,
        'bestScore': 100,
        'haptic': false,
        'sound': false,
        'tr': false,
      });
      final p = await SharedPreferences.getInstance();
      await t.pumpWidget(Rush(p));
      final s = t.state<RushState>(find.byType(Rush));
      Future<void> start() async {
        await t.pump();
        await t.pump(const Duration(milliseconds: 2400));
      }

      Future<void> complete() async {
        await t.pump(const Duration(seconds: 11));
        await t.pumpAndSettle();
      }

      for (final mode in Circuit.values) {
        s.launch(mode);
        await start();
        final a = s.run!;
        s.strike(a, a.safe);
        s.strike(a, a.risk);
        expect(a.hits, 1);
        await complete();
        while (s.page == 'draft') {
          expect(s.ticker.isActive, false);
          final prev = a.score;
          await t.pump(const Duration(minutes: 2));
          expect(a.score, prev);
          expect(a.choose(a.choices.first), true);
          s.startRun();
          await start();
          s.strike(a, a.safe);
          await complete();
        }
        expect(s.page, 'result');
        final best = s.read(s.recordKey);
        expect(best, greaterThan(0));
        s.bonusRound();
        await start();
        s.strike(s.run!, s.run!.safe);
        await complete();
        expect(s.read(s.recordKey), best);
        expect(s.read('bonus.${s.recordKey}'), greaterThan(best));
        await t.ensureVisible(find.text('Replay'));
        await t.pumpAndSettle();
        await t.tap(find.text('Replay'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        expect(s.ms, greaterThanOrEqualTo(0));
        if (mode == Circuit.ghost) expect(s.trace, isNotEmpty);
        s.didChangeAppLifecycleState(AppLifecycleState.paused);
        await t.pumpAndSettle();
        expect(s.page, 'home');
      }
      expect(s.read('best.rush'), 162);
      expect(s.read('bestScore'), 100);
      expect(s.read('skin'), 2);
    });
  }
}
