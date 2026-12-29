import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'reels.dart';
import 'shared/fit_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // changing the status bar's colour mid-animation makes iOS stutter, so it stays hidden
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
  runApp(const CupertinoApp(title: 'UI showcase', debugShowCheckedModeBanner: false, home: Gallery()));
}

class Gallery extends StatelessWidget {
  const Gallery({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF0D0B0A),
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 84, 20, 40),
      children: [
        Text('UI showcase', style: _text('Bricolage', 38, 700, const Color(0xFFFCEFDD))),
        const SizedBox(height: 6),
        Text('@mavericinfotech', style: _text('Figtree', 16, 500, const Color(0xFFA8929C))),
        const SizedBox(height: 28),
        for (final r in reels)
          GestureDetector(
            onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (c) => ReelPage(r))),
            child: Container(
              height: 148,
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: r.colors,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(r.title, style: _text('Bricolage', 27, 700, const Color(0xFFFFFFFF))),
                  const SizedBox(height: 4),
                  Text(r.line, style: _text('Figtree', 15.5, 600, const Color(0xFFFFF1DC))),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// A reel, full screen. Android's back button or a long press returns to the gallery.
class ReelPage extends StatelessWidget {
  const ReelPage(this.reel, {super.key});
  final Reel reel;
  @override
  Widget build(BuildContext context) => PopScope(
    child: GestureDetector(
      onLongPress: () => Navigator.of(context).maybePop(),
      child: FitScreen(child: Builder(builder: reel.build)),
    ),
  );
}

TextStyle _text(String font, double size, double weight, Color color) => TextStyle(
  fontFamily: font,
  fontSize: size,
  height: 1.15,
  color: color,
  decoration: TextDecoration.none,
  fontVariations: [FontVariation('wght', weight)],
);
