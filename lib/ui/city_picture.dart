import 'package:flutter/material.dart';

import '../game/city.dart';

/// Kartadagi shahar manzarasi, kodda chizilgan.
class CityPicture extends StatelessWidget {
  const CityPicture({required this.kind, required this.size, super.key});

  final CityKind kind;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * 0.22),
    child: CustomPaint(size: Size.square(size), painter: _CityPainter(kind)),
  );
}

/// 100 x 100 birlikli maydonda chizadi.
class _CityPainter extends CustomPainter {
  const _CityPainter(this.kind);

  final CityKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    void box(double x, double y, double w, double h, Color color) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
    void dot(double x, double y, double r, Color color) =>
        canvas.drawCircle(Offset(x, y), r, Paint()..color = color);
    void shape(List<Offset> points, Color color) => canvas.drawPath(
      Path()..addPolygon(points, true),
      Paint()..color = color,
    );

    const teal = Color(0xFF17A2A8);
    const white = Color(0xFFFFFFFF);
    const pink = Color(0xFFF79CBE);
    final (sky, wall, ground, road) = switch (kind) {
      CityKind.karvon => (
        const Color(0xFFFFD79A),
        const Color(0xFFD8A56C),
        const Color(0xFFE3BE88),
        const Color(0xFFF3D9A8),
      ),
      CityKind.qorli => (
        const Color(0xFFA9C4E4),
        const Color(0xFFC99B6B),
        const Color(0xFFF1F6FD),
        const Color(0xFFD5E2F2),
      ),
      CityKind.gulobod => (
        const Color(0xFF8FD3F4),
        const Color(0xFFFBF3E0),
        const Color(0xFF6FAE3E),
        const Color(0xFFC79F6E),
      ),
    };
    final snowy = kind == CityKind.qorli;
    final green = kind == CityKind.gulobod;

    box(0, 0, 100, 100, sky);
    if (!snowy) dot(80, 20, 9, const Color(0xFFFFF1B8));
    // Gumbazli bino.
    box(28, 44, 44, 30, wall);
    canvas.drawPath(
      Path()
        ..moveTo(33, 44)
        ..cubicTo(26, 26, 44, 24, 50, 11)
        ..cubicTo(56, 24, 74, 26, 67, 44)
        ..close(),
      Paint()..color = teal,
    );
    canvas.drawPath(
      Path()
        ..moveTo(42, 74)
        ..lineTo(42, 59)
        ..quadraticBezierTo(50, 47, 58, 59)
        ..lineTo(58, 74)
        ..close(),
      Paint()
        ..color = snowy ? const Color(0xFFFFB347) : const Color(0xFF1F57A8),
    );
    // Yon uylar.
    box(0, 54, 24, 22, wall);
    box(76, 54, 24, 22, wall);
    final roof = green ? const Color(0xFFB9593B) : const Color(0xFFC4683F);
    if (green) {
      shape(const [Offset(-3, 54), Offset(11, 43), Offset(27, 54)], roof);
      shape(const [Offset(73, 54), Offset(89, 43), Offset(103, 54)], roof);
    } else {
      box(0, 51, 25, 4, roof);
      box(75, 51, 25, 4, roof);
    }

    box(0, 74, 100, 26, ground);
    shape(const [
      Offset(43, 74),
      Offset(57, 74),
      Offset(80, 100),
      Offset(20, 100),
    ], road);

    if (snowy) {
      canvas.drawPath(
        Path()
          ..moveTo(36, 31)
          ..quadraticBezierTo(46, 22, 50, 11)
          ..quadraticBezierTo(54, 22, 64, 31)
          ..quadraticBezierTo(50, 26, 36, 31)
          ..close(),
        Paint()..color = white,
      );
      for (final x in const [0.0, 75.0]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 1, 47, 27, 6),
            const Radius.circular(3),
          ),
          Paint()..color = white,
        );
      }
      for (final (x, y) in const [
        (12.0, 14.0),
        (28.0, 30.0),
        (24.0, 8.0),
        (72.0, 12.0),
        (88.0, 26.0),
        (80.0, 40.0),
        (10.0, 38.0),
        (34.0, 66.0),
        (68.0, 62.0),
        (90.0, 66.0),
      ]) {
        dot(x, y, 2.2, white);
      }
    }
    if (green) {
      for (final (x, color) in const [(13.0, pink), (87.0, white)]) {
        box(x - 1.5, 62, 3, 18, const Color(0xFF6A4A36));
        dot(x - 6, 60, 8, color);
        dot(x + 6, 60, 8, color);
        dot(x, 53, 9, color);
      }
      for (final (x, y, color) in const [
        (8.0, 90.0, Color(0xFFE23A33)),
        (20.0, 84.0, Color(0xFFFFCF3A)),
        (92.0, 90.0, Color(0xFFE23A33)),
        (80.0, 84.0, Color(0xFFFFCF3A)),
      ]) {
        dot(x, y, 2.6, color);
      }
    }
  }

  @override
  bool shouldRepaint(_CityPainter oldDelegate) => oldDelegate.kind != kind;
}
