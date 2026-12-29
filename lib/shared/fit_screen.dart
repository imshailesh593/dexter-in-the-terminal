import 'dart:math';

import 'package:flutter/widgets.dart';

/// The design is 440 wide and needs 880 of height.
/// This scales it to fit any phone, so nothing overflows on small screens.
class FitScreen extends StatelessWidget {
  const FitScreen({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = min(box.maxWidth / 440, box.maxHeight / 880);
      final size = Size(box.maxWidth / scale, box.maxHeight / scale);
      return FittedBox(
        child: SizedBox.fromSize(
          size: size,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(size: size, textScaler: TextScaler.noScaling),
            child: child,
          ),
        ),
      );
    },
  );
}
