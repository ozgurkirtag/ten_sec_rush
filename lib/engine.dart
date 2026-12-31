import 'dart:math';

enum Mode { pulse, match, math, orbit, memory, rush }

class Round {
  final Mode mode;
  final Random rng;
  Round(this.mode, this.rng) {
    next(0);
  }
  int score = 0,
      combo = 0,
      peak = 0,
      hits = 0,
      mistakes = 0,
      ready = 0,
      index = 0,
      a = 0,
      b = 0,
      target = 0;
  List<int> cells = [];
  int get tier => min(4, hits ~/ 3);
  static int left(int ms) => max(0, 10000 - ms);
  double position(int ms) =>
      .5 + .45 * sin((ms - ready) * (0.0034 + tier * .0004));
  double get radius => .18 - tier * .015;
  int lit(int ms) => ms < ready
      ? cells[((ms - ready + 400 * cells.length) ~/ 400).clamp(
          0,
          cells.length - 1,
        )]
      : -1;
  void next(int ms) {
    index = 0;
    ready = ms;
    switch (mode) {
      case Mode.pulse:
        ready += 500 + rng.nextInt(950);
        target = 0;
      case Mode.match:
        cells = List.generate(6 + tier.clamp(0, 3), (i) => i)..shuffle(rng);
        target = cells[rng.nextInt(cells.length)];
      case Mode.math:
        a = 2 + rng.nextInt(8 + tier * 9);
        b = 1 + rng.nextInt(8 + tier * 4);
        target = a + b;
        cells = [target, target + 1, target - 1, target + 3]..shuffle(rng);
      case Mode.orbit:
        ready += 300;
      case Mode.memory:
        cells = List.generate(6, (i) => i)..shuffle(rng);
        cells = cells.take(2 + tier).toList();
        ready += 400 * cells.length;
        target = cells.first;
      case Mode.rush:
        throw ArgumentError('playlist');
    }
  }

  int lock = 0;
  bool? tap(int value, int ms) {
    if (ms < lock || left(ms) == 0 || (ms < ready && mode != Mode.pulse)) {
      return null;
    }
    lock = ms + 110;
    final ok = switch (mode) {
      Mode.orbit => (position(ms) - .5).abs() <= radius,
      Mode.pulse => ms >= ready,
      _ => value == target,
    };
    if (!ok) {
      mistakes++;
      combo = 0;
      score = max(0, score - 5);
      lock = ms + 350;
      next(ms);
      return false;
    }
    combo++;
    hits++;
    peak = max(peak, combo);
    score +=
        10 +
        min<int>(5, combo - 1) +
        (mode == Mode.pulse ? max<int>(0, 10 - (ms - ready) ~/ 50) : 0);
    if (mode == Mode.memory && ++index < cells.length) {
      target = cells[index];
    } else {
      next(ms);
    }
    return true;
  }
}
