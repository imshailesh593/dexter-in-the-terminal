import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_showcase/reels/basket/basket_reel.dart';
import 'package:ui_showcase/reels/basket/falling_basket.dart';
import 'package:ui_showcase/reels/lock/lock_reel.dart';
import 'package:ui_showcase/reels/lock/password_lock.dart';
import 'package:ui_showcase/reels/pay/pay_reel.dart';
import 'package:ui_showcase/reels/pay/slide_to_pay.dart';
import 'package:ui_showcase/reels/shred/shred_reel.dart';
import 'package:ui_showcase/reels/shred/shred_to_delete.dart';
import 'package:ui_showcase/reels/smile/smile_rating.dart';
import 'package:ui_showcase/reels/smile/smile_reel.dart';
import 'package:ui_showcase/shared/fit_screen.dart';

Future<void> run(WidgetTester t, double seconds) async {
  for (var i = 0; i < seconds * 60; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  setUpAll(() async {
    for (final f in ['Figtree', 'Bricolage']) {
      final bytes = File('fonts/$f.ttf').readAsBytesSync();
      await (FontLoader(f)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  void onEveryPhone(String name, Widget reel, Future<void> Function(WidgetTester t, double k) body) {
    for (final size in const [Size(440, 956), Size(360, 640), Size(320, 568), Size(800, 1280)]) {
      testWidgets('$name at ${size.width.toInt()} x ${size.height.toInt()}', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(CupertinoApp(home: FitScreen(child: reel)));
        await run(t, .1);
        await body(t, [size.width / 440, size.height / 880].reduce((a, b) => a < b ? a : b));
        await t.pumpWidget(const SizedBox());
        await run(t, 1);
      });
    }
  }

  onEveryPhone(
    'shred: a short pull does nothing, a long one deletes, Undo brings it back',
    const ShredReel(),
    (t, k) async {
      await t.drag(find.text('Mega Lottery'), Offset(-70 * k, 0));
      await run(t, 1);
      expect(find.text('6 messages'), findsOneWidget);
      await t.drag(find.text('Mega Lottery'), Offset(-250 * k, 0));
      await run(t, 2);
      expect(find.text('Mega Lottery'), findsNothing);
      expect(find.text('5 messages'), findsOneWidget);
      await t.tap(find.text('Undo'));
      await run(t, 2.5);
      expect(find.text('6 messages'), findsOneWidget);
      // the row that came back can be deleted again
      await t.drag(find.text('Mega Lottery'), Offset(-250 * k, 0));
      await run(t, 2);
      expect(find.text('Mega Lottery'), findsNothing);
    },
  );

  testWidgets('shred: scrolling the list still works, and a row can leave mid-animation', (t) async {
    await t.pumpWidget(
      CupertinoApp(
        home: ListView(
          children: [
            for (var i = 0; i < 30; i++)
              ShredToDelete(
                key: ValueKey(i),
                onDeleted: () {},
                child: SizedBox(height: 80, child: Text('row $i')),
              ),
          ],
        ),
      ),
    );
    await t.drag(find.text('row 2'), const Offset(0, -400));
    await run(t, .5);
    expect(find.text('row 0'), findsNothing);
    await t.drag(find.text('row 8'), const Offset(-600, 0));
    await run(t, .2);
    await t.pumpWidget(const SizedBox());
    await run(t, 1);
    expect(t.takeException(), isNull);
  });

  onEveryPhone('basket: add, add, remove, and it comes to rest', const BasketReel(), (t, k) async {
    final basket = t.state<FallingBasketState>(find.byType(FallingBasket));
    await t.tap(find.text('Add').at(1)); // watermelon
    await run(t, .3);
    for (var i = 0; i < 12; i++) {
      await t.tap(i == 0 ? find.text('Add').first : find.byIcon(CupertinoIcons.plus).first);
      await run(t, .12);
    }
    await run(t, 3);
    expect(basket.count, 13);
    expect(find.text('₹204'), findsOneWidget);
    expect(t.hasRunningAnimations, isFalse);
    await t.tap(find.byIcon(CupertinoIcons.minus).last);
    await run(t, 3);
    expect(basket.count, 12);
    expect(find.text('₹144'), findsOneWidget);
  });

  onEveryPhone('pay: let go early, fail, then pay', const PayReel(), (t, k) async {
    final bar = find.byType(SlideToPay), pay = t.state<SlideToPayState>(bar);
    Future<void> slide(double dx) async {
      final g = await t.startGesture(t.getTopLeft(bar) + Offset(42, 42) * k);
      for (var i = 0; i < 20; i++) {
        await g.moveBy(Offset(dx * k / 20, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.up();
    }

    await slide(150);
    await run(t, 1);
    expect(pay.state, PayState.ready);
    expect(pay.roll.value, 0);
    await slide(480);
    await run(t, .5);
    expect(pay.state, PayState.paying);
    await run(t, 2);
    expect(pay.state, PayState.failed);
    await slide(480);
    await run(t, 3.5);
    expect(pay.state, PayState.paid);
    expect(find.text('Receipt'), findsOneWidget);
    await slide(480);
    expect(pay.state, PayState.paid);
  });

  testWidgets('pay: no connection means try again', (t) async {
    await t.pumpWidget(
      CupertinoApp(
        home: Center(
          child: SlideToPay(label: 'Pay', onPay: () async => throw const SocketException('offline')),
        ),
      ),
    );
    final g = await t.startGesture(t.getTopLeft(find.byType(SlideToPay)) + const Offset(42, 42));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(45, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await run(t, 2);
    expect(find.text('Slide to try again'), findsOneWidget);
  });

  onEveryPhone('lock: weak is refused, strong is saved', const LockReel(), (t, k) async {
    final field = find.byType(CupertinoTextField);
    await t.enterText(field, 'rahul');
    await run(t, .3);
    await t.tap(find.text('Save password'));
    await run(t, .6);
    expect(find.text('Too easy to guess'), findsOneWidget);
    expect(t.widget<CupertinoTextField>(field).controller!.text, isEmpty);
    await t.enterText(field, 'Mango#47');
    await run(t, 1);
    await t.tap(find.text('Save password'));
    await run(t, 1);
    expect(find.text('Locked. Nice one'), findsOneWidget);
  });

  test('lock: the four rules', () {
    for (final weak in ['', 'Mango#4', 'mango#47', 'MangoTree#', 'Mango4747', 'Mango 4747']) {
      expect(isStrong(weak), isFalse, reason: weak);
    }
    expect(isStrong('Mango#47'), isTrue);
  });

  onEveryPhone('smile: pull down to love it, up to hate it', const SmileReel(), (t, k) async {
    final face = find.byType(SmileRating);
    await t.drag(face, Offset(0, 160 * k));
    await run(t, 1);
    expect(find.text('Loved it!'), findsOneWidget);
    await t.drag(face, Offset(0, -300 * k));
    await run(t, 1);
    expect(find.text('Terrible'), findsOneWidget);
    await t.tap(find.text('Send'));
    await run(t, 1);
    expect(find.text('Thank you!'), findsOneWidget);
    await t.drag(face, Offset(0, 200 * k));
    await run(t, 1);
    expect(find.text('Terrible'), findsOneWidget);
  });
}
