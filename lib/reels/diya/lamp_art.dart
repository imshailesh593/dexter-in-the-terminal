import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A clay lamp, drawn by hand. Origin is the wick; [s] is its width.
void paintLamp(Canvas canvas, Offset wick, double s, double glow) {
  canvas.save();
  canvas.translate(wick.dx, wick.dy);
  canvas.scale(s / 100);
  final bowl = Path()
    ..moveTo(-52, 7)
    ..cubicTo(-48, 32, -28, 45, 2, 45)
    ..cubicTo(30, 45, 47, 30, 53, 5)
    ..cubicTo(34, 15, -30, 17, -52, 7)
    ..close();
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(0, 47), width: 84, height: 11),
    Paint()
      ..color = Colors.black.withValues(alpha: .28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
  );
  canvas.drawPath(
    bowl,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-50, 0),
        const Offset(46, 44),
        const [Color(0xFFE08A52), Color(0xFFB9552B), Color(0xFF6E2A14)],
        const [0, .5, 1],
      ),
  );
  canvas.save();
  canvas.clipPath(bowl);
  for (var i = 0; i < 9; i++) {
    final x = -44.0 + i * 11;
    final y = 21 + 7 * (1 - pow(x / 48, 2)).toDouble();
    canvas.drawCircle(Offset(x, y), 2.5, Paint()..color = const Color(0xFFFFF0CF));
    canvas.drawCircle(Offset(x + 5.5, y + 8), 1.7, Paint()..color = const Color(0xFFFFC23E));
  }
  canvas.drawPath(
    Path()
      ..moveTo(-52, 13)
      ..cubicTo(-30, 22, 32, 21, 52, 11),
    Paint()
      ..color = const Color(0xFFFFC23E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6,
  );
  canvas.drawCircle(
    const Offset(0, 2),
    50,
    Paint()
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.radial(const Offset(0, 2), 50, [
        Color.fromRGBO(255, 140, 50, .55 * glow),
        const Color(0x00FF8C32),
      ]),
  );
  canvas.restore();
  final rim = Rect.fromCenter(center: const Offset(0, 6), width: 105, height: 21);
  canvas.drawOval(
    rim,
    Paint()
      ..shader = ui.Gradient.linear(const Offset(0, -5), const Offset(0, 17), const [
        Color(0xFF9C4522),
        Color(0xFFF0A268),
      ]),
  );
  final oil = Rect.fromCenter(center: const Offset(0, 6), width: 92, height: 14);
  canvas.drawOval(
    oil,
    Paint()
      ..shader = ui.Gradient.radial(const Offset(0, 5), 46, [
        Color.lerp(const Color(0xFF8A4A1C), const Color(0xFFFFD27A), glow)!,
        Color.lerp(const Color(0xFF4A200E), const Color(0xFFB4581D), glow)!,
      ]),
  );
  canvas.drawLine(
    const Offset(10, 8),
    const Offset(0, 0),
    Paint()
      ..color = const Color(0xFFF7EBD4)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawCircle(
    const Offset(0, -1),
    2.6,
    Paint()..color = Color.lerp(const Color(0xFFF7EBD4), const Color(0xFF2B1510), max(glow, .15))!,
  );
  canvas.restore();
}

/// Sprites for the crowd: one lamp with its flame, one soft glow.
class LampSprites {
  LampSprites(this.lamp, this.glow);
  final ui.Image lamp, glow;

  static Future<LampSprites> bake(ui.FragmentProgram program) async {
    final r = ui.PictureRecorder();
    final c = Canvas(r);
    paintLamp(c, const Offset(64, 82), 84, 1);
    final f = program.fragmentShader()
      ..setFloat(0, 72)
      ..setFloat(1, 92)
      ..setFloat(2, 1.3)
      ..setFloat(3, 1)
      ..setFloat(4, 0)
      ..setFloat(5, 0);
    c.translate(28, 3);
    c.drawRect(const Rect.fromLTWH(0, 0, 72, 92), Paint()..shader = f);
    final lamp = await r.endRecording().toImage(128, 128);
    final r2 = ui.PictureRecorder();
    Canvas(r2).drawCircle(
      const Offset(64, 64),
      64,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(64, 64),
          64,
          const [Color(0xCCFFB45A), Color(0x55FF7A1F), Color(0x14FF5A10), Color(0x00FF5A10)],
          const [0, .22, .55, 1],
        ),
    );
    return LampSprites(lamp, await r2.endRecording().toImage(128, 128));
  }
}
