import 'dart:math' as math;

/// Qo'ldagi mevaning holati.
enum SnackStage { none, whole, bitten, core }

/// Introdagi takrorlanuvchi ko'rinish: qahramon atrofga alanglab, aravadan
/// meva oladi, uch marta tishlaydi va o'zagini uloqtiradi.
///
/// Faqat vaqtni boshqaradi, chizish [CharacterRig] zimmasida.
class SnackAct {
  static const double cycle = 5.2;
  static const double grabTime = 1.35;
  static const List<double> biteTimes = [2.25, 3.05, 3.85];
  static const double tossTime = 4.5;

  double _time = 0;
  double _weight = 0;
  bool _active = false;
  SnackStage _stage = SnackStage.none;
  SnackStage? _tossed;

  double get time => _time;

  /// Harakatning kuchi: 0 da qahramon oddiy holatda.
  double get weight => _weight;

  SnackStage get stage => _stage;

  /// Qo'lning cho'zilishi.
  double get arm => _weight * _ramp(0.8, 1.25) * (1 - _ramp(4.55, 4.9));

  /// 0 da qo'l aravada, 1 da og'iz oldida.
  double get toMouth {
    var bite = 0.0;
    for (final at in biteTimes) {
      bite = math.max(bite, 1 - ((_time - at).abs() / 0.26).clamp(0.0, 1.0));
    }
    final near = _ramp(1.45, 1.95);
    return near * (0.72 + 0.28 * _smooth(bite));
  }

  /// Gavda aravaga, keyin kameraga buriladi.
  double get yaw =>
      _weight * (0.95 * _ramp(0.7, 1.15) * (1 - _ramp(1.45, 1.95)) - 0.12);

  /// Boshida orqadagi mirshabga ikki marta qarab oladi.
  double get headYaw =>
      _weight *
      (1.15 * _bump(0.0, 0.75) -
          0.5 * _bump(2.45, 2.95) +
          0.35 * _bump(1.0, 1.5));

  /// Chaynash va tishlash paytida bosh qimirlashi.
  double get headPitch {
    var bite = 0.0;
    for (final at in biteTimes) {
      bite += _bump(at - 0.18, at + 0.18);
    }
    final chewing = _time > biteTimes.first && _time < tossTime;
    return _weight *
        (-0.16 * bite + (chewing ? math.sin(_time * 21) * 0.035 : 0));
  }

  /// Og'iz tishlashdan oldin ochiladi, keyin chaynaydi.
  double get mouth {
    var open = 0.0;
    for (final at in biteTimes) {
      open = math.max(open, _bump(at - 0.42, at + 0.06));
    }
    final chewing = _time > biteTimes.first + 0.06 && _time < tossTime;
    final chew = chewing ? 0.16 + 0.14 * math.sin(_time * 21) : 0.0;
    return _weight * math.max(open, chew);
  }

  /// Mirshabga alanglagandagi xavotir.
  double get alarm =>
      _weight * math.max(_bump(0.0, 0.85), 0.7 * _bump(2.45, 3.0));

  void update(double dt, {required bool active}) {
    if (active && !_active) _time = 0;
    if (!active && _active) _release();
    _active = active;
    _weight += ((active ? 1 : 0) - _weight) * (1 - math.exp(-10 * dt));
    if (!active) return;

    final before = _time;
    _time += dt;
    bool passed(double at) => before < at && _time >= at;
    if (passed(grabTime)) _stage = SnackStage.whole;
    if (passed(biteTimes[0])) _stage = SnackStage.bitten;
    if (passed(biteTimes[2])) _stage = SnackStage.core;
    if (passed(tossTime)) _release();
    if (_time >= cycle) _time -= cycle;
  }

  /// Qo'ldan chiqib ketgan meva, har biri bir marta qaytariladi.
  SnackStage? takeTossed() {
    final result = _tossed;
    _tossed = null;
    return result;
  }

  void _release() {
    if (_stage != SnackStage.none) _tossed = _stage;
    _stage = SnackStage.none;
  }

  static double _smooth(double t) => t * t * (3 - 2 * t);

  double _ramp(double from, double to) =>
      _smooth(((_time - from) / (to - from)).clamp(0.0, 1.0));

  double _bump(double from, double to) =>
      math.sin(math.pi * ((_time - from) / (to - from)).clamp(0.0, 1.0));
}
