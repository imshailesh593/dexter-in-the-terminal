import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../shared/status_bar.dart';
import 'diya_controller.dart';
import 'diya_layer.dart';
import 'lamp_art.dart';
import 'thousand_lamps.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'theme.dart';

/// Dark mode you light with a match.
class DiyaReel extends StatefulWidget {
  const DiyaReel({super.key});
  @override
  State<DiyaReel> createState() => _DiyaReelState();
}

class _DiyaReelState extends State<DiyaReel> {
  late final _art = _load();

  static Future<(ui.FragmentProgram, LampSprites)> _load() async {
    final flame = await ui.FragmentProgram.fromAsset('shaders/diya_flame.frag');
    return (flame, await LampSprites.bake(flame));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _art,
    builder: (context, art) => switch (art.data) {
      (final flame, final sprites) => DiyaApp(flame: flame, sprites: sprites),
      null => const ColoredBox(color: Color(0xFFF8F1E6)),
    },
  );
}

class DiyaApp extends StatefulWidget {
  const DiyaApp({super.key, required this.flame, required this.sprites});
  final ui.FragmentProgram flame;
  final LampSprites sprites;
  @override
  State<DiyaApp> createState() => _DiyaAppState();
}

class _DiyaAppState extends State<DiyaApp> with SingleTickerProviderStateMixin {
  late final diya = DiyaController(this);
  late final _lamps = ThousandLamps(diya, widget.sprites);
  late final _layer = DiyaPainter(diya, widget.flame);
  final _lampKey = GlobalKey();
  int _tab = 0;

  @override
  void dispose() {
    diya.dispose();
    super.dispose();
  }

  void _placeLamp(_) {
    final box = _lampKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !mounted) return;
    final at = box.localToGlobal(Offset.zero, ancestor: context.findRenderObject());
    diya.place(at, at + const Offset(74, 0));
  }

  Widget _page(Look look, {bool measured = false}) => ColoredBox(
    color: look.bg,
    child: SizedBox.expand(
      child: Stack(
        children: [
          IndexedStack(
            index: _tab,
            children: [
              HomeScreen(look: look),
              SettingsScreen(look: look, lampKey: measured ? _lampKey : null),
            ],
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: _TabBar(look, _tab)),
          if (filming) FilmStatusBar(look.ink),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback(_placeLamp);
    final screen = MediaQuery.sizeOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (e) {
        if (e.localPosition.dy > screen.height - 92) {
          HapticFeedback.selectionClick();
          setState(() => _tab = e.localPosition.dx > screen.width / 2 ? 1 : 0);
        } else if (_tab == 1 && (e.localPosition - diya.wick).distance < 74) {
          diya.blowOut();
        }
      },
      onPanDown: (e) {
        if (_tab == 1 && !diya.lit && (e.localPosition - diya.home - const Offset(16, 24)).distance < 58) {
          diya.grab(e.localPosition);
        }
      },
      onPanUpdate: (e) => diya.holding ? diya.drag(e.localPosition) : null,
      onPanEnd: (_) => diya.holding ? diya.drop() : null,
      onPanCancel: () => diya.holding ? diya.drop() : null,
      child: AnimatedBuilder(
        animation: diya,
        builder: (context, pages) {
          final t = diya.sinceLit;
          final hush = diya.lit
              ? Curves.easeOut.transform(((t - .3) / .6).clamp(0, 1)) *
                    (1 - Curves.easeInOut.transform(((t - 3.1) / 1.2).clamp(0, 1)))
              : 0.0;
          return Stack(
            fit: StackFit.expand,
            children: [
              pages!,
              // the page goes quiet, but only where night has arrived
              IgnorePointer(
                child: ClipPath(
                  clipper: NightClip(diya),
                  child: ColoredBox(color: const Color(0xFF0B0611).withValues(alpha: hush * .88)),
                ),
              ),
              RepaintBoundary(child: CustomPaint(painter: _lamps)),
              if (_tab == 1) RepaintBoundary(child: CustomPaint(painter: _layer)),
            ],
          );
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: _page(Look.day, measured: true)),
            ClipPath(
              clipper: NightClip(diya),
              child: RepaintBoundary(child: _page(Look.dark)),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar(this.l, this.tab);
  final Look l;
  final int tab;
  @override
  Widget build(BuildContext context) => Container(
    height: 88,
    padding: const EdgeInsets.only(bottom: 22),
    decoration: BoxDecoration(
      color: l.card,
      border: Border(top: BorderSide(color: l.line)),
    ),
    child: Row(
      children: [
        for (final (i, icon, on, label) in const [
          (0, CupertinoIcons.house, CupertinoIcons.house_fill, 'Home'),
          (1, CupertinoIcons.person, CupertinoIcons.person_fill, 'You'),
        ])
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(tab == i ? on : icon, size: 25, color: tab == i ? l.accent : l.soft),
                const SizedBox(height: 3),
                Text(label, style: l.text(12, c: tab == i ? l.accent : l.soft, w: 700)),
              ],
            ),
          ),
      ],
    ),
  );
}
