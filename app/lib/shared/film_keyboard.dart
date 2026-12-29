import 'package:flutter/cupertino.dart';

/// The iPhone letter keyboard, drawn only while a reel is filmed. Follows [text] and presses the new letter.
class FilmKeyboard extends StatefulWidget {
  const FilmKeyboard({super.key, required this.text});
  final TextEditingController text;
  static const height = 318.0;

  @override
  State<FilmKeyboard> createState() => _FilmKeyboardState();
}

class _FilmKeyboardState extends State<FilmKeyboard> {
  String _before = '', _down = '';

  @override
  void initState() {
    super.initState();
    widget.text.addListener(_typed);
  }

  @override
  void dispose() {
    widget.text.removeListener(_typed);
    super.dispose();
  }

  Future<void> _typed() async {
    final now = widget.text.text, more = now.length > _before.length;
    _before = now;
    if (!more) return;
    final key = now[now.length - 1];
    setState(() => _down = key);
    await Future<void>.delayed(const Duration(milliseconds: 110));
    if (mounted && _down == key) setState(() => _down = '');
  }

  @override
  Widget build(BuildContext context) {
    final last = _down.isNotEmpty ? _down : (_before.isEmpty ? 'a' : _before[_before.length - 1]);
    final numbers = !RegExp('[A-Za-z]').hasMatch(last);
    final upper = !numbers && last == last.toUpperCase();
    final rows = numbers
        ? const ['1234567890', '-/:;()₹&@"', '.,?!#']
        : const ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
    TextStyle type(double size) => TextStyle(
      fontFamily: '.SF UI Text',
      fontSize: size,
      height: 1.1,
      color: const Color(0xFF000000),
      decoration: TextDecoration.none,
    );
    Widget cap(Widget child, {double? width, bool grey = false, bool down = false}) => Container(
      width: width,
      height: 47,
      margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 5.5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: down || grey ? const Color(0xFFABB0BC) : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [BoxShadow(color: Color(0x4D000000), offset: Offset(0, 1))],
      ),
      child: child,
    );
    Widget letters(String row, double width) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final c in row.split(''))
          cap(
            Text(upper ? c.toUpperCase() : c, style: type(24)),
            width: width,
            down: _down.toLowerCase() == c,
          ),
      ],
    );
    return Container(
      height: FilmKeyboard.height,
      color: const Color(0xFFD3D6DD),
      padding: const EdgeInsets.fromLTRB(3, 8, 3, 0),
      child: Column(
        children: [
          letters(rows[0], 37.4),
          letters(rows[1], 37.4),
          Row(
            children: [
              cap(
                numbers
                    ? Text('#+=', style: type(17))
                    : Icon(
                        upper ? CupertinoIcons.shift_fill : CupertinoIcons.shift,
                        size: 21,
                        color: const Color(0xFF000000),
                      ),
                width: 48,
                grey: !upper,
              ),
              const Spacer(),
              letters(rows[2], numbers ? 54 : 37.4),
              const Spacer(),
              cap(
                const Icon(CupertinoIcons.delete_left, size: 23, color: Color(0xFF000000)),
                width: 48,
                grey: true,
              ),
            ],
          ),
          Row(
            children: [
              cap(Text(numbers ? 'ABC' : '123', style: type(17)), width: 98, grey: true),
              Expanded(child: cap(Text('space', style: type(17)))),
              cap(Text('go', style: type(17)), width: 98, grey: true),
            ],
          ),
        ],
      ),
    );
  }
}
