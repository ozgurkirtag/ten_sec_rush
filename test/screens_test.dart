import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/engine.dart';

void main() {
  for (final lang in ['en', 'tr']) {
    testWidgets('full session $lang', (tester) async {
      final capture = Platform.environment['CAPTURE'] == '1';
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      final key = GlobalKey();
      if (capture) {
        await tester.runAsync(() async {
          final path = Platform.environment['FONT_DIR'];
          for (final font in ['Roboto', 'MaterialIcons']) {
            final loader = FontLoader(font);
            for (final f
                in font == 'Roboto'
                    ? ['Roboto-Regular.ttf', 'Roboto-Bold.ttf']
                    : ['MaterialIcons-Regular.otf']) {
              loader.addFont(
                Future.value(
                  ByteData.sublistView(File('$path/$f').readAsBytesSync()),
                ),
              );
            }
            await loader.load();
          }
        });
      }
      SharedPreferences.setMockInitialValues({
        'tr': lang == 'tr',
        'sound': false,
        'haptic': false,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(RepaintBoundary(key: key, child: Rush(prefs)));
      final state = tester.state<RushState>(find.byType(Rush));
      Future<void> shot(String id) async {
        if (!capture) return;
        await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 3);
          File('store/$lang-$id.png').writeAsBytesSync(
            (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!.buffer.asUint8List(),
          );
          image.dispose();
        });
      }

      await tester.tap(find.byType(FilledButton).first);
      await tester.pumpAndSettle();
      await shot('home');
      for (final m in Mode.values.take(5)) {
        state.play(m);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 3200));
        expect(state.ms, 200);
        if (m == Mode.pulse) {
          await tester.pump(Duration(milliseconds: state.r.ready));
        }
        if (m == Mode.math) {
          for (int i = 0; i < 5; i++) {
            await tester.tap(find.text('${state.r.target}').last);
            await tester.pump(const Duration(milliseconds: 400));
          }
          expect(state.r.score, 60);
        }
        await shot(m.name);
        await tester.pump(Duration(milliseconds: 10000 - state.ms));
        await tester.pumpAndSettle();
        expect(state.page, 'result');
        if (m == Mode.math) await shot('result');
      }
      state.play(Mode.rush);
      final modes = <Mode>{};
      for (int i = 0; i < 3; i++) {
        modes.add(state.r.mode);
        await tester.pump();
        await tester.pump(const Duration(seconds: 13));
      }
      expect(modes.length, 3);
      expect(state.page, 'result');
      tester.view.physicalSize = const Size(320, 568);
      state.go('home');
      await tester.pumpAndSettle();
      state.go('settings');
      await tester.pumpAndSettle();
    });
  }
}
