import 'dart:math';

import 'package:flutter/cupertino.dart';

import 'theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.look});
  final Look look;

  @override
  Widget build(BuildContext context) {
    final l = look;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 66, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Namaste,\nAnanya', style: l.title(36))),
              Icon(CupertinoIcons.search, size: 25, color: l.ink),
              const SizedBox(width: 20),
              Icon(CupertinoIcons.bell, size: 25, color: l.ink),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: SizedBox(
              height: 262,
              width: double.infinity,
              child: CustomPaint(
                painter: _Rangoli(),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('This Saturday', style: l.text(15, c: const Color(0xFFFFE3BD), w: 600)),
                      const Spacer(),
                      Text(
                        'Rangoli night\nat home',
                        style: l.title(31).copyWith(color: const Color(0xFFFFF6E6)),
                      ),
                      const SizedBox(height: 6),
                      Text('Aai is bringing the colours', style: l.text(15.5, c: const Color(0xFFFFE3BD))),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 26),
          Text('Coming up', style: l.title(21)),
          const SizedBox(height: 10),
          for (final (c, a, b, d) in const [
            (Color(0xFF2F7DD1), 'Kite morning', 'Terrace, 7:00 am', '14 Jan'),
            (Color(0xFFE3A21A), 'Family puja', 'Ajoba’s house, 9:30 am', '17 Jan'),
            (Color(0xFF2E9E6B), 'Sweets with neighbours', 'Everyone brings one box', '23 Jan'),
          ])
            Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: l.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: l.line),
              ),
              child: Row(
                children: [
                  SizedBox(width: 52, height: 52, child: CustomPaint(painter: _Bloom(c))),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a, style: l.text(17, w: 700)),
                        const SizedBox(height: 2),
                        Text(b, style: l.text(14.5, c: l.soft)),
                      ],
                    ),
                  ),
                  Text(d, style: l.text(15, c: l.accent, w: 700)),
                  const SizedBox(width: 4),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

void _petals(Canvas canvas, Offset c, double r, int n, double w, Paint p, [double turn = 0]) {
  for (var i = 0; i < n; i++) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(turn + i * 2 * pi / n);
    canvas.drawPath(
      Path()
        ..moveTo(0, -r * .45)
        ..quadraticBezierTo(w, -r * .75, 0, -r)
        ..quadraticBezierTo(-w, -r * .75, 0, -r * .45),
      p,
    );
    canvas.restore();
  }
}

class _Rangoli extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB02A3C), Color(0xFF5B1445)],
        ).createShader(Offset.zero & size),
    );
    final c = Offset(size.width * .80, size.height * .36);
    const cols = [
      Color(0xFFFFB02E),
      Color(0xFFFF5D3A),
      Color(0xFFFFE3A6),
      Color(0xFF1FB28A),
      Color(0xFFFF7FA8),
      Color(0xFFFFC94D),
    ];
    for (var i = 5; i >= 0; i--) {
      _petals(
        canvas,
        c,
        40.0 + i * 27,
        10 + i * 2,
        13.0 + i * 4.5,
        Paint()..color = cols[i].withValues(alpha: .92 - i * .05),
        i * .16,
      );
    }
    canvas.drawCircle(c, 17, Paint()..color = const Color(0xFFFFE3A6));
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xE65B1445), Color(0x005B1445)],
          stops: [.15, .75],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_) => false;
}

class _Bloom extends CustomPainter {
  _Bloom(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size size) {
    final m = size.center(Offset.zero);
    _petals(canvas, m, 26, 8, 11, Paint()..color = c);
    _petals(canvas, m, 17, 8, 7, Paint()..color = Color.lerp(c, const Color(0xFFFFFFFF), .55)!, pi / 8);
    canvas.drawCircle(m, 5, Paint()..color = c);
  }

  @override
  bool shouldRepaint(_) => false;
}
