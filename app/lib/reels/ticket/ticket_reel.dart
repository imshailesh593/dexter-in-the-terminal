import 'package:flutter/widgets.dart';

import '../../shared/film_keypad.dart';
import '../../shared/status_bar.dart';
import 'otp_ticket.dart';

/// The code screen of a sign-in. In this demo the right code is 482 916.
class TicketReel extends StatefulWidget {
  const TicketReel({super.key});
  @override
  State<TicketReel> createState() => _TicketReelState();
}

class _TicketReelState extends State<TicketReel> {
  OtpState state = OtpState.typing;

  final _field = GlobalKey<OtpTicketState>();

  @override
  Widget build(BuildContext context) {
    final (title, line, color, room) = switch (state) {
      OtpState.typing => ('Enter your code', 'We sent it to +91 98••• ••210', _ink, const Color(0xFFFFFFFF)),
      OtpState.checking => ('Enter your code', 'Checking…', _ink, const Color(0xFFFFFFFF)),
      OtpState.wrong => ('Wrong code', 'Have another go', red, const Color(0xFFFFE2DE)),
      OtpState.right => ('You’re in', 'Your number is verified', green, const Color(0xFFD8F8E5)),
    };
    final done = state == OtpState.right;
    final keyboard = done ? 0.0 : (filming ? FilmKeypad.height : MediaQuery.viewInsetsOf(context).bottom);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      color: room,
      child: Stack(
        children: [
          AnimatedPadding(
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeInOutCubic,
            padding: EdgeInsets.only(top: 118, bottom: keyboard + (done ? 130 : 0)),
            child: Column(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  reverseDuration: const Duration(milliseconds: 70),
                  child: Column(
                    key: ValueKey(title),
                    children: [
                      Text(title, style: _type('Bricolage', 46, 800, color, -.045)),
                      const SizedBox(height: 9),
                      Text(line, style: _type('Figtree', 19, 500, const Color(0xFF5C6178), 0)),
                    ],
                  ),
                ),
                Expanded(
                  child: OtpTicket(
                    key: _field,
                    onSubmit: (code) async => code == '482916',
                    onState: (s) => setState(() => state = s),
                  ),
                ),
              ],
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutBack,
            left: 24,
            right: 24,
            bottom: done ? 48 : -90,
            child: Container(
              height: 68,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(34)),
              child: Text('Continue', style: _type('Figtree', 21, 700, const Color(0xFFFFFFFF), 0)),
            ),
          ),
          if (filming) ...[
            AnimatedPositioned(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeInCubic,
              left: 0,
              right: 0,
              bottom: done ? -FilmKeypad.height : 0,
              child: Builder(
                builder: (_) => _text == null
                    ? const SizedBox(height: FilmKeypad.height)
                    : FilmKeypad(text: _text!, code: '482916'),
              ),
            ),
            const Align(alignment: Alignment.topCenter, child: FilmStatusBar(_ink)),
          ],
        ],
      ),
    );
  }

  TextEditingController? _text;
  @override
  void initState() {
    super.initState();
    if (filming) {
      WidgetsBinding.instance.addPostFrameCallback((_) => setState(() => _text = _field.currentState!.text));
    }
  }
}

const _ink = Color(0xFF0D1233);

TextStyle _type(String font, double size, double weight, Color color, double tight) => TextStyle(
  fontFamily: font,
  fontSize: size,
  height: 1.1,
  letterSpacing: size * tight,
  color: color,
  decoration: TextDecoration.none,
  fontVariations: [FontVariation('wght', weight)],
);
