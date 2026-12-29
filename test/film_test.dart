@Tags(['film'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_showcase/reels.dart';
import 'package:ui_showcase/shared/fit_screen.dart';
import 'package:ui_showcase/shared/status_bar.dart';

/// Plays a reel frame by frame and saves every frame. Started by tool/film.sh:
/// TAKE is a JSON list with one [x, y, pressed] per frame at 60 fps.
void main() {
  final env = Platform.environment;
  testWidgets('film', skip: env['TAKE'] == null, timeout: Timeout.none, (tester) async {
    final part = int.parse(env['PART']!), parts = int.parse(env['PARTS']!);
    final take = (jsonDecode(File(env['TAKE']!).readAsStringSync()) as List).cast<List>();
    final reel = reels.firstWhere((r) => r.id == env['REEL']);
    filming = true;
    tester.view
      ..physicalSize = const Size(880, 1912)
      ..devicePixelRatio = 2;
    final shot = GlobalKey();

    await tester.runAsync(() async {
      Future<void> font(String name, String path) async {
        final bytes = File(path).readAsBytesSync();
        await (FontLoader(name)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }

      await font('Figtree', 'fonts/Figtree.ttf');
      await font('Bricolage', 'fonts/Bricolage.ttf');
      await font('.SF UI Text', '/System/Library/Fonts/SFNS.ttf');
      await font('packages/cupertino_icons/CupertinoIcons', env['ICONS']!);
      await tester.pumpWidget(
        CupertinoApp(
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: shot,
            child: FitScreen(child: Builder(builder: reel.build)),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 600)); // shaders and art load
    });
    await tester.pump();
    await tester.pump();

    final from = take.length * part ~/ parts, to = take.length * (part + 1) ~/ parts;
    TestGesture? finger;
    for (var i = 0; i < to; i++) {
      final at = Offset((take[i][0] as num).toDouble(), (take[i][1] as num).toDouble());
      final down = take[i][2] == 1;
      if (down && finger == null) {
        finger = await tester.startGesture(at);
      } else if (down) {
        await finger!.moveTo(at);
      } else if (finger != null) {
        await finger.up();
        finger = null;
      }
      await tester.pump(const Duration(microseconds: 16667));
      if (i < from) continue;
      await tester.runAsync(() async {
        final image = await (shot.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(
          pixelRatio: 2,
        );
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        File(
          '${env['OUT']}/${i.toString().padLeft(5, '0')}.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
      });
    }
    await tester.pumpWidget(const SizedBox());
  });
}
