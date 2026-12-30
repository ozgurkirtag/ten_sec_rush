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
  for (final lang in ['en']) {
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
                  .toImage(pixelRatio: 1.8);
          File('/tmp/film/$id.png').writeAsBytesSync(
            (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!.buffer.asUint8List(),
          );
          image.dispose();
        });
      }

      await tester.tap(find.byType(FilledButton).first);
      await tester.pumpAndSettle();
      int frame = 0;
      Future<void> snap() async {
        await tester.pump(const Duration(milliseconds: 80));
        await shot((frame++).toString().padLeft(4, '0'));
      }

      await snap();
      for (final mode in [Mode.match, Mode.orbit, Mode.math]) {
        state.play(mode);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 3000));
        for (int i = 0; i < 36; i++) {
          if (mode == Mode.orbit) {
            if (state.ms >= state.r.ready &&
                (state.r.position(state.ms) - .5).abs() < .13) {
              state.hit(0);
            }
          } else if (i % 9 == 8) {
            state.hit(state.r.target);
          }
          await snap();
        }
      }
      await tester.pump(const Duration(seconds: 8));
      for (int i = 0; i < 14; i++) {
        await snap();
      }
    });
  }
}
