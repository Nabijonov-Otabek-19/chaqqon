import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:vector_math/vector_math.dart' as vm;

import '../game/config.dart';
import '../game/track.dart';
import 'bazaar_models.dart';
import 'city_theme.dart';
import 'mesh_kit.dart';
import 'model_part.dart';
import 'spring_models.dart';

/// Yo'l ustidagi arkali darvoza va toqi (gumbazli bozor tunneli).
///
/// Har yo'lakka bittadan nayza uchli ravoq. Old tomoni z = 0 da, uzunligi -Z
/// bo'ylab.
class PassageModels {
  PassageModels(this.theme, this.materials);

  final CityTheme theme;
  final SceneMaterials materials;

  static const _brick = Color(0xFFD9AE78);
  static const _brickDark = Color(0xFFB98452);
  static const _cream = Color(0xFFFFF1D6);
  static const _turquoise = Color(0xFF17A2A8);
  static const _cobalt = Color(0xFF1F57A8);
  static const _saffron = Color(0xFFF1A52B);

  /// Bitta ravoqning yarim eni va arka boshlanadigan balandlik.
  static const double _half =
      GameConfig.laneWidth / 2 - GameConfig.pierHalfWidth;
  static const double _spring = 2.75;

  /// Tashqi devorning cheti.
  static const double _outer = 3.65;
  static const int _steps = 10;

  /// Ravoqning yo'lak markazidan [x] uzoqlikdagi balandligi. Ikki aylana yoyi
  /// tepada nayza bo'lib uchrashadi.
  static double archHeight(double x) {
    const radius = _half * 1.5;
    final across = x.abs() + radius - _half;
    return _spring + math.sqrt(math.max(0, radius * radius - across * across));
  }

  /// Ravoq chizig'i, chapdan o'ngga. [grow]: chetdan qancha tashqarida.
  static List<vm.Vector2> _outline(double center, [double grow = 0]) => [
    for (var i = -_steps; i <= _steps; i++)
      () {
        // Chetlarda nuqtalar zichroq: yoy u yerda tik.
        final x = _half * math.sin(i / _steps * math.pi / 2);
        final y = archHeight(x);
        final top = archHeight(0);
        final scale = 1 + grow / _half;
        return vm.Vector2(
          center + x * scale,
          _spring + (y - _spring) * (1 + grow / (top - _spring)),
        );
      }(),
  ];

  static final List<double> _centers = [
    for (var lane = 0; lane < GameConfig.laneCount; lane++)
      GameConfig.laneX(lane),
  ];

  List<ModelPart> build(PassageKind kind) {
    final snow = theme.snowy ? 1.0 : 0.0;
    final matte = MeshKit(snow: snow);
    final glazed = MeshKit(snow: snow)..snowFrom = 0.58;
    final glow = MeshKit();
    final length = kind.length;
    final top = kind == PassageKind.gate ? 5.0 : 4.75;

    _facade(matte, glazed, top);
    _inside(matte, glow, length, lamps: kind == PassageKind.tunnel);
    _outside(matte, length, top);
    switch (kind) {
      case PassageKind.gate:
        _gateCrown(matte, glazed, length, top);
      case PassageKind.tunnel:
        _domes(matte, glazed, top);
    }
    if (theme.green) SpringModels.passageVines(matte, _outer, top);

    return [
      for (final (kit, material) in [
        (matte, materials.matte),
        (glazed, materials.glazed),
        (glow, materials.glow),
      ])
        if (!kit.isEmpty) kit.part(material, Detail.prop),
    ];
  }

  /// Old devor: g'isht, ravoq atrofida moviy hoshiya, orasida koshin.
  void _facade(MeshKit k, MeshKit glazed, double top) {
    void column(MeshKit kit, double x0, double x1, double y0, double y1, z, c) {
      kit.quad(
        vm.Vector3(x0, y0, z),
        vm.Vector3(x1, y0, z),
        vm.Vector3(x1, y1, z),
        vm.Vector3(x0, y1, z),
        c,
      );
    }

    // Ustunlar va chekka devorlar.
    final edges = [
      (-_outer, _centers.first - _half),
      for (final pier in Passage.piers)
        (pier - GameConfig.pierHalfWidth, pier + GameConfig.pierHalfWidth),
      (_centers.last + _half, _outer),
    ];
    for (final (x0, x1) in edges) {
      column(k, x0, x1, -0.1, top, 0.0, _brick);
      // Poydevor va g'isht qatorlari.
      k.box(
        vm.Vector3((x0 + x1) / 2, 0.2, 0.0),
        vm.Vector3(x1 - x0, 0.6, 0.08),
        _brickDark,
      );
      for (final y in const [0.95, 1.4, 1.85, 2.3]) {
        glazed.box(
          vm.Vector3((x0 + x1) / 2, y, 0.005),
          vm.Vector3((x1 - x0) * 0.62, 0.24, 0.05),
          y == 0.95 || y == 1.85 ? _turquoise : _cobalt,
        );
      }
    }
    for (final center in _centers) {
      final arch = _outline(center);
      final trim = _outline(center, 0.1);
      final panel = _outline(center, 0.13);
      for (var i = 0; i + 1 < arch.length; i++) {
        final a = arch[i], b = arch[i + 1];
        k.quad(
          vm.Vector3(a.x, a.y, 0),
          vm.Vector3(b.x, b.y, 0),
          vm.Vector3(b.x, top, 0),
          vm.Vector3(a.x, top, 0),
          _brick,
        );
        final c = trim[i], d = trim[i + 1];
        k.quad(
          vm.Vector3(a.x, a.y, 0.06),
          vm.Vector3(b.x, b.y, 0.06),
          vm.Vector3(d.x, d.y, 0.06),
          vm.Vector3(c.x, c.y, 0.06),
          _cream,
        );
        // Yoy tepasidagi koshin maydon.
        final e = panel[i], f = panel[i + 1];
        glazed.quad(
          vm.Vector3(e.x, e.y, 0.03),
          vm.Vector3(f.x, f.y, 0.03),
          vm.Vector3(f.x, top - 0.55, 0.03),
          vm.Vector3(e.x, top - 0.55, 0.03),
          _cobalt,
        );
      }
    }
    // Ravoqlar orasidagi sakkiz qirrali yulduzlar.
    for (final x in [...Passage.piers, -_outer + 0.33, _outer - 0.33]) {
      _star(glazed, vm.Vector3(x, 3.75, 0.045), 0.32);
      _star(glazed, vm.Vector3(x, 3.08, 0.045), 0.17);
    }
    // Yuqori hoshiya.
    const tiles = 14;
    const width = _outer * 2 / tiles;
    for (var i = 0; i < tiles; i++) {
      glazed.box(
        vm.Vector3(-_outer + (i + 0.5) * width, top - 0.3, 0.02),
        vm.Vector3(width - 0.05, 0.34, 0.08),
        i.isEven ? _turquoise : _saffron,
      );
    }
    k.box(
      vm.Vector3(0, top + 0.02, -0.08),
      vm.Vector3(_outer * 2 + 0.16, 0.16, 0.4),
      _cream,
    );
  }

  static void _star(MeshKit k, vm.Vector3 at, double size) {
    for (final roll in const [0.0, math.pi / 4]) {
      k.box(at, vm.Vector3(size, size, 0.03), _turquoise, roll: roll);
    }
    k.box(
      at,
      vm.Vector3(size * 0.45, size * 0.45, 0.05),
      _saffron,
      roll: math.pi / 4,
    );
  }

  static Color _dim(Color color, double light) => Color.from(
    alpha: 1,
    red: color.r * light,
    green: color.g * light,
    blue: color.b * light,
  );

  /// Ravoqlarning ichi: devor va tonoz, har ikki metrda bo'rtgan qovurg'a.
  ///
  /// Devorlar faqat ichkaridan ko'rinadi: tunneldan chiqqan qahramon yo'lak
  /// almashtirsa, kamera uning ortidan ustun orasidan bilinmay o'tadi.
  void _inside(MeshKit k, MeshKit glow, double length, {required bool lamps}) {
    final segments = math.max(1, length.round());
    final step = length / segments;
    // Ichkariga borgan sari qorong'i, og'izlarda yorug'.
    double light(double z) =>
        1 - 0.5 * math.min(1, math.min(-z, length + z) / 2.5);

    void shell(double center, double z0, double z1, double inset, Color c) {
      final points = [
        vm.Vector2(center - _half, -0.1),
        ..._outline(center),
        vm.Vector2(center + _half, -0.1),
      ];
      vm.Vector3 p(int i, double z) {
        final v = points[i];
        final side = (v.x - center) / _half;
        return vm.Vector3(
          v.x - side * inset,
          v.y > _spring ? v.y - inset : v.y,
          z,
        );
      }

      for (var i = 0; i + 1 < points.length; i++) {
        k.quad(p(i, z0), p(i, z1), p(i + 1, z1), p(i + 1, z0), c);
        // Qovurg'aning old qirrasi.
        if (inset > 0) {
          vm.Vector3 wall(int j) => vm.Vector3(points[j].x, points[j].y, z0);
          k.quad(p(i, z0), p(i + 1, z0), wall(i + 1), wall(i), c);
        }
      }
    }

    for (final center in _centers) {
      for (var s = 0; s < segments; s++) {
        final z0 = -s * step, z1 = z0 - step;
        final brick = s.isEven ? _brick : _brickDark;
        shell(center, z0, z1, 0, _dim(brick, light((z0 + z1) / 2)));
        if (lamps && s.isOdd) {
          final z = (z0 + z1) / 2;
          shell(center, z + 0.13, z - 0.13, 0.04, _dim(_cream, light(z)));
        }
      }
      // Devor tokchalaridagi chiroqlar.
      for (var z = -3.0; lamps && z > -length + 1; z -= 2) {
        for (final side in const [-1.0, 1.0]) {
          glow.box(
            vm.Vector3(center + side * (_half - 0.01), 2.1, z),
            vm.Vector3(0.05, 0.34, 0.22),
            _saffron,
          );
        }
      }
    }
  }

  /// Yon devorlar va tom: tom soya beradi va qor ushlaydi.
  void _outside(MeshKit k, double length, double top) {
    for (final side in const [-1.0, 1.0]) {
      final x = side * _outer;
      final near = side > 0 ? 0.0 : -length;
      final far = side > 0 ? -length : 0.0;
      k.quad(
        vm.Vector3(x, -0.1, near),
        vm.Vector3(x, -0.1, far),
        vm.Vector3(x, top, far),
        vm.Vector3(x, top, near),
        _brickDark,
      );
    }
    k.floor(-_outer, _outer, -length, 0, top, theme.roof);
  }

  /// Darvoza peshtoqi: o'rtasi baland, ikki chetida gumbazli minorachalar.
  void _gateCrown(MeshKit k, MeshKit glazed, double length, double top) {
    const half = 1.35;
    k
      ..box(
        vm.Vector3(0, top + 0.5, -length / 2),
        vm.Vector3(half * 2, 1.0, length - 0.1),
        _brick,
      )
      ..box(
        vm.Vector3(0, top + 1.06, -length / 2),
        vm.Vector3(half * 2 + 0.2, 0.14, length + 0.1),
        _cream,
      );
    glazed.box(
      vm.Vector3(0, top + 0.53, -0.03),
      vm.Vector3(half * 2 - 0.3, 0.66, 0.08),
      _cobalt,
    );
    for (final x in const [-0.8, 0.0, 0.8]) {
      _star(glazed, vm.Vector3(x, top + 0.53, 0.025), 0.34);
    }
    for (final side in const [-1.0, 1.0]) {
      for (var i = 0; i < 4; i++) {
        k.box(
          vm.Vector3(side * (1.75 + i * 0.42), top + 0.26, -0.12),
          vm.Vector3(0.26, 0.36, 0.26),
          _brick,
        );
      }
      final x = side * (_outer - 0.25);
      k.cylinder(vm.Vector3(x, top, -length / 2), 1.0, 0.36, 0.32, _brick);
      glazed.cylinder(
        vm.Vector3(x, top + 0.55, -length / 2),
        0.26,
        0.36,
        0.35,
        _turquoise,
      );
      BazaarModels.dome(
        k,
        glazed,
        vm.Vector3(x, top + 1, -length / 2),
        0.4,
        _turquoise,
      );
    }
  }

  /// Toqi ustidagi gumbazlar: har ravoq ustida bitta, ortida kattasi.
  void _domes(MeshKit k, MeshKit glazed, double top) {
    void dome(double x, double z, double radius, double drum, Color color) {
      k.cylinder(
        vm.Vector3(x, top, z),
        drum,
        radius * 1.08,
        radius * 1.02,
        _brick,
        segments: 16,
      );
      BazaarModels.dome(k, glazed, vm.Vector3(x, top + drum, z), radius, color);
    }

    for (final center in _centers) {
      dome(center, -1.6, 0.8, 0.25, _turquoise);
    }
    dome(0, -5.6, 1.9, 0.9, _cobalt);
  }
}
