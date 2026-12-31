import 'dart:math' as math;

import 'config.dart';
import 'run_simulation.dart';

/// Yo'lning bir nuqtasida qahramon qanday holatda bo'lgani.
class TrailPoint {
  const TrailPoint({
    required this.distance,
    required this.x,
    required this.y,
    required this.velocityY,
    required this.sliding,
  });

  final double distance;
  final double x;
  final double y;
  final double velocityY;
  final bool sliding;
}

/// Mirshab: qahramonni ortidan quvadi.
///
/// Boshida yaqin keladi, keyin ortda qoladi. Qahramon qoqilsa yana yetib
/// oladi, urilsa tutadi. U qahramon izidan yuradi, shuning uchun to'siqlar
/// ichidan o'tib ketmaydi.
class Chaser {
  double gap = GameConfig.chaserStartGap;
  double sideOffset = GameConfig.chaserStartSide;

  final List<TrailPoint> _trail = [];

  bool get visible => gap < GameConfig.chaserHiddenGap;

  /// 0: uzoqda, 1: ortidan yetib olgan.
  double get closeness =>
      ((GameConfig.chaserFarGap - gap) /
              (GameConfig.chaserFarGap - GameConfig.chaserCloseGap))
          .clamp(0.0, 1.0);

  bool hasCaught(RunSimulation sim) =>
      sim.crashed && gap <= GameConfig.chaserCatchGap + 0.01;

  void update(RunSimulation sim, double dt) {
    if (_trail.isEmpty || sim.distance > _trail.last.distance) {
      _trail.add(
        TrailPoint(
          distance: sim.distance,
          x: sim.x,
          y: sim.y,
          velocityY: sim.velocityY,
          sliding: sim.sliding,
        ),
      );
      final cutoff = sim.distance - GameConfig.chaserFarGap - 2;
      while (_trail.length > 2 && _trail[1].distance < cutoff) {
        _trail.removeAt(0);
      }
    }

    final chasing = sim.stumbling || sim.time < GameConfig.chaserIntroTime;
    final (target, rate) = sim.crashed
        ? (GameConfig.chaserCatchGap, 13.0)
        : chasing
        ? (GameConfig.chaserCloseGap, 5.5)
        : (GameConfig.chaserFarGap, 2.0);
    gap += (target - gap).clamp(-rate * dt, rate * dt);

    // Tutganda yiqilgan qahramonning yonida, o'zi kelgan tomonda to'xtaydi.
    var side = GameConfig.chaserSide;
    if (sim.crashed) {
      final cameFrom = trailAt(sim.distance - 1.5).x - sim.x;
      final direction = cameFrom.abs() > 0.2 ? cameFrom : -sim.x;
      side = direction < 0 ? -1.0 : 1.0;
    }
    final sideStep = 4.5 * dt;
    sideOffset += (side - sideOffset).clamp(-sideStep, sideStep);
  }

  /// Berilgan masofadagi iz, qo'shni nuqtalar orasida silliqlangan.
  TrailPoint trailAt(double distance) {
    if (_trail.isEmpty) {
      return TrailPoint(
        distance: distance,
        x: 0,
        y: 0,
        velocityY: 0,
        sliding: false,
      );
    }
    if (distance <= _trail.first.distance) return _trail.first;
    for (var i = _trail.length - 1; i > 0; i--) {
      final a = _trail[i - 1];
      final b = _trail[i];
      if (distance < a.distance) continue;
      final span = math.max(1e-6, b.distance - a.distance);
      final t = ((distance - a.distance) / span).clamp(0.0, 1.0);
      return TrailPoint(
        distance: distance,
        x: a.x + (b.x - a.x) * t,
        y: a.y + (b.y - a.y) * t,
        velocityY: b.velocityY,
        sliding: b.sliding,
      );
    }
    return _trail.first;
  }

  /// Mirshab hozir turgan nuqta.
  TrailPoint position(RunSimulation sim) => trailAt(sim.distance - gap);
}
