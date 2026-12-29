import 'dart:math';

import 'package:flutter/widgets.dart';

/// Round slices of fruit, drawn in code. In a real shop these are your product photos.
enum Fruit {
  orange('Orange', 12, 34, 0xFFFF8A00, 0xFFFFF1D6, 0xFFFFA51F, 10),
  melon('Watermelon', 60, 45, 0xFF1F8F3A, 0xFFDFF7C8, 0xFFFF4757, 0),
  lime('Lime', 5, 27, 0xFF55B80F, 0xFFF3FFD9, 0xFFA5E03A, 9),
  kiwi('Kiwi', 25, 30, 0xFF8A5A2B, 0xFF9CD63C, 0xFF79C01F, 0);

  const Fruit(this.name1, this.price, this.radius, this.skin, this.pith, this.flesh, this.parts);
  final String name1;
  final int price, skin, pith, flesh, parts;
  final double radius;
}

class FruitPicture extends StatelessWidget {
  const FruitPicture(this.fruit, {super.key});
  final Fruit fruit;
  @override
  Widget build(BuildContext context) =>
      AspectRatio(aspectRatio: 1, child: CustomPaint(painter: _Slice(fruit)));
}

class _Slice extends CustomPainter {
  const _Slice(this.f);
  final Fruit f;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    canvas.translate(r, r);
    canvas.scale(r);
    void disc(double r, int c) => canvas.drawCircle(Offset.zero, r, Paint()..color = Color(c));
    void around(int n, void Function(int i) draw) {
      for (var i = 0; i < n; i++) {
        canvas.save();
        canvas.rotate(pi * 2 * i / n);
        draw(i);
        canvas.restore();
      }
    }

    disc(1, f.skin);
    disc(.90, f.pith);
    final seed = Paint()..color = const Color(0xFF26150F);
    switch (f) {
      case Fruit.melon:
        around(
          14,
          (i) => canvas.drawCircle(const Offset(0, -.95), .06, Paint()..color = const Color(0xFF0F5F25)),
        );
        disc(.80, f.flesh);
        disc(.52, 0xFFFF5E6B);
        around(9, (i) => _drop(canvas, .60, .055, seed));
        around(5, (i) => _drop(canvas, .30, .05, seed));
      case Fruit.kiwi:
        disc(.88, f.flesh);
        around(22, (i) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(-.018, -.80, .036, .5), const Radius.circular(.02)),
            Paint()..color = const Color(0x66E6FF9E),
          );
          _drop(canvas, i.isEven ? .46 : .54, .04, seed);
        });
        disc(.27, 0xFFF4FFD6);
      default:
        final a = pi / f.parts * .84;
        around(f.parts, (i) {
          canvas.drawPath(
            Path()
              ..moveTo(0, -.10)
              ..lineTo(-sin(a) * .74, -cos(a) * .74)
              ..quadraticBezierTo(-sin(a) * .74, -.82, 0, -.83)
              ..quadraticBezierTo(sin(a) * .74, -.82, sin(a) * .74, -cos(a) * .74)
              ..close(),
            Paint()
              ..color = Color(f.flesh)
              ..strokeJoin = StrokeJoin.round,
          );
          canvas.drawOval(
            Rect.fromCenter(center: const Offset(.05, -.58), width: .05, height: .18),
            Paint()..color = const Color(0x77FFFFFF),
          );
        });
    }
  }

  void _drop(Canvas c, double far, double r, Paint p) =>
      c.drawOval(Rect.fromCenter(center: Offset(0, -far), width: r * 1.3, height: r * 2.4), p);

  @override
  bool shouldRepaint(_Slice old) => old.f != f;
}
