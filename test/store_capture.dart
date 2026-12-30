import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/arcade.dart';

void main() {
  for (final lang in ['en', 'tr']) {
    testWidgets('full session $lang', (tester) async {
      final capture = Platform.environment['CAPTURE'] == '1';
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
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
                  .toImage(pixelRatio: id.startsWith('/') ? 2 : 3);
          File(
            id.startsWith('/') ? '$id.png' : 'store/v3/$lang/$id.png',
          ).writeAsBytesSync(
            (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!.buffer.asUint8List(),
          );
          image.dispose();
        });
      }

      await tester.tap(find.byType(FilledButton).first);
      await tester.pumpAndSettle();

      Future<void> wait(int ms) => tester.pump(Duration(milliseconds: ms));
      Future<void> launch(Circuit c) async {
        state.launch(c);
        await tester.pump();
        await wait(1800);
      }

      Future<void> perform(int count) async {
        final a = state.run!;
        for (int i = 0; i < count; i++) {
          await wait(a.center - a.age);
          state.strike(a, a.risk);
          await tester.pump();
          await wait(a.span - a.age);
        }
      }

      await launch(Circuit.ghost);
      await perform(5);
      await wait(10000);
      await tester.pumpAndSettle();
      state.go('home');
      await tester.pumpAndSettle();
      await shot('01-home');
      await launch(Circuit.rush);
      await perform(4);
      await wait(485);
      await shot('02-rush');
      state.strike(state.run!, state.run!.risk);
      await wait(100);
      await shot('03-perfect');
      await wait(9000);
      await tester.pumpAndSettle();
      await shot('04-result');
      await launch(Circuit.ghost);
      await perform(2);
      await wait(520);
      await shot('05-ghost');
      await launch(Circuit.chaos);
      await perform(6);
      await wait(10000);
      await tester.pumpAndSettle();
      await shot('06-chaos');
      state.go('classic');
      await tester.pumpAndSettle();
      await shot('07-classic');
      await launch(Circuit.daily);
      await perform(3);
      await wait(495);
      await shot('08-daily');
      state.go('home');
      await tester.pumpAndSettle();
      if (lang == 'en' && Platform.environment['FILM'] == '1') {
        int frame = 0;
        Future<void> film() async {
          await shot('/tmp/rushfinal/${(frame++).toString().padLeft(4, '0')}');
        }

        for (int i = 0; i < 20; i++) {
          await film();
        }
        state.launch(Circuit.rush);
        await tester.pump();
        for (int i = 0; i < 268; i++) {
          await wait(50);
          final a = state.run!;
          if (state.page == 'game' && state.ms >= 0 && !a.used && a.exact) {
            state.strike(a, a.beat % 3 == 2 ? a.safe : a.risk);
            await tester.pump();
          }
          await film();
        }
      }
    }, timeout: const Timeout(Duration(minutes: 8)));
  }
}
