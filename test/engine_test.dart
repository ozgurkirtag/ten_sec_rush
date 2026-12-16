import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:ten_sec_rush/engine.dart';
import 'package:ten_sec_rush/ads.dart';

void main() {
  test('deadline and combo', () {
    final r = Round(Mode.math, Random(3));
    expect(r.tap(r.target, 0), true);
    expect(r.tap(r.target, 105), null);
    expect(r.tap(r.target, 200), true);
    expect(r.score, 21);
    expect(r.tap(-1, 400), false);
    expect(r.combo, 0);
    expect(r.score, 16);
    expect(r.tap(r.target, 9999), true);
    expect(r.tap(r.target, 10000), null);
    expect(Round.left(10888), 0);
  });
  test('reaction', () {
    final r = Round(Mode.pulse, Random(2));
    expect(r.tap(0, 40), false);
    expect(r.tap(0, r.ready), true);
    expect(r.score, 20);
  });
  test('memory preview and order', () {
    final r = Round(Mode.memory, Random(1));
    expect(r.tap(1, 50), null);
    for (final i in [0, 1]) {
      expect(r.lit(400 * i), r.cells[i]);
      expect(r.tap(r.cells[i], 800 + i * 200), true);
    }
  });
  test('orbit', () {
    final r = Round(Mode.orbit, Random());
    expect(r.tap(0, 10), null);
    expect(r.tap(0, 300), true);
    expect(r.tap(0, 990), false);
  });
  test('ad caps', () {
    final ads = BreakAds()..rounds = 4;
    expect(ads.eligible(300), false);
    ads.rounds++;
    expect(ads.eligible(179), false);
    expect(ads.eligible(180), true);
    expect(BreakAds.live, false);
  });
  test('100000 randomized inputs', () {
    final w = Stopwatch()..start();
    for (final mode in Mode.values.take(5)) {
      for (int seed = 0; seed < 200; seed++) {
        final r = Round(mode, Random(seed));
        for (int i = 0; i < 100; i++) {
          if (mode == Mode.math || mode == Mode.match) {
            expect(r.cells.toSet().length, r.cells.length);
            expect(r.cells.contains(r.target), true);
          }
          r.tap(i % 4 == 0 ? -1 : r.target, i * 100);
          if (r.score < 0 || r.tier > 4) fail('bounds');
        }
      }
    }
    print('100000 inputs: ${w.elapsedMilliseconds} ms');
  });
}
