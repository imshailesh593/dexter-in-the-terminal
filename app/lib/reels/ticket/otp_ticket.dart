import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// Make it yours: the ticket's colours, and any bold font from your pubspec.
const blue = Color(0xFF2B45F5), red = Color(0xFFF0283C), green = Color(0xFF08A65B);
const digitFont = 'Bricolage';

enum OtpState { typing, checking, wrong, right }

/// A one-time code field. Every digit is punched out of a ticket.
///
///     OtpTicket(onSubmit: (code) => api.verify(code))
class OtpTicket extends StatefulWidget {
  const OtpTicket({super.key, required this.onSubmit, this.onState, this.length = 6});

  /// Return true when the code is right.
  final Future<bool> Function(String code) onSubmit;
  final ValueChanged<OtpState>? onState;
  final int length;

  @override
  State<OtpTicket> createState() => OtpTicketState();
}

class OtpTicketState extends State<OtpTicket> with SingleTickerProviderStateMixin {
  final text = TextEditingController(), focus = FocusNode();
  late final _scene = _Scene(widget.length);
  late final Ticker _ticker = createTicker(_scene.tick)..start();
  OtpState state = OtpState.typing;
  String _shown = '';

  @override
  void initState() {
    super.initState();
    _ticker;
    text.addListener(_changed);
  }

  @override
  void dispose() {
    _ticker.dispose();
    text.dispose();
    focus.dispose();
    _scene.dispose();
    super.dispose();
  }

  void _set(OtpState s) {
    if (!mounted) return;
    setState(() => state = s);
    _scene.state(s);
    widget.onState?.call(s);
  }

  void _changed() {
    final now = text.text;
    if (now == _shown) return;
    if (state == OtpState.wrong) _set(OtpState.typing);
    var same = 0;
    while (same < now.length && same < _shown.length && now[same] == _shown[same]) {
      same++;
    }
    for (var i = _shown.length - 1; i >= same; i--) {
      _scene.putBack(i, 0);
    }
    for (var i = same; i < now.length; i++) {
      _scene.punch(i, now[i], (i - same) * .09); // a pasted code goes in one by one
      HapticFeedback.lightImpact();
    }
    final wait = (now.length - same - 1) * .09;
    _shown = now;
    if (now.length == widget.length) _check(now, wait);
  }

  Future<bool> _ask(String code) async {
    try {
      return await widget.onSubmit(code);
    } catch (_) {
      return false; // no connection counts as "try again"
    }
  }

  Future<void> _check(String code, double wait) async {
    _set(OtpState.checking);
    final answer = _ask(code);
    await Future<void>.delayed(
      Duration(milliseconds: 520 + (wait * 1000).round()),
    ); // let the last digit land
    final ok = await answer;
    if (!mounted) return;
    ok ? HapticFeedback.mediumImpact() : HapticFeedback.heavyImpact();
    _set(ok ? OtpState.right : OtpState.wrong);
    if (ok) return focus.unfocus();
    await Future<void>.delayed(const Duration(milliseconds: 620));
    if (!mounted) return;
    for (var i = 0; i < _shown.length; i++) {
      _scene.putBack(i, i * .035);
    }
    _shown = '';
    text.clear();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Code, ${widget.length} digits',
    child: Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _Painter(_scene))),
        ),
        // the real text field: keyboard, paste and SMS autofill all work
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: CupertinoTextField(
              controller: text,
              focusNode: focus,
              autofocus: true,
              expands: true,
              maxLines: null,
              readOnly: state == OtpState.checking || state == OtpState.right,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(widget.length),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------- the drawing

class _Slot {
  String digit = '';
  double cut = -1, back = -1; // when it was punched, when it went back
}

/// Everything that moves. Time is in seconds.
class _Scene extends ChangeNotifier {
  _Scene(this.length) : slots = List.generate(length, (_) => _Slot());
  final int length;
  final List<_Slot> slots;
  double now = 0, bounce = 0, _speed = 0, color = 0, _state = 0;
  OtpState mood = OtpState.typing;

  double get since => now - _state;

  void tick(Duration t) {
    final before = now;
    now = t.inMicroseconds / 1e6;
    final dt = min(.05, now - before);
    for (final s in slots) {
      final hit = s.cut + _strike;
      if (s.cut >= 0 && before < hit && now >= hit) _speed -= 300;
    }
    for (var i = 0; i < 4; i++) {
      _speed += (-bounce * 620 - _speed * 17) * dt / 4;
      bounce += _speed * dt / 4;
    }
    final to = switch (mood) {
      OtpState.wrong => -1.0,
      OtpState.right => 1.0,
      _ => 0.0,
    };
    color += (to - color) * (1 - exp(-dt * 16));
    notifyListeners();
  }

  void punch(int i, String digit, double wait) => slots[i]
    ..digit = digit
    ..cut = now + wait
    ..back = -1;
  void putBack(int i, double wait) => slots[i].back = now + wait;
  void state(OtpState s) {
    mood = s;
    _state = now;
  }
}

const _strike = .10, _return = .46;
const _w = 368.0, _h = 126.0, _high = 74.0, _thick = 9.0;

class _Painter extends CustomPainter {
  _Painter(this.scene) : super(repaint: scene);
  final _Scene scene;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene, n = s.length;
    final right = s.mood == OtpState.right ? s.since : -1.0;
    final face = _ease(right / .85); // the camera comes round to face the ticket
    final fit = min(size.width / 440, size.height / 350);
    final world = Matrix4.identity()
      ..translateByDouble(size.width / 2, size.height * .5, 0, 1)
      ..scaleByDouble(fit, fit, 1, 1)
      ..multiply(Matrix4.identity()..setEntry(3, 2, .0011))
      ..rotateX(-.92 * (1 - face))
      ..rotateZ(-.30 * (1 - face));
    canvas.save();
    canvas.transform(world.storage);

    final shake = s.mood == OtpState.wrong ? sin(s.since * 44) * 11 * exp(-s.since * 6.5) : 0.0;
    final high = _high + s.bounce + 4 * sin(s.now * 1.7);
    final paper = s.color < 0 ? Color.lerp(blue, red, -s.color)! : Color.lerp(blue, green, s.color)!;
    final step = (_w - 56) / n;
    double slotX(int i) => -_w / 2 + 28 + step * (i + .5);
    final open = [for (final q in s.slots) _isOpen(q)];

    void holes(Canvas c, Paint p) {
      for (var i = 0; i < n; i++) {
        if (open[i]) _digit(c, s.slots[i].digit, Offset(slotX(i), 0), paint: p);
      }
    }

    // the shadow on the table, with the code shining through it
    if (face < 1) {
      final soft = MaskFilter.blur(BlurStyle.normal, 7 + high * .03);
      canvas.save();
      canvas.translate(12 + shake, 40);
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, .34 * (1 - face)));
      canvas.drawPath(
        _shape(),
        Paint()
          ..color = Color.lerp(paper, const Color(0xFF0B1030), .62)!
          ..maskFilter = soft,
      );
      holes(
        canvas,
        Paint()
          ..blendMode = BlendMode.dstOut
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
      );
      canvas.restore();
      canvas.restore();
    }

    // digits that fell out, below the ticket
    final above = <VoidCallback>[];
    for (var i = 0; i < n; i++) {
      final q = s.slots[i];
      if (!open[i]) continue;
      final pose = _pose(q, i, slotX(i), high, shake);
      void draw() => _piece(canvas, q.digit, pose, paper, 1 - _ease(right / .3));
      pose.z > high - 2 ? above.add(draw) : draw();
    }

    // the ticket: a stack of thin sheets, every sheet cut through
    canvas.save();
    final flip = Matrix4.identity()..translateByDouble(shake, 0, -high * (1 - face * .4), 1);
    if (right > 0) flip.rotateX(pi * 2 * _ease(right / .95));
    if (s.mood == OtpState.wrong) flip.rotateY(shake * .012);
    canvas.transform(flip.storage);
    const sheets = 7;
    final spun = right > 0 && cos(pi * 2 * _ease(right / .95)) < 0;
    for (var k = 0; k <= sheets; k++) {
      final level = spun ? sheets - k : k, top = k == sheets;
      canvas.save();
      canvas.transform((Matrix4.identity()..translateByDouble(0, 0, -_thick * level / sheets, 1)).storage);
      canvas.saveLayer(null, Paint());
      canvas.drawPath(
        _shape(),
        Paint()
          ..color = top ? paper : Color.lerp(paper, const Color(0xFF060A30), k == sheets - 1 ? .18 : .42)!,
      );
      if (top) _print(canvas, paper, step, slotX, open);
      holes(canvas, Paint()..blendMode = BlendMode.dstOut);
      canvas.restore();
      canvas.restore();
    }
    canvas.restore();
    for (final draw in above) {
      draw();
    }

    // the steel digit that does the punching
    for (var i = 0; i < n; i++) {
      final t = s.now - s.slots[i].cut;
      if (s.slots[i].cut < 0 || s.slots[i].back >= 0 || t < 0 || t > .40) continue;
      final up = t < _strike
          ? 1 - pow(t / _strike, 2)
          : t < _strike + .05
          ? 0.0
          : _ease((t - _strike - .05) / .25) * 1.05;
      _steel(canvas, s.slots[i].digit, slotX(i), high + _thick + 2 + 125 * up, 1 - max(0, up - .3) / .6);
    }
    canvas.restore();
  }

  bool _isOpen(_Slot q) =>
      q.cut >= 0 && scene.now > q.cut + _strike && (q.back < 0 || scene.now < q.back + _return);

  /// Falls, tumbles once, bounces and lies in front of the ticket. Going back is the same trip, quicker.
  ({double x, double y, double z, double turn, double roll}) _pose(
    _Slot q,
    int i,
    double x,
    double high,
    double shake,
  ) {
    final r = Random(i * 7 + q.digit.codeUnitAt(0));
    final lx = x * .9 - 16 + (r.nextDouble() - .5) * 8,
        ly = (i.isEven ? 114 : 142) + r.nextDouble() * 8,
        lt = (r.nextDouble() - .5) * .9;
    final t = scene.now - q.cut - _strike;
    final fall = min(1.0, t / .30), slide = 1 - pow(1 - min(1.0, t / .55), 3).toDouble();
    var z = high * (1 - fall * fall);
    if (t > .30 && t < .55) z = 24 * sin(pi * (t - .30) / .25);
    var x1 = x + (lx - x) * slide, y = ly * slide, turn = lt * slide, roll = pi * 2 * slide;
    if (q.back >= 0 && scene.now > q.back) {
      final u = _ease((scene.now - q.back) / _return);
      z = z + (high + _thick - z) * u + 120 * sin(pi * u);
      x1 += (x + shake - x1) * u;
      y *= 1 - u;
      turn *= 1 - u;
      roll = -pi * 2 * u;
    }
    return (x: x1, y: y, z: z, turn: turn, roll: roll);
  }

  void _piece(
    Canvas c,
    String d,
    ({double x, double y, double z, double turn, double roll}) p,
    Color paper,
    double alpha,
  ) {
    if (alpha <= 0) return;
    final dim = Paint()
      ..color = Color.fromRGBO(12, 16, 60, .30 * alpha * exp(-p.z / 60))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 + p.z * .08);
    c.save();
    c.translate(p.x + 5 + p.z * .2, p.y + 7 + p.z * .3);
    c.rotate(p.turn);
    _digit(c, d, Offset.zero, paint: dim);
    c.restore();
    const sheets = 6;
    final seen = cos(p.roll) >= 0;
    for (var k = 0; k <= sheets; k++) {
      final level = seen ? k : sheets - k;
      c.save();
      c.transform(
        (Matrix4.identity()
              ..translateByDouble(p.x, p.y, -p.z, 1)
              ..rotateZ(p.turn)
              ..rotateX(p.roll)
              ..translateByDouble(0, 0, -_thick * level / sheets, 1))
            .storage,
      );
      final color = k == sheets ? paper : Color.lerp(paper, const Color(0xFF060A30), .40)!;
      _digit(c, d, Offset.zero, paint: Paint()..color = color.withValues(alpha: alpha));
      c.restore();
    }
  }

  void _steel(Canvas c, String d, double x, double z, double alpha) {
    if (alpha <= 0) return;
    const sheets = 40, tall = 54.0;
    for (var k = 0; k <= sheets; k++) {
      c.save();
      c.transform((Matrix4.identity()..translateByDouble(x, 0, -z - tall * k / sheets, 1)).storage);
      final p = Paint();
      if (k == sheets) {
        p.shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            for (final v in const [0xFFFFFFFF, 0xFFB9C2D3, 0xFFF7FAFF, 0xFF8E99AF, 0xFFE9EEF8])
              Color(v).withValues(alpha: alpha),
          ],
        ).createShader(const Rect.fromLTWH(-30, -34, 60, 68));
      } else {
        p.color = Color.lerp(
          const Color(0xFF5E687F),
          const Color(0xFFC6CEDD),
          .15 + .75 * k / sheets,
        )!.withValues(alpha: alpha);
      }
      _digit(c, d, Offset.zero, paint: p);
      c.restore();
    }
  }

  void _print(Canvas c, Color paper, double step, double Function(int) slotX, List<bool> open) {
    final line = Paint()
      ..color = const Color(0x4DFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    // light falling across the paper
    c.drawPath(
      _shape(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x47FFFFFF), Color(0x0AFFFFFF), Color(0x24000030)],
          stops: [0, .5, 1],
        ).createShader(Rect.fromCenter(center: Offset.zero, width: _w, height: _h)),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: _w - 30, height: _h - 22),
        const Radius.circular(9),
      ),
      line,
    );
    for (var i = 0; i < open.length; i++) {
      if (open[i]) continue;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(slotX(i), 0), width: step - 10, height: 74),
          const Radius.circular(10),
        ),
        Paint()..color = Color.lerp(paper, const Color(0xFF060A30), .17)!,
      );
    }
  }

  Path _shape() {
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: _w, height: _h),
          const Radius.circular(15),
        ),
      );
    final bites = Path();
    for (final x in const [-_w / 2, _w / 2]) {
      bites.addOval(Rect.fromCircle(center: Offset(x, 0), radius: 13));
    }
    return Path.combine(PathOperation.difference, body, bites);
  }

  void _digit(Canvas c, String d, Offset at, {required Paint paint}) {
    final t = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: d,
        style: TextStyle(
          fontFamily: digitFont,
          fontSize: 78,
          height: 1,
          foreground: paint,
          fontVariations: const [FontVariation('wght', 800)],
        ),
      ),
    )..layout();
    final base = t.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    t.paint(c, at - Offset(t.width / 2, base - 78 * .345));
    t.dispose();
  }

  static double _ease(double x) {
    final v = x.clamp(0.0, 1.0);
    return v * v * v * (v * (6 * v - 15) + 10);
  }

  @override
  bool shouldRepaint(_Painter old) => false;
}
