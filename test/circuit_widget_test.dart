import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/engine.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(800, 1050),
    const Size(640, 320),
  ]) {
    testWidgets('offline migration, block, tilt, daily and repeat $size', (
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
      for (final mode in Mode.values.take(5)) {
        s.instruct(mode);
        await t.pump();
        await t.pump(const Duration(seconds: 15));
        expect(s.page, 'guide');
        s.start();
        await t.pump();
        await t.pump(const Duration(milliseconds: 3050));
        s.r.score = 60;
        await t.pump(const Duration(seconds: 10));
        expect(s.page, 'result');
        final best = s.read(s.recordKey);
        s.wallet.lives = 1;
        s.bonusRound(life: true);
        await t.pump();
        expect(s.wallet.lives, 0);
        s.r.score = 20;
        await t.pump(const Duration(seconds: 14));
        expect(s.read(s.recordKey), best);
        expect(s.read('bonus.${s.recordKey}'), 80);
        s.bonusRound(life: true);
        expect(s.page, 'result');
        await t.ensureVisible(find.text('Replay'));
        await t.pumpAndSettle();
        await t.tap(find.text('Replay'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        expect(s.ms, greaterThanOrEqualTo(0));
        s.didChangeAppLifecycleState(AppLifecycleState.paused);
        await t.pumpAndSettle();
        expect(s.page, 'home');
      }
      s.newBlocks();
      await t.pump();
      s.drop(true);
      await t.pump();
      s.didChangeAppLifecycleState(AppLifecycleState.paused);
      await t.pump();
      expect(s.page, 'pause');
      expect(s.restoreWallet().board!.score, s.blocks.score);
      s.newBall(50);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      s.go('home');
      await t.pumpAndSettle();
      expect(s.read('best.rush'), 162);
      expect(s.read('bestScore'), 100);
      expect(s.read('skin'), 2);
    });
  }
}
