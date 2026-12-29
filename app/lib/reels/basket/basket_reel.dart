import 'package:flutter/cupertino.dart';

import '../../shared/status_bar.dart';
import '../../shared/type.dart';
import 'falling_basket.dart';
import 'fruit.dart';

/// A small fruit shop. Everything you add drops into the basket.
class BasketReel extends StatefulWidget {
  const BasketReel({super.key});
  @override
  State<BasketReel> createState() => _BasketReelState();
}

class _BasketReelState extends State<BasketReel> {
  final basket = GlobalKey<FallingBasketState>();
  final picture = {for (final f in Fruit.values) f: GlobalKey()};
  final count = {for (final f in Fruit.values) f: 0};

  int get total => count.entries.fold(0, (sum, e) => sum + e.key.price * e.value);

  void _add(Fruit f) {
    setState(() => count[f] = count[f]! + 1);
    basket.currentState!.add(f, from: picture[f]!.currentContext!, radius: f.radius, child: FruitPicture(f));
  }

  void _remove(Fruit f) {
    setState(() => count[f] = count[f]! - 1);
    basket.currentState!.remove(f, to: picture[f]!.currentContext!);
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFEAF7DC),
    child: Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 84, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Fruit shop', style: title(44, _ink)),
              const SizedBox(height: 16),
              for (var i = 0; i < 4; i += 2) ...[
                Row(
                  children: [_card(Fruit.values[i]), const SizedBox(width: 12), _card(Fruit.values[i + 1])],
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 34,
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 26),
            decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(32)),
            child: Row(
              children: [
                Expanded(child: Text('Checkout', style: body(20, const Color(0xFFFFFFFF), 700))),
                TweenAnimationBuilder(
                  tween: Tween<double>(end: total.toDouble()),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => Text('₹${v.round()}', style: title(27, const Color(0xFFFFFFFF))),
                ),
              ],
            ),
          ),
        ),
        Positioned(left: 26, right: 26, bottom: 112, child: FallingBasket(key: basket, height: 156)),
        if (filming) const Align(alignment: Alignment.topCenter, child: FilmStatusBar(_ink)),
      ],
    ),
  );

  Widget _card(Fruit f) {
    final n = count[f]!;
    Widget button(IconData icon, VoidCallback tap) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: tap,
      child: SizedBox(width: 46, height: 46, child: Icon(icon, size: 21, color: const Color(0xFFFFFFFF))),
    );
    return Expanded(
      child: Container(
        height: 228,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(28)),
        child: Column(
          children: [
            SizedBox(
              height: 98,
              child: Center(
                child: SizedBox(width: f.radius * 2.15, key: picture[f], child: FruitPicture(f)),
              ),
            ),
            const SizedBox(height: 7),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(f.name1, style: body(17.5, _ink, 700)),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text('₹${f.price}', style: body(17.5, const Color(0xFF55664B), 600)),
                ),
              ],
            ),
            const Spacer(),
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              height: 46,
              decoration: BoxDecoration(
                color: n == 0 ? const Color(0xFFD9F2C2) : const Color(0xFF1F8A3B),
                borderRadius: BorderRadius.circular(23),
              ),
              child: n == 0
                  ? GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _add(f),
                      child: Center(child: Text('Add', style: body(18, const Color(0xFF125C26), 700))),
                    )
                  : Row(
                      children: [
                        button(CupertinoIcons.minus, () => _remove(f)),
                        Expanded(
                          child: Center(child: Text('$n', style: title(22, const Color(0xFFFFFFFF)))),
                        ),
                        button(CupertinoIcons.plus, () => _add(f)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

const _ink = Color(0xFF12240F);
