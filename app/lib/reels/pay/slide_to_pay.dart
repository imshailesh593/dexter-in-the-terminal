import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Make it yours.
const _bar = Color(0xFF1C1238), _good = Color(0xFF0E9F5B), _bad = Color(0xFFE5304B);

enum PayState { ready, paying, failed, paid }

/// Roll the coin into the slot to pay. When it works, a receipt is printed out of the bar.
///
///     SlideToPay(
///       label: 'Slide to pay ₹480',
///       onPay: () => bank.pay(480), // return true when the money went through
///       receipt: MyReceipt(),
///     )
class SlideToPay extends StatefulWidget {
  const SlideToPay({
    super.key,
    required this.label,
    required this.onPay,
    this.receipt,
    this.onState,
    this.symbol = '₹',
    this.font,
  });
  final String label, symbol;
  final Future<bool> Function() onPay;
  final Widget? receipt;
  final ValueChanged<PayState>? onState;
  final String? font;

  @override
  State<SlideToPay> createState() => SlideToPayState();
}

class SlideToPayState extends State<SlideToPay> with TickerProviderStateMixin {
  late final roll = AnimationController(vsync: this); // 0 left, 1 at the slot
  late final drop = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final print = AnimationController(vsync: this, duration: const Duration(milliseconds: 1150));
  late final shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final wait = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  PayState state = PayState.ready;
  bool _held = false;

  static const height = 84.0, _r = 35.0;

  @override
  void dispose() {
    for (final c in [roll, drop, print, shake, wait]) {
      c.dispose();
    }
    super.dispose();
  }

  void _set(PayState s) {
    setState(() => state = s);
    widget.onState?.call(s);
  }

  bool get _open => state == PayState.ready || state == PayState.failed;

  void _drag(double dx, double way) {
    if (!_open || !_held) return;
    roll.value += dx / way;
    if (roll.value >= 1) {
      _held = false;
      _pay();
    }
  }

  void _letGo() {
    if (!_held) return;
    _held = false;
    roll.animateTo(0, duration: const Duration(milliseconds: 520), curve: Curves.easeOutBack);
  }

  Future<void> _pay() async {
    HapticFeedback.mediumImpact();
    _set(PayState.paying);
    wait.repeat();
    final answer = _ask();
    await drop.forward();
    final ok = await answer;
    if (!mounted) return;
    wait.stop();
    if (ok) {
      HapticFeedback.heavyImpact();
      _set(PayState.paid);
      await print.forward();
    } else {
      HapticFeedback.vibrate();
      _set(PayState.failed);
      shake.forward(from: 0);
      await drop.reverse(); // the coin comes back out
      if (!mounted) return;
      await roll.animateTo(0, duration: const Duration(milliseconds: 620), curve: Curves.easeOutCubic);
    }
  }

  Future<bool> _ask() async {
    try {
      return await widget.onPay();
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([roll, drop, print, shake, wait]),
    builder: (context, _) => Transform.translate(
      offset: Offset(sin(shake.value * pi * 6) * 12 * (1 - shake.value), 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.receipt != null && print.value > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: _lines(print.value),
                  child: widget.receipt,
                ),
              ),
            ),
          _track(),
        ],
      ),
    ),
  );

  /// A printer moves line by line.
  double _lines(double t) {
    const n = 7;
    final k = (t * n).floor();
    return min(1, (k + Curves.easeOutCubic.transform(min(1, (t * n - k) * 1.5))) / n);
  }

  Widget _track() => LayoutBuilder(
    builder: (context, box) {
      final way = box.maxWidth - height;
      final color = switch (state) {
        PayState.failed => _bad,
        PayState.paid => _good,
        _ => _bar,
      };
      final text = switch (state) {
        PayState.ready => widget.label,
        PayState.paying => 'Paying…',
        PayState.failed => 'Slide to try again',
        PayState.paid => 'Paid',
      };
      return Semantics(
        button: true,
        label: text,
        onTap: _open
            ? () => roll.animateTo(1, duration: const Duration(milliseconds: 400)).then((_) => _pay())
            : null,
        child: ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragDown: (d) =>
                _held = _open && d.localPosition.dx < height * 1.3 + roll.value * way,
            onHorizontalDragUpdate: (d) => _drag(d.delta.dx, way),
            onHorizontalDragEnd: (_) => _letGo(),
            onHorizontalDragCancel: _letGo,
            child: TweenAnimationBuilder(
              tween: ColorTween(end: color),
              duration: const Duration(milliseconds: 260),
              builder: (_, c, child) => CustomPaint(painter: _Track(this, c!), child: child),
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: state == PayState.paid || state == PayState.paying ? 0 : 34,
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: Text(
                        text,
                        key: ValueKey(text),
                        style: TextStyle(
                          fontFamily: widget.font,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          fontVariations: const [FontVariation('wght', 700)],
                          color: Color.fromRGBO(
                            255,
                            255,
                            255,
                            _open ? 1 - .85 * min(1, roll.value * 1.5) : 1,
                          ),
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _Track extends CustomPainter {
  _Track(this.s, this.color);
  final SlideToPayState s;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const r = SlideToPayState._r;
    final w = size.width, h = size.height, mid = h / 2;
    final bar = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(h / 2));
    canvas.drawRRect(
      bar.shift(const Offset(0, 14)),
      Paint()
        ..color = color.withValues(alpha: .28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
    canvas.drawRRect(bar, Paint()..color = color);
    if (s.print.value > 0) {
      // the slit the receipt comes out of
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(24, 1, w - 48, 5), const Radius.circular(3)),
        Paint()..color = const Color(0x80000000),
      );
    }

    // coin slot, with rings that spread while the bank is thinking
    final slot = Offset(w - mid, mid);
    if (s.state != PayState.paid) {
      canvas.drawCircle(slot, r, Paint()..color = const Color(0x24FFFFFF));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: slot, width: 10, height: 50),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFF07030F),
      );
      if (s.state == PayState.paying && s.drop.value > .9) {
        final a = s.wait.value * pi * 2;
        canvas.drawArc(
          Rect.fromCircle(center: slot, radius: r - 2),
          a,
          pi * .8,
          false,
          Paint()
            ..color = const Color(0xFFFFC93C)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 4,
        );
      }
    } else {
      final k = Curves.easeOutBack.transform(min(1, s.print.value * 4));
      canvas.drawCircle(slot, r * k, Paint()..color = const Color(0xFFFFFFFF));
      final tick = Path()
        ..moveTo(slot.dx - 13 * k, slot.dy + 1)
        ..lineTo(slot.dx - 4 * k, slot.dy + 10 * k)
        ..lineTo(slot.dx + 14 * k, slot.dy - 10 * k);
      canvas.drawPath(
        tick,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 6,
      );
    }

    // the coin: rolls along, turns edge-on at the slot, slips in
    final d = s.drop.value;
    if (d >= 1 || s.state == PayState.paid) return;
    final side = Curves.easeInOut.transform(min(1, d / .55)) * pi / 2;
    final sink = Curves.easeIn.transform(max(0, (d - .55) / .45));
    final way = w - h, x = mid + way * s.roll.value;
    _coin(canvas, Offset(x, mid), way * s.roll.value / r, side, 1 - sink);
  }

  void _coin(Canvas c, Offset at, double turn, double side, double size) {
    const r = SlideToPayState._r;
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(size, .4 + .6 * size);
    c.drawCircle(
      const Offset(3, 6),
      r * max(.2, cos(side)),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    const sheets = 8, thick = 9.0;
    for (var i = 0; i <= sheets; i++) {
      final top = i == sheets;
      c.save();
      c.translate((i / sheets - .5) * thick * sin(side), 0);
      c.scale(max(.02, cos(side)), 1);
      c.drawCircle(Offset.zero, r, Paint()..color = Color(top ? 0xFFFFC21A : 0xFFC27A00));
      if (top) {
        c.drawCircle(Offset.zero, r - 5.5, Paint()..color = const Color(0xFFEFA300));
        c.drawCircle(const Offset(0, 1.5), r - 7, Paint()..color = const Color(0xFFFFCF45));
        c.save();
        c.rotate(turn);
        for (var k = 0; k < 24; k++) {
          c.rotate(pi / 12);
          c.drawCircle(const Offset(0, -r + 2.8), 1.1, Paint()..color = const Color(0xFFB87200));
        }
        final p = TextPainter(
          text: TextSpan(
            text: s.widget.symbol,
            style: TextStyle(
              fontFamily: s.widget.font,
              fontSize: 36,
              height: 1,
              fontWeight: FontWeight.w800,
              fontVariations: const [FontVariation('wght', 800)],
              color: const Color(0xFF8A5200),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        p.paint(c, Offset(-p.width / 2, -p.height / 2));
        c.restore();
        c.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: r - 2.6),
          pi * 1.05,
          pi * .4,
          false,
          Paint()
            ..color = const Color(0xCCFFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 2.4,
        );
      }
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Track old) => true;
}
