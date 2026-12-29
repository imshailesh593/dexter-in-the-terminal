import 'package:flutter/widgets.dart';

import '../../shared/article_page.dart';
import 'eclipse_switch.dart';

/// One article, day or night.
class EclipseReel extends StatefulWidget {
  const EclipseReel({super.key});
  @override
  State<EclipseReel> createState() => _EclipseReelState();
}

class _EclipseReelState extends State<EclipseReel> {
  bool dark = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/silk_dark.jpg'), context);
  }

  @override
  Widget build(BuildContext context) => EclipseSwitch(
    dark: dark,
    onChanged: (v) => setState(() => dark = v),
    builder: (_, dark) => ArticlePage(
      dark,
      kind: 'Science · 3 min read',
      head: 'When the day turns to night',
      text: 'In a total eclipse, the Moon covers the whole Sun. Birds go quiet, and stars come out.',
    ),
  );
}
