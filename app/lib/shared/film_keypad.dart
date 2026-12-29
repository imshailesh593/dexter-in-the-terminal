import 'package:flutter/cupertino.dart';

/// The iPhone number pad, drawn only while a reel is filmed. On a real phone the system shows its own.
/// Follows [text]: one new digit presses its key, a whole code presses the "From Messages" bar.
class FilmKeypad extends StatefulWidget {
  const FilmKeypad({super.key, required this.text, required this.code});
  final TextEditingController text;
  final String code;
  static const height = 338.0;

  @override
  State<FilmKeypad> createState() => _FilmKeypadState();
}

class _FilmKeypadState extends State<FilmKeypad> {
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
    final now = widget.text.text, more = now.length - _before.length;
    _before = now;
    if (more < 1) return;
    final key = more == 1 ? now[now.length - 1] : 'bar';
    setState(() => _down = key);
    await Future<void>.delayed(const Duration(milliseconds: 130));
    if (mounted && _down == key) setState(() => _down = '');
  }

  @override
  Widget build(BuildContext context) {
    TextStyle type(double size, FontWeight w, [Color c = const Color(0xFF000000)]) => TextStyle(
      fontFamily: '.SF UI Text',
      fontSize: size,
      height: 1.1,
      fontWeight: w,
      color: c,
      decoration: TextDecoration.none,
    );
    Widget key(String d, String letters) => Expanded(
      child: Container(
        height: 53,
        margin: const EdgeInsets.all(3.5),
        alignment: Alignment.center,
        decoration: d.isEmpty
            ? null
            : BoxDecoration(
                color: _down == d ? const Color(0xFFA9AFBC) : const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(9),
                boxShadow: const [BoxShadow(color: Color(0x4D000000), offset: Offset(0, 1))],
              ),
        child: d.isEmpty
            ? (letters.isEmpty
                  ? null
                  : const Icon(CupertinoIcons.delete_left, size: 27, color: Color(0xFF000000)))
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(d, style: type(26, FontWeight.w400)),
                  if (letters.isNotEmpty)
                    Text(letters, style: type(10.5, FontWeight.w700).copyWith(letterSpacing: 2)),
                ],
              ),
      ),
    );
    return Container(
      height: FilmKeypad.height,
      color: const Color(0xFFD3D6DD),
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
      child: Column(
        children: [
          Container(
            height: 52,
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 3),
            decoration: BoxDecoration(
              color: _down == 'bar' ? const Color(0xFFFFFFFF) : const Color(0x00FFFFFF),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('From Messages', style: type(12.5, FontWeight.w400, const Color(0xFF4A4E57))),
                Text(widget.code, style: type(19, FontWeight.w500)),
              ],
            ),
          ),
          Row(children: [key('1', ''), key('2', 'ABC'), key('3', 'DEF')]),
          Row(children: [key('4', 'GHI'), key('5', 'JKL'), key('6', 'MNO')]),
          Row(children: [key('7', 'PQRS'), key('8', 'TUV'), key('9', 'WXYZ')]),
          Row(children: [key('', ''), key('0', ''), key('', 'delete')]),
        ],
      ),
    );
  }
}
