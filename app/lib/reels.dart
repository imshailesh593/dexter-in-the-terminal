import 'package:flutter/widgets.dart';

import 'reels/diya/diya_reel.dart';
import 'reels/basket/basket_reel.dart';
import 'reels/pay/pay_reel.dart';
import 'reels/lock/lock_reel.dart';
import 'reels/smile/smile_reel.dart';
import 'reels/arrow/arrow_reel.dart';
import 'reels/eclipse/eclipse_reel.dart';
import 'reels/mercury/mercury_reel.dart';
import 'reels/ticket/ticket_reel.dart';
import 'reels/shred/shred_reel.dart';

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
  (
    id: 'shred',
    title: 'Swipe to shred',
    line: 'Delete a row like a sheet of paper',
    colors: const [Color(0xFFFF8FA3), Color(0xFFE0365C)],
    build: (_) => const ShredReel(),
  ),
  (
    id: 'basket',
    title: 'A basket that fills up',
    line: 'Add to cart, and it really falls in',
    colors: const [Color(0xFF7BD84F), Color(0xFF1F8A3B)],
    build: (_) => const BasketReel(),
  ),
  (
    id: 'pay',
    title: 'Slide to pay',
    line: 'Roll the coin, get a receipt',
    colors: const [Color(0xFFA58BFF), Color(0xFF5B35E0)],
    build: (_) => const PayReel(),
  ),
  (
    id: 'lock',
    title: 'Password lock',
    line: 'A better password builds a better lock',
    colors: const [Color(0xFFFF9A4D), Color(0xFFE0521B)],
    build: (_) => const LockReel(),
  ),
  (
    id: 'smile',
    title: 'Drag the smile',
    line: 'A rating you give by pulling a face',
    colors: const [Color(0xFF5CCBFF), Color(0xFF1C7FD6)],
    build: (_) => const SmileReel(),
  ),
  (
    id: 'arrow',
    title: 'Shoot the sun',
    line: 'Dark mode with a bow and arrow',
    colors: const [Color(0xFF3A2A5E), Color(0xFF0D0E14)],
    build: (_) => const ArrowReel(),
  ),
  (
    id: 'eclipse',
    title: 'Eclipse switch',
    line: 'Slide the moon over the sun',
    colors: const [Color(0xFFC4652A), Color(0xFF1A1430)],
    build: (_) => const EclipseReel(),
  ),
];
