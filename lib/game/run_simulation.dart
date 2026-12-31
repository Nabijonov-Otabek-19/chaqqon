import 'dart:math' as math;

import 'config.dart';
import 'track.dart';

/// Bir kadrda yuz bergan hodisalar: ovoz va effektlar shularga javob beradi.
enum RunEvent { laneChange, jump, slide, land, coin, stumble, crash }

/// Bitta yugurish holati. Flutter'ga bog'liq emas, shuning uchun test qilinadi.
class RunSimulation {
  RunSimulation({int? seed}) : track = TrackGenerator(seed: seed) {
    track.update(0);
  }

  static const double _step = 1 / 120;

  final TrackGenerator track;
  final List<RunEvent> _events = [];

  double distance = 0;
  double speed = GameConfig.startSpeed;
  double time = 0;
  int coins = 0;
  bool crashed = false;

  int lane = 1;
  double x = 0;
  double y = 0;
  double velocityY = 0;
  double slideTime = 0;

  // Oldingi qadamdagi o'rin: ekranga ikki qadam oralig'i chiziladi.
  double _lastDistance = 0;
  double _lastX = 0;
  double _lastY = 0;

  /// Urilgan qahramon shu balandlikda to'xtaydi.
  double _restY = 0;

  double _jumpBuffer = 0;
  double _slideBuffer = 0;
  double _stumbleCooldown = 0;
  double _accumulator = 0;

  bool get grounded => y <= 0 && velocityY <= 0;
  bool get sliding => slideTime > 0;
  bool get stumbling => _stumbleCooldown > 0;

  /// Oxirgi qadamdan beri o'tgan vaqt, qadamga nisbatan.
  double get _blend => _accumulator / _step;

  /// Ekranda ko'rinadigan o'rin. Hisob teng qadamlarda yuradi, kadrlar esa
  /// ular orasiga tushadi: shusiz harakat titrab ko'rinadi.
  double get shownDistance =>
      _lastDistance + (distance - _lastDistance) * _blend;
  double get shownX => _lastX + (x - _lastX) * _blend;
  double get shownY => _lastY + (y - _lastY) * _blend;

  double get height =>
      sliding ? GameConfig.heroSlideHeight : GameConfig.heroHeight;

  /// To'plangan hodisalarni qaytaradi va ro'yxatni tozalaydi.
  List<RunEvent> takeEvents() {
    final result = List<RunEvent>.of(_events);
    _events.clear();
    return result;
  }

  void moveLeft() => _move(-1);
  void moveRight() => _move(1);

  void _move(int direction) {
    if (crashed) return;
    final target = lane + direction;
    if (target < 0 || target >= GameConfig.laneCount) return;
    lane = target;
    _events.add(RunEvent.laneChange);
  }

  void jump() {
    if (crashed) return;
    _jumpBuffer = GameConfig.inputBuffer;
    _slideBuffer = 0;
  }

  void slide() {
    if (crashed) return;
    _slideBuffer = GameConfig.inputBuffer;
    _jumpBuffer = 0;
    // Havoda pastga surish: tez tushib, darrov sirpanadi.
    if (!grounded) {
      velocityY = math.min(velocityY, -GameConfig.fastFallSpeed);
      _slideBuffer = 1;
    }
  }

  /// Urilgandan keyin ham chaqiriladi: qahramon yerga tushishi kerak.
  void update(double dt) {
    _accumulator += math.min(dt, 0.1);
    while (_accumulator >= _step) {
      _accumulator -= _step;
      _lastDistance = distance;
      _lastX = x;
      _lastY = y;
      crashed ? _tickFall(_step) : _tick(_step);
    }
    if (!crashed) track.update(distance);
  }

  void _tickFall(double dt) {
    if (y <= _restY) {
      y = _restY;
      velocityY = 0;
      return;
    }
    velocityY = math.min(velocityY, 0) - GameConfig.gravity * dt;
    y = math.max(_restY, y + velocityY * dt);
  }

  void _tick(double dt) {
    time += dt;
    final acceleration = speed < GameConfig.cruiseSpeed
        ? GameConfig.acceleration
        : GameConfig.lateAcceleration;
    speed = math.min(speed + acceleration * dt, GameConfig.maxSpeed);
    distance += speed * dt;
    _stumbleCooldown = math.max(0, _stumbleCooldown - dt);

    _tickVertical(dt);

    final targetX = GameConfig.laneX(lane);
    final previousX = x;
    final maxStep = GameConfig.laneChangeSpeed * dt;
    x += (targetX - x).clamp(-maxStep, maxStep);

    _hitPiers(previousX);
    _collide(previousX);
    _collectCoins();
  }

  void _tickVertical(double dt) {
    if (_jumpBuffer > 0) {
      _jumpBuffer -= dt;
      if (grounded) {
        _jumpBuffer = 0;
        slideTime = 0;
        velocityY = GameConfig.jumpVelocity;
        _events.add(RunEvent.jump);
      }
    }

    if (!grounded) {
      velocityY -= GameConfig.gravity * dt;
      y += velocityY * dt;
      if (y <= 0) {
        y = 0;
        velocityY = 0;
        _events.add(RunEvent.land);
      }
    }

    if (slideTime > 0) slideTime = math.max(0, slideTime - dt);
    if (_slideBuffer > 0) {
      _slideBuffer -= dt;
      if (grounded) {
        _slideBuffer = 0;
        slideTime = GameConfig.slideDuration;
        _events.add(RunEvent.slide);
      }
    }
  }

  /// Arka ustunlari: tagida yo'lak almashtirilsa, qahramon ustunga urilib
  /// o'z yo'lagiga qaytadi. Mirshab yaqin bo'lsa, bu oxirgisi.
  void _hitPiers(double previousX) {
    const reach = GameConfig.pierHalfWidth + GameConfig.heroHalfWidth;
    for (final passage in track.passages) {
      if (distance + GameConfig.heroHalfDepth < passage.start ||
          distance - GameConfig.heroHalfDepth > passage.end) {
        continue;
      }
      for (final (index, pier) in Passage.piers.indexed) {
        final gap = (x - pier).abs();
        // Ustundan uzoqlashayotgan qahramon hisobga olinmaydi.
        if (gap >= reach || gap >= (previousX - pier).abs()) continue;
        _bump(previousX, previousX < pier ? index : index + 1);
        return;
      }
    }
  }

  /// Yonboshdan urilish: qahramon kelgan yo'lagi [back] ga qaytadi.
  ///
  /// Birinchisida qoqiladi. Undan keyingi qisqa vaqtda yana urilsa kechiriladi,
  /// mirshab yaqinligida urilsa tutiladi.
  void _bump(double previousX, int back) {
    final forgiven =
        _stumbleCooldown > GameConfig.stumbleWindow - GameConfig.stumbleGrace;
    if (stumbling && !forgiven) {
      _crash();
      return;
    }
    x = previousX;
    lane = back;
    if (forgiven) return;
    _stumbleCooldown = GameConfig.stumbleWindow;
    _events.add(RunEvent.stumble);
  }

  void _crash() {
    crashed = true;
    _events.add(RunEvent.crash);
  }

  void _collide(double previousX) {
    if (crashed) return;
    for (final obstacle in track.obstacles) {
      final kind = obstacle.kind;
      final front = obstacle.frontAt(distance);
      if (distance + GameConfig.heroHalfDepth < front ||
          distance - GameConfig.heroHalfDepth > front + kind.length) {
        continue;
      }
      if (y >= kind.top || y + height <= kind.bottom) continue;

      final reach = kind.halfWidth + GameConfig.heroHalfWidth;
      if ((x - obstacle.x).abs() >= reach) continue;

      // Oldingi qadamda ham yonma-yon bo'lgan bo'lsa, bu yonboshdan urilish.
      final fromSide =
          (previousX - obstacle.x).abs() >= reach && distance > front + 0.15;
      if (fromSide) {
        // Tez ikki marta surilganda mo'ljal to'siqning narigi tomonida bo'ladi,
        // shuning uchun qaytish yo'lagi qahramonning o'rnidan aniqlanadi.
        final side = previousX < obstacle.x ? -1 : 1;
        _bump(previousX, obstacle.lane + side);
        return;
      }
      // Yashik ustiga tushgan qahramon uning ichiga kirib ketmaydi.
      if (kind.canJump && velocityY < 0 && y > kind.top - 0.2) {
        _restY = kind.top;
      }
      _crash();
      return;
    }
  }

  void _collectCoins() {
    final center = y + height / 2;
    for (final coin in track.coins) {
      if (coin.collected) continue;
      if ((coin.distance - distance).abs() > GameConfig.coinReachZ) continue;
      if ((coin.x - x).abs() > GameConfig.coinReachX) continue;
      if ((coin.y - center).abs() > GameConfig.coinReachY) continue;
      coin.collected = true;
      coins++;
      _events.add(RunEvent.coin);
    }
  }
}
