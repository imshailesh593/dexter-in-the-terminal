import 'package:flutter/widgets.dart';

import '../../shared/status_bar.dart';
import '../../shared/type.dart';
import 'smile_rating.dart';

/// Rating a dinner delivery.
class SmileReel extends StatefulWidget {
  const SmileReel({super.key});
  @override
  State<SmileReel> createState() => _SmileReelState();
}

class _SmileReelState extends State<SmileReel> {
  int stars = 3;
  bool sent = false;

  static const words = ['Terrible', 'Not great', 'It was okay', 'Really good', 'Loved it!'];
  static const rooms = [0xFFDCE6FF, 0xFFE0F1F8, 0xFFFFF6D2, 0xFFFFEFC4, 0xFFFFE0CC];

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 320),
    color: Color(rooms[stars - 1]),
    child: Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 104,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            reverseDuration: const Duration(milliseconds: 60),
            child: Text(
              sent ? 'Thank you!' : 'How was\nyour dinner?',
              key: ValueKey(sent),
              textAlign: TextAlign.center,
              style: title(sent ? 58 : 46, _ink).copyWith(height: 1),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 236,
          child: Center(
            child: SmileRating(
              value: stars,
              happy: sent,
              onChanged: sent ? (_) {} : (v) => setState(() => stars = v),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 622,
          child: Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                reverseDuration: const Duration(milliseconds: 50),
                transitionBuilder: (c, a) => ScaleTransition(
                  scale: Tween(
                    begin: .7,
                    end: 1.0,
                  ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
                  child: FadeTransition(opacity: a, child: c),
                ),
                child: Text(words[stars - 1], key: ValueKey(stars), style: title(42, _ink)),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      width: i == stars ? 44 : 14,
                      height: 14,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: i <= stars ? _ink : const Color(0x332A0D05),
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 54,
          child: GestureDetector(
            onTap: () => setState(() => sent = true),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              height: 68,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sent ? const Color(0xFF0C8A4E) : _ink,
                borderRadius: BorderRadius.circular(34),
              ),
              child: Text(sent ? 'Sent' : 'Send', style: body(21, const Color(0xFFFFFFFF), 700)),
            ),
          ),
        ),
        if (filming) const Align(alignment: Alignment.topCenter, child: FilmStatusBar(_ink)),
      ],
    ),
  );
}

const _ink = Color(0xFF2A0D05);
