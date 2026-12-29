import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A rating from 1 to 5 that you give by pulling the mouth: down for a smile, up for a frown.
///
///     SmileRating(value: stars, onChanged: (v) => setState(() => stars = v))
class SmileRating extends StatefulWidget {
  const SmileRating({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 340,
    this.happy = false,
  });
  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  /// Turn on to make it jump for joy, for example after sending.
  final bool happy;

  @override
  State<SmileRating> createState() => _SmileRatingState();
}

class _SmileRatingState extends State<SmileRating> with SingleTickerProviderStateMixin {
  late final _s = _Face(_mood(widget.value));
  late final Ticker _ticker = createTicker(_s.tick)..start();

  static double _mood(int v) => (v - 3) / 2;

  @override
  void initState() {
    super.initState();
    _ticker;
  }

  @override
  void didUpdateWidget(SmileRating old) {
    super.didUpdateWidget(old);
    if (!_s.held) _s.goal = _mood(widget.value);
    if (widget.happy && !old.happy) _s.jump = _s.now;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _s.dispose();
    super.dispose();
  }

  void _pull(DragUpdateDetails d) {
    _s.goal = (_s.goal + d.delta.dy / (widget.size * .19)).clamp(-1.0, 1.0);
    _s.look = ((d.localPosition.dx / widget.size - .5) * 2).clamp(-1.0, 1.0);
    final v = (_s.goal * 2).round() + 3;
    if (v != widget.value) {
      HapticFeedback.selectionClick();
      widget.onChanged(v);
    }
  }

  void _letGo() {
    _s
      ..held = false
      ..look = 0
      ..goal = _mood(widget.value);
  }

  void _step(int by) => widget.onChanged((widget.value + by).clamp(1, 5));

  @override
  Widget build(BuildContext context) => Semantics(
    slider: true,
    label: 'Rating',
    value: '${widget.value} of 5',
    increasedValue: '${min(5, widget.value + 1)} of 5',
    decreasedValue: '${max(1, widget.value - 1)} of 5',
    onIncrease: () => _step(1),
    onDecrease: () => _step(-1),
    child: GestureDetector(
      onVerticalDragStart: (_) => _s.held = true,
      onVerticalDragUpdate: _pull,
      onVerticalDragEnd: (_) => _letGo(),
      onVerticalDragCancel: _letGo,
      child: SizedBox.square(
        dimension: widget.size,
        child: RepaintBoundary(child: CustomPaint(painter: _Painter(_s))),
      ),
    ),
  );
}

class _Face extends ChangeNotifier {
  _Face(this.goal) : mood = goal;
  double goal, mood, look = 0, eyes = 0, now = 0, jump = -9, _speed = 0;
  bool held = false;

  void tick(Duration t) {
    final dt = min(.034, t.inMicroseconds / 1e6 - now);
    now = t.inMicroseconds / 1e6;
    // soft and wobbly when let go, close to the finger while held
    final stiff = held ? 1500.0 : 330.0, brake = held ? 62.0 : 13.0;
    for (var i = 0; i < 4; i++) {
      _speed += ((goal - mood) * stiff - _speed * brake) * dt / 4;
      mood += _speed * dt / 4;
    }
    eyes += (look - eyes) * (1 - exp(-dt * 12));
    notifyListeners();
  }
}

/// Face colours from 1 to 5.
const _skins = [
  Color(0xFF7FA8FF),
  Color(0xFF9FD0E8),
  Color(0xFFFFD84D),
  Color(0xFFFFC02E),
  Color(0xFFFF8F3A),
];

Color _between(List<Color> list, double at) {
  final k = at.clamp(0.0, list.length - 1.0), i = min(list.length - 2, k.floor());
  return Color.lerp(list[i], list[i + 1], k - i)!;
}

class _Painter extends CustomPainter {
  _Painter(this.s) : super(repaint: s);
  final _Face s;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 340);
    final m = s.mood, h = m.clamp(-1.0, 1.0), skin = _between(_skins, (h + 1) * 2);
    final ink = Color.lerp(skin, const Color(0xFF2A0D05), .86)!;
    final j = s.now - s.jump, up = j < .62 ? sin(pi * j / .62) * 46 : 0.0;
    final land = j > .62 ? sin((j - .62) * 26) * .07 * exp(-(j - .62) * 7) : 0.0;
    final stretch = m * .035 + (m - h) * .2 + up * .0012 - land;

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(170, 322), width: 220 - up * 1.6, height: 26),
      Paint()
        ..color = Color.fromRGBO(20, 10, 40, .20 - up * .0025)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.save();
    canvas.translate(170, 312 - up);
    canvas.rotate(j < .62 ? sin(pi * 2 * j / .62) * .10 : 0);
    canvas.scale(1 - stretch * .7, 1 + stretch);
    canvas.translate(-170, -312);

    // the head
    const c = Offset(170, 168);
    canvas.drawCircle(
      c,
      144,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.5),
          radius: 1.05,
          colors: [
            Color.lerp(skin, const Color(0xFFFFFFFF), .42)!,
            skin,
            Color.lerp(skin, const Color(0xFF7A1D3A), .30)!,
          ],
          stops: const [0, .55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: 144)),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(118, 66), width: 66, height: 26),
      Paint()
        ..color = const Color(0x66FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    // cheeks
    final blush = max(0.0, h) * .55;
    for (final x in const [70.0, 270.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 188 - h * 8), width: 52, height: 32),
        Paint()
          ..color = Color.fromRGBO(255, 60, 70, blush)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
    }

    final love = Curves.easeOutBack.transform(((h - .72) / .22).clamp(0.0, 1.0));
    final blink = (s.now % 2.9) < .13 ? .12 : 1.0;
    for (final side in const [-1.0, 1.0]) {
      final e = Offset(170 + side * 54 + s.eyes * 9, 134 + m * 3);
      // eyes: round, happy squint, then hearts
      if (love < 1) {
        canvas.save();
        canvas.translate(e.dx, e.dy);
        canvas.scale(1 - love, (1 - love) * blink * (1 - .18 * max(0, h)));
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 36, height: 48), Paint()..color = ink);
        canvas.drawCircle(const Offset(-6, -11), 7.5, Paint()..color = const Color(0xFFFFFFFF));
        canvas.drawCircle(const Offset(7, 9), 3.5, Paint()..color = const Color(0xCCFFFFFF));
        canvas.restore();
      }
      if (love > 0) {
        final beat = 1 + .08 * sin(s.now * 9);
        canvas.save();
        canvas.translate(e.dx, e.dy - 2);
        canvas.rotate(side * .12);
        canvas.scale(love * beat);
        canvas.drawPath(
          Path()
            ..moveTo(0, 32)
            ..cubicTo(-52, 0, -36, -38, 0, -14)
            ..cubicTo(36, -38, 52, 0, 0, 32),
          Paint()..color = const Color(0xFFE9153B),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(-15, -11), width: 11, height: 8),
          Paint()..color = const Color(0xAAFFFFFF),
        );
        canvas.restore();
      }
      // brows
      final sad = max(0.0, -h);
      final brow = e + Offset(0, -46 - 9 * h.abs());
      canvas.drawPath(
        Path()
          ..moveTo(brow.dx - 20, brow.dy + (side < 0 ? 1 : -1) * 11 * sad)
          ..quadraticBezierTo(
            brow.dx,
            brow.dy - 7 * max(0, h),
            brow.dx + 20,
            brow.dy + (side < 0 ? -1 : 1) * 11 * sad,
          ),
        _line(ink, 7),
      );
      // tears
      final cry = ((-h - .62) / .3).clamp(0.0, 1.0);
      if (cry > 0) {
        for (var i = 0; i < 2; i++) {
          final k = (s.now * .95 + i * .5 + side * .12) % 1.0;
          final p = e + Offset(side * (8 + 16 * k), 26 + 104 * k * k);
          final r = 10.0 * cry * min(1, k * 5) * (k > .85 ? (1 - k) / .15 : 1);
          canvas.drawPath(
            Path()
              ..moveTo(p.dx, p.dy - r * 1.9)
              ..quadraticBezierTo(p.dx + r * 1.2, p.dy - r * .3, p.dx + r, p.dy + r * .3)
              ..arcToPoint(Offset(p.dx - r, p.dy + r * .3), radius: Radius.circular(r))
              ..quadraticBezierTo(p.dx - r * 1.2, p.dy - r * .3, p.dx, p.dy - r * 1.9),
            Paint()..color = const Color(0xFFE8F6FF),
          );
        }
      }
    }

    // the mouth: its middle is where your finger pulls it
    final wide = 58 + 14 * h.abs(), y = 218.0 - m * 16, mid = y + m * 74;
    final a = Offset(170 - wide, y), b = Offset(170 + wide, y);
    final open = ((h - .30) / .5).clamp(0.0, 1.0);
    if (open > 0) {
      final top = y + m * 74 * (1 - open) + 6 * open;
      final mouth = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(170, top, b.dx, b.dy)
        ..quadraticBezierTo(170 + wide * .8, mid + 18, 170, mid + 18)
        ..quadraticBezierTo(170 - wide * .8, mid + 18, a.dx, a.dy)
        ..close();
      canvas.drawPath(mouth, Paint()..color = const Color(0xFF5B0A1E));
      canvas.save();
      canvas.clipPath(mouth);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(170, mid + 24), width: wide * 1.3, height: 58 * open),
        Paint()..color = const Color(0xFFFF6178),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(170 - wide, y - 14, wide * 2, 14 + 20 * open),
          const Radius.circular(10),
        ),
        Paint()..color = const Color(0xFFFFFFFF),
      );
      canvas.restore();
      canvas.drawPath(mouth, _line(ink, 8));
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(170, mid, b.dx, b.dy),
        _line(ink, 11),
      );
    }
    canvas.restore();
  }

  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = w;

  @override
  bool shouldRepaint(_Painter old) => old.s != s;
}
