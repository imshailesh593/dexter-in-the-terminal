import 'package:flutter/widgets.dart';

import '../../shared/status_bar.dart';
import '../../shared/type.dart';
import 'shred_to_delete.dart';

typedef Mail = ({int id, String from, String text, String time, Color color});

/// An inbox: swipe the lottery mail away, shred the wrong one, get it back with Undo.
class ShredReel extends StatefulWidget {
  const ShredReel({super.key});
  @override
  State<ShredReel> createState() => _ShredReelState();
}

class _ShredReelState extends State<ShredReel> {
  final mails = <Mail>[
    (id: 1, from: 'Asha', text: 'The photos from Goa are here', time: '9:38', color: const Color(0xFF3D6BFF)),
    (
      id: 2,
      from: 'Mega Lottery',
      text: 'You won ₹25,00,000! Claim now',
      time: '9:30',
      color: const Color(0xFFE8A400),
    ),
    (id: 3, from: 'Mom', text: 'When are you coming home?', time: '9:12', color: const Color(0xFFFF4F79)),
    (
      id: 4,
      from: 'City Library',
      text: 'Two books are due on Friday',
      time: '8:55',
      color: const Color(0xFF12A97B),
    ),
    (
      id: 5,
      from: 'Rohan',
      text: 'Cricket at six. Bring the bat',
      time: '8:20',
      color: const Color(0xFF8A4DFF),
    ),
    (
      id: 6,
      from: 'Electricity',
      text: 'Your bill is ready: ₹1,240',
      time: 'Mon',
      color: const Color(0xFFFF7A29),
    ),
  ];
  Mail? last;
  int place = 0;
  final restored = <int>{};

  void _delete(Mail m) => setState(() {
    place = mails.indexOf(m);
    mails.remove(m);
    last = m;
  });

  void _undo() => setState(() {
    if (last == null) return;
    restored.add(last!.id);
    mails.insert(place, last!);
    last = null;
  });

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFF1EFEA),
    // the strips are drawn on the nearest Overlay; an app already has one
    child: Overlay.wrap(
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 92, 20, 120),
            children: [
              Text('Inbox', style: title(46, _ink)),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                layoutBuilder: (now, old) => Stack(alignment: Alignment.centerLeft, children: [...old, ?now]),
                child: Text('${mails.length} messages', key: ValueKey(mails.length), style: body(18, _soft)),
              ),
              const SizedBox(height: 20),
              for (final m in mails)
                ShredToDelete(
                  key: ValueKey('${m.id} ${restored.contains(m.id)}'),
                  restored: restored.contains(m.id),
                  onDeleted: () => _delete(m),
                  child: _Row(m),
                ),
            ],
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutBack,
            left: 20,
            right: 20,
            bottom: last == null ? -90 : 40,
            child: Container(
              height: 66,
              padding: const EdgeInsets.only(left: 24, right: 8),
              decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(33)),
              child: Row(
                children: [
                  Expanded(child: Text('Message shredded', style: body(18, const Color(0xFFFFFFFF)))),
                  GestureDetector(
                    onTap: _undo,
                    child: Container(
                      height: 50,
                      width: 98,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFFFF),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Text('Undo', style: body(18, _ink, 700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (filming) const Align(alignment: Alignment.topCenter, child: FilmStatusBar(_ink)),
        ],
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.mail);
  final Mail mail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Container(
      height: 88,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: mail.color, shape: BoxShape.circle),
            child: Text(mail.from[0], style: title(25, const Color(0xFFFFFFFF), 700)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mail.from, style: body(19, _ink, 700)),
                const SizedBox(height: 4),
                Text(mail.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: body(16.5, _soft)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(mail.time, style: body(15, _soft)),
        ],
      ),
    ),
  );
}

const _ink = Color(0xFF1A1613), _soft = Color(0xFF6D655D);
