import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// Make it yours: the rules. Each one bolts a steel plate onto the lock.
final passwordRules = <(String, bool Function(String))>[
  ('8+ long', (p) => p.length >= 8),
  ('A capital', (p) => p.contains(RegExp('[A-Z]'))),
  ('A number', (p) => p.contains(RegExp('[0-9]'))),
  ('A symbol', (p) => p.contains(RegExp(r'[^A-Za-z0-9\s]'))),
];

bool isStrong(String p) => passwordRules.every((r) => r.$2(p));

/// A padlock that is only as good as the password: cardboard at first, solid steel at the end.
///
///     PasswordLock(controller: password)      // follows your own text field
///     lockKey.currentState!.breakOpen()       // when someone submits a weak one
class PasswordLock extends StatefulWidget {
  const PasswordLock({super.key, required this.controller, this.size = 260});
  final TextEditingController controller;
  final double size;

  @override
  State<PasswordLock> createState() => PasswordLockState();
}

class PasswordLockState extends State<PasswordLock> with SingleTickerProviderStateMixin {
  final _s = _Scene();
  late final Ticker _ticker = createTicker(_s.tick)..start();

  @override
  void initState() {
    super.initState();
    _ticker;
    widget.controller.addListener(_look);
    _look();
  }

  void _look() {
    final p = widget.controller.text;
    for (var i = 0; i < passwordRules.length; i++) {
      final ok = passwordRules[i].$2(p);
      if (ok != _s.on[i]) {
        _s.set(i, ok);
        if (ok) HapticFeedback.mediumImpact();
      }
    }
    if (isStrong(p) != _s.shut) {
      _s.close(isStrong(p));
      if (isStrong(p)) HapticFeedback.heavyImpact();
    }
    if (p.isNotEmpty) _s.broken = -1;
  }

  void breakOpen() {
    HapticFeedback.heavyImpact();
    _s.broken = _s.now;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_look);
    _ticker.dispose();
    _s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: widget.size,
      height: widget.size,
      child: RepaintBoundary(child: CustomPaint(painter: _Lock(_s))),
    ),
  );
}

class _Scene extends ChangeNotifier {
  final n = passwordRules.length;
  late final on = List.filled(n, false), at = List.filled(n, -9.0);
  late final plate = List.filled(n, 0.0); // 1 is bolted on
  double now = 0, broken = -1, shutAt = -9, jolt = 0, _speed = 0, steel = 0, down = 0;
  bool shut = false;

  void set(int i, bool ok) {
    on[i] = ok;
    at[i] = now;
  }

  void close(bool yes) {
    shut = yes;
    shutAt = now;
  }

  void tick(Duration t) {
    final before = now;
    now = t.inMicroseconds / 1e6;
    final dt = min(.05, now - before);
    for (var i = 0; i < n; i++) {
      final old = plate[i];
      plate[i] = on[i] ? min(1, old + dt / .17) : max(0, old - dt / .22);
      if (old < 1 && plate[i] == 1) _speed += 260;
    }
    final wait = shut && now - shutAt > .26;
    final oldDown = down;
    down = wait ? min(1, down + dt / .11) : max(0, down - dt / .2);
    if (oldDown < 1 && down == 1) _speed += 560;
    _speed += (-jolt * 700 - _speed * 15) * dt;
    jolt += _speed * dt;
    final want = on.where((x) => x).length / n;
    steel += (want - steel) * (1 - exp(-dt * 11));
    notifyListeners();
  }
}

class _Lock extends CustomPainter {
  _Lock(this.s) : super(repaint: s);
  final _Scene s;

  static const _card = Color(0xFFD9A468), _steelC = Color(0xFFAEB9CB);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 260);
    final k = s.steel, b = s.broken < 0 ? -1.0 : s.now - s.broken;
    final fall = b < 0 ? 0.0 : Curves.easeIn.transform(min(1, b / .42));
    final wobble = (1 - k) * sin(s.now * 2.6) * .03;

    // shadow on the floor
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(130, 250), width: 190 + 20 * k, height: 20),
      Paint()
        ..color = const Color(0x33401400)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.save();
    canvas.translate(0, s.jolt.clamp(-14, 14));
    canvas.translate(130, 240);
    canvas.rotate(wobble);
    canvas.translate(-130, -240);

    _shackle(canvas, k, fall, b);
    // the body
    final body = RRect.fromRectAndRadius(const Rect.fromLTWH(34, 112, 192, 134), Radius.circular(8 + 18 * k));
    canvas.save();
    if (fall > 0) {
      canvas.translate(130, 246);
      canvas.scale(1 + .10 * fall, 1 - .34 * fall);
      canvas.translate(-130, -246);
    }
    final base = Color.lerp(_card, const Color(0xFF5B677E), k)!;
    canvas.drawRRect(body, Paint()..color = base);
    if (k < 1) _cardboard(canvas, body, 1 - k);
    for (var i = 0; i < s.n; i++) {
      _plate(canvas, i);
    }
    // keyhole
    final hole = Paint()..color = Color.lerp(const Color(0xFF6B4218), const Color(0xFF10151F), k)!;
    if (k > .55) {
      final plate = min(1.0, (k - .55) / .35);
      canvas.drawCircle(
        const Offset(130, 179),
        31 * plate,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.4, -.5),
            colors: [Color(0xFFFFE58A), Color(0xFFF0A500), Color(0xFFAA6B00)],
          ).createShader(Rect.fromCircle(center: const Offset(130, 179), radius: 31)),
      );
    }
    canvas.drawCircle(const Offset(130, 172), 9, hole);
    canvas.drawPath(
      Path()
        ..moveTo(125, 174)
        ..lineTo(135, 174)
        ..lineTo(138, 195)
        ..lineTo(122, 195)
        ..close(),
      hole,
    );
    canvas.restore();
    canvas.restore();

    // a flash of light over the finished lock
    final shine = s.down == 1 ? (s.now - s.shutAt - .37) / .55 : -1.0;
    if (shine > 0 && shine < 1) {
      canvas.save();
      canvas.clipRRect(body);
      canvas.translate(-60 + 380 * shine, 0);
      canvas.skew(-.4, 0);
      canvas.drawRect(const Rect.fromLTWH(60, 90, 44, 170), Paint()..color = const Color(0x77FFFFFF));
      canvas.restore();
      for (var i = 0; i < 12; i++) {
        final a = pi * 2 * i / 12 + .2, far = 118 + 34 * Curves.easeOut.transform(shine);
        canvas.drawLine(
          Offset(130 + cos(a) * far, 150 + sin(a) * far),
          Offset(130 + cos(a) * (far + 16 * (1 - shine)), 150 + sin(a) * (far + 16 * (1 - shine))),
          Paint()
            ..color = Color.fromRGBO(255, 176, 0, 1 - shine)
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  void _shackle(Canvas c, double k, double fall, double b) {
    final thick = 7 + 21 * k, up = 26.0 * (1 - Curves.easeIn.transform(s.down));
    c.save();
    c.translate(0, -up);
    // hinged open while the password is not good enough
    c.translate(182, 112);
    c.rotate((1 - s.down) * (.10 + .12 * (1 - k)) + fall * 1.5);
    c.translate(-182 + fall * 58, -112 + fall * 96);
    final bent = (1 - k) * 9 * sin(s.now * 2.6 + 1);
    final arch = Path()
      ..moveTo(78, 150 - (1 - s.down) * 26)
      ..lineTo(78, 84)
      ..cubicTo(78 + bent, 14, 182 + bent, 14, 182, 84)
      ..lineTo(182, 150);
    Paint line(Color color, double w) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    c.drawPath(arch, line(Color.lerp(const Color(0xFF9A6A34), const Color(0xFF58647A), k)!, thick));
    c.drawPath(arch, line(Color.lerp(const Color(0xFFC08A4C), _steelC, k)!, thick * .66));
    c.save();
    c.translate(-thick * .12, -thick * .10);
    c.drawPath(arch, line(Color.fromRGBO(255, 255, 255, .25 + .55 * k), thick * .16));
    c.restore();
    c.restore();
  }

  void _cardboard(Canvas c, RRect body, double alpha) {
    c.save();
    c.clipRRect(body);
    final wave = Paint()..color = Color.fromRGBO(140, 88, 36, .35 * alpha);
    for (var x = 38.0; x < 226; x += 9) {
      c.drawRect(Rect.fromLTWH(x, 112, 2, 134), wave);
    }
    c.translate(130, 134);
    c.rotate(-.05);
    c.drawRect(
      Rect.fromCenter(center: Offset.zero, width: 230, height: 24),
      Paint()..color = Color.fromRGBO(255, 243, 205, .75 * alpha),
    );
    c.restore();
  }

  void _plate(Canvas c, int i) {
    final p = s.plate[i];
    if (p <= 0) return;
    final h = 134 / s.n, y = 112 + h * i, left = i.isEven;
    final slide = (1 - Curves.easeIn.transform(p)) * 210 * (left ? -1 : 1);
    final r = RRect.fromRectAndCorners(
      Rect.fromLTWH(28, y + 1, 204, h - 2),
      topLeft: Radius.circular(i == 0 ? 24 : 5),
      topRight: Radius.circular(i == 0 ? 24 : 5),
      bottomLeft: Radius.circular(i == s.n - 1 ? 24 : 5),
      bottomRight: Radius.circular(i == s.n - 1 ? 24 : 5),
    );
    c.save();
    c.translate(slide, 0);
    c.drawRRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.fromRGBO(226, 233, 244, min(1, p * 4)),
            Color.fromRGBO(150, 163, 184, min(1, p * 4)),
          ],
        ).createShader(r.outerRect),
    );
    c.drawLine(
      Offset(48, y + 4),
      Offset(212, y + 4),
      Paint()
        ..color = const Color(0xCCFFFFFF)
        ..strokeWidth = 1.6,
    );
    for (final x in const [46.0, 214.0]) {
      final o = Offset(x, y + h / 2 + (i == 0 ? 3 : (i == s.n - 1 ? -3 : 0)));
      c.drawCircle(o + const Offset(0, 1.5), 6, Paint()..color = const Color(0xFF5A667C));
      c.drawCircle(o, 5.4, Paint()..color = const Color(0xFFD9E0EC));
      c.drawLine(
        o + Offset.fromDirection(i * 1.1 + x, 3.4),
        o - Offset.fromDirection(i * 1.1 + x, 3.4),
        Paint()
          ..color = const Color(0xFF5A667C)
          ..strokeWidth = 1.8,
      );
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Lock old) => true;
}
