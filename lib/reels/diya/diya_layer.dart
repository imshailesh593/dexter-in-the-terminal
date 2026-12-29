import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'diya_controller.dart';
import 'lamp_art.dart';

/// The lamp, the match, the sparks and the smoke, drawn above the page.
class DiyaPainter extends CustomPainter {
  DiyaPainter(this.d, ui.FragmentProgram program)
    : _lampFlame = program.fragmentShader(),
      _matchFlame = program.fragmentShader(),
      super(repaint: d);

  final DiyaController d;
  final ui.FragmentShader _lampFlame, _matchFlame;

  void _flame(
    Canvas canvas,
    ui.FragmentShader shader,
    Offset base,
    Size size,
    double lit,
    double lean,
    double seed,
  ) {
    if (lit < .02) return;
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, d.time)
      ..setFloat(3, lit)
      ..setFloat(4, lean)
      ..setFloat(5, seed);
    canvas.save();
    canvas.translate(base.dx - size.width / 2, base.dy - size.height * .86);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    canvas.restore();
  }

  void _glow(Canvas canvas, Offset at, double r, double a) {
    if (a <= .01) return;
    canvas.drawCircle(
      at,
      r,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          at,
          r,
          [Color.fromRGBO(255, 150, 60, a), Color.fromRGBO(255, 90, 20, a * .3), const Color(0x00FF5A14)],
          const [0, .4, 1],
        ),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (d.wick == Offset.zero) return;
    final flick = .9 + .1 * sin(d.time * 13) * sin(d.time * 7.3);
    _glow(canvas, d.wick - const Offset(0, 22), 190 * flick, .34 * d.flame);
    paintLamp(canvas, d.wick, 104, d.flame * flick);
    _flame(canvas, _lampFlame, d.wick, const Size(100, 122), d.flame, d.lean, 1);

    final head = d.tip, tail = head + const Offset(38, 58);
    canvas.drawLine(
      head + const Offset(2, 7),
      tail + const Offset(2, 7),
      Paint()
        ..color = Colors.black.withValues(alpha: .18)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawLine(
      head,
      tail,
      Paint()
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(
          head,
          tail,
          const [Color(0xFF3A2114), Color(0xFFE9C48E), Color(0xFFCB9A5E)],
          const [0, .22, 1],
        ),
    );
    canvas.save();
    canvas.translate(head.dx, head.dy);
    canvas.rotate(atan2(58, 38));
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 15, height: 10),
      Paint()
        ..shader = ui.Gradient.radial(const Offset(-2, -2), 9, [
          Color.lerp(const Color(0xFFFF6A4D), const Color(0xFF4A2418), d.match)!,
          Color.lerp(const Color(0xFFB3261A), const Color(0xFF1C0D08), d.match)!,
        ]),
    );
    canvas.restore();
    _glow(canvas, head - const Offset(0, 14), 90 * flick, .30 * d.match);
    _flame(canvas, _matchFlame, head, const Size(62, 80), d.match, d.matchLean, 3);

    for (final p in d.puffs) {
      final k = p.life / p.max;
      if (p.spark) {
        canvas.drawLine(
          p.pos,
          p.pos - p.vel * .022,
          Paint()
            ..blendMode = BlendMode.plus
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 2.4 * k + .4
            ..color = Color.lerp(const Color(0xFFFF5A14), const Color(0xFFFFF1B8), k)!.withValues(alpha: k),
        );
      } else {
        canvas.drawCircle(
          p.pos,
          4 + 15 * (1 - k),
          Paint()
            ..color = Color.lerp(
              const Color(0xFF8D8782),
              const Color(0xFFCFC8C2),
              d.reveal,
            )!.withValues(alpha: .20 * k)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
      }
    }
  }

  @override
  bool shouldRepaint(DiyaPainter old) => false;
}

/// Night grows out of the flame.
class NightClip extends CustomClipper<Path> {
  NightClip(this.d) : super(reclip: d);
  final DiyaController d;

  @override
  Path getClip(Size size) {
    final far = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((c) => (c - d.wick).distance).reduce(max);
    return Path()..addOval(Rect.fromCircle(center: d.wick, radius: (far + 8) * d.reveal));
  }

  @override
  bool shouldReclip(NightClip old) => true;
}
