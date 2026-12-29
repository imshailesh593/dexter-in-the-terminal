import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_showcase/reels/mercury/mercury_reel.dart';
import 'package:ui_showcase/shared/fit_screen.dart';

/// Turns the dial up and down with a finger on phones of different sizes.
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
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        final shader = await ui.FragmentProgram.fromAsset('shaders/mercury.frag');
        await tester.pumpWidget(
          CupertinoApp(
            home: FitScreen(child: MercuryApp(shader: shader)),
          ),
        );
      });
      final dial = (tester.state(find.byType(MercuryApp)) as dynamic).dial;
      final scale = min(size.width / 440, size.height / 880);
      Offset at(double v) => (dial.placeOf(v) as Offset) * scale;

      Future<void> turn(TestGesture hand, double from, double to) async {
        for (var i = 1; i <= 40; i++) {
          await hand.moveTo(at(from + (to - from) * i / 40));
          await tester.pump(const Duration(milliseconds: 16));
        }
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      await tester.pump();
      final hand = await tester.startGesture(at(.24));
      await turn(hand, .24, .6);
      expect(dial.volume, closeTo(.6, .03), reason: 'the liquid stops where the finger stops');
      await turn(hand, .6, 1);
      expect(dial.volume, greaterThan(.96));
      expect(find.textContaining(RegExp(r'^(9[7-9]|100)$')), findsOneWidget);
      await turn(hand, 1, 0);
      expect(dial.volume, lessThan(.04));
      await hand.up();

      final before = dial.target;
      await tester.dragFrom(Offset(size.width / 2, 120 * scale), const Offset(60, 0));
      expect(dial.target, before, reason: 'a finger away from the glass does nothing');
      await tester.pumpWidget(const SizedBox());
    });
  }
}
