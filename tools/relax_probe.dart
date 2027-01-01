// Standalone engine stress probe. This is not a GPU or battery benchmark.
import 'dart:io';
import 'dart:math';
import '../lib/relax.dart';

void main() {
  final rng = Random(420);
  final w = Wallet();
  int collisions = 0, saves = 0, peak = 0;
  final watch = Stopwatch()..start();
  for (int i = 1; i <= 50; i++) {
    final award = w.win(i);
    w.points(award);
    if (w.win(i) != 0 ||
        w.ballScore != i * 100 + 5 * i * (i + 1) ~/ 2 ||
        w.credit != w.ballScore % 1000)
      throw StateError('credit $i');
    if (w.lives > 0) w.spend();
  }
  print(
    'Unique course points ${w.ballScore}, spent ${w.spent}, carry ${w.credit}',
  );
  var track = Tilt(50);
  w.board = Blocks(42);
  for (int i = 1; i <= 216000; i++) {
    if (track.status != 0) {
      collisions++;
      track = Tilt(1 + rng.nextInt(50));
    }
    final force = track.sensor(Vec(sin(i * .02) * 4, cos(i * .015) * 4), 1);
    track.step(1 / 60, force);
    if (track.pos.x < Tilt.radius ||
        track.pos.x > 10 - Tilt.radius ||
        track.pos.y < Tilt.radius ||
        track.pos.y > 14 - Tilt.radius)
      throw StateError('Bounds');
    if (i % 12 == 0) {
      final b = w.board!;
      if (b.over) {
        w.board = Blocks(i);
        continue;
      }
      if (rng.nextBool()) b.rotate();
      b.move(rng.nextBool() ? 1 : -1);
      w.points(b.down());
      final raw = w.encode();
      peak = max(peak, raw.length);
      if (i % 60 == 0) {
        final decoded = Wallet.decode(raw);
        if (decoded.encode() != raw) throw StateError('Restore');
        w.board = decoded.board;
        saves++;
      }
    }
    if (i == 108000 || i == 216000)
      print(
        'Virtual minutes ${i ~/ 3600}, restores $saves, outcomes $collisions, max save chars $peak, Dart process RSS ${ProcessInfo.currentRss ~/ 1024} KiB, wall time ${watch.elapsedMilliseconds} ms',
      );
  }
}
