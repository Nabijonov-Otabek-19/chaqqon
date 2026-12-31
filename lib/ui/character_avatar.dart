import 'package:flutter/material.dart';

import '../game/character.dart';

/// Kartalardagi qahramon yuzi, kodda chizilgan.
class CharacterAvatar extends StatelessWidget {
  const CharacterAvatar({required this.kind, required this.size, super.key});

  final CharacterKind kind;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _FacePainter(kind));
}

/// 100 x 100 birlikli maydonda chizadi.
class _FacePainter extends CustomPainter {
  const _FacePainter(this.kind);

  static const _dark = Color(0xFF2A211F);
  static const _cream = Color(0xFFFFEBCB);

  final CharacterKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    void oval(double x, double y, double w, double h, Color color) =>
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: w, height: h),
          Paint()..color = color,
        );
    void shape(List<Offset> points, Color color) => canvas.drawPath(
      Path()..addPolygon(points, true),
      Paint()..color = color,
    );
    void both(void Function(double side) draw) {
      draw(-1);
      draw(1);
    }

    void doppi(Color base, Color pattern) {
      shape(const [
        Offset(32, 42),
        Offset(36, 26),
        Offset(64, 26),
        Offset(68, 42),
      ], base);
      for (final x in [41.0, 50.0, 59.0]) {
        oval(x, 35, 5, 6, pattern);
      }
    }

    void eyes(double y) => both((side) {
      oval(50 + side * 14, y, 10, 13, _dark);
      oval(50 + side * 14 + 2, y - 3, 3.5, 3.5, Colors.white);
    });

    switch (kind) {
      case CharacterKind.chaqqon:
        const fur = Color(0xFFD9A066);
        both((side) {
          oval(50 + side * 25, 24, 19, 46, fur);
          oval(50 + side * 25, 25, 11, 34, const Color(0xFFF0A090));
        });
        oval(50, 62, 62, 56, fur);
        oval(50, 76, 30, 22, _cream);
        eyes(58);
        oval(50, 70, 9, 7, _dark);
        doppi(_dark, Colors.white);
      case CharacterKind.zarina:
        const fur = Color(0xFFE07B39);
        both((side) {
          shape([
            Offset(50 + side * 10, 38),
            Offset(50 + side * 30, 8),
            Offset(50 + side * 36, 46),
          ], fur);
          shape([
            Offset(50 + side * 19, 36),
            Offset(50 + side * 29, 18),
            Offset(50 + side * 31, 40),
          ], _cream);
        });
        oval(50, 62, 66, 52, fur);
        both((side) => oval(50 + side * 17, 73, 28, 22, _cream));
        oval(50, 78, 20, 24, _cream);
        eyes(60);
        oval(50, 74, 9, 7, _dark);
        doppi(const Color(0xFFB3124F), const Color(0xFFFFC93C));
      case CharacterKind.toshvoy:
        const skin = Color(0xFF8FA653);
        oval(50, 58, 92, 78, const Color(0xFFF2B233));
        oval(50, 56, 82, 70, const Color(0xFF17A2A8));
        oval(50, 62, 58, 56, skin);
        shape(const [
          Offset(34, 78),
          Offset(66, 78),
          Offset(50, 99),
        ], Colors.white);
        oval(50, 76, 36, 18, skin);
        eyes(60);
        both((side) {
          oval(50 + side * 14, 49, 17, 5, Colors.white);
          oval(50 + side * 5, 73, 3, 3, const Color(0xFF66803A));
        });
        doppi(const Color(0xFF1E6B4A), Colors.white);
    }
  }

  @override
  bool shouldRepaint(_FacePainter oldDelegate) => oldDelegate.kind != kind;
}
