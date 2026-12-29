import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_showcase/reels/eclipse/eclipse_reel.dart';
import 'package:ui_showcase/reels/eclipse/eclipse_switch.dart';
import 'package:ui_showcase/shared/fit_screen.dart';

Future<void> run(WidgetTester t, double seconds) async {
  for (var i = 0; i < seconds * 60; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  bool dark(WidgetTester t) => t.widget<EclipseSwitch>(find.byType(EclipseSwitch)).dark;

  for (final size in const [Size(440, 956), Size(360, 640), Size(320, 568), Size(800, 1280)]) {
    testWidgets('short drag, full drag, tap, at ${size.width.toInt()} x ${size.height.toInt()}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const CupertinoApp(home: FitScreen(child: EclipseReel())));
      await run(t, .1);
      final page = t.getRect(find.byType(EclipseSwitch)),
          k = page.height / t.getSize(find.byType(EclipseSwitch)).height;
      final sun = page.bottomCenter + Offset(0, -124) * k;
      Future<void> drag(double from, double by) async {
        final g = await t.startGesture(sun + Offset(from, 0) * k);
        for (var i = 0; i < 20; i++) {
          await g.moveBy(Offset(by, 0) * k / 20);
          await t.pump(const Duration(milliseconds: 16));
        }
        await run(t, .2);
        await g.up();
        await run(t, 5);
      }

      await drag(140, -50); // not far enough, the moon rolls back
      expect(dark(t), isFalse);
      await drag(140, -150);
      expect(dark(t), isTrue);
      expect(t.hasRunningAnimations, isFalse); // it rests when nothing moves
      await drag(0, -30); // still covering the sun
      expect(dark(t), isTrue);
      await drag(0, -150); // out on the other side
      expect(dark(t), isFalse);
      await t.tapAt(sun);
      await run(t, .1);
      await t.tapAt(sun); // pressing again on the way does nothing extra
      await run(t, 5);
      expect(dark(t), isTrue);
      await t.tapAt(sun);
      await run(t, 5);
      expect(dark(t), isFalse);
      expect(t.hasRunningAnimations, isFalse);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('the page keeps its state, follows outside changes, and can leave mid-way', (t) async {
    var on = false;
    late StateSetter set;
    await t.pumpWidget(
      CupertinoApp(
        home: StatefulBuilder(
          builder: (_, s) {
            set = s;
            return EclipseSwitch(
              dark: on,
              onChanged: (v) => s(() => on = v),
              builder: (_, dark) =>
                  Column(children: [Text(dark ? 'night' : 'day'), const CupertinoTextField()]),
            );
          },
        ),
      ),
    );
    await t.enterText(find.byType(CupertinoTextField), 'draft');
    final sun = t.getRect(find.byType(EclipseSwitch)).bottomCenter - const Offset(0, 124);
    await t.tapAt(sun);
    await run(t, 5);
    expect(on, isTrue);
    expect(find.text('night'), findsOneWidget);
    expect(find.text('draft'), findsOneWidget);
    set(() => on = false);
    await run(t, 5);
    expect(find.text('day'), findsOneWidget);
    await t.tapAt(sun);
    await run(t, .1);
    set(() => on = true); // the system changes it while the moon is moving
    await run(t, 5);
    expect(on, isTrue);
    expect(find.text('night'), findsOneWidget);
    await t.tapAt(sun);
    await run(t, .1);
    await t.pumpWidget(const SizedBox());
    await run(t, 1);
    expect(t.takeException(), isNull);
  });
}
