import 'package:flutter_test/flutter_test.dart';
import 'package:subway_surf_flutter/game/chaser.dart';
import 'package:subway_surf_flutter/game/config.dart';
import 'package:subway_surf_flutter/game/run_simulation.dart';
import 'package:subway_surf_flutter/game/track.dart';

const dt = 1 / 60;

void main() {
  late RunSimulation sim;
  late Chaser chaser;

  setUp(() {
    sim = RunSimulation(seed: 1);
    sim.track.obstacles.clear();
    chaser = Chaser();
  });

  void advance(double seconds) {
    for (var t = 0.0; t < seconds; t += dt) {
      sim.update(dt);
      sim.track.obstacles.removeWhere((o) => o.start > 30);
      chaser.update(sim, dt);
    }
  }

  test("boshida yaqinlashadi, keyin ortda qoladi", () {
    expect(chaser.visible, isTrue);
    advance(1.5);
    expect(chaser.gap, closeTo(GameConfig.chaserCloseGap, 1e-6));
    advance(5);
    expect(chaser.gap, closeTo(GameConfig.chaserFarGap, 1e-6));
    expect(chaser.visible, isFalse);
  });

  test("qahramon qoqilsa yana yetib oladi", () {
    advance(1);
    sim.track.obstacles.add(
      Obstacle(kind: ObstacleKind.wagon, lane: 2, start: sim.distance - 0.5),
    );
    sim.moveRight();
    advance(0.3);
    expect(sim.stumbling, isTrue);
    advance(2.9);
    expect(sim.time, greaterThan(GameConfig.chaserIntroTime));
    expect(chaser.gap, closeTo(GameConfig.chaserCloseGap, 1e-6));
  });

  test("qahramon izidan yuradi", () {
    advance(1.5);
    sim.moveLeft();
    advance(0.1);
    expect(sim.x, lessThan(-1));
    expect(chaser.position(sim).x, closeTo(0, 1e-6));
    advance(0.5);
    expect(chaser.position(sim).x, closeTo(-GameConfig.laneWidth, 1e-6));
  });

  test("qahramon urilsa bir soniyada tutadi", () {
    advance(8);
    sim.track.obstacles.add(
      Obstacle(kind: ObstacleKind.cart, lane: 1, start: sim.distance + 1),
    );
    while (!sim.crashed) {
      sim.update(dt);
      chaser.update(sim, dt);
    }
    expect(chaser.hasCaught(sim), isFalse);
    for (var i = 0; i < 60; i++) {
      chaser.update(sim, dt);
    }
    expect(chaser.hasCaught(sim), isTrue);
  });
}
