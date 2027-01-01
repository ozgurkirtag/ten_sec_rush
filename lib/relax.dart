import 'dart:math';
import 'dart:convert';

typedef Cell = Point<int>;
typedef Vec = Point<double>;

class Blocks {
  static const w = 9, h = 15;
  static final shapes = [
    '000110',
    '001020',
    '00100111',
    '00011121',
    '00102011',
    '0001101120',
    '0010200111',
    '00102030',
    '00101121',
    '1001112112',
    '0001021222',
  ];
  final Random random;
  Blocks([int? seed]) : random = Random(seed) {
    piece = pick();
    next = pick();
    spawn(piece);
  }
  final bag = <int>[];
  int pick() {
    if (bag.isEmpty)
      bag.addAll(List.generate(shapes.length, (i) => i)..shuffle(random));
    return bag.removeLast();
  }

  List<int> grid = List.filled(w * h, 0);
  int piece = 0,
      next = 0,
      held = -1,
      turn = 0,
      x = 3,
      y = 0,
      score = 0,
      lines = 0,
      falls = 0;
  bool swapped = false, over = false, rescued = false;
  List<int> cleared = [];
  int get delay => max(470, 1450 - lines ~/ 4 * 45);
  static List<Cell> form(int id, int dir) {
    final s = shapes[id];
    var cells = [
      for (int i = 0; i < s.length; i += 2)
        Cell(int.parse(s[i]), int.parse(s[i + 1])),
    ];
    for (int j = 0; j < dir; j++) {
      final b = cells.map((c) => c.y).reduce(max);
      cells = [for (final c in cells) Cell(b - c.y, c.x)];
    }
    return cells;
  }

  late List<Cell> active;
  void spawn(int n) {
    piece = n;
    turn = y = 0;
    active = form(n, 0);
    x = (w - 1 - active.map((c) => c.x).reduce(max)) ~/ 2;
    over = !fits(x, y, active);
  }

  bool fits(int a, int b, List<Cell> shape) => shape.every((c) {
    final i = c.x + a, j = c.y + b;
    return i >= 0 && i < w && j >= 0 && j < h && grid[j * w + i] == 0;
  });
  bool move(int dx) {
    if (over || dx.abs() != 1 || !fits(x + dx, y, active)) return false;
    x += dx;
    return true;
  }

  bool rotate() {
    if (over) return false;
    final rotated = form(piece, (turn + 1) % 4);
    for (final d in [0, -1, 1, -2, 2]) {
      if (fits(x + d, y, rotated)) {
        turn = (turn + 1) % 4;
        active = rotated;
        x += d;
        return true;
      }
    }
    return false;
  }

  bool hold() {
    if (over || swapped) return false;
    final a = held;
    held = piece;
    swapped = true;
    if (a < 0) {
      spawn(next);
      next = pick();
    } else {
      spawn(a);
    }
    return true;
  }

  int get landing {
    var a = y;
    while (fits(x, a + 1, active)) {
      a++;
    }
    return a;
  }

  int down([bool hard = false]) {
    if (over) return 0;
    if (!hard && fits(x, y + 1, active)) {
      y++;
      return 0;
    }
    y = landing;
    for (final c in active) {
      grid[(y + c.y) * w + x + c.x] = piece + 1;
    }
    falls++;
    swapped = false;
    cleared = [
      for (var j = 0; j < h; j++)
        if (!grid.sublist(j * w, (j + 1) * w).contains(0)) j,
    ];
    if (cleared.isNotEmpty) {
      grid = [
        ...List.filled(cleared.length * w, 0),
        for (var j = 0; j < h; j++)
          if (!cleared.contains(j)) ...grid.sublist(j * w, (j + 1) * w),
      ];
    }
    lines += cleared.length;
    final delta =
        6 + 80 * cleared.length + 50 * cleared.length * (cleared.length - 1);
    score += delta;
    spawn(next);
    next = pick();
    return delta;
  }

  bool rescue() {
    if (!over || rescued) return false;
    rescued = true;
    grid.fillRange(0, w * 5, 0);
    spawn(piece);
    return !over;
  }

  Map<String, dynamic> dump() => {
    'g': grid,
    'b': bag,
    'v': [piece, next, held, turn, x, y, score, lines, falls],
    's': swapped,
    'o': over,
    'r': rescued,
  };
  static Blocks restore(Map data) {
    final b = Blocks();
    b.bag
      ..clear()
      ..addAll((data['b'] as List).cast<int>());
    b.grid = List<int>.from(data['g']);
    final a = List<int>.from(data['v']);
    b.piece = a[0];
    b.next = a[1];
    b.held = a[2];
    b.turn = a[3];
    b.x = a[4];
    b.y = a[5];
    b.score = a[6];
    b.lines = a[7];
    b.falls = a[8];
    b.swapped = data['s'];
    b.over = data['o'];
    b.rescued = data['r'];
    if (b.grid.length != w * h ||
        b.grid.any((v) => v < 0 || v > shapes.length) ||
        a.length != 9 ||
        a.skip(3).any((v) => v < 0) ||
        a[3] > 3 ||
        b.held < -1 ||
        b.held >= shapes.length ||
        [...b.bag, b.next, b.piece].any((v) => v < 0 || v >= shapes.length) ||
        b.x >= w ||
        b.y >= h)
      throw const FormatException();
    b.active = form(b.piece, b.turn);
    if (!b.over && !b.fits(b.x, b.y, b.active)) throw const FormatException();
    return b;
  }
}

class Tilt {
  static const radius = .32;
  final int level;
  Vec pos = const Vec(5, 13),
      velocity = const Vec(0, 0),
      zero = const Vec(0, 0),
      filtered = const Vec(0, 0);
  final walls = <Rectangle<double>>[], holes = <Vec>[], path = <Vec>[];
  late final Vec goal;
  int status = 0;
  Tilt(this.level) {
    if (level < 1 || level > 50) throw RangeError.range(level, 1, 50);
    final rng = Random(level * 991);
    goal = Vec(1.2 + ((level * 17) % 49) * .155, 1.0);
    final count = level <= 15
        ? 0
        : level <= 25
        ? 2
        : level <= 35
        ? 3
        : level <= 45
        ? 4
        : 5;
    final width = level <= 25
        ? 3.5
        : level <= 35
        ? 2.45
        : level <= 45
        ? 1.95
        : 1.65;
    path.add(pos);
    for (int i = 0; i < count; i++) {
      final y = 13 - (i + 1) * 12 / (count + 1);
      final left = (i + level).isEven;
      final margin = .45 + rng.nextDouble() * 1.65;
      final edge = left ? margin : 10 - margin - width;
      walls.addAll([
        Rectangle(0, y - .14, edge, .28),
        Rectangle(edge + width, y - .14, 10 - edge - width, .28),
      ]);
      final gate = edge + width / 2;
      path.addAll([Vec(gate, y + .87), Vec(gate, y - .87)]);
    }
    path.add(goal);
    for (
      int i = 0;
      i < 500 &&
          holes.length <
              (level <= 5
                  ? 1
                  : level <= 15
                  ? 4
                  : 4 + count);
      i++
    ) {
      final a = Vec(.8 + rng.nextDouble() * 8.4, 1.1 + rng.nextDouble() * 10.8);
      if (a.distanceTo(goal) < 1.6 ||
          holes.any((b) => a.distanceTo(b) < 1.25) ||
          walls.any((w) => near(a, w, .62)))
        continue;
      var clear = true;
      for (int j = 1; j < path.length; j++) {
        final b = path[j - 1], d = path[j] - b;
        final t =
            (((a.x - b.x) * d.x + (a.y - b.y) * d.y) / (d.x * d.x + d.y * d.y))
                .clamp(0, 1);
        if (a.distanceTo(b + d * t) < 1.05) clear = false;
      }
      if (clear) holes.add(a);
    }
  }
  static bool near(Vec a, Rectangle<double> w, double r) =>
      a.x > w.left - r &&
      a.x < w.right + r &&
      a.y > w.top - r &&
      a.y < w.bottom + r;
  void calibrate(Vec v) {
    zero = v;
    filtered = velocity = const Vec(0, 0);
  }

  Vec sensor(Vec v, double gain, [double elapsed = .02]) {
    final raw = v - zero;
    final keep = exp(-elapsed.clamp(.005, .08) / .046);
    filtered = filtered * keep + raw * (1 - keep);
    double axis(double x) =>
        x.abs() < .13 ? 0.0 : (x * gain / 3.6).clamp(-1.0, 1.0);
    return Vec(axis(filtered.x), axis(filtered.y));
  }

  void step(double dt, Vec force) {
    if (status != 0) return;
    var x = pos.x, y = pos.y, vx = velocity.x, vy = velocity.y;
    bool free(double a, double b) {
      if (a < radius || a > 10 - radius || b < radius || b > 14 - radius)
        return false;
      for (final wall in walls) {
        if (b > wall.top - radius &&
            b < wall.bottom + radius &&
            a > wall.left - radius &&
            a < wall.right + radius)
          return false;
      }
      return true;
    }

    bool inside(Vec target, double r) {
      final dx = x - target.x, dy = y - target.y;
      return dx * dx + dy * dy < r * r;
    }

    const interval = 1 / 120;
    final friction = exp(-3.9 * interval);
    for (double left = dt.clamp(0.0, .15); left > 1e-10; left -= interval) {
      final h = min(left, interval);
      final drag = h == interval ? friction : exp(-3.9 * h);
      vx = (vx * drag + force.x * 30 * h).clamp(-7.0, 7.0);
      vy = (vy * drag + force.y * 30 * h).clamp(-7.0, 7.0);
      if (free(x + vx * h, y)) {
        x += vx * h;
      } else {
        vx *= -.28;
      }
      if (free(x, y + vy * h)) {
        y += vy * h;
      } else {
        vy *= -.28;
      }
      if (inside(goal, .49)) {
        status = 1;
        break;
      }
      for (final hole in holes) {
        if (inside(hole, .42)) {
          status = -1;
          break;
        }
      }
      if (status != 0) break;
    }
    if (force.x == 0 && vx.abs() < .015) vx = 0;
    if (force.y == 0 && vy.abs() < .015) vy = 0;
    velocity = Vec(vx, vy);
    pos = Vec(x, y);
  }
}

class Wallet {
  int lives = 0,
      credit = 0,
      blockHigh = 0,
      helpHigh = 0,
      rows = 0,
      ballScore = 0,
      blocks = 0,
      chains = 0,
      plays = 0,
      spent = 0,
      ads = 0;
  final cleared = <int>{};
  final missions = <String, int>{};
  Blocks? board;
  void grant(int n) {
    lives = min(5, lives + n);
  }

  void points(int n) {
    if (n <= 0) return;
    credit += n;
    grant(credit ~/ 1000);
    credit %= 1000;
  }

  bool spend() {
    if (lives <= 0) return false;
    lives--;
    spent++;
    return true;
  }

  bool mission(String key, int n, int goal, int reward) {
    final old = missions[key] ?? 0;
    if (old >= goal || n <= 0) return false;
    missions[key] = min(goal, old + n);
    if (missions[key] == goal) {
      grant(reward);
      return true;
    }
    return false;
  }

  int win(int level) {
    if (level < 1 || level > 50 || !cleared.add(level)) return 0;
    final v = 100 + level * 5;
    ballScore += v;
    return v;
  }

  String encode() => jsonEncode({
    'v': [
      lives,
      credit,
      blockHigh,
      helpHigh,
      rows,
      ballScore,
      blocks,
      chains,
      plays,
      spent,
      ads,
    ],
    'levels': cleared.toList(),
    'tasks': missions,
    'board': board?.dump(),
  });
  static Wallet decode(String raw) {
    final m = jsonDecode(raw);
    final a = List<int>.from(m['v']);
    if (a.length != 11 || a.any((x) => x < 0) || a[0] > 5 || a[1] >= 1000)
      throw const FormatException();
    final w = Wallet()
      ..lives = a[0]
      ..credit = a[1]
      ..blockHigh = a[2]
      ..helpHigh = a[3]
      ..rows = a[4]
      ..ballScore = a[5]
      ..blocks = a[6]
      ..chains = a[7]
      ..plays = a[8]
      ..spent = a[9]
      ..ads = a[10];
    w.cleared.addAll((m['levels'] as List).cast<int>());
    w.missions.addAll(Map<String, int>.from(m['tasks']));
    if (m['board'] != null) w.board = Blocks.restore(m['board']);
    return w;
  }
}
