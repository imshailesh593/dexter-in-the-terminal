import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Swipe a row left and it goes through a paper shredder. Use it where you would use Dismissible.
///
///     ShredToDelete(
///       key: ValueKey(mail.id),
///       onDeleted: () => setState(() => mails.remove(mail)),
///       child: MailRow(mail),
///     )
///
/// For Undo, put the item back in your list and pass `restored: true`: the strips fly up and join again.
class ShredToDelete extends StatefulWidget {
  const ShredToDelete({
    super.key,
    required this.child,
    required this.onDeleted,
    this.restored = false,
    this.strips = 11,
  });
  final Widget child;
  final VoidCallback onDeleted;
  final bool restored;
  final int strips;

  @override
  State<ShredToDelete> createState() => _ShredToDeleteState();
}

class _ShredToDeleteState extends State<ShredToDelete> with TickerProviderStateMixin {
  // how far the row has gone in (1 is all of it), how far the strips have fallen, how closed the gap is
  late final feed = AnimationController(vsync: this, value: widget.restored ? 1 : 0);
  late final fall = AnimationController(vsync: this, value: widget.restored ? 1 : 0);
  late final gap = AnimationController(vsync: this, value: widget.restored ? 1 : 0);
  late final _all = Listenable.merge([feed, fall, gap]);
  final _paper = GlobalKey(), _link = LayerLink(), _over = OverlayPortalController();
  ui.Image? _photo;
  Size _size = Size.zero;
  double _pulled = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.restored) {
      _busy = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
    }
  }

  @override
  void dispose() {
    feed.dispose();
    fall.dispose();
    gap.dispose();
    _photo?.dispose();
    super.dispose();
  }

  void _takePhoto() {
    final box = _paper.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    _size = Size(box.size.width, box.size.height);
    _photo?.dispose();
    _photo = box.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
    _over.show();
  }

  void _start(DragStartDetails d) {
    if (_busy) return;
    _pulled = 0;
    _takePhoto();
  }

  void _drag(DragUpdateDetails d) {
    if (_busy || _photo == null) return;
    _pulled = max(0, _pulled - d.delta.dx);
    feed.value = _pulled / _size.width;
  }

  Future<void> _end(DragEndDetails d) async {
    if (_busy || _photo == null) return;
    _busy = true;
    if (feed.value > .38 || d.velocity.pixelsPerSecond.dx < -900) {
      HapticFeedback.mediumImpact();
      await feed.animateTo(1, duration: const Duration(milliseconds: 360), curve: Curves.easeIn);
      fall.animateTo(1, duration: const Duration(milliseconds: 620));
      await gap.animateTo(1, duration: const Duration(milliseconds: 420), curve: Curves.easeInOutCubic);
      if (fall.isAnimating) await fall.animateTo(1, duration: const Duration(milliseconds: 200));
      if (mounted) widget.onDeleted();
    } else {
      await _pullOut();
    }
  }

  Future<void> _pullOut() async {
    await feed.animateTo(0, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    if (!mounted) return;
    _over.hide();
    setState(() => _photo = null);
    _busy = false;
  }

  Future<void> _restore() async {
    if (!mounted) return;
    setState(_takePhoto);
    gap.animateTo(0, duration: const Duration(milliseconds: 420), curve: Curves.easeInOutCubic);
    await fall.animateTo(0, duration: const Duration(milliseconds: 520));
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    await feed.animateTo(0, duration: const Duration(milliseconds: 620), curve: Curves.easeInOutCubic);
    if (mounted) await _pullOut();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    customSemanticsActions: {const CustomSemanticsAction(label: 'Delete'): widget.onDeleted},
    child: AnimatedBuilder(
      animation: _all,
      builder: (context, child) => ClipRect(
        clipper: const _Sides(),
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 1 - gap.value,
          child: CompositedTransformTarget(
            link: _link,
            // the strips stand in for the row; a returning row is painted once, unseen, for its photo
            child: Opacity(
              opacity: feed.value == 0 && !_busy ? 1 : (_photo == null ? .004 : 0),
              child: child,
            ),
          ),
        ),
      ),
      child: OverlayPortal(
        controller: _over,
        overlayChildBuilder: (_) => Positioned(
          left: 0,
          top: 0,
          child: IgnorePointer(
            child: CompositedTransformFollower(
              link: _link,
              child: CustomPaint(size: _size, painter: _Shredder(this)),
            ),
          ),
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: _start,
          onHorizontalDragUpdate: _drag,
          onHorizontalDragEnd: _end,
          child: RepaintBoundary(key: _paper, child: widget.child),
        ),
      ),
    ),
  );
}

/// Closes the gap from top to bottom without cutting off shadows at the sides.
class _Sides extends CustomClipper<Rect> {
  const _Sides();
  @override
  Rect getClip(Size s) => Rect.fromLTRB(-60, -60, s.width + 60, s.height + 60);
  @override
  bool shouldReclip(_Sides old) => false;
}

class _Shredder extends CustomPainter {
  _Shredder(this.s) : super(repaint: s._all);
  final _ShredToDeleteState s;

  @override
  void paint(Canvas canvas, Size size) {
    final photo = s._photo;
    if (photo == null || s.feed.value == 0) return;
    final w = size.width, h = size.height, n = s.widget.strips;
    final inside = Curves.easeOutCubic.transform(min(1, s.feed.value / .30)); // the machine rolls in
    final gone = s.fall.value;
    final blade = w * .40 * inside;
    final cut = blade + (w - blade) * s.feed.value; // this much of the row is already in strips
    final scale = photo.width / w;
    final paper = Paint()
      ..shader = ImageShader(
        photo,
        TileMode.clamp,
        TileMode.clamp,
        Matrix4.diagonal3Values(1 / scale, 1 / scale, 1).storage,
      )
      ..filterQuality = FilterQuality.medium;

    // the strips curl over and hang down, the top one on the outside
    final tall = h / n;
    for (var i = n - 1; i >= 0; i--) {
      final r = Random(i * 31 + 5), spread = r.nextDouble(), sway = r.nextDouble() * 6;
      final curl = 20 + (n - i) * tall * .78 + spread * 10;
      final drop = gone * gone * (820 + 260 * spread), drift = (spread - .5) * 90 * gone;
      const step = 7.0;
      final count = max(2, (cut / step).ceil() + 1);
      final at = <Offset>[], uv = <Offset>[], tint = <Color>[];
      var x = blade + drift, y = (i + .5) * tall + drop;
      for (var k = 0; k < count; k++) {
        final u = min(cut, k * step), ease = min(1.0, inside * u / 60);
        final bend = (pi / 2) * (1 - exp(-u / curl)) * inside + .20 * sin(u / 34 + sway + gone * 7) * ease;
        final dir = Offset(-cos(bend), sin(bend)), side = Offset(-dir.dy, dir.dx) * (tall / 2 - .35);
        at
          ..add(Offset(x, y) + side)
          ..add(Offset(x, y) - side);
        final px = cut - u; // the row's left edge went in first
        final row = u == 0 ? cut : px;
        uv
          ..add(Offset(cut - row, (i + 1) * tall))
          ..add(Offset(cut - row, i * tall));
        final light = 1 - .30 * sin(bend).abs() * (.5 + .5 * sin(u / 17 + sway * 2)) * ease;
        final c = Color.from(alpha: 1, red: light, green: light, blue: light);
        tint
          ..add(c)
          ..add(c);
        x += dir.dx * step;
        y += dir.dy * step;
      }
      // texture runs from the blade (the newest cut) to the tip (the row's left edge)
      for (var k = 0; k < count; k++) {
        final u = min(cut, k * step);
        uv[k * 2] = Offset(cut - u, (i + 1) * tall);
        uv[k * 2 + 1] = Offset(cut - u, i * tall);
      }
      canvas.drawVertices(
        ui.Vertices(ui.VertexMode.triangleStrip, at, textureCoordinates: uv, colors: tint),
        BlendMode.modulate,
        paper,
      );
    }

    // what is left of the row, still whole
    if (cut < w) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(blade, -20, w + 40, h + 20));
      canvas.translate(blade - cut, 0);
      final hum = s.feed.isAnimating || s._pulled > 0 ? sin(cut * .9) * .7 : 0.0;
      canvas.drawImageRect(
        photo,
        Rect.fromLTWH(0, 0, photo.width.toDouble(), photo.height.toDouble()),
        Rect.fromLTWH(0, hum, w, h),
        Paint()..filterQuality = FilterQuality.medium,
      );
      canvas.restore();
    }

    // the machine
    final leave = Curves.easeIn.transform(min(1, gone * 1.8));
    if (leave >= 1) return;
    final size1 = min(1.0, inside * 1.6) * (1 - leave);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(blade, h / 2), width: 30 * size1, height: (h + 26) * size1),
      const Radius.circular(11),
    );
    canvas.drawRRect(
      body.shift(const Offset(3, 8)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF4A4F5E), Color(0xFF1B1E28), Color(0xFF0E1016)],
        ).createShader(body.outerRect),
    );
    final wheel = Paint()..color = const Color(0xFFD5DAE6);
    for (var i = 0; i <= n; i++) {
      final y = h / 2 + (i * tall - h / 2) * size1, turn = (cut * .35 + i * 3) % 6;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(blade - 9 * size1 + turn, y - 1.3, 12 * size1, 2.6 * size1),
          const Radius.circular(1.3),
        ),
        wheel,
      );
    }
    canvas.drawCircle(Offset(blade, -7 * size1), 2.6 * size1, Paint()..color = const Color(0xFFFF4B4B));
  }

  @override
  bool shouldRepaint(_Shredder old) => true;
}
