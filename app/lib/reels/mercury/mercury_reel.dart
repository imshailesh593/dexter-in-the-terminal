import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../shared/status_bar.dart';
import 'mercury_dial.dart';

/// A volume dial filled with liquid metal.
class MercuryReel extends StatefulWidget {
  const MercuryReel({super.key});
  @override
  State<MercuryReel> createState() => _MercuryReelState();
}

class _MercuryReelState extends State<MercuryReel> {
  late final _shader = ui.FragmentProgram.fromAsset('shaders/mercury.frag');

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _shader,
    builder: (context, s) => s.hasData ? MercuryApp(shader: s.data!) : const ColoredBox(color: _cool),
  );
}

const _cool = Color(0xFFD3DAE3),
    _warm = Color(0xFFFFA06B),
    _hot = Color(0xFFFF3D1C),
    _ink = Color(0xFF17090B);

/// The room warms up with the volume, like the liquid in a thermometer.
Color roomAt(double v) => v < .5 ? Color.lerp(_cool, _warm, v * 2)! : Color.lerp(_warm, _hot, v * 2 - 1)!;

class MercuryApp extends StatefulWidget {
  const MercuryApp({super.key, required this.shader});
  final ui.FragmentProgram shader;
  @override
  State<MercuryApp> createState() => _MercuryAppState();
}

class _MercuryAppState extends State<MercuryApp> with SingleTickerProviderStateMixin {
  late final dial = MercuryDial(this);
  late final _metal = _MetalPainter(dial, widget.shader.fragmentShader());

  @override
  void dispose() {
    dial.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    dial.centre = Offset(size.width / 2, size.height * .69);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanDown: (e) => dial.grab(e.localPosition),
      onPanUpdate: (e) => dial.turn(e.localPosition),
      onPanEnd: (_) => dial.release(),
      onPanCancel: dial.release,
      child: AnimatedBuilder(
        animation: dial,
        builder: (context, metal) => ColoredBox(
          color: roomAt(dial.volume),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                left: 24,
                top: 66,
                child: Transform.scale(
                  alignment: Alignment.bottomLeft,
                  scale: 1 + .035 * dial.kick,
                  child: Text(
                    '${(dial.volume * 100).round()}',
                    style: _type('Bricolage', 236, 800, .86, -.07),
                  ),
                ),
              ),
              metal!,
              Positioned(
                left: 30,
                right: 30,
                bottom: 40,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Night ferry', style: _type('Bricolage', 34, 700, 1.1, -.035)),
                    const SizedBox(height: 4),
                    Text('Turn the glass to make it louder', style: _type('Figtree', 18, 500, 1.2, 0)),
                  ],
                ),
              ),
              if (filming) const Align(alignment: Alignment.topCenter, child: FilmStatusBar(_ink)),
            ],
          ),
        ),
        child: RepaintBoundary(child: CustomPaint(painter: _metal)),
      ),
    );
  }
}

class _MetalPainter extends CustomPainter {
  _MetalPainter(this.dial, this.shader) : super(repaint: dial);
  final MercuryDial dial;
  final ui.FragmentShader shader;

  @override
  void paint(Canvas canvas, Size size) {
    final room = roomAt(dial.volume);
    final values = [
      size.width, size.height, dial.centre.dx, dial.centre.dy, //
      dial.time, dial.volume, dial.beat, room.r, room.g, room.b,
    ];
    for (final (i, v) in values.indexed) {
      shader.setFloat(i, v);
    }
    // only where the metal can be, so the rest of the screen costs nothing
    final area = Rect.fromCenter(center: dial.centre - const Offset(0, 100), width: size.width, height: 640);
    canvas.drawRect(area, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_MetalPainter old) => false;
}

TextStyle _type(String font, double size, double weight, double height, double tight) => TextStyle(
  fontFamily: font,
  fontSize: size,
  height: height,
  letterSpacing: size * tight,
  color: _ink,
  decoration: TextDecoration.none,
  fontVariations: [FontVariation('wght', weight)],
);
