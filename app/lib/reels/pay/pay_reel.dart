import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../shared/status_bar.dart';
import '../../shared/type.dart';
import 'slide_to_pay.dart';

/// Paying a shop. In this demo the first try fails and the second one works.
class PayReel extends StatefulWidget {
  const PayReel({super.key});
  @override
  State<PayReel> createState() => _PayReelState();
}

class _PayReelState extends State<PayReel> {
  PayState state = PayState.ready;
  int tries = 0;

  Future<bool> _pay() async {
    await Future<void>.delayed(const Duration(milliseconds: 950));
    return ++tries > 1;
  }

  @override
  Widget build(BuildContext context) {
    final paid = state == PayState.paid, failed = state == PayState.failed;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 380),
      color: paid ? const Color(0xFFCFF5DF) : (failed ? const Color(0xFFFFE0E2) : const Color(0xFFEDE7FF)),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 620),
            curve: Curves.easeInOutCubic,
            left: 24,
            right: 24,
            top: paid ? 88 : 236,
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Color(0xFFFF6B3D), shape: BoxShape.circle),
                  child: Text('S', style: title(44, const Color(0xFFFFFFFF))),
                ),
                const SizedBox(height: 16),
                Text('Sharma General Store', style: body(21, _ink, 600)),
                const SizedBox(height: 4),
                AnimatedScale(
                  duration: const Duration(milliseconds: 620),
                  curve: Curves.easeInOutCubic,
                  alignment: Alignment.topCenter,
                  scale: paid ? .62 : 1,
                  child: Text('₹480', style: title(118, _ink)),
                ),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: failed ? 1 : 0,
                  child: Text(
                    'Your bank didn’t answer.\nNo money was taken.',
                    textAlign: TextAlign.center,
                    style: body(20, const Color(0xFFB3152F), 600),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 50,
            child: SlideToPay(
              label: 'Slide to pay ₹480',
              font: 'Figtree',
              onPay: _pay,
              onState: (s) => setState(() => state = s),
              receipt: const _Receipt(),
            ),
          ),
          if (filming) const Align(alignment: Alignment.topCenter, child: FilmStatusBar(_ink)),
        ],
      ),
    );
  }
}

class _Receipt extends StatelessWidget {
  const _Receipt();
  @override
  Widget build(BuildContext context) {
    Widget line(String a, String b) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(a, style: body(17.5, const Color(0xFF6A6478))),
          Text(b, style: body(17.5, _ink, 700)),
        ],
      ),
    );
    return CustomPaint(
      painter: const _Paper(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 38, 26, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Receipt', style: title(32, _ink)),
            const SizedBox(height: 12),
            line('Rice, 5 kg', '₹340'),
            line('Tea', '₹90'),
            line('Biscuits', '₹50'),
            const SizedBox(height: 8),
            const SizedBox(
              height: 2,
              width: double.infinity,
              child: CustomPaint(painter: _Dashes()),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total', style: body(21, _ink, 700)),
                Text('₹480', style: title(30, _ink)),
              ],
            ),
            const SizedBox(height: 18),
            const SizedBox(
              height: 50,
              width: double.infinity,
              child: CustomPaint(painter: _Bars()),
            ),
          ],
        ),
      ),
    );
  }
}

class _Paper extends CustomPainter {
  const _Paper();
  @override
  void paint(Canvas canvas, Size s) {
    const n = 22;
    final step = s.width / n;
    final p = Path()..moveTo(0, 10);
    for (var i = 0; i < n; i++) {
      p
        ..lineTo(step * (i + .5), 0)
        ..lineTo(step * (i + 1), 10);
    }
    p
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFFFFFFFF));
  }

  @override
  bool shouldRepaint(_Paper old) => false;
}

class _Dashes extends CustomPainter {
  const _Dashes();
  @override
  void paint(Canvas canvas, Size s) {
    for (var x = 0.0; x < s.width; x += 12) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 6, 2), Paint()..color = const Color(0xFFC9C3D6));
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => false;
}

class _Bars extends CustomPainter {
  const _Bars();
  @override
  void paint(Canvas canvas, Size s) {
    final r = Random(4);
    for (var x = 0.0; x < s.width - 5;) {
      final w = 1.5 + r.nextInt(4) * 1.4;
      canvas.drawRect(Rect.fromLTWH(x, 0, w, s.height), Paint()..color = _ink);
      x += w + 2 + r.nextInt(3) * 1.6;
    }
  }

  @override
  bool shouldRepaint(_Bars old) => false;
}

const _ink = Color(0xFF1C1238);
