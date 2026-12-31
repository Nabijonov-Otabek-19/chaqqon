import 'dart:math' as math;

enum SwipeDirection { left, right, up, down }

/// Barmoq yo'lini surishlarga aylantiradi.
///
/// Birinchi surish chegaradan oshishi bilan darrov ishlaydi. Barmoq
/// ko'tarilmasdan yo'nalish aniq o'zgarsa, bu yangi surish: masalan, chapga,
/// keyin tepaga. Bir tomonga uzun surish esa bitta bo'lib qoladi.
class SwipeReader {
  static const double _firstTravel = 22;

  /// Keyingi surish uzunroq va tikroq bo'lishi kerak: bosh barmoq yoy chizib
  /// tugatsa, ortiqcha sakrash chiqmaydi.
  static const double _nextTravel = 34;
  static const double _nextRatio = 1.6;

  double _dx = 0;
  double _dy = 0;
  SwipeDirection? _last;

  /// Barmoq ekranga tegdi.
  void start() {
    _dx = 0;
    _dy = 0;
    _last = null;
  }

  /// Barmoq siljidi. Yangi surish bo'lsa, yo'nalishini qaytaradi.
  SwipeDirection? move(double dx, double dy) {
    _dx += dx;
    _dy += dy;
    final across = _dx.abs();
    final along = _dy.abs();
    final travel = math.sqrt(_dx * _dx + _dy * _dy);
    if (travel < (_last == null ? _firstTravel : _nextTravel)) return null;

    final direction = across > along
        ? (_dx < 0 ? SwipeDirection.left : SwipeDirection.right)
        : (_dy < 0 ? SwipeDirection.up : SwipeDirection.down);
    final clear =
        math.max(across, along) >= math.min(across, along) * _nextRatio;
    _dx = 0;
    _dy = 0;
    if (_last != null && (direction == _last || !clear)) return null;
    return _last = direction;
  }
}
