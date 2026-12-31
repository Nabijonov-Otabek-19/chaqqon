import 'package:flutter/material.dart';

abstract final class GameColors {
  static const ink = Color(0xFF402418);
  static const teal = Color(0xFF14807E);
  static const gold = Color(0xFFFFC531);
  static const cream = Color(0xFFFFF4DF);
  static const sand = Color(0xFFF3DFBA);
}

class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: GameColors.gold,
        foregroundColor: GameColors.ink,
        minimumSize: const Size(250, 60),
        textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
      ),
      icon: Icon(icon, size: 30),
      label: Text(label),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: GameColors.ink.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(24),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        child: child,
      ),
    );
  }
}

class CoinCount extends StatelessWidget {
  const CoinCount(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.circle, color: GameColors.gold, size: 18),
        const SizedBox(width: 6),
        Text('$count'),
      ],
    );
  }
}
