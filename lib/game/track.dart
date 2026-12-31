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
  wagon(bottom: 0, top: 3.1, halfWidth: 0.88, length: 6.5),

  /// Ot qo'shilgan arava: qahramonga qarab yurib keladi, chetlab o'tiladi.
  carriage(
    bottom: 0,
    top: 2.6,
    halfWidth: 0.85,
    length: 5.3,
    pace: GameConfig.carriagePace,
  );

  const ObstacleKind({
    required this.bottom,
    required this.top,
    required this.halfWidth,
    required this.length,
    this.pace = 0,
  });

  final double bottom;
  final double top;
  final double halfWidth;
  final double length;

  /// Qahramonga qarab yurish tezligi, uning tezligiga nisbatan. 0: joyida.
  final double pace;

  bool get moves => pace > 0;

  /// Qahramon to'siq yonidan o'tguncha yuguradigan masofa. Yurib kelayotgan
  /// arava o'z uzunligidan tezroq o'tib ketadi.
  double get span => length / (1 + pace);

  bool get canJump => this == crates;
  bool get canSlide => this == carpet;
  bool get passable => canJump || canSlide;
}

class Obstacle {
  Obstacle({required this.kind, required this.lane, required this.start});

  final ObstacleKind kind;
  final int lane;

  /// Qahramon to'siqning old tomoniga yetadigan masofa (yo'l boshidan).
  final double start;

  double get end => start + kind.span;
  double get x => GameConfig.laneX(lane);

  /// Qahramon [distance] da bo'lganda old tomoni turgan joy.
  ///
  /// Vaqtga emas, masofaga bog'liq: tezlik qanday bo'lsa ham arava qahramon
  /// bilan aynan [start] da uchrashadi.
  double frontAt(double distance) =>
      start + kind.pace * math.min(GameConfig.carriageWake, start - distance);

  /// Shu paytgacha yurgan yo'li: g'ildirak va oyoqlar shunga qarab aylanadi.
  double travelledAt(double distance) =>
      kind.pace * math.max(0, GameConfig.carriageWake - start + distance);
}

/// Yo'l ustidagi arkali inshootlar: har yo'lakka bittadan ravoq.
enum PassageKind {
  /// Koshinkor darvoza.
  gate(length: 1.6),

  /// Toqi: usti gumbazli, yopiq bozor yo'lagi.
  tunnel(length: 10);

  const PassageKind({required this.length});

  final double length;
}

class Passage {
  Passage({required this.kind, required this.start});

  final PassageKind kind;
  final double start;

  double get end => start + kind.length;

  /// Yo'laklar orasidagi ustunlar.
  static final List<double> piers = [
    for (var i = 0; i + 1 < GameConfig.laneCount; i++)
      (GameConfig.laneX(i) + GameConfig.laneX(i + 1)) / 2,
  ];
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
  TrackRow({
    required this.start,
    required this.safeLane,
    required this.lanes,
    this.passage,
  });

  final double start;
  final int safeLane;

  /// Har bir yo'lakdagi to'siq turi, bo'sh bo'lsa null.
  final List<ObstacleKind?> lanes;

  /// Qator arka ostida bo'lsa.
  final PassageKind? passage;

  double get length => lanes.fold(
    passage?.length ?? 0,
    (len, kind) => math.max(len, kind?.span ?? 0),
  );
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
  double _nextPassage = GameConfig.firstPassage;

  /// Har yo'lak qayergacha bo'sh turishi kerak: u yerdan arava yurib keladi.
  final List<double> _reserved = List.filled(GameConfig.laneCount, 0);

  final List<TrackRow> rows = [];
  final List<Obstacle> obstacles = [];
  final List<Coin> coins = [];
  final List<Passage> passages = [];

  /// Berilgan masofada qahramon qanday tezlikda bo'lishini taxminlaydi.
  static double speedAt(double distance) {
    double reach(double from, double acceleration, double path) =>
        math.sqrt(from * from + 2 * acceleration * path);

    final late = distance - _cruiseDistance;
    if (late <= 0) {
      return reach(GameConfig.startSpeed, GameConfig.acceleration, distance);
    }
    return math.min(
      reach(GameConfig.cruiseSpeed, GameConfig.lateAcceleration, late),
      GameConfig.maxSpeed,
    );
  }

  /// Tezlik [GameConfig.cruiseSpeed] ga yetadigan masofa.
  static const double _cruiseDistance =
      (GameConfig.cruiseSpeed * GameConfig.cruiseSpeed -
          GameConfig.startSpeed * GameConfig.startSpeed) /
      (2 * GameConfig.acceleration);

  /// Uzoq yo'l qiyinligi: 0 dan 1 gacha.
  static double lateAt(double distance) =>
      ((distance - GameConfig.lateStart) / GameConfig.lateSpan).clamp(0.0, 1.0);

  /// Shu masofa arka ostidami, [margin] metr zaxira bilan.
  bool isUnderArch(double distance, {double margin = 0}) => passages.any(
    (p) => distance > p.start - margin && distance < p.end + margin,
  );

  void update(double distance) {
    while (_nextRowStart < distance + GameConfig.spawnAhead) {
      _addRow();
    }
    final cutoff = distance - GameConfig.keepBehind;
    rows.removeWhere((r) => r.end < cutoff);
    obstacles.removeWhere((o) => o.end < cutoff);
    passages.removeWhere((p) => p.end < cutoff);
    coins.removeWhere((c) => c.collected || c.distance < cutoff);
  }

  void _addRow() {
    final start = _nextRowStart;
    final speed = speedAt(start);
    final difficulty = ((start - 60) / 900).clamp(0.0, 1.0);

    final safeLane = _pickSafeLane();
    final passage = _pickPassage(start);
    final lanes = passage == null
        ? _pickLanes(start, safeLane, difficulty)
        : _pickBays(passage, safeLane);
    // Yurib kelayotgan arava yo'lida hech narsa turmaydi.
    for (var lane = 0; lane < lanes.length; lane++) {
      if (start < _reserved[lane]) lanes[lane] = null;
      if (lanes[lane]?.moves ?? false) {
        final kind = lanes[lane]!;
        _reserved[lane] =
            start + kind.pace * GameConfig.carriageWake + kind.length + 2;
      }
    }

    final row = TrackRow(
      start: start,
      safeLane: safeLane,
      lanes: lanes,
      passage: passage,
    );
    rows.add(row);
    if (passage != null) passages.add(Passage(kind: passage, start: start));
    for (var lane = 0; lane < lanes.length; lane++) {
      final kind = lanes[lane];
      if (kind != null) {
        obstacles.add(Obstacle(kind: kind, lane: lane, start: start));
      }
    }
    _addCoins(row, speed);

    _safeLane = safeLane;
    _lastRowEnd = row.end;
    var gap = speed * (1.12 - 0.2 * difficulty - 0.08 * lateAt(start)) + 3;
    // Tunnel ichidan keyingi qator kech ko'rinadi, o'ylashga vaqt qoladi.
    if (passage == PassageKind.tunnel) gap += speed * 0.4;
    _nextRowStart = row.end + gap + _random.nextDouble() * speed * 0.3;
  }

  List<ObstacleKind?> _pickLanes(
    double start,
    int safeLane,
    double difficulty,
  ) {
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
    return lanes;
  }

  PassageKind? _pickPassage(double start) {
    if (start < _nextPassage) return null;
    final late = lateAt(start);
    final kind = _random.nextDouble() < 0.5 + 0.2 * late
        ? PassageKind.tunnel
        : PassageKind.gate;
    final spacing =
        GameConfig.passageSpacing +
        (GameConfig.latePassageSpacing - GameConfig.passageSpacing) * late;
    _nextPassage =
        start + kind.length + spacing * (1 + 0.6 * _random.nextDouble());
    return kind;
  }

  /// Darvoza ravoqlari ochiq. Tunnelda esa ba'zisini arava to'sib turadi,
  /// shuning uchun yo'lak kirishdan oldin tanlanadi.
  List<ObstacleKind?> _pickBays(PassageKind passage, int safeLane) => [
    for (var lane = 0; lane < GameConfig.laneCount; lane++)
      passage == PassageKind.tunnel &&
              lane != safeLane &&
              _random.nextDouble() < 0.45
          ? ObstacleKind.cart
          : null,
  ];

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
    if (roll < 0.56 || start < 90) return ObstacleKind.cart;
    if (roll < 0.74 - 0.14 * lateAt(start) ||
        start < GameConfig.firstCarriage) {
      return ObstacleKind.wagon;
    }
    return ObstacleKind.carriage;
  }

  /// Coinlar xavfsiz yo'lni ko'rsatib turadi.
  void _addCoins(TrackRow row, double speed) {
    if (_random.nextDouble() > 0.8) return;
    final kind = row.lanes[row.safeLane];

    void add(double distance, double y) {
      // Ot-arava coinlar ustidan yurib o'tmaydi.
      if (distance < _reserved[row.safeLane]) return;
      coins.add(
        Coin(x: GameConfig.laneX(row.safeLane), y: y, distance: distance),
      );
    }

    if (kind == ObstacleKind.crates) {
      // Sakrash parabolasi bo'ylab yoy.
      final middle = row.start + ObstacleKind.crates.length / 2;
      for (var i = -3; i <= 3; i++) {
        final offset = i * GameConfig.coinSpacing;
        final t = offset / speed;
        final lift = GameConfig.jumpHeight - 0.5 * GameConfig.gravity * t * t;
        add(middle + offset, GameConfig.coinBaseHeight + math.max(0, lift));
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
      add(distance, underCarpet ? 0.45 : GameConfig.coinBaseHeight);
    }
  }
}
