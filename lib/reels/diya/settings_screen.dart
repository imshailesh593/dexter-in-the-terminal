import 'package:flutter/cupertino.dart';

import 'theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.look, this.lampKey});
  final Look look;
  final GlobalKey? lampKey;

  @override
  Widget build(BuildContext context) {
    final l = look;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 66, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('You', style: l.title(36)),
          const SizedBox(height: 16),
          _Card(
            l,
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFFB347), Color(0xFFD8452B)],
                    ),
                  ),
                  child: Text('A', style: l.title(27).copyWith(color: const Color(0xFFFFF6E6))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ananya Joshi', style: l.text(18.5, w: 700)),
                      const SizedBox(height: 2),
                      Text('Pune, 6 family members', style: l.text(14.5, c: l.soft)),
                    ],
                  ),
                ),
                Icon(CupertinoIcons.chevron_right, size: 17, color: l.soft),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Theme', style: l.title(21)),
          const SizedBox(height: 10),
          _Card(
            l,
            height: 176,
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.night ? 'Diwali night' : 'Day', style: l.text(18.5, w: 700)),
                    const SizedBox(height: 3),
                    SizedBox(
                      width: 126,
                      child: Text(
                        l.night ? 'Tap the flame to blow it out' : 'Light the diya for Diwali night',
                        style: l.text(14.5, c: l.soft),
                      ),
                    ),
                  ],
                ),
                Positioned(right: 116, top: 78, child: SizedBox(key: lampKey, width: 1, height: 1)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Home', style: l.title(21)),
          const SizedBox(height: 10),
          _Card(
            l,
            pad: EdgeInsets.zero,
            child: Column(
              children: [
                _Row(l, CupertinoIcons.music_note_2, 'Aarti music', trailing: _Switch(l, true)),
                _Row(l, CupertinoIcons.bell, 'Festival reminders', value: 'Two days before'),
                _Row(l, CupertinoIcons.person_2, 'Family', value: '6'),
                _Row(l, CupertinoIcons.globe, 'Language', value: 'English', last: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(this.l, {required this.child, this.height, this.pad = const EdgeInsets.all(18)});
  final Look l;
  final Widget child;
  final double? height;
  final EdgeInsets pad;
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: double.infinity,
    padding: pad,
    decoration: BoxDecoration(
      color: l.card,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: l.line),
    ),
    child: child,
  );
}

class _Row extends StatelessWidget {
  const _Row(this.l, this.icon, this.label, {this.value, this.trailing, this.last = false});
  final Look l;
  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;
  final bool last;
  @override
  Widget build(BuildContext context) => Container(
    height: 57,
    margin: const EdgeInsets.symmetric(horizontal: 18),
    decoration: BoxDecoration(
      border: last ? null : Border(bottom: BorderSide(color: l.line)),
    ),
    child: Row(
      children: [
        Icon(icon, size: 21, color: l.accent),
        const SizedBox(width: 14),
        Expanded(child: Text(label, style: l.text(16.5, w: 600))),
        if (value != null) Text(value!, style: l.text(15, c: l.soft)),
        trailing ??
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(CupertinoIcons.chevron_right, size: 15, color: l.soft),
            ),
      ],
    ),
  );
}

class _Switch extends StatelessWidget {
  const _Switch(this.l, this.on);
  final Look l;
  final bool on;
  @override
  Widget build(BuildContext context) => Container(
    width: 50,
    height: 30,
    padding: const EdgeInsets.all(3),
    alignment: on ? Alignment.centerRight : Alignment.centerLeft,
    decoration: BoxDecoration(color: on ? l.accent : l.line, borderRadius: BorderRadius.circular(15)),
    child: Container(
      width: 24,
      height: 24,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFFFFFF)),
    ),
  );
}
