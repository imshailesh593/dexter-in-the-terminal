import 'package:flutter/widgets.dart';

import 'status_bar.dart';
import 'type.dart';

/// The page behind the light and dark switches.
class ArticlePage extends StatelessWidget {
  const ArticlePage(this.dark, {super.key, required this.kind, required this.head, required this.text});
  final bool dark;
  final String kind, head, text;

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
                Text(kind, style: body(16, soft, 600)),
                const SizedBox(height: 10),
                Text(head, style: title(39, ink, 750).copyWith(height: 1.04)),
                const SizedBox(height: 16),
                Text(text, style: body(18.5, soft).copyWith(height: 1.48)),
              ],
            ),
          ),
          if (filming) Align(alignment: Alignment.topCenter, child: FilmStatusBar(ink)),
        ],
      ),
    );
  }
}
