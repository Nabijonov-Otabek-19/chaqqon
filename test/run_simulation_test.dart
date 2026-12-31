import 'package:flutter_test/flutter_test.dart';
import 'package:subway_surf_flutter/game/config.dart';
import 'package:subway_surf_flutter/game/run_simulation.dart';
import 'package:subway_surf_flutter/game/track.dart';

const dt = 1 / 60;

/// To'siqsiz, coinsiz yo'l.
RunSimulation emptyRun() {
  final sim = RunSimulation(seed: 1);
  sim.track.obstacles.clear();
  sim.track.coins.clear();
  return sim;
}

void advance(RunSimulation sim, double seconds) {
  for (var t = 0.0; t < seconds; t += dt) {
    sim.update(dt);
  }
}

/// Xavfsiz yo'lakdan yuradigan bot.
void steer(RunSimulation sim) {
  final row = sim.track.rows.where((r) => r.end + 0.4 > sim.distance).first;
  if (sim.lane < row.safeLane) sim.moveRight();
  if (sim.lane > row.safeLane) sim.moveLeft();
  final kind = row.lanes[row.safeLane];
  final ahead = row.start - sim.distance;
  if (kind == ObstacleKind.crates &&
      ahead > 0 &&
      ahead < sim.speed * 0.27 &&
      sim.grounded) {
    sim.jump();
  }
  if (kind == ObstacleKind.carpet &&
      ahead > 0 &&
      ahead < sim.speed * 0.2 &&
      !sim.sliding) {
    sim.slide();
  }
}

void main() {
  test("yo'lak almashadi va chegaradan chiqmaydi", () {
    final sim = emptyRun();
    sim.moveLeft();
    advance(sim, 0.4);
    expect(sim.x, closeTo(-GameConfig.laneWidth, 1e-6));
    sim.moveLeft();
    advance(sim, 0.4);
    expect(sim.lane, 0);
  });

  test("sakrash kerakli balandlikka yetib, yerga qaytadi", () {
    final sim = emptyRun()..jump();
    var top = 0.0;
    for (var i = 0; i < 60; i++) {
      sim.update(dt);
      if (sim.y > top) top = sim.y;
    }
    expect(top, closeTo(GameConfig.jumpHeight, 0.1));
    expect(sim.grounded, isTrue);
    expect(
      sim.takeEvents(),
      containsAllInOrder([RunEvent.jump, RunEvent.land]),
    );
  });

  test("havoda pastga surish tez tushirib, sirpantiradi", () {
    final sim = emptyRun()..jump();
    advance(sim, 0.2);
    sim.slide();
    advance(sim, 0.15);
    expect(sim.grounded, isTrue);
    expect(sim.sliding, isTrue);
  });

  test("har bir coin faqat bir marta sanaladi", () {
    final sim = emptyRun();
    for (var i = 0; i < 5; i++) {
      sim.track.coins.add(Coin(x: 0, y: 0.75, distance: 5 + i * 1.7));
    }
    sim.track.coins.add(Coin(x: GameConfig.laneWidth, y: 0.75, distance: 8));
    advance(sim, 2);
    expect(sim.coins, 5);
    expect(sim.takeEvents().where((e) => e == RunEvent.coin), hasLength(5));
  });

  test("yashikka urilsa tugaydi, sakrasa o'tadi", () {
    Obstacle crates() =>
        Obstacle(kind: ObstacleKind.crates, lane: 1, start: 12);
    final hit = emptyRun()..track.obstacles.add(crates());
    advance(hit, 2);
    expect(hit.crashed, isTrue);

    final over = emptyRun()..track.obstacles.add(crates());
    while (over.distance < 9.5) {
      over.update(dt);
    }
    over.jump();
    advance(over, 1);
    expect(over.crashed, isFalse);
  });

  test("gilam tagidan sirpanib o'tiladi", () {
    Obstacle carpet() =>
        Obstacle(kind: ObstacleKind.carpet, lane: 1, start: 12);
    final hit = emptyRun()..track.obstacles.add(carpet());
    advance(hit, 2);
    expect(hit.crashed, isTrue);

    final under = emptyRun()..track.obstacles.add(carpet());
    while (under.distance < 10) {
      under.update(dt);
    }
    under.slide();
    advance(under, 1);
    expect(under.crashed, isFalse);
  });

  test("furgonga yonboshdan urilsa qaytadi, ikkinchisida tugaydi", () {
    final sim = emptyRun();
    sim.track.obstacles.add(
      Obstacle(kind: ObstacleKind.wagon, lane: 2, start: 2),
    );
    while (sim.distance < 3) {
      sim.update(dt);
    }
    sim.moveRight();
    advance(sim, 0.2);
    expect(sim.crashed, isFalse);
    expect(sim.lane, 1);
    expect(sim.takeEvents(), contains(RunEvent.stumble));
    sim.moveRight();
    advance(sim, 0.1);
    expect(sim.crashed, isTrue);
  });

  test(
    "har qatorda o'tiladigan yo'lak bor va u ko'pi bilan 1 yo'lak uzoqda",
    () {
      final track = TrackGenerator(seed: 5);
      TrackRow? previous;
      for (var d = 0.0; d < 8000; d += 50) {
        track.update(d);
        for (final row in track.rows) {
          if (previous != null && row.start <= previous.start) continue;
          final kind = row.lanes[row.safeLane];
          expect(kind == null || kind.passable, isTrue);
          if (previous != null) {
            expect((row.safeLane - previous.safeLane).abs(), lessThan(2));
            expect(row.start, greaterThan(previous.end));
          }
          previous = row;
        }
      }
    },
  );

  test("bot 20 xil yo'lda 3 km ni eng yuqori tezlikkacha o'tadi", () {
    for (var seed = 0; seed < 20; seed++) {
      final sim = RunSimulation(seed: seed);
      while (sim.distance < 3000 && !sim.crashed) {
        steer(sim);
        sim.update(dt);
      }
      expect(sim.crashed, isFalse, reason: 'seed $seed, ${sim.distance} m');
      expect(sim.coins, greaterThan(200), reason: 'seed $seed');
    }
  });
}
