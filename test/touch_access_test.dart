import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/arcade.dart';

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
    s.launch(Circuit.rush);
    await t.pump();
    await t.pump(const Duration(milliseconds: 2500));
    final target = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == 'Safe',
    );
    final risk = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == 'Timing',
    );
    expect(target, findsOneWidget);
    expect(risk, findsOneWidget);
    expect(t.getSize(target).shortestSide, greaterThanOrEqualTo(48));
    final first = await t.startGesture(t.getCenter(target), pointer: 1);
    final second = await t.startGesture(t.getCenter(risk), pointer: 2);
    await t.pump();
    await first.up();
    await second.up();
    expect(s.run!.hits, 1);
    expect(s.run!.errors, 0);
    expect(
      find.byWidgetPredicate((w) => w is CustomPaint && w.painter is Spark),
      findsNothing,
    );
    await t.pump(const Duration(milliseconds: 6700));
    expect(s.run!.squeeze, greaterThan(0));
    expect(t.getSize(target).shortestSide, greaterThanOrEqualTo(48));
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    expect(s.page, 'result');
  });
}
