import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A light and dark switch you shoot with a bow. Wrap your page in it.
///
///     ArrowSwitch(
///       dark: dark,
///       onChanged: (v) => setState(() => dark = v),
///       child: MyPage(),
///     )
///
/// Hold the switch, pull away from it and let go. A plain tap works too.
class ArrowSwitch extends StatefulWidget {
  const ArrowSwitch({
    super.key,
    required this.dark,
    required this.onChanged,
    required this.child,
    this.bottom = 112,
    this.font,
  });
  final bool dark;
  final ValueChanged<bool> onChanged;
  final Widget child;

  /// From the bottom of the page to the middle of the switch.
  final double bottom;
  final String? font;

  @override
  State<ArrowSwitch> createState() => _ArrowSwitchState();
}

class _ArrowSwitchState extends State<ArrowSwitch> with SingleTickerProviderStateMixin {
  late final _s = _Scene(widget.dark, widget.font);
  late final Ticker _ticker = createTicker(_tick);
  final _page = GlobalKey();

  @override
  void didUpdateWidget(ArrowSwitch old) {
    super.didUpdateWidget(old);
    if (widget.dark != old.dark && widget.dark != _s.dark) {
      _s.dark = widget.dark; // changed from outside, for example by the system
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

  void _tick(Duration t) {
    if (_s.tick(t)) _hit();
    if (_s.still) _ticker.stop();
  }

  /// The arrow has landed: keep a picture of the old page, and open a hole in it over the new one.
  void _hit() {
    HapticFeedback.heavyImpact();
    final box = _page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    _s.photo?.dispose();
    _s.photo = box.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
    _s.strike();
    widget.onChanged(_s.dark);
  }

  void _down(DragStartDetails d) {
    if (_s.busy) return;
    _s.take(d.localPosition);
    HapticFeedback.selectionClick();
    _wake();
  }

  void _move(DragUpdateDetails d) => _s.pull(d.localPosition);
  void _up() => _s.letGo();

  void _tap() {
    if (_s.busy) return;
    _s.shootAlone();
    _wake();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _s.place(box.biggest, widget.bottom);
      return Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(key: _page, child: widget.child),
          IgnorePointer(child: CustomPaint(painter: _Painter(_s))),
          Positioned.fromRect(
            rect: Rect.fromCenter(center: _s.middle, width: 236, height: 112),
            child: Semantics(
              toggled: widget.dark,
              label: 'Dark mode',
              onTap: _tap,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _tap,
                onPanStart: (d) => _down(
                  DragStartDetails(localPosition: d.localPosition + _s.middle - const Offset(118, 56)),
                ),
                onPanUpdate: (d) => _move(
                  DragUpdateDetails(
                    globalPosition: d.globalPosition,
                    localPosition: d.localPosition + _s.middle - const Offset(118, 56),
                  ),
                ),
                onPanEnd: (_) => _up(),
                onPanCancel: _up,
              ),
            ),
          ),
        ],
      );
    },
  );
}

enum _Bow { away, drawn, relax, flying, stuck }

const _arrow = 158.0, _flight = .15, _spread = .95, _enough = 120.0, _far = 330.0;

class _Scene extends ChangeNotifier {
  _Scene(this.dark, this.font) : side = dark ? 1 : 0;
  final String? font;
  Duration last = Duration.zero;
  Size size = Size.zero;
  Offset middle = Offset.zero;
  bool dark;
  double now = 0, side, _sideSpeed = 0; // side: 0 is light, on the right; 1 is dark, on the left
  _Bow bow = _Bow.away;
  double since = 0; // when the bow changed
  Offset tail = Offset.zero, finger = Offset.zero, from = Offset.zero, aim = const Offset(-1, 0);
  double show = 0; // how visible the bow is
  double hitAt = -9;
  Offset hitPoint = Offset.zero;
  ui.Image? photo;
  bool _alone = false;

  Offset get knob => middle + Offset(54 - 108 * side, 0);
  bool get busy => bow == _Bow.flying || (bow == _Bow.stuck && now - hitAt < .8) || photo != null;
  bool get still =>
      bow == _Bow.away && show < .01 && photo == null && now - hitAt > 1.6 && _sideSpeed.abs() < .01;
  double get distance => (tail - knob).distance;
  double get tension => ((distance - 60) / (_far - 60)).clamp(0.0, 1.0);

  void place(Size s, double bottom) {
    size = s;
    middle = Offset(s.width / 2, s.height - bottom);
  }

  void _go(_Bow b) {
    bow = b;
    since = now;
  }

  void take(Offset at) {
    _alone = false;
    finger = tail = at;
    _go(_Bow.drawn);
  }

  void pull(Offset at) {
    if (bow != _Bow.drawn || _alone) return;
    final v = at - knob, d = v.distance;
    finger = d > _far ? knob + v / d * _far : at;
  }

  void letGo() {
    if (bow != _Bow.drawn || _alone) return;
    (finger - knob).distance > _enough ? _shoot() : _go(_Bow.relax);
  }

  void _shoot() {
    from = tail;
    HapticFeedback.mediumImpact();
    _go(_Bow.flying);
  }

  /// A tap: the bow draws itself.
  void shootAlone() {
    _alone = true;
    tail = finger = knob;
    _go(_Bow.drawn);
  }

  void strike() {
    dark = !dark;
    hitAt = now;
    hitPoint = knob;
    _go(_Bow.stuck);
  }

  /// Returns true at the moment the arrow lands.
  bool tick(Duration t) {
    final dt = min(.034, (t - last).inMicroseconds / 1e6);
    last = t;
    now += dt;
    if (bow == _Bow.drawn) {
      if (_alone) {
        final k = Curves.easeInOutCubic.transform(min(1, (now - since) / .5));
        finger = knob + Offset(side > .5 ? -.46 : .46, -.888) * (_far * .92 * k);
        if (now - since > .62) _shoot();
      }
      tail += (finger - tail) * (1 - exp(-dt * 34));
    }
    final v = knob - tail;
    if (bow == _Bow.drawn && v.distance > 8) aim = v / v.distance;
    final want = bow == _Bow.drawn && distance > 40 ? 1.0 : 0.0;
    show += (want - show) * (1 - exp(-dt * (want > 0 ? 16 : 13)));
    if (bow == _Bow.relax && show < .02) _go(_Bow.away);

    // after the hit the knob is knocked over to the other side
    final to = dark ? 1.0 : 0.0;
    if (now - hitAt > .05) {
      for (var i = 0; i < 4; i++) {
        _sideSpeed += ((to - side) * 210 - _sideSpeed * 19) * dt / 4;
        side += _sideSpeed * dt / 4;
      }
    }
    if (photo != null && now - hitAt > _spread) {
      photo!.dispose();
      photo = null;
    }
    if (bow == _Bow.stuck && now - hitAt > 1.1) _go(_Bow.away);
    notifyListeners();
    return bow == _Bow.flying && now - since >= _flight;
  }
}

Color _mix(int light, int dark, double k) => Color.lerp(Color(light), Color(dark), k.clamp(0, 1))!;

class _Painter extends CustomPainter {
  _Painter(this.s) : super(repaint: s);
  final _Scene s;

  @override
  void paint(Canvas canvas, Size size) {
    final after = s.now - s.hitAt;
    final k = s.side.clamp(0.0, 1.0);

    // the old page, with a growing hole in it
    if (s.photo != null) {
      final p = s.hitPoint;
      final corner = [
        Offset.zero,
        Offset(size.width, 0),
        Offset(0, size.height),
        Offset(size.width, size.height),
      ].map((c) => (c - p).distance).reduce(max);
      final t = (after / _spread).clamp(0.0, 1.0);
      final r = (corner + 60) * (t < .5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2);
      canvas.save();
      canvas.clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addOval(Rect.fromCircle(center: p, radius: r)),
      );
      canvas.drawImageRect(
        s.photo!,
        Rect.fromLTWH(0, 0, s.photo!.width.toDouble(), s.photo!.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
      canvas.restore();
      canvas.save();
      canvas.clipRect(Offset.zero & size);
      void ring(double wide, double blur, Color c) => canvas.drawCircle(
        p,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = wide
          ..color = c
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
      );
      ring(46, 22, _mix(0x80FFB45A, 0x807C86FF, s.dark ? 1 : 0));
      ring(12, 6, _mix(0xCCFFE2AE, 0xCCB7BEFF, s.dark ? 1 : 0));
      ring(2.4, .8, const Color(0xFFFFFFFF));
      canvas.restore();
    }

    // pulling the string takes the light out of the page
    final pulled = s.show * s.tension;
    if (pulled > .01) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.radial(
            s.knob,
            size.height * .95,
            [const Color(0x00000010), Color.fromRGBO(4, 5, 20, .62 * pulled)],
            [.08, 1],
          ),
      );
    }

    _switch(canvas, k, after, pulled);
    if (s.show > .01) _drawBow(canvas);
    _arrowNow(canvas, after);
    if (after >= 0 && after < .9) _sparks(canvas, after);
  }

  void _switch(Canvas c, double k, double after, double pulled) {
    final m = s.middle, kick = after >= 0 && after < .5 ? sin(after * 46) * 7 * exp(-after * 9) : 0.0;
    c.save();
    c.translate(s.aim.dx * kick, s.aim.dy * kick);
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: m, width: 208, height: 84),
      const Radius.circular(42),
    );
    c.drawRRect(
      pill.shift(const Offset(0, 14)),
      Paint()
        ..color = _mix(0x336B4A1A, 0x99000000, k)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    c.drawRRect(
      pill,
      Paint()
        ..shader = ui.Gradient.linear(pill.outerRect.topCenter, pill.outerRect.bottomCenter, [
          _mix(0xF2FFFFFF, 0xFF2A2C38, k),
          _mix(0xD9F3EEE4, 0xFF14151D, k),
        ]),
    );
    c.drawRRect(
      pill.deflate(.8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = ui.Gradient.linear(pill.outerRect.topCenter, pill.outerRect.bottomCenter, [
          _mix(0xFFFFFFFF, 0x99FFFFFF, k),
          _mix(0x55C9A86A, 0x1AFFFFFF, k),
        ]),
    );
    void word(String t, double x, Color color) {
      if (color.a < .01) return;
      final p = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: s.font,
            fontSize: 19,
            fontWeight: FontWeight.w600,
            fontVariations: const [FontVariation('wght', 600)],
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(c, m + Offset(x - p.width / 2, -p.height / 2));
    }

    word('Light', -52, Color.fromRGBO(91, 74, 44, (1 - k * 2.4).clamp(0, 1)));
    word('Dark', 52, Color.fromRGBO(217, 220, 255, (k * 2.4 - 1.4).clamp(0, 1)));

    // the knob squashes along the arrow when it is hit, and trembles while you aim
    final at = s.knob + Offset(sin(s.now * 71), cos(s.now * 63)) * 1.7 * pulled * pulled;
    final squash = after >= 0 && after < .6 ? .26 * exp(-after * 9) * cos(after * 24) : 0.0;
    final turn = atan2(s.aim.dy, s.aim.dx);
    c.translate(at.dx, at.dy);
    c.rotate(turn);
    c.scale(1 - squash, 1 + squash * .7);
    c.rotate(-turn);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 100, height: 100),
      const Radius.circular(36),
    );
    c.drawRRect(
      body.shift(Offset(0, 12 * (1 - k * .3))),
      Paint()
        ..color = _mix(0x59D98200, 0x806D78FF, k)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );
    c.drawRRect(
      body,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(-18, -30),
          112,
          [_mix(0xFFFFFFFF, 0xFFC3CAFF, k), _mix(0xFFFFE7B4, 0xFF6D78F2, k), _mix(0xFFFFB441, 0xFF30349C, k)],
          [0, .45, 1],
        ),
    );
    c.drawRRect(
      body.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..shader = ui.Gradient.linear(
          const Offset(0, -50),
          const Offset(0, 50),
          [const Color(0xF2FFFFFF), const Color(0x1AFFFFFF), const Color(0x66FFFFFF)],
          [0, .5, 1],
        ),
    );
    c.drawPath(
      Path()
        ..moveTo(-30, -37)
        ..quadraticBezierTo(0, -45, 30, -37),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4
        ..color = const Color(0x99FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );

    // sun to moon: the rays pull in, and a bite moves over the disc
    final ink = _mix(0xFFA85A00, 0xFFFFFFFF, k), rays = (1 - k * 1.8).clamp(0.0, 1.0) * (1 - .35 * pulled);
    c.save();
    c.rotate(-k * 1.2);
    for (var i = 0; i < 8; i++) {
      c.drawLine(
        const Offset(0, -15.5),
        Offset(0, -15.5 - 6.5 * rays),
        Paint()
          ..color = ink.withValues(alpha: rays)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 4,
      );
      c.rotate(pi / 4);
    }
    c.restore();
    c.saveLayer(const Rect.fromLTWH(-30, -30, 60, 60), Paint());
    c.drawCircle(Offset.zero, 10 + 8 * k, Paint()..color = ink);
    c.drawCircle(Offset(34 - 24 * k, -26 + 17 * k), 16, Paint()..blendMode = BlendMode.dstOut);
    c.restore();
    c.restore();
  }

  void _drawBow(Canvas c) {
    final a = s.show, pull = s.tension;
    final thread = _mix(0xFF7A4A14, 0xFFFFFFFF, s.side); // the string has to show on both pages
    final at = s.bow == _Bow.drawn
        ? s.tail
        : s.from == Offset.zero
        ? s.tail
        : s.from;
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(atan2(s.aim.dy, s.aim.dx));
    // aiming dots from the tip to the switch
    final gap = s.distance - _arrow - 62;
    if (s.bow == _Bow.drawn) {
      for (var x = 14.0; x < gap; x += 13) {
        c.drawCircle(
          Offset(_arrow + x + (s.now * 46) % 13, 0),
          1.9,
          Paint()..color = thread.withValues(alpha: a * .8 * (1 - x / max(gap, 1) * .5)),
        );
      }
    }
    // the bow bends more the further you pull
    final grip = 112.0, tall = (92 - 20 * pull) * (.6 + .4 * a), back = 26 + 34 * pull;
    final limb = Path()
      ..moveTo(grip - back, -tall)
      ..cubicTo(grip - back + 26, -tall * .72, grip + 6, -tall * .52, grip + 2, 0)
      ..cubicTo(grip + 6, tall * .52, grip - back + 26, tall * .72, grip - back, tall);
    final string = Path()
      ..moveTo(grip - back, -tall)
      ..lineTo(s.bow == _Bow.drawn ? 0 : grip - back + sin(s.now * 90) * 9 * a, 0)
      ..lineTo(grip - back, tall);
    Paint line(Color color, double w, [double blur = 0]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w
      ..color = color.withValues(alpha: color.a * a)
      ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;
    c.drawPath(limb, line(const Color(0x99FFB052), 18, 12));
    c.drawPath(limb, line(const Color(0xFF7A3F0A), 10));
    c.drawPath(limb, line(const Color(0xFFFFC26B), 7));
    c.drawPath(limb.shift(const Offset(1.4, 0)), line(const Color(0xFFFFF4DC), 2.2));
    c.drawLine(Offset(grip + 2, -15), Offset(grip + 2, 15), line(const Color(0xFF4A2608), 13));
    c.drawPath(string, line(const Color(0x99FFFFFF), 6, 4));
    c.drawPath(string, line(thread, 2.2));
    c.restore();
  }

  void _arrowNow(Canvas c, double after) {
    if (s.bow == _Bow.drawn || s.bow == _Bow.relax) {
      _drawArrow(c, s.tail, atan2(s.aim.dy, s.aim.dx), s.show, 0);
    } else if (s.bow == _Bow.flying) {
      final t = min(1.0, (s.now - s.since) / _flight);
      final end = s.knob - s.aim * (_arrow + 8);
      final at = Offset.lerp(s.from, end, t * t * .35 + t * .65)!;
      _drawArrow(c, at, atan2(s.aim.dy, s.aim.dx), 1, 1);
    } else if (s.bow == _Bow.stuck) {
      // it stays in the knob, quivers, rides along, and turns to dust
      final away = ((after - .42) / .4).clamp(0.0, 1.0);
      final quiver = sin(after * 85) * .10 * exp(-after * 8);
      final tip = s.knob - s.aim * 8;
      final a = atan2(s.aim.dy, s.aim.dx) + quiver;
      _drawArrow(c, tip - Offset.fromDirection(a, _arrow), a, 1 - away, (1 - after * 5).clamp(0, 1));
    }
  }

  void _drawArrow(Canvas c, Offset tail, double turn, double alpha, double trail) {
    if (alpha <= .01) return;
    c.save();
    c.translate(tail.dx, tail.dy);
    c.rotate(turn);
    if (trail > 0) {
      for (final (w, blur) in const [(22.0, 11.0), (6.0, 2.5)]) {
        c.drawLine(
          const Offset(-300, 0),
          const Offset(130, 0),
          Paint()
            ..strokeWidth = w
            ..strokeCap = StrokeCap.round
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur)
            ..shader = ui.Gradient.linear(const Offset(-300, 0), const Offset(130, 0), [
              const Color(0x00FFD9A0),
              Color.fromRGBO(255, 240, 208, .95 * trail),
            ]),
        );
      }
    }
    Paint fill(List<Color> colors, double h) => Paint()
      ..shader = ui.Gradient.linear(Offset(0, -h), Offset(0, h), [
        for (final x in colors) x.withValues(alpha: alpha),
      ], colors.length == 3 ? [0, .5, 1] : null);
    c.drawLine(
      const Offset(8, 7),
      const Offset(_arrow - 14, 7),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, .30 * alpha)
        ..strokeWidth = 7
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    for (final side in const [-1.0, 1.0]) {
      c.drawPath(
        Path()
          ..moveTo(4, side * 2)
          ..lineTo(-10, side * 16)
          ..lineTo(28, side * 16)
          ..lineTo(46, side * 2)
          ..close(),
        fill(
          side < 0
              ? const [Color(0xFFAEB5FF), Color(0xFF6F79F5)]
              : const [Color(0xFF5A63E0), Color(0xFF3F46B8)],
          16,
        ),
      );
    }
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-2, -3.4, _arrow - 22, 6.8), const Radius.circular(3.4)),
      fill(const [Color(0xFFFFFFFF), Color(0xFFBFC5DA), Color(0xFF646C8A)], 3.4),
    );
    final head = Path()
      ..moveTo(_arrow, 0)
      ..lineTo(_arrow - 38, -12.5)
      ..lineTo(_arrow - 30, 0)
      ..close();
    c.drawPath(head, fill(const [Color(0xFFFFFFFF), Color(0xFFD9DEEE)], 12));
    c.drawPath(
      Path()
        ..moveTo(_arrow, 0)
        ..lineTo(_arrow - 38, 12.5)
        ..lineTo(_arrow - 30, 0)
        ..close(),
      fill(const [Color(0xFF9AA2BC), Color(0xFF6E7694)], 12),
    );
    c.restore();
  }

  void _sparks(Canvas c, double t) {
    final p = s.hitPoint, r = Random(7);
    final flash = exp(-t * 13);
    c.drawCircle(
      p,
      60 + 130 * t,
      Paint()
        ..color = Color.fromRGBO(255, 244, 220, .85 * flash)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34),
    );
    for (var i = 0; i < 46; i++) {
      final life = .35 + r.nextDouble() * .5, far = 80 + r.nextDouble() * 190;
      // most of them fly back the way the arrow came
      final back = atan2(-s.aim.dy, -s.aim.dx) + (r.nextDouble() - .5) * (i % 3 == 0 ? 6.2 : 2.3);
      final wide = r.nextDouble(), k = t / life;
      if (k >= 1) continue;
      final go = 1 - pow(1 - k, 3).toDouble(), dir = Offset.fromDirection(back);
      final at = p + dir * (34 + far * go) + Offset(0, 130 * k * k);
      c.drawLine(
        at,
        at - dir * (16 * (1 - k)) - Offset(0, 6 * k),
        Paint()
          ..color = (i.isEven ? const Color(0xFFFFD48A) : const Color(0xFFC3C9FF)).withValues(alpha: 1 - k)
          ..strokeWidth = 1.4 + 2 * wide
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Painter old) => true;
}
