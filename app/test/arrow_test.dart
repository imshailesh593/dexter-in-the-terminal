import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_showcase/reels/arrow/arrow_reel.dart';
import 'package:ui_showcase/reels/arrow/arrow_switch.dart';
import 'package:ui_showcase/shared/fit_screen.dart';

Future<void> run(WidgetTester t, double seconds) async {
  for (var i = 0; i < seconds * 60; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  bool dark(WidgetTester t) => t.widget<ArrowSwitch>(find.byType(ArrowSwitch)).dark;

  for (final size in const [Size(440, 956), Size(360, 640), Size(320, 568), Size(800, 1280)]) {
    testWidgets('short pull, long pull, tap, at ${size.width.toInt()} x ${size.height.toInt()}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const CupertinoApp(home: FitScreen(child: ArrowReel())));
      await run(t, .1);
      final page = t.getRect(find.byType(ArrowSwitch)),
          k = page.height / t.getSize(find.byType(ArrowSwitch)).height;
      final knob = page.bottomCenter + Offset(54, -112) * k;
      Future<void> pull(Offset by) async {
        final g = await t.startGesture(knob);
        for (var i = 0; i < 20; i++) {
          await g.moveBy(by * k / 20);
          await t.pump(const Duration(milliseconds: 16));
        }
        await run(t, .2);
        await g.up();
        await run(t, 3);
      }

      await pull(const Offset(20, -70));
      expect(dark(t), isFalse);
      await pull(const Offset(60, -260));
      expect(dark(t), isTrue);
      expect(t.hasRunningAnimations, isFalse); // it rests when nothing moves
      await t.tapAt(knob);
      await run(t, 3);
      expect(dark(t), isFalse);
      await t.tapAt(knob); // pressing again during the shot does nothing extra
      await run(t, .4);
      await t.tapAt(knob);
      await run(t, 3);
      expect(dark(t), isTrue);
    });
  }

  testWidgets('the page keeps its state, follows outside changes, and can leave mid-shot', (t) async {
    var on = false;
    late StateSetter set;
    await t.pumpWidget(
      CupertinoApp(
        home: StatefulBuilder(
          builder: (_, s) {
            set = s;
            return ArrowSwitch(
              dark: on,
              onChanged: (v) => s(() => on = v),
              child: const CupertinoTextField(maxLines: null, expands: true),
            );
          },
        ),
      ),
    );
    await t.enterText(find.byType(CupertinoTextField), 'draft');
    final spot = t.getRect(find.byType(ArrowSwitch)).bottomCenter - const Offset(0, 112);
    await t.tapAt(spot);
    await run(t, 3);
    expect(on, isTrue);
    expect(find.text('draft'), findsOneWidget);
    set(() => on = false);
    await run(t, 2);
    await t.tapAt(spot);
    await run(t, .9);
    expect(on, isTrue);
    await t.pumpWidget(const SizedBox());
    await run(t, 1);
    expect(t.takeException(), isNull);
  });
}
