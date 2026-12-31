import 'dart:math' as math;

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
  sim.track.passages.clear();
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
    // Himoya tugagach, keyingi furgonga yonboshdan urilish kechirilmaydi.
    sim.track.obstacles.add(
      Obstacle(kind: ObstacleKind.wagon, lane: 2, start: 7),
    );
    advance(sim, 0.35);
    sim.moveRight();
    advance(sim, 0.1);
    expect(sim.crashed, isTrue);
  });

  test("tez ikki marta surilsa ham kelgan yo'lagiga qaytadi", () {
    for (final wait in [0, 1, 2, 3, 6]) {
      final sim = emptyRun()..moveLeft();
      advance(sim, 0.3);
      sim.track.obstacles.add(
        Obstacle(kind: ObstacleKind.wagon, lane: 1, start: sim.distance - 0.6),
      );
      sim.moveRight();
      for (var i = 0; i < wait; i++) {
        sim.update(dt);
      }
      sim.moveRight();
      advance(sim, 0.4);
      expect(sim.crashed, isFalse, reason: 'surishlar orasi $wait kadr');
      expect(sim.lane, 0);
      expect(sim.x, closeTo(-GameConfig.laneWidth, 1e-6));
      expect(
        sim.takeEvents().where((e) => e == RunEvent.stumble),
        hasLength(1),
      );
    }
  });

  test("himoya paytida ham to'siqqa ro'para urilsa tugaydi", () {
    final sim = emptyRun();
    sim.track.obstacles.add(
      Obstacle(kind: ObstacleKind.wagon, lane: 2, start: 2),
    );
    while (sim.distance < 3) {
      sim.update(dt);
    }
    sim.moveRight();
    while (!sim.stumbling) {
      sim.update(dt);
    }
    sim.track.obstacles.add(
      Obstacle(kind: ObstacleKind.cart, lane: 1, start: sim.distance + 1),
    );
    advance(sim, 0.2);
    expect(sim.crashed, isTrue);
  });

  test("havoda urilgan qahramon yerga tushadi", () {
    final sim = emptyRun()
      ..track.obstacles.add(
        Obstacle(kind: ObstacleKind.wagon, lane: 1, start: 12),
      );
    while (sim.distance < 9) {
      sim.update(dt);
    }
    sim.jump();
    while (!sim.crashed) {
      sim.update(dt);
    }
    final (distance, height) = (sim.distance, sim.y);
    expect(height, greaterThan(1));
    advance(sim, 0.6);
    expect(sim.shownY, 0);
    expect(sim.distance, distance);
  });

  test("yashik ustiga tushgan qahramon uning ustida qoladi", () {
    final sim = emptyRun()
      ..track.obstacles.add(
        Obstacle(kind: ObstacleKind.crates, lane: 1, start: 12),
      );
    while (sim.distance < 6) {
      sim.update(dt);
    }
    sim.jump();
    while (!sim.crashed) {
      sim.update(dt);
    }
    advance(sim, 0.6);
    expect(sim.shownY, ObstacleKind.crates.top);
  });

  test("ekrandagi siljish har qanday kadr tezligida bir tekis", () {
    for (final rate in [60, 90, 120]) {
      final sim = emptyRun()..speed = GameConfig.cruiseSpeed;
      final random = math.Random(3);
      var previous = 0.0;
      for (var i = 0; i < 600; i++) {
        final frame = 1 / rate + (random.nextDouble() - 0.5) * 0.001;
        sim.track.obstacles.clear();
        sim.track.passages.clear();
        sim.update(frame);
        final moved = sim.shownDistance - previous;
        previous = sim.shownDistance;
        // Boshida chizish hisobdan bir qadam orqada qoladi.
        if (i > 2) {
          expect(moved / frame / sim.speed, closeTo(1, 0.01));
        }
      }
    }
  });

  test("ot-arava har qanday tezlikda belgilangan joyda uchrashadi", () {
    final carriage = Obstacle(kind: ObstacleKind.carriage, lane: 1, start: 100);
    expect(carriage.frontAt(0), carriage.frontAt(20));
    expect(carriage.frontAt(60), greaterThan(110));
    expect(carriage.frontAt(60), lessThan(carriage.frontAt(40)));
    expect(carriage.frontAt(100), 100);

    for (final speed in [GameConfig.startSpeed, GameConfig.maxSpeed]) {
      final sim = emptyRun()..track.obstacles.add(carriage);
      while (!sim.crashed && sim.distance < 200) {
        sim.speed = speed;
        sim.track.obstacles.removeWhere((o) => o != carriage);
        sim.track.passages.clear();
        sim.update(dt);
      }
      expect(sim.crashed, isTrue);
      expect(sim.distance, closeTo(100 - GameConfig.heroHalfDepth, 0.5));
    }
  });

  test("yurib kelayotgan ot-aravaga yonboshdan urilsa qoqiladi", () {
    final sim = emptyRun();
    sim.track.obstacles.add(
      Obstacle(kind: ObstacleKind.carriage, lane: 2, start: 10),
    );
    while (sim.distance < 11) {
      sim.update(dt);
    }
    sim.moveRight();
    advance(sim, 0.2);
    expect(sim.crashed, isFalse);
    expect(sim.lane, 1);
    expect(sim.stumbling, isTrue);
  });

  test("arava yuradigan yo'lakda boshqa to'siq ham, coin ham yo'q", () {
    for (var seed = 0; seed < 10; seed++) {
      final track = TrackGenerator(seed: seed);
      final obstacles = <Obstacle>{};
      final coins = <Coin>{};
      for (var d = 0.0; d < 2000; d += 20) {
        track.update(d);
        obstacles.addAll(track.obstacles);
        coins.addAll(track.coins);
      }
      final carriages = obstacles.where((o) => o.kind.moves);
      expect(carriages, isNotEmpty);
      for (final carriage in carriages) {
        // Arava turgan eng uzoq nuqtadan uchrashuv joyigacha.
        final far = carriage.frontAt(-1e6) + carriage.kind.length;
        for (final other in obstacles) {
          if (other == carriage || other.lane != carriage.lane) continue;
          expect(other.start < carriage.start || other.start > far, isTrue);
        }
        for (final coin in coins) {
          if (coin.x != carriage.x) continue;
          final inside = coin.distance > carriage.start && coin.distance < far;
          expect(inside, isFalse);
        }
      }
    }
  });

  test("arka ostida yo'lak almashtirsa ustunga urilib qaytadi", () {
    final sim = emptyRun()
      ..track.passages.add(Passage(kind: PassageKind.tunnel, start: 8));
    while (sim.distance < 10) {
      sim.update(dt);
    }
    // Ikki marta tez surilsa ham o'z yo'lagiga qaytadi.
    sim
      ..moveLeft()
      ..moveRight()
      ..moveRight();
    advance(sim, 0.4);
    expect(sim.crashed, isFalse);
    expect(sim.lane, 1);
    expect(sim.x, closeTo(0, 1e-6));
    expect(sim.takeEvents(), contains(RunEvent.stumble));
    advance(sim, 0.1);
    sim.moveLeft();
    advance(sim, 0.2);
    expect(sim.crashed, isTrue);
  });

  test("arkadan sakrab va sirpanib bemalol o'tiladi", () {
    for (final lane in [0, 1, 2]) {
      final sim = emptyRun()
        ..track.passages.add(Passage(kind: PassageKind.gate, start: 12));
      if (lane == 0) sim.moveLeft();
      if (lane == 2) sim.moveRight();
      while (sim.distance < 10) {
        sim.update(dt);
      }
      lane == 1 ? sim.slide() : sim.jump();
      advance(sim, 1);
      expect(sim.crashed, isFalse);
      expect(sim.stumbling, isFalse);
    }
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

  test("2 km dan keyin ham yo'l asta qiyinlashadi", () {
    double rowsPerSecond(double from, double to) {
      var rows = 0;
      for (var seed = 0; seed < 10; seed++) {
        final track = TrackGenerator(seed: seed);
        final starts = <double>{};
        for (var d = 0.0; d < to; d += 40) {
          track.update(d);
          starts.addAll(track.rows.map((r) => r.start));
        }
        rows += starts.where((s) => s >= from && s < to).length;
      }
      return rows / (to - from) * TrackGenerator.speedAt((from + to) / 2);
    }

    expect(TrackGenerator.speedAt(2000), lessThan(GameConfig.cruiseSpeed));
    expect(TrackGenerator.speedAt(5000), greaterThan(26));
    expect(TrackGenerator.speedAt(9000), GameConfig.maxSpeed);
    expect(rowsPerSecond(8000, 10000), greaterThan(rowsPerSecond(2000, 4000)));
  });

  test("yo'l taxmin qilgan tezlik haqiqiy tezlikka teng", () {
    final sim = emptyRun();
    for (final goal in [500.0, 2500.0, 6000.0]) {
      while (sim.distance < goal) {
        sim.track.obstacles.clear();
        sim.track.passages.clear();
        sim.update(dt);
      }
      expect(TrackGenerator.speedAt(goal), closeTo(sim.speed, 0.05));
    }
  });

  test("bot 20 xil yo'lda 10 km ni eng yuqori tezlikkacha o'tadi", () {
    for (var seed = 0; seed < 20; seed++) {
      final sim = RunSimulation(seed: seed);
      while (sim.distance < 10000 && !sim.crashed) {
        steer(sim);
        sim.update(dt);
      }
      expect(sim.crashed, isFalse, reason: 'seed $seed, ${sim.distance} m');
      expect(sim.stumbling, isFalse, reason: 'seed $seed');
      expect(sim.coins, greaterThan(200), reason: 'seed $seed');
    }
  });
}
