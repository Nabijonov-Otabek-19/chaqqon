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
  static final double _jumpVelocity = math.sqrt(
    2 * GameConfig.gravity * GameConfig.jumpHeight,
  );

  final TrackGenerator track;
  final List<RunEvent> _events = [];

  double distance = 0;
  double speed = GameConfig.startSpeed;
  double time = 0;
  int coins = 0;
  bool crashed = false;

  int lane = 1;
  int _previousLane = 1;
  double x = 0;
  double y = 0;
  double velocityY = 0;
  double slideTime = 0;

  double _jumpBuffer = 0;
  double _slideBuffer = 0;
  double _stumbleCooldown = 0;
  double _accumulator = 0;

  bool get grounded => y <= 0 && velocityY <= 0;
  bool get sliding => slideTime > 0;
  bool get stumbling => _stumbleCooldown > 0;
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
    _previousLane = lane;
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

  void update(double dt) {
    if (crashed) return;
    _accumulator += math.min(dt, 0.1);
    while (_accumulator >= _step && !crashed) {
      _accumulator -= _step;
      _tick(_step);
    }
    track.update(distance);
  }

  void _tick(double dt) {
    time += dt;
    speed = math.min(speed + GameConfig.acceleration * dt, GameConfig.maxSpeed);
    distance += speed * dt;
    _stumbleCooldown = math.max(0, _stumbleCooldown - dt);

    _tickVertical(dt);

    final targetX = GameConfig.laneX(lane);
    final previousX = x;
    final maxStep = GameConfig.laneChangeSpeed * dt;
    x += (targetX - x).clamp(-maxStep, maxStep);

    _collide(previousX);
    _collectCoins();
  }

  void _tickVertical(double dt) {
    if (_jumpBuffer > 0) {
      _jumpBuffer -= dt;
      if (grounded) {
        _jumpBuffer = 0;
        slideTime = 0;
        velocityY = _jumpVelocity;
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

  void _collide(double previousX) {
    for (final obstacle in track.obstacles) {
      if (distance + GameConfig.heroHalfDepth < obstacle.start ||
          distance - GameConfig.heroHalfDepth > obstacle.end) {
        continue;
      }
      final kind = obstacle.kind;
      if (y >= kind.top || y + height <= kind.bottom) continue;

      final reach = kind.halfWidth + GameConfig.heroHalfWidth;
      if ((x - obstacle.x).abs() >= reach) continue;

      // Oldingi qadamda ham yonma-yon bo'lgan bo'lsa, bu yonboshdan urilish.
      final fromSide =
          (previousX - obstacle.x).abs() >= reach &&
          distance > obstacle.start + 0.15;
      if (fromSide && !stumbling) {
        x = previousX;
        final back = _previousLane;
        _previousLane = lane;
        lane = back;
        _stumbleCooldown = GameConfig.stumbleWindow;
        _events.add(RunEvent.stumble);
        return;
      }
      crashed = true;
      _events.add(RunEvent.crash);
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
