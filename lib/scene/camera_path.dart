import 'dart:math' as math;

import 'package:vector_math/vector_math.dart' as vm;

import '../game/track.dart';

/// Kamera yo'li: introda qahramonning old tomonida, yugurishda orqasida.
///
/// O'tish paytida kamera ko'cha ichida qoladi, rasta va ustunlarga kirmaydi,
/// qahramon esa kadrdan chiqmaydi (`test/camera_path_test.dart`).
abstract final class CameraPath {
  /// O'tish o'rtasida kamera yon tomonga qancha qo'shimcha siljiydi.
  static const double _swing = 1.2;

  /// Arka ostida kamera qahramondan shuncha orqada va shuncha balandda.
  static const double _archRadius = 5.4;
  static const double _archHeight = 3.2;

  /// Kamera arka ostiga qanchalik tushgan: 0 odatdagi joyida, 1 pastda.
  ///
  /// Kamera ravoqqa kirishidan oldin pastga tushib bo'ladi va undan chiqib
  /// ketgandan keyin ko'tariladi.
  static double archBlend(double distance, Iterable<Passage> passages) {
    double smooth(double t) {
      final v = t.clamp(0.0, 1.0);
      return v * v * (3 - 2 * v);
    }

    var blend = 0.0;
    for (final p in passages) {
      final enter = smooth((distance - p.start + 9) / 13.5);
      final leave = smooth((distance - p.end - _archRadius - 0.6) / 7.5);
      blend = math.max(blend, enter * (1 - leave));
    }
    return blend;
  }

  /// [run]: 0 intro, 1 yugurish. [select]: tanlash oynasi. [chase]: mirshab
  /// yaqinligi. [city]: shahar tanlash oynasi, ko'cha uning ustida ko'rinadi.
  /// [arch]: arka ostidami ([archBlend]).
  /// Natija qahramon turgan nuqtaga nisbatan.
  static ({vm.Vector3 position, vm.Vector3 target}) at({
    required double run,
    double select = 0,
    double chase = 0,
    double city = 0,
    double arch = 0,
  }) {
    final s = select * (1 - run);
    final c = chase * run;
    final startAngle = math.pi * (0.86 - 0.05 * s);
    final angle = startAngle * (1 - run);
    final radius = 3.7 + run * 2.3 + s * 0.7 + c * 1.1;
    // To'liq aylana bo'ylab yurilsa, kamera rastalar ichidan o'tib ketadi.
    final side =
        math.sin(startAngle) * (3.7 + s * 0.7) * (1 - run) +
        4 * run * (1 - run) * _swing;
    final a = arch * run;
    double lower(double from, double to) => from + (to - from) * a;
    return (
      position: vm.Vector3(
        side,
        lower(1.75 + run * 2.35 - s * 0.45 + c * 0.75, _archHeight),
        lower(math.cos(angle) * radius, _archRadius),
      ),
      // Nigoh oldinga faqat kamera orqaga o'tgandan keyin ko'chadi.
      target: vm.Vector3(
        // Introda aravaga ham joy qoladi.
        -0.14 * (1 - run) * (1 - s),
        1.0 + 0.25 * run - s * 0.85 - 2.6 * city * run,
        -5.5 * run * run * run,
      ),
    );
  }
}
