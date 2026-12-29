import 'package:flutter/widgets.dart';

import '../../shared/status_bar.dart';
import '../../shared/type.dart';
import 'arrow_switch.dart';

/// One article, light or dark.
class ArrowReel extends StatefulWidget {
  const ArrowReel({super.key});
  @override
  State<ArrowReel> createState() => _ArrowReelState();
}

class _ArrowReelState extends State<ArrowReel> {
  bool dark = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/silk_dark.jpg'), context);
  }

  @override
  Widget build(BuildContext context) => ArrowSwitch(
    dark: dark,
    font: 'Figtree',
    onChanged: (v) => setState(() => dark = v),
    child: _Page(dark),
  );
}

class _Page extends StatelessWidget {
  const _Page(this.dark);
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ink = Color(dark ? 0xFFF2F1F6 : 0xFF17161A), soft = Color(dark ? 0xFFA3A1B0 : 0xFF625E67);
    return ColoredBox(
      color: Color(dark ? 0xFF0D0E14 : 0xFFFBF9F5),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 84, 26, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Image.asset(
                    'assets/silk_${dark ? 'dark' : 'light'}.jpg',
                    height: 280,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                ),
                const SizedBox(height: 26),
                Text('Design · 4 min read', style: body(16, soft, 600)),
                const SizedBox(height: 10),
                Text('Why every app is turning to glass', style: title(39, ink, 750).copyWith(height: 1.04)),
                const SizedBox(height: 16),
                Text(
                  'Glass lets the page stay in view. You press a button, and you still see what sits behind it.',
                  style: body(18.5, soft).copyWith(height: 1.48),
                ),
              ],
            ),
          ),
          if (filming) Align(alignment: Alignment.topCenter, child: FilmStatusBar(ink)),
        ],
      ),
    );
  }
}
