import 'package:flutter/cupertino.dart';

/// True only while tool/film.sh renders a reel. The app then draws its own 9:41 bar.
bool filming = false;

class FilmStatusBar extends StatelessWidget {
  const FilmStatusBar(this.ink, {super.key});
  final Color ink;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 66,
    width: double.infinity,
    child: CustomPaint(painter: _Bar(ink)),
  );
}

class _Bar extends CustomPainter {
  const _Bar(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    const y = 33.5;
    void text(String s, double cx, TextStyle style) {
      final p = TextPainter(
        text: TextSpan(text: s, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, Offset(cx - p.width / 2, y - p.height / 2));
    }

    void icon(IconData i, double cx, double s, Color c) => text(
      String.fromCharCode(i.codePoint),
      cx,
      TextStyle(fontFamily: i.fontFamily, package: i.fontPackage, fontSize: s, color: c, height: 1),
    );

    text(
      '9:41',
      82,
      TextStyle(fontFamily: '.SF UI Text', fontSize: 17.5, fontWeight: FontWeight.w600, color: ink),
    );
    final right = size.width - 440;
    for (var i = 0; i < 4; i++) {
      final h = 4.5 + i * 2.6;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(right + 310 + i * 5, y + 6.2 - h, 3.2, h),
          const Radius.circular(1),
        ),
        Paint()..color = ink,
      );
    }
    icon(CupertinoIcons.wifi, right + 348, 18, ink);
    const green = Color(0xFF34C759);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(right + 378, y), width: 26, height: 13),
        const Radius.circular(4),
      ),
      Paint()..color = green,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(right + 392, y - 2.2, 1.7, 4.4), const Radius.circular(1)),
      Paint()..color = green,
    );
    icon(CupertinoIcons.bolt_fill, right + 378, 10, const Color(0xFFFFFFFF));
  }

  @override
  bool shouldRepaint(_Bar old) => old.ink != ink;
}
