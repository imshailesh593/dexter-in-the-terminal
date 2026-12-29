import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The dial's state: how loud it is, and where the beat has got to.
class MercuryDial extends ChangeNotifier {
  MercuryDial(TickerProvider vsync, {this.bpm = 120}) {
    _ticker = vsync.createTicker(_tick)..start();
  }

  late final Ticker _ticker;
  final double bpm;

  double time = 0;
  double beat = 0; // with a real player, set this from its position: seconds * bpm / 60
  double target = .24; // where the finger asks for
  double volume = .24; // where the liquid has got to: heavy, so it arrives a little late
  double _speed = 0;
  double kick = 0;

  Offset centre = Offset.zero;
  double? _angle; // the finger's last angle on the dial

  static const _start = -pi * .75, sweep = pi * 1.5; // front left, over the back, to front right

  bool grab(Offset at) {
    final spot = _onTable(at);
    if ((spot.distance - 1.98).abs() > .75) return false;
    _angle = atan2(spot.dx, spot.dy);
    HapticFeedback.selectionClick();
    return true;
  }

  void turn(Offset at) {
    if (_angle == null) return;
    final spot = _onTable(at), now = atan2(spot.dx, spot.dy);
    final moved = (now - _angle! + pi) % (2 * pi) - pi; // the short way round
    _angle = now;
    final before = (target * 20).floor();
    target = (target + moved / sweep).clamp(0.0, 1.0);
    if ((target * 20).floor() != before) HapticFeedback.selectionClick();
  }

  void release() => _angle = null;

  // The shader's camera, so a finger on glass and a point on the table are the same place.
  static const _eye = 6.4, _back = 8.6, _zoom = 2.18, _look = .35;
  static final _len = sqrt(pow(_eye - _look, 2) + _back * _back);
  static final _down = (_eye - _look) / _len, _ahead = _back / _len;

  Offset _onTable(Offset at) {
    final p = (at - centre) / 440;
    final y = -_down * _zoom - p.dy * _ahead, z = _ahead * _zoom - p.dy * _down;
    final t = (.19 - _eye) / y;
    return Offset(p.dx * t, z * t - _back);
  }

  /// The place on screen for a volume between 0 and 1.
  Offset placeOf(double v) {
    final a = _start + sweep * v, x = sin(a) * 1.98, y = .19 - _eye, z = cos(a) * 1.98 + _back;
    final deep = -y * _down + z * _ahead, high = y * _ahead + z * _down;
    return centre + Offset(x, -high) * (_zoom / deep * 440);
  }

  Duration _last = Duration.zero;
  void _tick(Duration now) {
    final dt = min(.033, (now - _last).inMicroseconds / 1e6);
    _last = now;
    time += dt;
    final before = beat.floor();
    beat += dt * bpm / 60;
    if (beat.floor() != before && _angle != null && volume > .1) HapticFeedback.lightImpact();
    kick = exp(-4.2 * (beat % 1)) * volume;
    for (var i = 0; i < 3; i++) {
      _speed += ((target - volume) * 260 - _speed * 26) * dt / 3;
      volume += _speed * dt / 3;
    }
    volume = volume.clamp(0, 1);
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
