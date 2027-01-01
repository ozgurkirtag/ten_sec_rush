import 'package:flutter_test/flutter_test.dart';
import 'package:ten_sec_rush/relax.dart';
import 'dart:math';

void main() {
  test(
    'every course has a physical route, hazard detection and calibration',
    () {
      final unique = <String>{};
      for (var i = 1; i <= 50; i++) {
        final a = Tilt(i);
        unique.add('${a.goal}${a.walls}${a.holes}');
        a.calibrate(const Vec(2, 4));
        expect(a.sensor(const Vec(2.05, 4.03), 1), const Vec(0, 0));
        expect(a.sensor(const Vec(4, 2), 1).x, greaterThan(0));
        if (i >= 6 && i <= 15) expect(a.holes.length, 4);
        for (final goal in a.path.skip(1)) {
          for (
            int t = 0;
            t < 1200 && a.status == 0 && a.pos.distanceTo(goal) > .035;
            t++
          ) {
            final d = goal - a.pos;
            a.step(
              1 / 60,
              Vec(
                (d.x * 2 - a.velocity.x * .35) /
                    max(1, sqrt(d.x * d.x + d.y * d.y) * 2),
                (d.y * 2 - a.velocity.y * .35) /
                    max(1, sqrt(d.x * d.x + d.y * d.y) * 2),
              ),
            );
          }
        }
        expect(a.status, 1, reason: 'course $i stopped at ${a.pos}');
        final miss = Tilt(i)..pos = a.holes.first;
        miss.step(.02, const Vec(0, 0));
        expect(miss.status, -1);
      }
      expect(unique.length, 50);
    },
  );
  test('walls, friction and frame-independent integration', () {
    final a = Tilt(42), b = Tilt(42);
    for (int i = 0; i < 60; i++) {
      a.step(1 / 60, const Vec(1, 0));
    }
    for (int i = 0; i < 30; i++) {
      b.step(1 / 30, const Vec(1, 0));
    }
    expect(a.pos.distanceTo(b.pos), lessThan(.01));
    expect(a.pos.x, lessThan(10));
    final c = Tilt(33);
    final wall = c.walls.first;
    c.pos = Vec(wall.left + .4, wall.bottom + .4);
    for (int i = 0; i < 40; i++) {
      c.step(.01, const Vec(0, -1));
    }
    expect(c.pos.y, greaterThanOrEqualTo(wall.bottom + Tilt.radius - .001));
  });
  test('hold, line bonuses, backup and one safe rescue', () {
    final a = Blocks(2);
    final old = a.piece;
    expect(a.hold(), true);
    expect(a.held, old);
    expect(a.hold(), false);
    a.spawn(2);
    a.grid.fillRange(117, 135, 1);
    for (final i in [120, 121, 129, 130]) {
      a.grid[i] = 0;
    }
    expect(a.landing, 13);
    expect(a.down(true), 266);
    expect(a.lines, 2);
    expect(a.grid.every((x) => x == 0), true);
    final w = Wallet()..board = a;
    expect(Wallet.decode(w.encode()).encode(), w.encode());
    a.over = true;
    expect(a.rescue(), true);
    a.over = true;
    expect(a.rescue(), false);
    expect(() => Wallet.decode('{'), throwsFormatException);
  });
  test('10k randomized sessions, cap, missions, no duplicate wins', () {
    final random = Random(41);
    int score = 0;
    int count = 0;
    for (int seed = 0; seed < 10000; seed++) {
      final b = Blocks(seed);
      final w = Wallet();
      for (int j = 0; j < 75 && !b.over; j++) {
        switch (random.nextInt(6)) {
          case 0:
            b.rotate();
          case 1:
            b.move(-1);
          case 2:
            b.move(1);
          case 3:
            b.hold();
          default:
            w.points(b.down(random.nextBool()));
        }
        if (b.grid.length != 135 ||
            w.credit != b.score % 1000 ||
            w.lives > 5 ||
            !b.over && !b.fits(b.x, b.y, b.active))
          fail('bad state $seed');
      }
      score += b.score;
      count += b.falls;
    }
    print('Random 10000 scores=$score locks=$count');
    final w = Wallet()..points(990);
    final r = Wallet.decode(w.encode())..points(12);
    expect(r.lives, 1);
    expect(r.credit, 2);
    expect(r.win(1), 105);
    expect(r.win(1), 0);
    expect(r.mission('d', 5, 5, 1), true);
    expect(r.mission('d', 5, 5, 1), false);
    r.mission('w', 25, 25, 2);
    expect(r.lives, 4);
    r.points(7200);
    expect(r.lives, 5);
    for (int i = 0; i < 5; i++) {
      expect(r.spend(), true);
    }
    expect(r.spend(), false);
  });
  test('30 and 60 minute virtual play, valid snapshots and bounded board', () {
    for (int minutes in [30, 60]) {
      var w = Wallet()..board = Blocks(4);
      int elapsed = 0;
      int moves = 0;
      while (elapsed < minutes * 60000) {
        final a = w.board!;
        if (a.over) {
          w.board = Blocks(moves);
          continue;
        }
        // Pick the lowest landing with a small gap and height penalty.
        var best = -1e9, rot = 0, col = 0;
        for (int r = 0; r < 4; r++) {
          final f = Blocks.form(a.piece, r);
          for (int x = 0; x < 9; x++) {
            if (!a.fits(x, 0, f)) continue;
            int y = 0;
            while (a.fits(x, y + 1, f)) {
              y++;
            }
            final cells = f.map((v) => (v.y + y) * 9 + x + v.x).toSet();
            int gaps = 0, full = 0, high = 0;
            for (int i = 0; i < 9; i++) {
              bool seen = false;
              for (int j = 0; j < 15; j++) {
                if (a.grid[j * 9 + i] != 0 || cells.contains(j * 9 + i)) {
                  if (!seen) high += (15 - j) * (15 - j);
                  seen = true;
                } else if (seen) {
                  gaps++;
                }
              }
            }
            for (int j = 0; j < 15; j++) {
              if (List.generate(
                9,
                (i) => j * 9 + i,
              ).every((k) => cells.contains(k) || a.grid[k] != 0))
                full++;
            }
            final rank = full * 90.0 - gaps * 40 - high;
            if (rank > best) {
              best = rank;
              rot = r;
              col = x;
            }
          }
        }
        for (int i = 0; i < rot; i++) {
          a.rotate();
        }
        while (a.x != col && a.move((col - a.x).sign)) {}
        elapsed += (a.landing + 1) * a.delay;
        final delta = a.down(true);
        w.points(delta);
        moves++;
        if (moves % 20 == 0) {
          w = Wallet.decode(w.encode());
        }
        if (w.encode().length > 2500) fail('save growth');
      }
      print(
        'Virtual $minutes min moves=$moves score=${w.board!.score} lines=${w.board!.lines}',
      );
      expect(moves, greaterThan(50));
    }
  });
}
