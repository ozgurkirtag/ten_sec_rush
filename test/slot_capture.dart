import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/engine.dart';

import 'package:ten_sec_rush/ads.dart';
import 'package:flutter/foundation.dart';

void main() {
  for (final lang in ['tr']) {
    testWidgets('full session $lang', (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel("rush/gravity"),
        (call) async => null,
      );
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
      debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      SharedPreferences.setMockInitialValues({
        'tr': lang == 'tr',
        'sound': false,
        'musicOn': false,
        'haptic': false,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: Stack(
            textDirection: TextDirection.ltr,
            children: [
              Rush(prefs),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 64,
                child: ColoredBox(
                  color: const Color(0xff313557),
                  child: Center(
                    child: Text(
                      "BANNER • ALAN TESTİ",
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      final state = tester.state<RushState>(find.byType(Rush));
      Future<void> shot(String id) async {
        if (!capture) return;
        await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: id.startsWith('/') ? 2 : 3);
          File(
            id.startsWith('/') ? '$id.png' : 'store/v4/$lang/$id.png',
          ).writeAsBytesSync(
            (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!.buffer.asUint8List(),
          );
          image.dispose();
        });
      }

      expect(BreakAds.testing, true);
      expect(BreakAds.live, false);
      for (final name in ['home', 'challenge', 'blocks', 'tilt']) {
        if (name == 'challenge') state.play(Mode.math);
        if (name == 'blocks') state.newBlocks();
        if (name == 'tilt') state.newBall(24);
        await tester.pump();
        if (name == 'challenge')
          await tester.pump(const Duration(milliseconds: 3500));
        final rect = tester.getRect(find.byType(SafeBanner));
        expect(rect.height, 80);
        expect(rect.bottom, 640);
        if (name == 'blocks')
          expect(
            tester.getRect(find.byTooltip('Bırak')).bottom,
            lessThanOrEqualTo(rect.top),
          );
        await shot('/tmp/slots4/$name');
      }
      state.go('home');
      await tester.pumpAndSettle();
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
