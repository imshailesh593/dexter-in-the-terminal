import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'diya_controller.dart';
import 'lamp_art.dart';

/// One flame lights the next. Then the next. Then a thousand.
class ThousandLamps extends CustomPainter {
  ThousandLamps(this.diya, this.sprites) : super(repaint: diya);

  final DiyaController diya;
  final LampSprites sprites;

  static const count = 1000;
  static final _golden = pi * (3 - sqrt(5)); // how a sunflower packs its seeds

  final _lamps = Float32List(count * 4), _glows = Float32List(count * 4);
  final _src = Float32List(count * 4);
  final _tint = Int32List(count), _glowTint = Int32List(count);

  @override
  void paint(Canvas canvas, Size size) {
    final t = diya.sinceLit;
    if (!diya.lit || t < .3 || t > 6.4) return;

    final spin = .10 * t + .22 * Curves.easeOut.transform((t / 3).clamp(0, 1));
    for (var i = 0; i < count; i++) {
      final n = i + 5;
      final r = 21.5 * sqrt(n), a = n * _golden + spin;

      // the light arrives as a ring, and each lamp jumps as it catches
      final caught = t - .34 - r / 640;
      final pop = caught <= 0 ? 0.0 : Curves.elasticOut.transform((caught / .95).clamp(0, 1));

      // later they let go of the ground and drift up into the night
      final seed = (i * 7919 % 1000) / 1000;
      final rise = max(0.0, t - 2.7 - seed * .9);
      final up = 60 * rise + 210 * rise * rise;
      final x = diya.wick.dx + cos(a) * r + sin(t * 1.6 + seed * 40) * 20 * min(rise, 1);
      final y = diya.wick.dy + sin(a) * r - up;

      final flicker = .82 + .18 * sin(t * (9 + seed * 7) + seed * 60);
      final fade = (1 - rise / 2.0).clamp(0.0, 1.0);
      final s = pop * (.155 + .055 * min(1, r / 500)) * (1 - .35 * min(rise / 2, 1));
      final g = s * 3.1 * flicker + (caught > 0 ? max(0, .45 - caught) * 1.1 : 0);

      _put(_lamps, i, s, x, y, 64, 82);
      _put(_glows, i, g, x, y - 5, 64, 64);
      _src.setAll(i * 4, const [0, 0, 128, 128]);
      _tint[i] = ((255 * fade).round() << 24) | 0xFFFFFF;
      _glowTint[i] = ((150 * fade * flicker).round() << 24) | 0xFFFFFF;
    }
    canvas.drawRawAtlas(
      sprites.glow,
      _glows,
      _src,
      _glowTint,
      BlendMode.modulate,
      null,
      Paint()..blendMode = BlendMode.plus,
    );
    canvas.drawRawAtlas(
      sprites.lamp,
      _lamps,
      _src,
      _tint,
      BlendMode.modulate,
      null,
      Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }

  void _put(Float32List out, int i, double s, double x, double y, double ax, double ay) {
    out[i * 4] = s;
    out[i * 4 + 1] = 0;
    out[i * 4 + 2] = x - ax * s;
    out[i * 4 + 3] = y - ay * s;
  }

  @override
  bool shouldRepaint(ThousandLamps old) => false;
}
