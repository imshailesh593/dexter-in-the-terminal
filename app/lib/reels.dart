import 'package:flutter/widgets.dart';

import 'reels/diya/diya_reel.dart';
import 'reels/mercury/mercury_reel.dart';
import 'reels/ticket/ticket_reel.dart';

/// One line per reel. The folder name is also the comment keyword.
typedef Reel = ({String id, String title, String line, List<Color> colors, WidgetBuilder build});

final reels = <Reel>[
  (
    id: 'diya',
    title: 'Diya switch',
    line: 'Dark mode you light with a match',
    colors: const [Color(0xFFFFA63D), Color(0xFFB02A3C)],
    build: (_) => const DiyaReel(),
  ),
  (
    id: 'mercury',
    title: 'Volume in mercury',
    line: 'A glass dial that fills with liquid metal',
    colors: const [Color(0xFFFF6A3D), Color(0xFFC4210C)],
    build: (_) => const MercuryReel(),
  ),
  (
    id: 'ticket',
    title: 'OTP ticket',
    line: 'Every digit is punched out of the paper',
    colors: const [Color(0xFF4C63FF), Color(0xFF1C2FC4)],
    build: (_) => const TicketReel(),
  ),
];
