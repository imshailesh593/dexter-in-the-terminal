import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A shopping basket that really fills up. Put it last in a Stack, above your page.
///
///     final basket = GlobalKey<FallingBasketState>();
///     FallingBasket(key: basket)
///
///     basket.currentState!.add('orange', from: buttonContext, radius: 30, child: picture);
///     basket.currentState!.remove('orange', to: buttonContext); // jumps back out
class FallingBasket extends StatefulWidget {
  const FallingBasket({super.key, this.height = 150, this.color = const Color(0xFFF0352B)});
  final double height;
  final Color color;

  @override
  State<FallingBasket> createState() => FallingBasketState();
}

class _Ball {
  _Ball(this.id, this.r, this.child, this.at, this.speed, this.free);
  final Object id;
  final double r;
  final Widget child;
  Offset at, speed;
  late Offset before = at;
  double turn = 0;
  double free; // seconds left in the air, touching nothing
  bool leaving = false;
}

const _gravity = 2700.0, _flight = .52;

class FallingBasketState extends State<FallingBasket> with SingleTickerProviderStateMixin {
  final _balls = <_Ball>[];
  final _moved = ValueNotifier(0);
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  double _quiet = 0, _dip = 0, _dipSpeed = 0;

  int get count => _balls.where((b) => !b.leaving).length;

  void add(Object id, {required BuildContext from, required Widget child, double radius = 28}) {
    final start = _centre(from), w = _size.width;
    final to = Offset(w * (.36 + .28 * Random(_balls.length * 13 + 3).nextDouble()), -radius);
    _balls.add(_Ball(id, radius, child, start, _throw(start, to), _flight));
    _wake();
  }

  void remove(Object id, {required BuildContext to}) {
    final i = _balls.lastIndexWhere((b) => b.id == id && !b.leaving);
    if (i < 0) return;
    final b = _balls.removeAt(i);
    _balls.add(
      b
        ..leaving = true
        ..free = _flight
        ..speed = _throw(b.at, _centre(to)),
    );
    _wake();
  }

  Size get _size => (context.findRenderObject()! as RenderBox).size;

  Offset _centre(BuildContext c) {
    final box = c.findRenderObject()! as RenderBox;
    return (context.findRenderObject()! as RenderBox).globalToLocal(
      box.localToGlobal(box.size.center(Offset.zero)),
    );
  }

  Offset _throw(Offset a, Offset b) =>
      Offset((b.dx - a.dx) / _flight, (b.dy - a.dy) / _flight - _gravity * _flight / 2);

  void _wake() {
    _quiet = 0;
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _tick(Duration now) {
    final dt = min(.034, (now - _last).inMicroseconds / 1e6);
    _last = now;
    const steps = 6;
    for (var i = 0; i < steps; i++) {
      _step(dt / steps);
    }
    _balls.removeWhere((b) => b.leaving && b.free <= 0);
    // stop working when everything lies still
    final busy = _dipSpeed.abs() > 2 || _balls.any((b) => b.free > 0 || (b.at - b.before).distance > .25);
    for (final b in _balls) {
      b.before = b.at;
    }
    _quiet = busy ? 0 : _quiet + dt;
    if (_quiet > .25) _ticker.stop();
    _moved.value++;
  }

  void _step(double dt) {
    final w = _size.width, floor = widget.height - 16;
    _dipSpeed += (-_dip * 500 - _dipSpeed * 16) * dt;
    _dip += _dipSpeed * dt;
    for (final b in _balls) {
      b.speed += Offset(0, _gravity * dt);
      b.at += b.speed * dt;
      if (b.free > 0) {
        b.free -= dt;
        b.turn += (b.leaving ? -9 : 9) * dt;
        continue;
      }
      // the walls lean outwards towards the top
      final side = 30 - 14 * (1 - (b.at.dy / floor).clamp(0.0, 1.0)) + b.r;
      if (b.at.dx < side) {
        b.at = Offset(side, b.at.dy);
        b.speed = Offset(b.speed.dx.abs() * .3, b.speed.dy);
      } else if (b.at.dx > w - side) {
        b.at = Offset(w - side, b.at.dy);
        b.speed = Offset(-b.speed.dx.abs() * .3, b.speed.dy);
      }
      if (b.at.dy > floor - b.r) {
        if (b.speed.dy > 260) _hit(b);
        b.at = Offset(b.at.dx, floor - b.r);
        b.speed = Offset(b.speed.dx * (1 - 3 * dt), b.speed.dy > 160 ? -b.speed.dy * .34 : 0);
      }
      b.turn += b.speed.dx / b.r * dt;
    }
    // two balls never share a place
    final inside = _balls.where((b) => b.free <= 0).toList();
    for (var i = 0; i < inside.length; i++) {
      for (var j = i + 1; j < inside.length; j++) {
        final a = inside[i], b = inside[j], gap = b.at - a.at, d = max(.01, gap.distance);
        final over = a.r + b.r - d;
        if (over <= 0) continue;
        final n = gap / d, ma = a.r * a.r, mb = b.r * b.r, all = ma + mb;
        a.at -= n * (over * mb / all);
        b.at += n * (over * ma / all);
        final hit = (b.speed.dx - a.speed.dx) * n.dx + (b.speed.dy - a.speed.dy) * n.dy;
        if (hit >= 0) continue;
        if (hit < -260) _hit(hit.abs() > 900 ? b : null);
        final push = hit * (hit < -160 ? 1.25 : 1);
        a.speed += n * (push * mb / all);
        b.speed -= n * (push * ma / all);
      }
    }
    for (final b in inside) {
      b.speed *= 1 - .9 * dt;
    }
  }

  void _hit(_Ball? b) {
    if (b != null) _dipSpeed = min(260, _dipSpeed + b.r * 5);
    HapticFeedback.lightImpact();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _moved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ValueListenableBuilder(
        valueListenable: _moved,
        builder: (context, _, _) {
          Widget ball(_Ball b) => Positioned(
            left: b.at.dx - b.r,
            top: b.at.dy - b.r,
            width: b.r * 2,
            height: b.r * 2,
            child: Transform.rotate(
              angle: b.turn,
              child: Transform.scale(scale: b.leaving ? min(1, b.free / .12) : 1, child: b.child),
            ),
          );
          return Transform.translate(
            offset: Offset(0, _dip),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(child: CustomPaint(painter: _Back(widget.color))),
                for (final b in _balls)
                  if (b.free <= 0) ball(b),
                Positioned.fill(child: CustomPaint(painter: _Front(widget.color))),
                for (final b in _balls)
                  if (b.free > 0) ball(b),
              ],
            ),
          );
        },
      ),
    ),
  );
}

Color _dark(Color c, double by) => Color.lerp(c, const Color(0xFF2A0008), by)!;

/// The handle, and the inside of the basket.
class _Back extends CustomPainter {
  const _Back(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final arm = Paint()
      ..color = _dark(color, .32)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 11;
    canvas.drawPath(
      Path()
        ..moveTo(s.width * .17, 6)
        ..cubicTo(s.width * .2, -92, s.width * .8, -92, s.width * .83, 6),
      arm,
    );
    canvas.drawPath(
      Path()
        ..moveTo(12, 4)
        ..lineTo(s.width - 12, 4)
        ..lineTo(s.width - 32, s.height - 12)
        ..lineTo(32, s.height - 12)
        ..close(),
      Paint()..color = _dark(color, .62),
    );
  }

  @override
  bool shouldRepaint(_Back old) => old.color != color;
}

/// The front, with slots you can see through.
class _Front extends CustomPainter {
  const _Front(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final front = Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(
        Path()
          ..moveTo(10, 14)
          ..lineTo(w - 10, 14)
          ..lineTo(w - 28, h - 14)
          ..quadraticBezierTo(w - 30, h, w - 46, h)
          ..lineTo(46, h)
          ..quadraticBezierTo(30, h, 28, h - 14)
          ..close(),
        Offset.zero,
      );
    const n = 11;
    for (var i = 0; i < n; i++) {
      final k = (i + .5) / n - .5, top = w / 2 + k * (w - 52), low = w / 2 + k * (w - 84);
      final half = (w - 84) / n * .36;
      front.addPath(
        Path()
          ..moveTo(top - half, 44)
          ..quadraticBezierTo(top, 34, top + half, 44)
          ..lineTo(low + half, h - 30)
          ..quadraticBezierTo(low, h - 21, low - half, h - 30)
          ..close(),
        Offset.zero,
      );
    }
    canvas.drawPath(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, _dark(color, .22)],
        ).createShader(Offset.zero & s),
    );
    final rim = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, 24), const Radius.circular(12));
    canvas.drawRRect(rim.shift(const Offset(0, 4)), Paint()..color = _dark(color, .36));
    canvas.drawRRect(rim, Paint()..color = Color.lerp(color, const Color(0xFFFFFFFF), .10)!);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(14, 5, w - 28, 4), const Radius.circular(2)),
      Paint()..color = const Color(0x55FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_Front old) => old.color != color;
}
