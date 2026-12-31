import 'dart:math' as math;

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

  double pathX() => chaser.shownX(sim) - chaser.sideOffset;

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
    expect(pathX(), closeTo(0, 1e-6));
    advance(0.5);
    expect(pathX(), closeTo(-GameConfig.laneWidth, 1e-6));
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

  test("sakrab urilgan qahramonni tutganda havoda qolmaydi", () {
    advance(8);
    sim.track.obstacles.add(
      Obstacle(kind: ObstacleKind.wagon, lane: 1, start: sim.distance + 4),
    );
    advance(0.05);
    sim.jump();
    while (!sim.crashed) {
      sim.update(dt);
      chaser.update(sim, dt);
    }
    for (var i = 0; i < 90; i++) {
      sim.update(dt);
      chaser.update(sim, dt);
    }
    expect(chaser.hasCaught(sim), isTrue);
    expect(chaser.y, 0);
  });

  /// Yurib ko'radi: mirshabning eng baland nuqtasi va sirpangan-sirpanmagani.
  ({double top, bool slid}) watch(double seconds) {
    var top = 0.0;
    var slid = false;
    for (var t = 0.0; t < seconds; t += dt) {
      sim.update(dt);
      sim.track.obstacles.removeWhere((o) => o.start > 30);
      chaser.update(sim, dt);
      top = math.max(top, chaser.y);
      slid |= chaser.sliding;
    }
    return (top: top, slid: slid);
  }

  test("bo'sh yo'lda qahramonning sakrashi va sirpanishini takrorlamaydi", () {
    advance(1);
    sim.jump();
    expect(watch(0.9), (top: 0.0, slid: false));
    sim.slide();
    expect(watch(0.9), (top: 0.0, slid: false));
  });

  test("qo'shni yo'lakdagi to'siqqa e'tibor bermaydi", () {
    advance(1);
    for (final lane in [0, 2]) {
      sim.track.obstacles.addAll([
        Obstacle(kind: ObstacleKind.crates, lane: lane, start: 16),
        Obstacle(kind: ObstacleKind.carpet, lane: lane, start: 22),
      ]);
    }
    expect(watch(1.6), (top: 0.0, slid: false));
  });

  // Har xil tezlik, kadr va masofada to'siq ichidan o'tib ketmasligi kerak.
  for (final speed in [11.0, 17.0, 24.0, 30.0]) {
    for (final frame in [1 / 30, 1 / 60, 1 / 120]) {
      test("to'siqqa tegmaydi: $speed m/s, ${(1 / frame).round()} kadr", () {
        sim.speed = speed;
        // Kirish vaqti: mirshab yaqin yuradi.
        final crates = Obstacle(
          kind: ObstacleKind.crates,
          lane: 1,
          start: speed * 1.4,
        );
        final carpet = Obstacle(
          kind: ObstacleKind.carpet,
          lane: 1,
          start: speed * 2.4,
        );
        sim.track.obstacles.addAll([crates, carpet]);
        var slid = false;
        while (sim.time < 2.9) {
          // Qahramon to'siqdan 0.25 s oldin harakat qiladi.
          if ((crates.start - sim.distance - speed * 0.25).abs() < 0.6) {
            sim.jump();
          }
          if ((carpet.start - sim.distance - speed * 0.25).abs() < 0.6) {
            sim.slide();
          }
          sim.update(frame);
          sim.track.obstacles.removeWhere((o) => o != crates && o != carpet);
          chaser.update(sim, frame);
          final at = sim.shownDistance - chaser.gap;
          if (at > crates.start && at < crates.end) {
            expect(chaser.y, greaterThan(crates.kind.top));
          }
          if (at > carpet.start && at < carpet.end) {
            expect(chaser.sliding, isTrue);
            slid = true;
          }
        }
        expect(sim.crashed, isFalse);
        expect(slid || speed * frame > carpet.kind.length, isTrue);
        expect(chaser.y, 0);
        expect(chaser.sliding, isFalse);
      });
    }
  }
}
