import 'package:flutter/widgets.dart';

class Look {
  const Look({
    required this.bg,
    required this.card,
    required this.ink,
    required this.soft,
    required this.line,
    required this.accent,
    required this.night,
  });
  final Color bg, card, ink, soft, line, accent;
  final bool night;

  static const day = Look(
    bg: Color(0xFFF8F1E6),
    card: Color(0xFFFFFCF6),
    ink: Color(0xFF2B1A12),
    soft: Color(0xFF8D786A),
    line: Color(0xFFEDE1D0),
    accent: Color(0xFFD8452B),
    night: false,
  );
  static const dark = Look(
    bg: Color(0xFF100A16),
    card: Color(0xFF1D1424),
    ink: Color(0xFFFCEFDD),
    soft: Color(0xFFA8929C),
    line: Color(0xFF2E2136),
    accent: Color(0xFFFFA63D),
    night: true,
  );

  TextStyle title(double s) => TextStyle(
    fontFamily: 'Bricolage',
    fontSize: s,
    height: 1.08,
    letterSpacing: -s * .022,
    fontVariations: const [FontVariation('wght', 700)],
    color: ink,
  );
  TextStyle text(double s, {Color? c, double w = 500}) => TextStyle(
    fontFamily: 'Figtree',
    fontSize: s,
    height: 1.25,
    fontVariations: [FontVariation('wght', w)],
    color: c ?? ink,
  );
}
