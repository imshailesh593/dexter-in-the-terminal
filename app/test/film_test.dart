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
/// TAKE is a JSON list with one [x, y, pressed] per frame at 60 fps. A fourth value is text to type.
/// ONLY=60,120 saves just those frames.
void main() {
  final env = Platform.environment;
  testWidgets('film', skip: env['TAKE'] == null, timeout: Timeout.none, (tester) async {
    final part = int.parse(env['PART']!), parts = int.parse(env['PARTS']!);
    final take = (jsonDecode(File(env['TAKE']!).readAsStringSync()) as List).cast<List>();
    final reel = reels.firstWhere((r) => r.id == env['REEL']);
    filming = true;
    final size = (env['SIZE'] ?? '880x1912').split('x').map(double.parse).toList();
    final only = env['ONLY']?.split(',').map(int.parse).toSet();
    debugDisableShadows = false; // tests draw hard shadows unless told otherwise
    tester.view
      ..physicalSize = Size(size[0], size[1])
      ..devicePixelRatio = 2;
    final shot = GlobalKey(), touch = ValueNotifier<(Offset, double)>((Offset.zero, 0));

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
            child: Stack(
              children: [
                FitScreen(child: Builder(builder: reel.build)),
                Positioned.fill(
                  child: IgnorePointer(child: CustomPaint(painter: _Finger(touch))),
                ),
              ],
            ),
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
      touch.value = (down ? at : touch.value.$1, (touch.value.$2 + (down ? .25 : -.14)).clamp(0, 1));
      if (take[i].length > 3) {
        final fields = tester.stateList<EditableTextState>(find.byType(EditableText));
        final field = fields.firstWhere((f) => f.widget.focusNode.hasFocus, orElse: () => fields.first);
        field.updateEditingValue(TextEditingValue(text: take[i][3] as String));
      }
      await tester.pump(const Duration(microseconds: 16667));
      if (i < from || (only != null && !only.contains(i))) continue;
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
    await tester.pump(const Duration(seconds: 3)); // let the reel's own timers finish
    debugDisableShadows = true;
  });
}

/// Shows where the finger is, so people can follow what is pressed.
class _Finger extends CustomPainter {
  _Finger(this.touch) : super(repaint: touch);
  final ValueNotifier<(Offset, double)> touch;
  @override
  void paint(Canvas canvas, Size size) {
    final (at, on) = touch.value;
    if (on <= 0) return;
    final r = 30 - 6 * on;
    canvas.drawCircle(at, r, Paint()..color = Color.fromRGBO(20, 20, 30, .26 * on));
    canvas.drawCircle(
      at,
      r,
      Paint()
        ..color = Color.fromRGBO(255, 255, 255, .9 * on)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_Finger old) => false;
}
