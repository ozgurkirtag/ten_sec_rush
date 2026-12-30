import 'dart:math';

// Android pointer times and raw frame times use the same monotonic clock.
class BeatClock {
  Duration? origin;
  void sync(Duration frame, Duration elapsed, int countdown) {
    origin = frame - elapsed + Duration(milliseconds: countdown);
  }

  int at(Duration? stamp, int rendered) {
    if (stamp == null || stamp == Duration.zero || origin == null) {
      return rendered;
    }
    final event = (stamp - origin!).inMilliseconds;
    // Some embedders and synthetic events use a different epoch.
    return (event - rendered).abs() > 60000 ? rendered : event;
  }
}

enum Circuit { rush, chaos, ghost, daily }

enum Power {
  prism('aim'),
  lens('aim'),
  vault('bank'),
  interest('bank'),
  cell('flux'),
  dynamo('flux'),
  flare('heat'),
  ember('heat'),
  buffer('chain'),
  link('chain');

  final String tag;
  const Power(this.tag);
}

class CircuitRun {
  final Circuit kind;
  final int seed;
  CircuitRun(this.kind, this.seed) {
    reset();
  }
  final powers = <Power>{};
  final log = <int>[];
  int pressed = -1,
      stage = 1,
      total = 0,
      bank = 0,
      pot = 0,
      energy = 0,
      now = 0,
      end = 10000,
      start = 0,
      beat = 0,
      combo = 0,
      peak = 0,
      last = -3000,
      lock = 0,
      boost = 0,
      hits = 0,
      errors = 0,
      perfects = 0,
      risks = 0,
      saves = 0,
      bursts = 0,
      secrets = 0,
      boosts = 0,
      extensions = 0,
      pattern = 0,
      comebacks = 0,
      synergies = 0;
  bool used = false,
      perfect = false,
      secret = false,
      shield = false,
      spent = false;
  late List<int> pads;
  bool get chaos => kind == Circuit.chaos;
  int get score => total + bank + pot;
  int get span =>
      [1050, 960, 880, 780, 740, 1060, 970, 800, 740, 700, 970][beat % 11];
  int get age => now - start;
  int get center => span * 2 ~/ 3;
  int get width => 100 + (powers.contains(Power.lens) ? 60 : 0);
  bool get flashBeat => beat % 5 == 2;
  bool get quick => flashBeat && age < 420;
  bool get exact => age >= center - width ~/ 2 && age < center + width ~/ 2;
  bool get open => age >= center - 200 && age < center + 180;
  int get window => powers.contains(Power.buffer) ? 2500 : 2000;
  bool get hot => now < boost;
  bool get warning => now >= 5200 && now < 6500;
  double get squeeze => ((now - 6500) / 1900).clamp(0, 1);
  bool get danger => age < 200;
  int get remaining => max(0, end - now);
  int get safe => pads[beat % 4];
  int get risk => pads[(beat + 1) % 4];
  int get trap => pads[(beat + 2) % 4];
  int get cost => powers.contains(Power.cell) ? 3 : 4;
  bool get canSpend => energy >= cost && !spent && remaining > 0;
  void layout() {
    pads = [0, 1, 2, 3]..shuffle(Random(seed + stage * 101 + beat * 997));
  }

  void reset() {
    start = beat = now = lock = combo = boost = pattern = 0;
    last = -3000;
    bank = pot = energy = 0;
    end = 10000;
    spent = used = perfect = secret = false;
    shield = powers.contains(Power.vault);
    layout();
  }

  List<Power> get choices {
    final deck = Power.values.where((x) => !powers.contains(x)).toList()
      ..shuffle(Random(seed + stage));
    if (powers.isNotEmpty) {
      final pair = deck.firstWhere((p) => p.tag == powers.first.tag);
      deck.remove(pair);
      deck.insert(0, pair);
    }
    return deck.take(3).toList();
  }

  bool choose(Power p) {
    if (!chaos || stage >= 3 || remaining > 0 || !choices.contains(p)) {
      return false;
    }
    total += bank + pot;
    if (powers.any((a) => a.tag == p.tag)) synergies++;
    powers.add(p);
    stage++;
    reset();
    return true;
  }

  void tick(int ms) {
    if (ms < now) return;
    now = min(ms, end);
    while (age >= span) {
      start += span;
      beat++;
      used = false;
      layout();
    }
    if (now - last > window) {
      combo = pattern = 0;
    }
  }

  void mark() {
    log.addAll([now, score]);
  }

  bool save() {
    if (pot == 0 || remaining == 0) return false;
    bank += pot;
    combo = pattern = 0;
    last = -3000;
    pot = 0;
    saves++;
    mark();
    return true;
  }

  bool spend(bool time) {
    if (!canSpend) return false;
    energy -= cost;
    spent = true;
    if (time) {
      end += 1000;
      extensions++;
    } else {
      bank += 22;
      boosts++;
    }
    mark();
    return true;
  }

  // A delayed pointer can still hit the visible beat, never its successor.
  bool? pointer(int pad, int event) {
    if (event < start ||
        event >= start + span ||
        event >= end ||
        remaining == 0 ||
        event < now - 100 ||
        used ||
        (log.isNotEmpty && event < log[log.length - 2])) {
      return null;
    }
    final rendered = now;
    if (event < now) now = event;
    final result = tap(pad, event);
    tick(rendered);
    return result;
  }

  bool? tap(int pad, int ms) {
    if (ms < now || pad < 0 || pad > 3) return null;
    tick(ms);
    if (used || now < lock || remaining == 0 || danger) return null;
    lock = now + 135;
    pressed = pad;
    used = true;
    perfect = secret = false;
    final red = pad == risk;
    if (pad != safe && !(red && open)) {
      if (shield) {
        shield = false;
      } else {
        pot = 0;
      }
      combo = pattern = 0;
      errors++;
      mark();
      return false;
    }
    perfect = exact;
    hits++;
    combo++;
    peak = max(peak, combo);
    last = now;
    if (red) risks++;
    if (perfect) perfects++;
    int points = (red ? 19 : 10) + min<int>(combo - 1, 5) + (perfect ? 8 : 0);
    if (quick && !red) points += 21;
    if (powers.contains(Power.prism) && perfect) points += 5;
    if (powers.contains(Power.link) && combo >= 3) points += 3;
    if (powers.contains(Power.interest) && bank > 0) points += 2;
    if (errors > 0 && comebacks == 0 && perfect) {
      points += 6;
      comebacks++;
    }
    pattern = ((pattern << 1) | (red ? 1 : 0)) & 7;
    if (combo >= 3 && pattern == 5 && perfect) {
      secret = true;
      points += 7;
      secrets++;
    }
    if (combo == 4 || combo == 8) {
      boost = now + (powers.contains(Power.ember) ? 2200 : 1500);
      bursts++;
    }
    if (hot) points = points * (powers.contains(Power.flare) ? 17 : 14) ~/ 10;
    if (synergies > 0) points = points * 11 ~/ 10;
    energy = spent
        ? 0
        : min(
            cost,
            energy + 1 + (powers.contains(Power.dynamo) && perfect ? 1 : 0),
          );
    bank += 6;
    pot += points - 6;
    mark();
    return true;
  }

  static int ghostAt(List<int> trace, int time) {
    var score = 0;
    for (var i = 0; i + 1 < trace.length && trace[i] <= time; i += 2) {
      score = trace[i + 1];
    }
    return score;
  }
}
