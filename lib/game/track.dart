import 'dart:math' as math;

import 'config.dart';

/// Yo'ldagi to'siq turlari.
enum ObstacleKind {
  /// Tarvuz yashiklari: ustidan sakraladi.
  crates(bottom: 0, top: 0.95, halfWidth: 0.85, length: 0.9),

  /// Arqonga osilgan gilam: tagidan sirpanib o'tiladi.
  carpet(bottom: 0.92, top: 2.7, halfWidth: 0.95, length: 0.35),

  /// Pichan ortilgan arava: faqat chetlab o'tiladi.
  cart(bottom: 0, top: 2.6, halfWidth: 0.85, length: 2.6),

  /// Karvon furgoni: uzun, faqat chetlab o'tiladi.
  wagon(bottom: 0, top: 3.1, halfWidth: 0.88, length: 6.5);

  const ObstacleKind({
    required this.bottom,
    required this.top,
    required this.halfWidth,
    required this.length,
  });

  final double bottom;
  final double top;
  final double halfWidth;
  final double length;

  bool get canJump => this == crates;
  bool get canSlide => this == carpet;
  bool get passable => canJump || canSlide;
}

class Obstacle {
  Obstacle({required this.kind, required this.lane, required this.start});

  final ObstacleKind kind;
  final int lane;

  /// Boshlanish masofasi (yo'l boshidan).
  final double start;

  double get end => start + kind.length;
  double get x => GameConfig.laneX(lane);
}

class Coin {
  Coin({required this.x, required this.y, required this.distance});

  final double x;
  final double y;
  final double distance;
  bool collected = false;
}

/// Bitta to'siqlar qatori. [safeLane] har doim o'tib bo'ladigan yo'lak.
class TrackRow {
  TrackRow({required this.start, required this.safeLane, required this.lanes});

  final double start;
  final int safeLane;

  /// Har bir yo'lakdagi to'siq turi, bo'sh bo'lsa null.
  final List<ObstacleKind?> lanes;

  double get length =>
      lanes.fold(0, (len, kind) => math.max(len, kind?.length ?? 0));
  double get end => start + length;
}

/// Cheksiz yo'lni qatorma-qator yaratadi.
///
/// Har qatorda kamida bitta yo'lak ochiq, sakrab yoki sirpanib o'tiladigan
/// bo'ladi va u oldingi xavfsiz yo'lakdan ko'pi bilan bitta yo'lak uzoqda.
class TrackGenerator {
  TrackGenerator({int? seed}) : _random = math.Random(seed);

  final math.Random _random;

  double _nextRowStart = GameConfig.firstRowDistance;
  double _lastRowEnd = 14;
  int _safeLane = 1;

  final List<TrackRow> rows = [];
  final List<Obstacle> obstacles = [];
  final List<Coin> coins = [];

  /// Berilgan masofada qahramon qanday tezlikda bo'lishini taxminlaydi.
  static double speedAt(double distance) {
    final v = math.sqrt(
      GameConfig.startSpeed * GameConfig.startSpeed +
          2 * GameConfig.acceleration * distance,
    );
    return math.min(v, GameConfig.maxSpeed);
  }

  void update(double distance) {
    while (_nextRowStart < distance + GameConfig.spawnAhead) {
      _addRow();
    }
    final cutoff = distance - GameConfig.keepBehind;
    rows.removeWhere((r) => r.end < cutoff);
    obstacles.removeWhere((o) => o.end < cutoff);
    coins.removeWhere((c) => c.collected || c.distance < cutoff);
  }

  void _addRow() {
    final start = _nextRowStart;
    final speed = speedAt(start);
    final difficulty = ((start - 60) / 900).clamp(0.0, 1.0);

    final safeLane = _pickSafeLane();
    final lanes = List<ObstacleKind?>.filled(GameConfig.laneCount, null);

    // Xavfsiz yo'lak: bo'sh yoki harakat talab qiladi.
    final roll = _random.nextDouble();
    if (roll < 0.26 + 0.1 * difficulty) {
      lanes[safeLane] = ObstacleKind.crates;
    } else if (roll < 0.46 + 0.2 * difficulty) {
      lanes[safeLane] = ObstacleKind.carpet;
    }

    // Boshqa yo'laklar.
    final fill = 0.55 + 0.35 * difficulty;
    for (var lane = 0; lane < GameConfig.laneCount; lane++) {
      if (lane == safeLane || _random.nextDouble() > fill) continue;
      lanes[lane] = _pickBlocker(start);
    }
    if (lanes.every((k) => k == null)) {
      lanes[(safeLane + 1) % GameConfig.laneCount] = ObstacleKind.cart;
    }

    final row = TrackRow(start: start, safeLane: safeLane, lanes: lanes);
    rows.add(row);
    for (var lane = 0; lane < lanes.length; lane++) {
      final kind = lanes[lane];
      if (kind != null) {
        obstacles.add(Obstacle(kind: kind, lane: lane, start: start));
      }
    }
    _addCoins(row, speed);

    _safeLane = safeLane;
    _lastRowEnd = row.end;
    final gap = speed * (1.12 - 0.2 * difficulty) + 3;
    _nextRowStart = row.end + gap + _random.nextDouble() * speed * 0.3;
  }

  int _pickSafeLane() {
    final options = [
      for (var lane = 0; lane < GameConfig.laneCount; lane++)
        if ((lane - _safeLane).abs() <= 1) lane,
    ];
    return options[_random.nextInt(options.length)];
  }

  ObstacleKind _pickBlocker(double start) {
    final roll = _random.nextDouble();
    if (roll < 0.2) return ObstacleKind.crates;
    if (roll < 0.36) return ObstacleKind.carpet;
    if (roll < 0.7 || start < 90) return ObstacleKind.cart;
    return ObstacleKind.wagon;
  }

  /// Coinlar xavfsiz yo'lni ko'rsatib turadi.
  void _addCoins(TrackRow row, double speed) {
    if (_random.nextDouble() > 0.8) return;
    final x = GameConfig.laneX(row.safeLane);
    final kind = row.lanes[row.safeLane];

    if (kind == ObstacleKind.crates) {
      // Sakrash parabolasi bo'ylab yoy.
      final middle = row.start + ObstacleKind.crates.length / 2;
      for (var i = -3; i <= 3; i++) {
        final offset = i * GameConfig.coinSpacing;
        final t = offset / speed;
        final lift = GameConfig.jumpHeight - 0.5 * GameConfig.gravity * t * t;
        coins.add(
          Coin(
            x: x,
            y: GameConfig.coinBaseHeight + math.max(0, lift),
            distance: middle + offset,
          ),
        );
      }
      return;
    }

    // To'siq oldidagi to'g'ri chiziq. Gilam bo'lsa, tagidan ham o'tadi.
    final count = 5 + _random.nextInt(4);
    final low = kind == ObstacleKind.carpet;
    final last = low ? row.start + 1.7 : row.start + row.length;
    for (var i = 0; i < count; i++) {
      final distance = last - i * GameConfig.coinSpacing;
      if (distance < _lastRowEnd + speed * 0.4) break;
      final underCarpet = low && distance > row.start - 2.4;
      coins.add(
        Coin(
          x: x,
          y: underCarpet ? 0.45 : GameConfig.coinBaseHeight,
          distance: distance,
        ),
      );
    }
  }
}
