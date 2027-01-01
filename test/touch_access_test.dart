import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/engine.dart';

void main() {
  testWidgets('two physical pointers, reduced motion and large type', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 640);
    t.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({
      'intro': true,
      'haptic': false,
      'sound': false,
      'calm': true,
      'tr': false,
    });
    final p = await SharedPreferences.getInstance();
    await t.pumpWidget(Rush(p));
    final s = t.state<RushState>(find.byType(Rush));
    expect(s.calm, true);
    s.play(Mode.math);
    await t.pump();
    await t.pump(const Duration(milliseconds: 3100));
    final target = find.text('${s.r.target}').last;
    final first = await t.startGesture(t.getCenter(target), pointer: 1);
    final second = await t.startGesture(t.getCenter(target), pointer: 2);
    await first.up();
    await second.up();
    await t.pump();
    expect(s.r.hits, 1);
    s.newBlocks();
    await t.pump();
    expect(
      t.getSize(find.byTooltip('Drop')).shortestSide,
      greaterThanOrEqualTo(48),
    );
    s.go('home');
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });
}
