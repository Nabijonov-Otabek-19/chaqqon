import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

/// Yugurish paytidagi hisob: coinlar va masofa.
class Hud extends PositionComponent {
  static double topInset = 0;

  static const _shadow = [Shadow(color: Color(0x99000000), blurRadius: 6)];

  final TextPainter _coins = TextPainter(textDirection: TextDirection.ltr);
  final TextPainter _distance = TextPainter(textDirection: TextDirection.ltr);
  final Paint _panel = Paint()..color = const Color(0xB3402418);
  final Paint _coinRim = Paint()..color = const Color(0xFFE08A12);
  final Paint _coinFace = Paint()..color = const Color(0xFFFFCB3D);

  bool _visible = false;
  double _pulse = 0;
  int _shownCoins = -1;
  String _shownDistance = '';

  void pulse() => _pulse = 1;

  void show({
    required bool visible,
    required int coins,
    required String distance,
  }) {
    _visible = visible;
    if (coins != _shownCoins) {
      _shownCoins = coins;
      _coins
        ..text = TextSpan(
          text: '$coins',
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        )
        ..layout();
    }
    if (distance != _shownDistance) {
      _shownDistance = distance;
      _distance
        ..text = TextSpan(
          text: distance,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 30,
            fontWeight: FontWeight.w900,
            shadows: _shadow,
          ),
        )
        ..layout();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _pulse = math.max(0, _pulse - dt * 5);
  }

  @override
  void render(Canvas canvas) {
    if (!_visible) return;
    final top = topInset + 12;
    final width = 58 + _coins.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(16, top, width, 44),
        const Radius.circular(22),
      ),
      _panel,
    );
    final center = Offset(38, top + 22);
    final radius = 14 * (1 + _pulse * 0.28);
    canvas
      ..drawCircle(center, radius, _coinRim)
      ..drawCircle(center, radius * 0.78, _coinFace)
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(math.pi / 4)
      ..drawRect(
        Rect.fromCircle(center: Offset.zero, radius: radius * 0.32),
        _coinRim,
      )
      ..restore();
    _coins.paint(canvas, Offset(59, top + 22 - _coins.height / 2));
    _distance.paint(canvas, Offset(18, top + 52));
  }
}
