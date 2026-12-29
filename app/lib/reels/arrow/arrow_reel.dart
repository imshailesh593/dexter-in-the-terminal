import 'package:flutter/widgets.dart';

import '../../shared/article_page.dart';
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
    child: ArticlePage(
      dark,
      kind: 'Design · 4 min read',
      head: 'Why every app is turning to glass',
      text: 'Glass lets the page stay in view. You press a button, and you still see what sits behind it.',
    ),
  );
}
