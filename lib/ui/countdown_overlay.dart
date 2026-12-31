import 'package:flutter/material.dart';

import '../flame/runner_game.dart';
import 'widgets.dart';

/// Pauzadan keyingi sanoq: o'yinchi yo'lga qarab olishga ulguradi.
class CountdownOverlay extends StatelessWidget {
  const CountdownOverlay({required this.game, super.key});

  final RunnerGame game;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        // Qahramon va yo'l ochiq qoladi.
        alignment: const Alignment(0, -0.45),
        child: ValueListenableBuilder(
          valueListenable: game.countdown,
          builder: (_, count, _) => TweenAnimationBuilder<double>(
            key: ValueKey(count),
            tween: Tween(begin: 1.5, end: 1),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Text(
              '$count',
              style: const TextStyle(
                color: GameColors.gold,
                fontSize: 130,
                height: 1,
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: Color(0xCC000000), blurRadius: 18)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
