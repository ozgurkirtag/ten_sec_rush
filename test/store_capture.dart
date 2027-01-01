import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/engine.dart';

import 'package:ten_sec_rush/relax.dart';

void main() {
  for (final lang in ['en', 'tr']) {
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
      SharedPreferences.setMockInitialValues({
        'tr': lang == 'tr',
        'sound': false,
        'musicOn': false,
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
            id.startsWith('/') ? '$id.png' : 'store/v4/$lang/$id.png',
          ).writeAsBytesSync(
            (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!.buffer.asUint8List(),
          );
          image.dispose();
        });
      }

      int frame = 0;
      final film = lang == 'en' && Platform.environment['FILM'] == '1';
      Future<void> frames(int n) async {
        for (int j = 0; j < n; j++) {
          await tester.pump(const Duration(milliseconds: 50));
          if (film)
            await shot('/tmp/film43/${(frame++).toString().padLeft(4, "0")}');
        }
      }

      final s = state;
      s.wallet.points(1820);
      s.wallet.cleared.addAll(List.generate(19, (i) => i + 1));
      s.refresh();
      await tester.pumpAndSettle();
      await shot('01-home');
      if (film) await frames(20);
      s.go('classic');
      await tester.pumpAndSettle();
      await shot('02-challenge');
      if (film) await frames(18);
      s.play(Mode.math);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 3200));
      for (int i = 0; i < 5; i++) {
        s.hit(s.r.target);
        await frames(14);
      }
      await shot('03-sum');
      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      await shot('04-life');
      s.go('home');
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -550));
      await tester.pumpAndSettle();
      await shot('05-missions');
      s.wallet.board = Blocks(7);
      s.newBlocks();
      await tester.pump();
      for (int k = 0; k < 14; k++) {
        final a = s.blocks;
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
          s.changedBlock();
          await frames(2);
        }
        while (a.x != col && a.move((col - a.x).sign)) {
          s.changedBlock();
          await frames(2);
        }
        await frames(4);
        if (k == 12) await shot('06-block');
        for (int j = 0; j < 4 && a.landing > a.y; j++) {
          s.drop();
          await frames(1);
        }
        s.drop(true);
        await frames(6);
      }
      if (film) debugPrint('TILT_START=$frame');
      s.newBall(20);
      await tester.pump();
      await frames(5);
      await shot('07-tilt');
      for (final pt in s.tilt.path.skip(1)) {
        for (
          int j = 0;
          j < 65 && s.page == 'ball' && s.tilt.pos.distanceTo(pt) > .08;
          j++
        ) {
          final d = pt - s.tilt.pos;
          s.force =
              (d * 2 - s.tilt.velocity * .35) *
              (1.0 / (d.magnitude * 2).clamp(1.0, 100.0));
          await frames(1);
        }
      }
      await frames(16);
      expect(s.tilt.status, 1);
      await shot('08-victory');
      s.go('home');
      await tester.pumpAndSettle();
    });
  }
}
