import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/arcade.dart';
import 'package:ten_sec_rush/engine.dart';

void main() {
  test('event-based Perfect at 15/30/60/90/120 Hz and late delivery', () {
    for (final hz in [15, 30, 60, 90, 120]) {
      for (final event in [649, 650, 749, 750]) {
        for (final late in [false, true]) {
          final frame = (event * hz ~/ 1000 + (late ? 1 : 0)) * 1000 ~/ hz;
          final clock = BeatClock()
            ..sync(
              Duration(milliseconds: 90000 + frame),
              Duration(milliseconds: 1800 + frame),
              1800,
            );
          final a = CircuitRun(Circuit.rush, 10)..tick(frame);
          final stamp = clock.at(Duration(milliseconds: 90000 + event), frame);
          expect(a.pointer(a.risk, stamp), true);
          expect(a.perfect, event >= 650 && event < 750);
          expect(a.now, greaterThanOrEqualTo(frame));
          expect(a.pointer(a.safe, event + 1), isNull);
        }
      }
    }
    final a = CircuitRun(Circuit.rush, 10)..tick(999);
    expect(a.pointer(a.safe, 1050), isNull);
  });
  test('ten powers alter actual play', () {
    CircuitRun run([Power? p]) {
      final a = CircuitRun(Circuit.chaos, 9);
      if (p != null) a.powers.add(p);
      a.reset();
      return a;
    }

    CircuitRun chain(Power? p, int count, {int offset = 0}) {
      final a = run(p);
      for (int i = 0; i < count; i++) {
        a.tick(a.start + (i == 0 ? 0 : a.span));
        a.tap(a.safe, a.start + a.center + offset);
      }
      return a;
    }

    expect(Power.values.length, 10);
    expect(chain(Power.prism, 1).score, chain(null, 1).score + 5);
    expect(chain(Power.lens, 1, offset: 65).perfect, true);
    final v = chain(Power.vault, 1);
    final pot = v.pot;
    v.tick(1500);
    v.tap(v.trap, 1501);
    expect(v.pot, pot);
    expect(chain(Power.interest, 2).score, chain(null, 2).score + 2);
    expect(chain(Power.cell, 3).canSpend, true);
    expect(chain(Power.dynamo, 2).canSpend, true);
    expect(chain(Power.flare, 4).score, greaterThan(chain(null, 4).score));
    expect(chain(Power.ember, 4).boost, chain(null, 4).boost + 700);
    expect((chain(Power.buffer, 1)..tick(3000)).combo, 1);
    expect(chain(Power.link, 3).score, chain(null, 3).score + 3);
  });
  Future<RushState> open(WidgetTester t) async {
    SharedPreferences.setMockInitialValues({
      'intro': true,
      'tr': false,
      'sound': false,
      'haptic': false,
    });
    await t.pumpWidget(Rush(await SharedPreferences.getInstance()));
    return t.state<RushState>(find.byType(Rush));
  }

  testWidgets('50 levels, 30 badges, 20 unlocks and base skin', (t) async {
    final s = await open(t);
    expect(s.achievements.length, 30);
    expect(s.achievements.where((b) => b.$2), isEmpty);
    for (int i = 0; i <= 50; i++) {
      await s.p.setInt('xp', i * 200);
      expect(s.level, i < 50 ? i + 1 : 50);
      final buttons = s
          .collection()
          .whereType<Wrap>()
          .first
          .children
          .whereType<IconButton>()
          .toList();
      expect(
        buttons.where((b) => b.onPressed != null).length,
        i < 21 ? i + 1 : 21,
      );
      if (i < 21) {
        buttons[i].onPressed!();
        expect(s.accent, skins[i]);
      }
    }
    expect(skins.toSet().length, 21);
    for (final k in [
      'peak',
      for (final m in Mode.values) s.best(m),
      'perfects',
      'risks',
      'saves',
      'bursts',
      'secrets',
      'boosts',
      'extensions',
      'comebacks',
      'synergies',
      'clean',
      'ghostWin',
      'dailyWin',
      'arc.rush',
      'arc.chaos',
      'arc.ghost',
      'rounds3',
      'hits3',
      'points3',
      'classicHits',
    ]) {
      await s.p.setInt(k, 10000);
    }
    expect(s.achievements.where((b) => b.$2).length, 30);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });
  testWidgets('friend code seed, share card and immediate replay', (t) async {
    final s = await open(t);
    s.go('classic');
    await t.pumpAndSettle();
    final enter = find.text('Enter friend code');
    await t.ensureVisible(enter);
    await t.pumpAndSettle();
    await t.tap(enter);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Try R3-2-123-100');
    await t.tap(find.text('Play'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(s.seed, 123);
    expect(s.friend, 100);
    await t.pump(const Duration(seconds: 2));
    s.start();
    await t.pump();
    await t.pump(const Duration(milliseconds: 3200));
    s.hit(s.r.target);
    await t.pump(const Duration(seconds: 11));
    await t.pumpAndSettle();
    expect(s.total, greaterThan(0));
    expect(s.invite, 'R4-2-123-${s.total}');
    String? captured;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(native, (call) async {
      if (call.method == 'card') {
        captured = (call.arguments as List)[2] as String;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(native, null));
    await t.ensureVisible(find.text('Share'));
    await t.pumpAndSettle();
    await t.tap(find.text('Share'));
    await t.pump();
    expect(captured, contains(s.invite));
    await t.ensureVisible(find.text('Replay'));
    await t.pumpAndSettle();
    await t.tap(find.text('Replay'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(s.ms, greaterThanOrEqualTo(0));
    s.go('home');
    await t.pumpAndSettle();
  });
}
