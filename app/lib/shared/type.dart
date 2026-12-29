import 'package:flutter/widgets.dart';

/// The two fonts of the demo screens.
TextStyle title(double size, Color color, [double weight = 800]) =>
    _type('Bricolage', size, weight, color, -.04);
TextStyle body(double size, Color color, [double weight = 500]) =>
    _type('Figtree', size, weight, color, -.005);

TextStyle _type(String font, double size, double weight, Color color, double tight) => TextStyle(
  fontFamily: font,
  fontSize: size,
  height: 1.15,
  letterSpacing: size * tight,
  color: color,
  decoration: TextDecoration.none,
  fontVariations: [FontVariation('wght', weight)],
);
