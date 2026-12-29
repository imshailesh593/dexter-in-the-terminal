import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:ui_showcase/reels/diya/lamp_art.dart';
import 'package:ui_showcase/shared/fit_screen.dart';
import 'package:ui_showcase/reels/diya/diya_reel.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lights the diya and blows it out on phones of different sizes.
/// An overflow on any of them fails the test.
void main() {
  setUpAll(() async {
    for (final f in ['Figtree', 'Bricolage']) {
      final bytes = File('fonts/$f.ttf').readAsBytesSync();
      await (FontLoader(f)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  for (final size in const [
    Size(440, 956),
    Size(411, 891),
    Size(360, 640),
    Size(320, 568),
    Size(800, 1280),
  ]) {
    testWidgets('works at ${size.width.toInt()} x ${size.height.toInt()}', (tester) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        final flame = await ui.FragmentProgram.fromAsset('shaders/diya_flame.frag');
        final sprites = await LampSprites.bake(flame);
        await tester.pumpWidget(
          CupertinoApp(
            debugShowCheckedModeBanner: false,
            home: FitScreen(
              child: DiyaApp(flame: flame, sprites: sprites),
            ),
          ),
        );
      });

      Future<void> wait(double seconds) async {
        for (var i = 0; i < seconds * 60; i++) {
          await tester.pump(const Duration(microseconds: 16667));
        }
      }

      Future<void> photo(String name) async {
        if (Platform.environment['PHOTOS'] == '1') {
          await expectLater(
            find.byType(CupertinoApp),
            matchesGoldenFile('photos/${size.width.toInt()}_$name.png'),
          );
        }
      }

      final scale = min(size.width / 440, size.height / 880);
      final app = tester.state(find.byType(DiyaApp)) as dynamic;
      Offset at(Offset p) => p * scale;

      await wait(.2);
      await photo('home');
      await tester.tapAt(Offset(size.width * .75, size.height - 50 * scale));
      await wait(.5);
      final diya = app.diya;

      final hand = await tester.startGesture(at(diya.home + const Offset(4, 6)));
      await hand.moveTo(at(diya.home + const Offset(20, -70)));
      await wait(.5);
      await hand.moveTo(at(diya.wick));
      await wait(.6);
      await hand.up();
      expect(diya.lit, true, reason: 'the match lights the diya');
      await wait(1.2);
      await photo('night');
      expect(diya.reveal, 1);

      await wait(5);
      await tester.tapAt(at(diya.wick - const Offset(0, 24)));
      await wait(1.5);
      expect(diya.lit, false, reason: 'a tap blows it out');
      expect(diya.reveal, 0);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
