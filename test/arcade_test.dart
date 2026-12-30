import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:ten_sec_rush/arcade.dart';

void main() {
  CircuitRun game() => CircuitRun(Circuit.rush, 1);
  test('100ms half-open perfect window and safe base', () {
    for (final d in [-51, -50, 49, 50]) {
      final a = game();
      expect(a.tap(a.risk, a.center + d), true);
      expect(a.perfect, d >= -50 && d < 50);
      expect(a.score, a.perfect ? 27 : 19);
    }
    final a = game();
    expect(a.tap(a.safe, 199), null);
    expect(a.tap(a.safe, 200), true);
    expect(a.score, 10);
    expect(a.tap(a.safe, 390), null);
    expect(a.tap(a.safe, 199), null);
    expect(a.tap(a.safe, 10000), null);
  });
  test('flash rewards switching away from the diamond', () {
    final a = game(), b = game();
    a.tick(2250);
    b.tick(2250);
    expect(a.quick, true);
    a.tap(a.safe, 2250);
    b.tap(b.risk, b.start + b.center);
    expect(a.score, greaterThan(b.score));
  });
  test('bank, miss, timeout and two-second edge', () {
    final a = game();
    a.tap(a.safe, 400);
    a.tick(2400);
    expect(a.combo, 1);
    a.tick(2401);
    expect(a.combo, 0);
    a.save();
    expect(a.save(), false);
    a.tap(a.safe, 2450);
    a.tick(3200);
    a.tap(a.trap, 3200);
    expect(a.score, 16);
    expect(a.pot, 0);
  });
  test('energy exclusivity, secret, peak and ghost', () {
    for (final time in [true, false]) {
      final a = game();
      for (int i = 0; i < 4; i++) {
        expect(a.tap(i == 1 ? a.safe : a.risk, a.start + a.center), true);
        if (i == 2) expect(a.secret, true);
        a.tick(a.start + a.span);
      }
      expect(a.hot, true);
      final before = a.score;
      expect(a.spend(time), true);
      expect(a.spend(!time), false);
      expect(a.end, time ? 11000 : 10000);
      expect(a.score, time ? before : before + 22);
      expect(CircuitRun.ghostAt(a.log, a.now), a.score);
      expect(CircuitRun.ghostAt(a.log, 5), 0);
    }
  });
  test('draft, power pairs, three rounds and seed determinism', () {
    final seen = <Power>{};
    for (int seed = 0; seed < 150; seed++) {
      final a = CircuitRun(Circuit.chaos, seed);
      expect(a.choices, CircuitRun(Circuit.chaos, seed).choices);
      expect(a.choose(a.choices.first), false);
      for (int round = 0; round < 2; round++) {
        expect(a.choices.toSet().length, 3);
        seen.add(a.choices.first);
        a.tick(10000);
        expect(a.choose(a.choices.first), true);
      }
      expect(a.synergies, 1);
      expect(a.stage, 3);
      expect(a.powers.length, 2);
      a.tick(10000);
      expect(a.choose(Power.cell), false);
    }
    expect(seen.length, 10);
  });
  test('10000 offline runs, speed-independent scoring and simulation', () {
    final sums = List.filled(4, 0);
    final rand = Random(301);
    for (int i = 0; i < 10000; i++) {
      final a = CircuitRun(Circuit.daily, i), b = CircuitRun(Circuit.daily, i);
      while (a.remaining > 0) {
        final target =
            a.start + a.center + (i % 4 == 2 ? rand.nextInt(541) - 270 : 0);
        a.tick(target);
        for (int j = b.now; j < target; j += 37) {
          b.tick(j);
        }
        b.tick(target);
        final pad = switch (i % 4) {
          0 => a.safe,
          1 || 2 => a.risk,
          _ => rand.nextInt(4),
        };
        a.tap(pad, target);
        b.tap(pad, target);
        if (a.score != b.score || a.score < 0 || a.hits > 13) {
          fail('invariant $i');
        }
        a.tick(a.start + a.span);
      }
      sums[i % 4] += a.score;
    }
    expect(sums[1], greaterThan(sums[0]));
    expect(sums[0], greaterThan(sums[3]));
    // ignore: avoid_print
    print(
      'Mean scores safe-perfect / risk-perfect / jitter / random: ${sums.map((x) => x / 2500).toList()}',
    );
  });
}
