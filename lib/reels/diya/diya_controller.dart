import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class Puff {
  Puff(this.pos, this.vel, this.life, {this.spark = false}) : max = life;
  Offset pos, vel;
  double life;
  final double max;
  final bool spark;
}

/// One lamp, one match, and everything that happens when they meet.
class DiyaController extends ChangeNotifier {
  DiyaController(TickerProvider vsync) {
    _ticker = vsync.createTicker(_tick)..start();
  }

  late final Ticker _ticker;
  final _rng = Random(4);
  double time = 0;

  Offset wick = Offset.zero; // where the lamp waits to be lit
  Offset home = Offset.zero; // where the match rests
  Offset tip = Offset.zero;
  Offset _tipVel = Offset.zero, _finger = Offset.zero, _grip = Offset.zero;
  bool holding = false;

  bool lit = false;
  double flame = 0, match = 0; // how alive each flame is
  double lean = 0, matchLean = 0;
  double sinceLit = 99, sinceOut = 99;
  double reveal = 0; // 0 day, 1 night
  final puffs = <Puff>[];

  void place(Offset wickAt, Offset matchAt) {
    if (wickAt == wick) return;
    wick = wickAt;
    home = matchAt;
    if (!holding) tip = home;
  }

  void grab(Offset at) {
    holding = true;
    _grip = tip - at; // held where you touched it, so your finger never hides the flame
    _finger = tip;
    HapticFeedback.selectionClick();
  }

  void drag(Offset at) => _finger = at + _grip;

  void drop() {
    holding = false;
    _smoke(tip, 5);
  }

  void _light() {
    lit = true;
    sinceLit = 0;
    HapticFeedback.heavyImpact();
    for (var i = 0; i < 26; i++) {
      final a = -pi / 2 + (_rng.nextDouble() - .5) * 2.6;
      puffs.add(
        Puff(
          wick,
          Offset(cos(a), sin(a)) * (60 + _rng.nextDouble() * 190),
          .5 + _rng.nextDouble() * .6,
          spark: true,
        ),
      );
    }
  }

  void blowOut() {
    if (!lit || sinceLit < 4.2) return;
    lit = false;
    sinceOut = 0;
    HapticFeedback.mediumImpact();
    _smoke(wick, 16);
  }

  void _smoke(Offset at, int n) {
    for (var i = 0; i < n; i++) {
      puffs.add(
        Puff(
          at + Offset((_rng.nextDouble() - .5) * 6, -i * 2.0),
          Offset((_rng.nextDouble() - .5) * 14, -26 - _rng.nextDouble() * 34),
          1.1 + _rng.nextDouble(),
        ),
      );
    }
  }

  Duration _last = Duration.zero;
  void _tick(Duration now) {
    final dt = min(.033, (now - _last).inMicroseconds / 1e6);
    _last = now;
    time += dt;
    sinceLit += dt;
    sinceOut += dt;

    // the match follows the finger like something held, not something glued
    final to = holding ? _finger : home;
    final k = holding ? 520.0 : 150.0, c = holding ? 36.0 : 19.0;
    for (var i = 0; i < 3; i++) {
      _tipVel += ((to - tip) * k - _tipVel * c) * (dt / 3);
      tip += _tipVel * (dt / 3);
    }
    final away = holding && (tip - home).distance > 14;
    if (away && match < .02) {
      for (var i = 0; i < 12; i++) {
        final a = _rng.nextDouble() * pi * 2;
        puffs.add(
          Puff(
            tip,
            Offset(cos(a), sin(a)) * (40 + _rng.nextDouble() * 130),
            .25 + _rng.nextDouble() * .35,
            spark: true,
          ),
        );
      }
      HapticFeedback.lightImpact();
    }
    match += ((away ? 1 : 0) - match) * (1 - exp(-dt * (away ? 9 : 12)));
    matchLean += ((-_tipVel.dx / 620).clamp(-.75, .75) - matchLean) * (1 - exp(-dt * 11));

    if (!lit && sinceOut > .9 && match > .6 && (tip - wick).distance < 20) _light();

    flame += ((lit ? 1 : 0) - flame) * (1 - exp(-dt * (lit ? 5 : 14)));
    lean += ((sin(time * .9) * .07 + _tipVel.dx / 5200) - lean) * (1 - exp(-dt * 6));
    final target = lit
        ? Curves.easeInOutCubic.transform(((sinceLit - .12) / 1.35).clamp(0, 1))
        : 1 - Curves.easeInOutCubic.transform((sinceOut / .95).clamp(0, 1));
    reveal = target;

    for (final p in puffs) {
      p.life -= dt;
      p.vel = p.spark
          ? p.vel * (1 - 2.4 * dt) + Offset(0, 210 * dt)
          : p.vel * (1 - .7 * dt) + Offset(sin(time * 3 + p.max * 9) * 26 * dt, 0);
      p.pos += p.vel * dt;
    }
    puffs.removeWhere((p) => p.life <= 0);
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
