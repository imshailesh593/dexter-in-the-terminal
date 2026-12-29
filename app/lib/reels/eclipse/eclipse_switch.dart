import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A light and dark switch: slide the moon over the sun, and the light drains out of the page.
///
///     EclipseSwitch(
///       dark: dark,
///       onChanged: (v) => setState(() => dark = v),
///       builder: (context, dark) => MyPage(dark: dark),
///     )
///
/// While you drag, [builder] is asked for the other look, so both can be seen at once.
/// [onChanged] is called only when the change is final. A plain tap works too.
class EclipseSwitch extends StatefulWidget {
  const EclipseSwitch({
    super.key,
    required this.dark,
    required this.onChanged,
    required this.builder,
    this.bottom = 124,
  });
  final bool dark;
  final ValueChanged<bool> onChanged;
  final Widget Function(BuildContext context, bool dark) builder;

  /// From the bottom of the page to the middle of the sun.
  final double bottom;

  @override
  State<EclipseSwitch> createState() => _EclipseSwitchState();
}

class _EclipseSwitchState extends State<EclipseSwitch> with SingleTickerProviderStateMixin {
  late final _s = _Scene(widget.dark);
  late final Ticker _ticker = createTicker(_tick);
  late bool _shown = widget.dark; // the look being built now
  final _page = GlobalKey();

  @override
  void didUpdateWidget(EclipseSwitch old) {
    super.didUpdateWidget(old);
    // changed from outside, for example by the system
    if (widget.dark != old.dark && widget.dark != _s.dark && _s.photo == null) {
      _shown = _s.dark = widget.dark;
      _s.goal = widget.dark ? 0 : _park;
      _wake();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _s.photo?.dispose();
    _s.dispose();
    super.dispose();
  }

  void _wake() {
    if (_ticker.isActive) return;
    _s.last = Duration.zero;
    _ticker.start();
  }

  /// Keeps a picture of the page as it is, and builds the other look underneath.
  void _begin() {
    if (_s.photo == null) {
      final box = _page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      _s
        ..photo = box.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context))
        ..photoIsDark = _shown;
      setState(() => _shown = !_shown);
    }
    _wake();
  }

  void _start(DragStartDetails _) {
    HapticFeedback.selectionClick();
    _s
      ..held = true
      ..goal = _s.at;
    _begin();
  }

  void _drag(DragUpdateDetails d) => _s.goal = (_s.goal + d.delta.dx).clamp(-_park, _park);

  void _end() {
    if (!_s.held) return;
    _s.held = false;
    // near the sun it falls into place, further out it rolls back to its side
    final near = _s.goal.abs() < (_s.dark ? 44 : 78);
    _s.goal = near ? 0 : (_s.goal < 0 ? -_park : _park);
  }

  void _tap() {
    if (_s.held || _s.photo != null) return;
    _s.goal = _s.dark ? -_park * _s.side : 0;
    _begin();
  }

  void _tick(Duration t) {
    final total = _s.at.abs() < 3;
    _s.tick(t);
    if (!total && _s.at.abs() < 3) HapticFeedback.heavyImpact();
    if (_s.settled && _s.photo != null) {
      final dark = _s.goal == 0, changed = dark != _s.dark;
      _s
        ..photo!.dispose()
        ..photo = null
        ..dark = dark;
      if (_shown != dark) setState(() => _shown = dark);
      if (changed) widget.onChanged(dark);
    }
    if (_s.still) _ticker.stop();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _s.sun = Offset(box.maxWidth / 2, box.maxHeight - widget.bottom);
      return Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            key: _page,
            child: Builder(builder: (context) => widget.builder(context, _shown)),
          ),
          IgnorePointer(child: CustomPaint(painter: _Painter(_s))),
          Positioned(
            left: 0,
            right: 0,
            top: _s.sun.dy - 74,
            height: 148,
            child: Semantics(
              toggled: widget.dark,
              label: 'Dark mode',
              onTap: _tap,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: _tap,
                onHorizontalDragStart: _start,
                onHorizontalDragUpdate: _drag,
                onHorizontalDragEnd: (_) => _end(),
                onHorizontalDragCancel: _end,
              ),
            ),
          ),
        ],
      );
    },
  );
}

const _r = 58.0, _park = 140.0;

class _Scene extends ChangeNotifier {
  _Scene(this.dark) : at = dark ? 0 : _park, goal = dark ? 0 : _park;
  Duration last = Duration.zero;
  Offset sun = Offset.zero;
  bool dark, held = false, photoIsDark = false;
  ui.Image? photo;
  double now = 0, at, goal, _speed = 0; // where the moon is, seen from the sun
  double side = 1; // the side of the sun the moon is on
  late bool cameIn = dark; // it has reached the middle
  double flare = 0, quiet = 0, corona = 0;

  bool get settled => !held && (at - goal).abs() < .4 && _speed.abs() < 6;
  bool get still => settled && photo == null && quiet > 2.4;

  /// How much of the sun is covered, 0 to 1.
  double get cover {
    final d = (at.abs() / (2 * _r)).clamp(0.0, 1.0);
    return (2 / pi) * (acos(d) - d * sqrt(1 - d * d));
  }

  void tick(Duration t) {
    final dt = min(.034, (t - last).inMicroseconds / 1e6);
    last = t;
    now += dt;
    final before = at;
    if (held) {
      at += (goal - at) * (1 - exp(-dt * 30));
      _speed = 0;
    } else {
      for (var i = 0; i < 4; i++) {
        _speed += ((goal - at) * 120 - _speed * 22) * dt / 4;
        at += _speed * dt / 4;
      }
    }
    if (settled) at = goal;
    // the side it is on; near the middle, the side it is heading for
    if (at.abs() > 20) {
      side = at.sign;
    } else if (cameIn && goal != 0 && (held || goal.abs() == _park)) {
      side = goal.sign;
    }
    if (at.abs() < 3) cameIn = true;
    if (at.abs() > 20) cameIn = false;
    // the last bead of sunlight, going in and coming out
    final d = at.abs();
    if (d < 15 && d > 1.5 && (at - before).abs() > .02) {
      flare += (1 - flare) * (1 - exp(-dt * 26));
    } else {
      flare *= exp(-dt * (d > 15 ? 22 : 6.5));
    }
    corona += ((d < 7 ? 1.0 : 0.0) - corona) * (1 - exp(-dt * (d < 7 ? 4.5 : 12)));
    quiet = settled ? quiet + dt : 0;
    notifyListeners();
  }
}

Color _mix(int a, int b, double k) => Color.lerp(Color(a), Color(b), k.clamp(0, 1))!;

class _Painter extends CustomPainter {
  _Painter(this.s) : super(repaint: s);
  final _Scene s;

  @override
  void paint(Canvas canvas, Size size) {
    final cover = s.cover, sun = s.sun;
    final far = Offset(max(sun.dx, size.width - sun.dx), max(sun.dy, size.height - sun.dy)).distance;
    // the lit part of the page shrinks into the sun as it is covered
    final lit = (far * 1.5) * pow(1 - cover, 1.25);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (s.photo != null) _oldPage(canvas, size, lit);
    if (cover > 0 && cover < 1) {
      final glow = sin(pi * pow(cover, .8)).clamp(0.0, 1.0);
      canvas.drawCircle(
        sun,
        lit + 90,
        Paint()
          ..shader = ui.Gradient.radial(
            sun,
            lit + 90,
            [
              const Color(0x00FF9A3D),
              Color.fromRGBO(255, 150, 62, .42 * glow),
              Color.fromRGBO(196, 74, 92, .30 * glow),
              const Color(0x00402060),
            ],
            [0, .52, .76, 1],
          ),
      );
    }
    _stars(canvas, size, ((cover - .82) / .18).clamp(0, 1));
    _orbit(canvas, size, cover);
    _sun(canvas, cover);
    _corona(canvas);
    _moon(canvas, cover);
    _flare(canvas, size);
    canvas.restore();
  }

  void _oldPage(Canvas c, Size size, double lit) {
    final all = Offset.zero & size, p = s.photo!;
    c.saveLayer(all, Paint());
    c.drawImageRect(
      p,
      Rect.fromLTWH(0, 0, p.width.toDouble(), p.height.toDouble()),
      all,
      Paint()..filterQuality = FilterQuality.medium,
    );
    c.drawRect(
      all,
      Paint()
        ..blendMode = s.photoIsDark ? BlendMode.dstOut : BlendMode.dstIn
        ..shader = ui.Gradient.radial(
          s.sun,
          max(1, lit),
          const [Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
          [0, .66, 1],
        ),
    );
    c.restore();
  }

  void _stars(Canvas c, Size size, double k) {
    if (k <= 0) return;
    final r = Random(12);
    for (var i = 0; i < 54; i++) {
      final at = Offset(r.nextDouble() * size.width, size.height * (.67 + .33 * r.nextDouble()));
      final big = .5 + r.nextDouble() * 1.1, blink = .6 + .4 * sin(s.now * (1 + r.nextDouble() * 2) + i);
      if ((at - s.sun).distance < _r * 1.5) continue;
      c.drawCircle(at, big, Paint()..color = Color.fromRGBO(226, 230, 255, k * blink * .8));
    }
  }

  double _orbitY(double x) => x * x * .00042; // a slight arc, highest at the sun

  void _orbit(Canvas c, Size size, double cover) {
    final path = Path();
    for (var x = -size.width / 2; x <= size.width / 2; x += 6) {
      final p = s.sun + Offset(x, _orbitY(x));
      x == -size.width / 2 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    final ink = _mix(0xFF8A6A3A, 0xFFB9BEE8, cover * 1.3);
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = ui.Gradient.linear(
          Offset(0, s.sun.dy),
          Offset(size.width, s.sun.dy),
          [
            ink.withValues(alpha: 0),
            ink.withValues(alpha: .42),
            ink.withValues(alpha: .42),
            ink.withValues(alpha: 0),
          ],
          [0, .2, .8, 1],
        ),
    );
    // where the moon can rest
    for (final side in const [-1.0, 1.0]) {
      final away = ((s.at - side * _park).abs() / 60 - .4).clamp(0.0, 1.0);
      c.drawCircle(
        s.sun + Offset(side * _park, _orbitY(_park)),
        5,
        Paint()..color = ink.withValues(alpha: .5 * away),
      );
    }
  }

  void _sun(Canvas c, double cover) {
    final p = s.sun, breath = 1 + .015 * sin(s.now * 2.2), left = pow(1 - cover, .6).toDouble();
    for (final (r, a) in const [(3.1, .26), (1.9, .50), (1.35, .70)]) {
      c.drawCircle(
        p,
        _r * r * breath,
        Paint()
          ..shader = ui.Gradient.radial(
            p,
            _r * r * breath,
            [
              Color.fromRGBO(255, 178, 70, a * left),
              Color.fromRGBO(255, 178, 70, a * left * .8),
              const Color(0x00FFB246),
            ],
            [0, 1 / r, 1],
          ),
      );
    }
    c.drawCircle(
      p,
      _r,
      Paint()
        ..shader = ui.Gradient.radial(
          p,
          _r,
          const [Color(0xFFFFFDF2), Color(0xFFFFF0B8), Color(0xFFFFCB57), Color(0xFFFF9C2B)],
          [0, .45, .82, 1],
        ),
    );
  }

  void _corona(Canvas c) {
    final k = s.corona;
    if (k < .01) return;
    final p = s.sun;
    c.drawCircle(
      p,
      _r * 3.4,
      Paint()
        ..shader = ui.Gradient.radial(
          p,
          _r * 3.4,
          [
            Color.fromRGBO(255, 246, 230, .95 * k),
            Color.fromRGBO(255, 226, 184, .55 * k),
            Color.fromRGBO(150, 160, 255, .20 * k),
            const Color(0x007C86FF),
          ],
          [.29, .36, .58, 1],
        ),
    );
    // soft streamers, longer to the sides, like the real one
    c.save();
    c.translate(p.dx, p.dy);
    final r = Random(5);
    for (var i = 0; i < 64; i++) {
      final a = pi * 2 * i / 64 + r.nextDouble() * .09;
      final long = _r * (.35 + .95 * pow(cos(a).abs(), 1.6) + .55 * r.nextDouble()) * (.45 + .55 * k);
      final wide = .035 + r.nextDouble() * .055, wave = .75 + .25 * sin(s.now * 1.3 + i * 2.1);
      final root = _r * .97, tip = _r + long;
      Offset on(double r, double t) => Offset(cos(t), sin(t)) * r;
      final bend = (r.nextDouble() - .5) * .16;
      final path = Path()
        ..moveTo(on(root, a - wide).dx, on(root, a - wide).dy)
        ..quadraticBezierTo(
          on(_r + long * .5, a - wide * .2).dx,
          on(_r + long * .5, a - wide * .2).dy,
          on(tip, a + bend).dx,
          on(tip, a + bend).dy,
        )
        ..quadraticBezierTo(
          on(_r + long * .5, a + wide * .2).dx,
          on(_r + long * .5, a + wide * .2).dy,
          on(root, a + wide).dx,
          on(root, a + wide).dy,
        )
        ..close();
      c.drawPath(
        path,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4)
          ..shader = ui.Gradient.radial(
            Offset.zero,
            tip,
            [Color.fromRGBO(255, 248, 236, .62 * k * wave), const Color(0x00C9CEFF)],
            [_r / tip, 1],
          ),
      );
    }
    c.restore();
  }

  void _moon(Canvas c, double cover) {
    final p = s.sun + Offset(s.at, _orbitY(s.at));
    const r = _r + 1.2;
    final night = Curves.easeInOut.transform((cover * 1.9).clamp(0, 1));
    c.drawCircle(
      p + const Offset(0, 12),
      r,
      Paint()
        ..color = Color.fromRGBO(70, 45, 15, .26 * (1 - night))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: p, radius: r)));
    // the lit side faces the sun; in front of it we only see the dark side
    final to = s.at.abs() < 1 ? 0.0 : -s.at.sign;
    c.drawCircle(
      p,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          p + Offset(to * r * .5, -r * .35),
          r * 1.75,
          [
            _mix(0xFFFFFFFF, 0xFF1B1D2C, night),
            _mix(0xFFE4E1DC, 0xFF10111B, night),
            _mix(0xFF8F8B8C, 0xFF07080E, night),
          ],
          [0, .48, 1],
        ),
    );
    c.translate(p.dx, p.dy);
    c.rotate(s.at / _r * .35);
    // the moon's grey seas
    for (final (x, y, w, h, a) in const [
      (-20.0, -18.0, 38.0, 30.0, .34),
      (9.0, -24.0, 24.0, 20.0, .30),
      (18.0, -3.0, 26.0, 24.0, .28),
      (-30.0, 8.0, 26.0, 36.0, .26),
      (-6.0, 20.0, 22.0, 15.0, .20),
      (38.0, -15.0, 11.0, 14.0, .30),
    ]) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        Paint()
          ..color = _mix(0xFF6F6C74, 0xFF000000, night).withValues(alpha: a * (1 - night * .5))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    for (final (x, y, w) in const [
      (6.0, 39.0, 5.0),
      (-22.0, 34.0, 3.0),
      (27.0, 25.0, 3.4),
      (-43.0, -20.0, 2.6),
    ]) {
      c.drawCircle(
        Offset(x, y),
        w,
        Paint()
          ..color = _mix(0xFFFFFFFF, 0xFF262838, night).withValues(alpha: .75)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4),
      );
    }
    c.restore();
    // a thin edge, so it can be seen on the light page
    c.drawCircle(
      p,
      r - .5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Color.fromRGBO(255, 255, 255, .5 * (1 - night)),
    );
  }

  void _flare(Canvas c, Size size) {
    final k = s.flare;
    if (k < .01) return;
    // the bead sits where the moon has not covered the sun yet
    final p = s.sun + Offset(-s.side * _r * .985, -_r * .12);
    void ball(double r, Color color) => c.drawCircle(
      p,
      r,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          p,
          r,
          [color, color.withValues(alpha: color.a * .35), color.withValues(alpha: 0)],
          [0, .25, 1],
        ),
    );
    ball(250 * k, Color.fromRGBO(255, 190, 110, .55 * k));
    ball(86 * k, Color.fromRGBO(255, 240, 210, .95 * k));
    ball(26 * k, Color.fromRGBO(255, 255, 255, k));
    c.save();
    c.translate(p.dx, p.dy);
    for (final (turn, long, thick) in const [
      (0.0, 300.0, 3.4),
      (pi / 2, 150.0, 2.6),
      (.7, 90.0, 1.8),
      (-.7, 90.0, 1.8),
    ]) {
      c.save();
      c.rotate(turn);
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: long * 2 * k, height: thick * 2),
        Paint()
          ..blendMode = BlendMode.plus
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6)
          ..shader = ui.Gradient.radial(Offset.zero, long * k, [
            Color.fromRGBO(255, 248, 230, .9 * k),
            const Color(0x00FFD9A0),
          ]),
      );
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Painter old) => true;
}
