import 'dart:math' as math;

import 'config.dart';
import 'run_simulation.dart';

/// Mirshab: qahramonni ortidan quvadi.
///
/// Boshida yaqin keladi, keyin ortda qoladi. Qahramon qoqilsa yana yetib
/// oladi, urilsa tutadi. Yo'lakni qahramon izidan tanlaydi, sakrash va
/// sirpanishni esa o'zi hal qiladi: faqat oldida to'siq bo'lganda.
class Chaser {
  double gap = GameConfig.chaserStartGap;
  double sideOffset = GameConfig.chaserStartSide;

  double y = 0;
  double velocityY = 0;
  bool sliding = false;

  /// Qahramon yo'lning qaysi nuqtasida qayerda bo'lgani.
  final List<({double distance, double x})> _trail = [];

  /// Oldingi kadrda turgan masofasi: tezligi shundan topiladi.
  double? _lastDistance;

  bool get visible => gap < GameConfig.chaserHiddenGap;

  /// 0: uzoqda, 1: ortidan yetib olgan.
  double get closeness =>
      ((GameConfig.chaserFarGap - gap) /
              (GameConfig.chaserFarGap - GameConfig.chaserCloseGap))
          .clamp(0.0, 1.0);

  bool hasCaught(RunSimulation sim) =>
      sim.crashed && gap <= GameConfig.chaserCatchGap + 0.01;

  void update(RunSimulation sim, double dt) {
    final distance = sim.shownDistance;
    if (_trail.isEmpty || distance > _trail.last.distance) {
      _trail.add((distance: distance, x: sim.shownX));
      final cutoff = distance - GameConfig.chaserFarGap - 2;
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
      final cameFrom = _trailX(distance - 1.5) - sim.x;
      final direction = cameFrom.abs() > 0.2 ? cameFrom : -sim.x;
      side = direction < 0 ? -1.0 : 1.0;
    }
    if (sim.track.isUnderArch(distance - gap, margin: 2)) {
      side = side.sign * GameConfig.chaserTightSide;
    }
    final sideStep = 4.5 * dt;
    sideOffset += (side - sideOffset).clamp(-sideStep, sideStep);
    _dodge(sim, dt);
  }

  /// Oldidagi yashikdan sakraydi, gilam tagidan sirpanadi.
  void _dodge(RunSimulation sim, double dt) {
    if (dt <= 0) return;
    final here = sim.shownDistance - gap;
    final speed = math.max(0.0, (here - (_lastDistance ?? here)) / dt);
    _lastDistance = here;

    var jump = false;
    var slide = false;
    for (final obstacle in sim.track.obstacles) {
      final kind = obstacle.kind;
      if (!kind.passable) continue;
      final ahead = obstacle.start - here;
      final behind = here - obstacle.end;
      if (ahead > speed * GameConfig.chaserReaction) continue;
      // Yiqilgan qahramondan narigi to'siqqa yetib bormaydi.
      if (sim.crashed && obstacle.end > sim.distance) continue;
      final x = _pathX(sim, obstacle.start) + sideOffset;
      final reach = kind.halfWidth + GameConfig.heroHalfWidth;
      if ((x - obstacle.x).abs() >= reach) continue;
      if (kind.canJump) jump |= behind < 0;
      if (kind.canSlide) slide |= behind < speed * GameConfig.chaserRise;
    }

    if (jump && y <= 0) velocityY = GameConfig.jumpVelocity;
    if (y > 0 || velocityY > 0) {
      velocityY -= GameConfig.gravity * dt;
      // Havoda gilamga duch kelsa, tez tushadi.
      if (slide) velocityY = math.min(velocityY, -GameConfig.fastFallSpeed);
      y = math.max(0, y + velocityY * dt);
      if (y == 0) velocityY = 0;
    }
    sliding = slide && y == 0;
  }

  /// Mirshab [distance] ga yetganda yuradigan yo'l: qahramon u yerdan o'tgan
  /// bo'lsa izi, o'tmagan bo'lsa u ketayotgan yo'lak.
  double _pathX(RunSimulation sim, double distance) =>
      distance <= sim.shownDistance
      ? _trailX(distance)
      : GameConfig.laneX(sim.lane);

  /// Berilgan masofadagi iz, qo'shni nuqtalar orasida silliqlangan.
  double _trailX(double distance) {
    if (_trail.isEmpty) return 0;
    for (var i = _trail.length - 1; i > 0; i--) {
      final a = _trail[i - 1];
      final b = _trail[i];
      if (distance < a.distance) continue;
      final span = math.max(1e-6, b.distance - a.distance);
      final t = ((distance - a.distance) / span).clamp(0.0, 1.0);
      return a.x + (b.x - a.x) * t;
    }
    return _trail.first.x;
  }

  /// Mirshab hozir turgan joy, ko'chaning eni bo'yicha.
  double shownX(RunSimulation sim) =>
      _trailX(sim.shownDistance - gap) + sideOffset;
}
