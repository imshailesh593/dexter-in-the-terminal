import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_showcase/reels/ticket/otp_ticket.dart';
import 'package:ui_showcase/reels/ticket/ticket_reel.dart';
import 'package:ui_showcase/shared/fit_screen.dart';

void main() {
  setUpAll(() async {
    for (final f in ['Figtree', 'Bricolage']) {
      final bytes = File('fonts/$f.ttf').readAsBytesSync();
      await (FontLoader(f)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  Future<void> run(WidgetTester t, double seconds) async {
    for (var i = 0; i < seconds * 60; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
  }

  for (final size in const [Size(440, 956), Size(360, 640), Size(320, 568), Size(800, 1280)]) {
    testWidgets('wrong code, then right, at ${size.width.toInt()} x ${size.height.toInt()}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const CupertinoApp(home: FitScreen(child: TicketReel())));
      final field = find.byType(CupertinoTextField);
      await t.enterText(field, '111111');
      await run(t, 1.3);
      expect(find.text('Wrong code'), findsOneWidget);
      await run(t, 1.2);
      expect(t.widget<CupertinoTextField>(field).controller!.text, isEmpty);
      await t.enterText(field, '482916');
      expect(find.text('Checking…'), findsNothing);
      await t.pump();
      expect(find.text('Checking…'), findsOneWidget);
      await run(t, 2.2);
      expect(find.text('You’re in'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('delete puts digits back, letters are ignored, no connection means try again', (t) async {
    final asked = <String>[];
    await t.pumpWidget(
      CupertinoApp(
        home: OtpTicket(
          length: 4,
          onSubmit: (c) async {
            asked.add(c);
            throw const SocketException('offline');
          },
        ),
      ),
    );
    final state = t.state<OtpTicketState>(find.byType(OtpTicket)), field = find.byType(CupertinoTextField);
    await t.enterText(field, '12a');
    await run(t, .5);
    expect(state.text.text, '12');
    await t.enterText(field, '1');
    await run(t, .6);
    expect(asked, isEmpty);
    await t.enterText(field, '1234');
    await run(t, 1);
    expect(asked, ['1234']);
    expect(state.state, OtpState.wrong);
    await t.pumpWidget(const SizedBox());
    await run(t, 1);
  });
}
