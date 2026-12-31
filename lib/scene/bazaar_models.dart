import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../game/config.dart';
import '../game/track.dart';
import 'city_theme.dart';
import 'mesh_kit.dart';
import 'model_part.dart';
import 'spring_models.dart';
import 'winter_models.dart';

/// Shahar xaritasi: ko'cha, uylar, rastalar, moviy gumbazlar va to'siqlar.
///
/// Uchala shahar shu qoliplardan yig'iladi, farqini [theme] belgilaydi.
class BazaarModels {
  BazaarModels(this.theme, this.materials);

  final CityTheme theme;
  final SceneMaterials materials;

  static const double chunkLength = 24;
  static const int variantCount = 4;

  static const _sand = Color(0xFFE3BE88);
  static const _sandDark = Color(0xFFC9995F);
  static const _clay = Color(0xFFD8A56C);
  static const _plaster = Color(0xFFF0D9B0);
  static const _terracotta = Color(0xFFC4683F);
  static const _wood = Color(0xFF7D4E2D);
  static const _woodDark = Color(0xFF553320);
  static const _shade = Color(0xFF4A3228);
  static const _turquoise = Color(0xFF17A2A8);
  static const _cobalt = Color(0xFF1F57A8);
  static const _cream = Color(0xFFFFF1D6);
  static const _red = Color(0xFFC9372C);
  static const _saffron = Color(0xFFF1A52B);
  static const _green = Color(0xFF4E8B45);
  static const _greenDark = Color(0xFF2F6B3C);

  static const _awningColors = [_red, _turquoise, _saffron, _cobalt];

  /// Bir bo'lak ko'cha: z 0 dan -[chunkLength] gacha.
  List<ModelPart> chunk(int variant) {
    final random = math.Random(40 + variant);
    final settled = theme.snowy ? 1.0 : 0.0;
    final matte = MeshKit(snow: settled);
    final glazed = MeshKit(snow: settled);
    final glow = MeshKit();
    final wet = MeshKit();

    _road(matte, glazed, random);
    for (final side in [-1.0, 1.0]) {
      var z = 0.0;
      var index = 0;
      while (z < chunkLength - 0.1) {
        final length = math.min(
          chunkLength - z,
          [8.0, 6.0, 10.0][(variant + index + (side > 0 ? 1 : 0)) % 3],
        );
        final special = index == 1 && (side < 0) == variant.isEven;
        if (special && variant < 2) {
          _domedShrine(matte, glazed, side, z, length);
        } else if (special) {
          _garden(matte, glazed, side, z, length, random, variant);
        } else {
          _house(matte, glazed, glow, wet, side, z, length, random);
        }
        z += length;
        index++;
      }
    }
    if (variant == 1) _gate(matte, glazed);
    if (variant == 3 || variant == 0) _lanterns(matte, glazed, -14);

    if (theme.green) SpringModels.verge(matte, wet, random);

    return [
      ..._grounds,
      for (final (kit, material) in [
        (matte, materials.matte),
        (glazed, materials.glazed),
        (glow, materials.glow),
        (wet, materials.wet),
      ])
        if (!kit.isEmpty)
          kit.part(
            material,
            Detail.street,
            seams: _seams,
            slices: 3,
            length: chunkLength,
          ),
    ];
  }

  static Color vary(Color color, math.Random random, [double amount = 0.08]) {
    final f = 1 - amount / 2 + random.nextDouble() * amount;
    double c(double v) => (v * f).clamp(0.0, 1.0);
    return Color.from(
      alpha: 1,
      red: c(color.r),
      green: c(color.g),
      blue: c(color.b),
    );
  }

  /// Qo'shni bo'laklar ulanadigan chetlar.
  static const _seams = [0.0, -chunkLength];

  /// Barcha bo'laklar bitta yer geometriyasidan foydalanadi.
  late final List<ModelPart> _grounds = [
    if (theme.green) ...[
      _terrain(
        SpringModels.pathHeight,
        _tint,
        materials.sand,
        hidden: (x, z) => SpringModels.lawnAbovePath(x, z) > 0.02,
      ),
      _terrain(
        SpringModels.lawnHeight,
        SpringModels.lawnTint,
        materials.grass,
        hidden: (x, z) => SpringModels.lawnAbovePath(x, z) < -0.02,
      ),
    ] else
      _terrain(
        sandHeight,
        _tint,
        theme.snowy ? materials.snow : materials.sand,
      ),
  ];

  double _height(double x, double z) =>
      theme.green ? SpringModels.pathHeight(x, z) : sandHeight(x, z);

  static const double roadEdge = GameConfig.laneWidth * 1.5;

  /// Butun son marta takrorlanadi, shuning uchun bo'laklar choksiz ulanadi.
  static double wave(double z, int times, [double phase = 0]) =>
      math.sin(z / chunkLength * times * 2 * math.pi + phase);

  /// Arava g'ildiraklari qoldirgan izlar, 0 dan 1 gacha.
  static double rut(double x, double z) {
    var depth = 0.0;
    for (var lane = 0; lane < GameConfig.laneCount; lane++) {
      final drift =
          0.09 * wave(z, 1, lane * 2.1) + 0.045 * wave(z, 3, lane * 1.3);
      for (final side in const [-0.42, 0.42]) {
        final d = (x - GameConfig.laneX(lane) - side - drift) / 0.13;
        depth = math.max(depth, math.exp(-d * d));
      }
    }
    // Iz joy-joyda qum bilan ko'milgan.
    return depth * (0.62 + 0.38 * wave(z, 2, x * 1.7));
  }

  /// Qum sirti: izlar chuqur, yo'l chetida esa uyumlar.
  static double sandHeight(double x, double z) {
    final bumps =
        0.012 * wave(z, 5, x * 1.9) +
        0.01 * wave(z, 9, -x * 2.7) +
        0.008 * math.sin(x * 4.1 + wave(z, 2) * 2);
    final out = x.abs() - (roadEdge - 0.55 + 0.2 * wave(z, 4, x.sign * 1.4));
    final drift = out <= 0 ? 0.0 : 0.26 * (1 - math.exp(-out * out * 2.4));
    return bumps - 0.035 * rut(x, z) + drift;
  }

  /// Teksturaga ko'paytiriladigan tus: iz to'qroq, uyum tepasi ochroq.
  Color _tint(double x, double z) {
    final patch = 0.5 + 0.5 * wave(z, 3, x * 0.8) * wave(z, 2, 1 - x * 0.5);
    final light =
        0.9 +
        0.1 * patch -
        0.2 * rut(x, z) +
        0.25 * (sandHeight(x, z) - 0.02).clamp(0.0, 0.2);
    final v = light.clamp(0.0, 1.0);
    // Qorda iz ko'kimtir, bahorda yo'l nam tuproqdek jigarrang.
    final (r, g, b) = theme.snowy
        ? (v * 0.95, v * 0.98, math.sqrt(v))
        : theme.green
        ? (v * 0.74, v * 0.62, v * 0.5)
        : (v, v * 0.965, v * 0.91);
    return Color.from(alpha: 1, red: r, green: g, blue: b);
  }

  static ModelPart _terrain(
    double Function(double x, double z) height,
    Color Function(double x, double z) color,
    Material material, {
    bool Function(double x, double z)? hidden,
  }) {
    List<double> steps(double from, double to, int count) => [
      for (var i = 0; i <= count; i++) from + (to - from) * i / count,
    ];
    final outer = roadEdge + 0.9;
    return (MeshKit()..terrain(
          // Yo'lda to'r zich, uylar tomonda siyrak.
          [-13, -8, ...steps(-outer, outer, 56), 8, 13],
          steps(0, -chunkLength, 48),
          height: height,
          color: color,
          tile: 4,
          hidden: hidden,
        ))
        .part(material, Detail.ground, shadow: false, seams: _seams);
  }

  /// Yo'lak chegaralari: qumga yarim botgan koshin plitalar va mayda toshlar.
  void _road(MeshKit k, MeshKit glazed, math.Random random) {
    const lane = GameConfig.laneWidth;
    const tiles = 16;
    const step = chunkLength / tiles;
    double jitter(double amount) => (random.nextDouble() - 0.5) * 2 * amount;
    // Plitalar usti supurilgan: qor bossa, yo'laklar ko'rinmay qoladi.
    glazed.snow = 0;
    for (final x in [-lane / 2, lane / 2]) {
      for (var i = 0; i < tiles; i++) {
        final z = -(i + 0.5) * step;
        final tx = x + jitter(0.02);
        glazed.box(
          vm.Vector3(tx, _height(tx, z) + (theme.green ? 0.02 : -0.022), z),
          vm.Vector3(0.17, 0.07, 0.86 + jitter(0.08)),
          vary(theme.lanes[i % 2], random, 0.12),
          yaw: jitter(0.035),
          pitch: jitter(0.018),
          roll: jitter(0.06),
        );
      }
    }
    glazed.snow = k.snow;
    for (var i = 0; i < 46; i++) {
      final side = random.nextBool() ? 1.0 : -1.0;
      // Toshlarning ko'pi yo'l chetida.
      final x = i % 4 == 0
          ? jitter(roadEdge)
          : side * (roadEdge - 0.5 + random.nextDouble() * 1.3);
      final z = -random.nextDouble() * chunkLength;
      final r = 0.025 + random.nextDouble() * (i % 4 == 0 ? 0.025 : 0.07);
      k.ball(
        vm.Vector3(x, _height(x, z) + r * 0.2, z),
        vm.Vector3(r * 1.3, r * 0.75, r),
        vary(i.isEven ? _plaster : _clay, random, 0.3),
        segments: 6,
        rings: 4,
        rotation: vm.Quaternion.axisAngle(
          vm.Vector3(0, 1, 0),
          random.nextDouble() * math.pi,
        ),
      );
    }
    if (theme.green) return;
    // Yo'l chetidagi tosh bordyur, ustini joy-joyda qum bosgan.
    for (final side in [-1.0, 1.0]) {
      const blocks = 20;
      const length = chunkLength / blocks;
      for (var i = 0; i < blocks; i++) {
        k.box(
          vm.Vector3(
            side * (roadEdge + 0.2),
            0.13 + jitter(0.025),
            -(i + 0.5) * length,
          ),
          vm.Vector3(0.32, 0.26, length - 0.05),
          vary(_plaster, random, 0.16),
          yaw: jitter(0.02),
          roll: jitter(0.05),
        );
      }
      for (var i = 0; i < (theme.snowy ? 0 : 5); i++) {
        final x = side * (roadEdge + 0.45 + random.nextDouble() * 0.4);
        final z = -random.nextDouble() * chunkLength;
        for (var b = 0; b < 7; b++) {
          final a = b * 2 * math.pi / 7 + jitter(0.4);
          final reach = 0.07 + random.nextDouble() * 0.09;
          final from = vm.Vector3(x, sandHeight(x, z), z);
          k.rod(
            from,
            from +
                vm.Vector3(
                  math.cos(a) * reach,
                  0.16 + random.nextDouble() * 0.16,
                  math.sin(a) * reach,
                ),
            0.009,
            vary(const Color(0xFFA9A052), random, 0.3),
          );
        }
      }
    }
  }

  /// Uy old devori shu x da turadi.
  static const double front = 5.4;

  void _house(
    MeshKit k,
    MeshKit glazed,
    MeshKit glow,
    MeshKit wet,
    double side,
    double z,
    double length,
    math.Random random,
  ) {
    final height = 3.8 + random.nextInt(4) * 0.9;
    const depth = 5.0;
    final color = theme.houses[random.nextInt(theme.houses.length)];
    final cz = -z - length / 2;
    final width = length - 0.12;

    k.box(
      vm.Vector3(side * (front + depth / 2), height / 2, cz),
      vm.Vector3(depth, height, width),
      color,
    );
    if (theme.green) {
      SpringModels.roof(k, side, cz, width, height, theme.roof);
    } else {
      // Tom cheti va tishli devor.
      k.box(
        vm.Vector3(side * (front + depth / 2), height + 0.1, cz),
        vm.Vector3(depth + 0.3, 0.2, width + 0.06),
        theme.roof,
      );
      final teeth = (width / 1.2).floor();
      for (var i = 0; i < teeth; i++) {
        k.box(
          vm.Vector3(
            side * (front + 0.1),
            height + 0.42,
            cz - width / 2 + (i + 0.5) * width / teeth,
          ),
          vm.Vector3(0.3, 0.44, 0.55),
          color,
        );
      }
    }
    if (theme.snowy) WinterModels.roof(k, wet, side, cz, width, height, random);
    // Koshinli belbog'.
    final tiles = (width / 0.6).floor();
    for (var i = 0; i < tiles; i++) {
      glazed.box(
        vm.Vector3(
          side * (front - 0.03),
          height - 0.45,
          cz - width / 2 + (i + 0.5) * width / tiles,
        ),
        vm.Vector3(0.08, 0.34, width / tiles - 0.06),
        i.isEven ? _turquoise : _cobalt,
      );
    }
    // Eshik va derazalar.
    _arch(k, side, cz + width * 0.28, 1.15, 2.2, _wood);
    if (height > 4.4) {
      for (final offset in [-0.28, 0.04, 0.33]) {
        k.box(
          vm.Vector3(side * (front - 0.02), height - 1.45, cz + width * offset),
          vm.Vector3(0.12, 0.95, 0.72),
          _wood,
        );
        // Qishda derazalarda chiroq yonib turadi.
        (theme.snowy && random.nextInt(3) > 0 ? glow : k).box(
          vm.Vector3(side * (front - 0.05), height - 1.45, cz + width * offset),
          vm.Vector3(0.12, 0.75, 0.52),
          _shade,
        );
      }
    }
    if (theme.green) {
      SpringModels.houseGreenery(k, side, cz, width, height, random);
    }
    _stall(k, wet, side, cz - width * 0.2, random);
  }

  void _arch(
    MeshKit k,
    double side,
    double cz,
    double width,
    double height,
    Color door,
  ) {
    k.box(
      vm.Vector3(side * (front - 0.05), height / 2 + 0.1, cz),
      vm.Vector3(0.22, height + 0.2, width + 0.4),
      _cream,
    );
    k.box(
      vm.Vector3(side * (front - 0.1), height / 2, cz),
      vm.Vector3(0.22, height, width),
      door,
    );
    for (final s in [-0.25, 0.25]) {
      k.box(
        vm.Vector3(side * (front - 0.13), height / 2, cz + width * s),
        vm.Vector3(0.22, height * 0.75, width * 0.32),
        _woodDark,
      );
    }
  }

  /// Yo'l-yo'l soyabonli savdo rastasi.
  void _stall(
    MeshKit k,
    MeshKit wet,
    double side,
    double cz,
    math.Random random,
  ) {
    const width = 3.0;
    final color = _awningColors[random.nextInt(_awningColors.length)];
    const stripes = 6;
    const stripe = width / stripes;
    final xHigh = side * (front - 0.02);
    final xLow = side * (front - 1.35);
    for (var i = 0; i < stripes; i++) {
      final z0 = cz - width / 2 + i * stripe;
      final z1 = z0 + stripe;
      final c = i.isEven ? color : _cream;
      final corners = [
        vm.Vector3(xLow, 2.15, z1),
        vm.Vector3(xLow, 2.15, z0),
        vm.Vector3(xHigh, 2.75, z0),
        vm.Vector3(xHigh, 2.75, z1),
      ];
      k.quad(
        corners[0],
        corners[1],
        corners[2],
        corners[3],
        c,
        doubleSided: true,
      );
      k.quad(
        vm.Vector3(xLow, 1.9, z1),
        vm.Vector3(xLow, 1.9, z0),
        vm.Vector3(xLow, 2.15, z0),
        vm.Vector3(xLow, 2.15, z1),
        c,
        doubleSided: true,
      );
    }
    if (theme.snowy) {
      WinterModels.awning(k, wet, side, cz, width, xLow, xHigh);
    }
    // Soyabon tagiga qor tushmaydi.
    final settled = k.snow;
    k.snow = 0;
    for (final s in [-1.0, 1.0]) {
      k.cylinder(
        vm.Vector3(side * (front - 1.28), 0, cz + s * (width / 2 - 0.1)),
        2.14,
        0.05,
        0.05,
        _wood,
        segments: 6,
      );
    }
    k.box(
      vm.Vector3(side * (front - 0.65), 0.42, cz),
      vm.Vector3(0.95, 0.8, width - 0.5),
      _wood,
    );
    // Meva-chevalar va ziravorlar.
    const goods = [_saffron, _red, _green, Color(0xFF8E3B6B), _terracotta];
    for (var i = 0; i < 4; i++) {
      final c = goods[random.nextInt(goods.length)];
      k.cylinder(
        vm.Vector3(side * (front - 0.65), 0.82, cz - 0.95 + i * 0.63),
        0.42,
        0.29,
        0.02,
        c,
        segments: 9,
      );
    }
    k.snow = settled;
  }

  static void dome(
    MeshKit k,
    MeshKit glazed,
    vm.Vector3 base,
    double radius,
    Color color,
  ) {
    const profile = [
      (1.0, 0.0),
      (1.08, 0.22),
      (1.06, 0.5),
      (0.92, 0.82),
      (0.66, 1.1),
      (0.34, 1.32),
      (0.1, 1.48),
      (0.0, 1.6),
    ];
    // Silliq koshinda qor faqat tepada qoladi, moviy rang ko'rinib turadi.
    final settledFrom = glazed.snowFrom;
    glazed.snowFrom = 0.58;
    glazed.lathe(
      [for (final (r, y) in profile) vm.Vector2(r * radius, y * radius)],
      vm.Matrix4.translation(base),
      color,
      segments: 20,
      creaseAngle: null,
    );
    glazed.snowFrom = settledFrom;
    k.cylinder(
      base + vm.Vector3(0, radius * 1.55, 0),
      radius * 0.5,
      radius * 0.05,
      0,
      _saffron,
      segments: 6,
    );
  }

  void _domedShrine(
    MeshKit k,
    MeshKit glazed,
    double side,
    double z,
    double length,
  ) {
    final cz = -z - length / 2;
    final x = side * (front + 3.2);
    k.box(vm.Vector3(x, 2.4, cz), vm.Vector3(6.2, 4.8, length - 0.5), _plaster);
    // Baland peshtoq.
    k.box(
      vm.Vector3(side * (front - 0.1), 3.1, cz),
      vm.Vector3(0.7, 6.2, 4.2),
      _sand,
    );
    glazed.box(
      vm.Vector3(side * (front - 0.45), 3.15, cz),
      vm.Vector3(0.12, 5.8, 3.7),
      _cobalt,
    );
    k.box(
      vm.Vector3(side * (front - 0.5), 2.4, cz),
      vm.Vector3(0.12, 4.4, 2.6),
      _cream,
    );
    k.box(
      vm.Vector3(side * (front - 0.55), 1.7, cz),
      vm.Vector3(0.12, 3.2, 1.7),
      _shade,
    );
    k.cylinder(vm.Vector3(x, 4.8, cz), 1.3, 2.2, 2.2, _sand, segments: 20);
    glazed.cylinder(
      vm.Vector3(x, 5.5, cz),
      0.35,
      2.26,
      2.26,
      _cobalt,
      segments: 20,
    );
    dome(k, glazed, vm.Vector3(x, 6.1, cz), 2.15, _turquoise);
    _minaret(k, glazed, vm.Vector3(side * (front + 0.6), 0, cz - 2.75));
  }

  void _minaret(MeshKit k, MeshKit glazed, vm.Vector3 base) {
    k.cylinder(base, 9, 0.62, 0.42, _sand, segments: 12);
    for (final y in [2.6, 5.0, 7.4]) {
      glazed.cylinder(
        base + vm.Vector3(0, y, 0),
        0.4,
        0.62 - y * 0.018,
        0.62 - y * 0.018,
        y == 5.0 ? _turquoise : _cobalt,
        segments: 12,
      );
    }
    k.cylinder(
      base + vm.Vector3(0, 9, 0),
      0.35,
      0.45,
      0.72,
      _plaster,
      segments: 12,
    );
    k.cylinder(
      base + vm.Vector3(0, 9.35, 0),
      0.8,
      0.4,
      0.4,
      _cream,
      segments: 12,
    );
    dome(k, glazed, base + vm.Vector3(0, 10.15, 0), 0.46, _turquoise);
  }

  /// Devor ortidagi bog': sarv daraxtlari va tut.
  void _garden(
    MeshKit k,
    MeshKit glazed,
    double side,
    double z,
    double length,
    math.Random random,
    int variant,
  ) {
    final cz = -z - length / 2;
    if (theme.green) {
      SpringModels.garden(k, side, z, length, random);
      _gardenDome(k, glazed, side, cz);
      return;
    }
    if (theme.snowy && variant == 2) {
      WinterModels.snowman(k, vm.Vector3(side * 4.5, 0.2, cz + 1), side);
    }
    k.box(
      vm.Vector3(side * (front + 0.2), 0.75, cz),
      vm.Vector3(0.4, 1.5, length),
      _clay,
    );
    k.box(
      vm.Vector3(side * (front + 0.2), 1.58, cz),
      vm.Vector3(0.6, 0.16, length),
      _terracotta,
    );
    final count = (length / 2).floor();
    for (var i = 0; i < count; i++) {
      final tz = -z - (i + 0.5) * length / count;
      final tx = side * (front + 1.5 + random.nextDouble() * 1.6);
      if (i.isEven) {
        k.cylinder(vm.Vector3(tx, 0, tz), 1, 0.13, 0.11, _wood, segments: 6);
        k.ball(
          vm.Vector3(tx, 3.3, tz),
          vm.Vector3(0.75, 2.6, 0.75),
          _greenDark,
          segments: 9,
        );
      } else if (theme.snowy) {
        WinterModels.bareTree(k, vm.Vector3(tx, 0, tz), random);
      } else {
        k.cylinder(vm.Vector3(tx, 0, tz), 2.2, 0.2, 0.13, _wood, segments: 6);
        for (final (dx, dy, dz, r) in const [
          (0.0, 2.9, 0.0, 1.15),
          (0.7, 2.5, 0.35, 0.75),
          (-0.6, 2.6, -0.4, 0.8),
        ]) {
          k.ball(
            vm.Vector3(tx + dx, dy, tz + dz),
            vm.Vector3(r, r * 0.85, r),
            vary(_green, random, 0.2),
            segments: 9,
            rings: 6,
          );
        }
      }
    }
    _gardenDome(k, glazed, side, cz);
  }

  void _gardenDome(MeshKit k, MeshKit glazed, double side, double cz) {
    dome(k, glazed, vm.Vector3(side * (front + 6.2), 3.4, cz), 1.9, _cobalt);
    k.cylinder(
      vm.Vector3(side * (front + 6.2), 0, cz),
      3.4,
      1.9,
      1.9,
      _plaster,
      segments: 16,
    );
  }

  /// Ko'cha ustidagi koshinkor darvoza.
  void _gate(MeshKit k, MeshKit glazed) {
    const z = -20.0;
    for (final side in [-1.0, 1.0]) {
      k.box(vm.Vector3(side * 4.3, 3.1, z), vm.Vector3(1.3, 6.2, 1.5), _sand);
      glazed.box(
        vm.Vector3(side * 4.3, 3.4, z + 0.78),
        vm.Vector3(0.85, 4.6, 0.08),
        _cobalt,
      );
      dome(k, glazed, vm.Vector3(side * 4.3, 7.75, z), 0.62, _turquoise);
    }
    k.box(vm.Vector3(0, 6.95, z), vm.Vector3(9.9, 1.6, 1.5), _sand);
    if (theme.green) SpringModels.gateVines(k, z);
    for (var i = 0; i < 12; i++) {
      glazed.box(
        vm.Vector3(-4.4 + i * 0.8, 6.95, z + 0.78),
        vm.Vector3(0.66, 1.0, 0.08),
        i.isEven ? _turquoise : _cobalt,
      );
    }
  }

  /// Ko'cha ustiga tortilgan rangli fonuslar.
  void _lanterns(MeshKit k, MeshKit glazed, double z) {
    vm.Vector3 at(double t) =>
        vm.Vector3(-4.9 + t * 9.8, 6.5 - 4 * t * (1 - t) * 0.6, z);
    // Kamera taxminan 4.5 m gacha ko'tariladi, fonuslar undan baland turadi.
    for (final x in [-4.9, 4.9]) {
      k.cylinder(vm.Vector3(x, 0, z), 6.6, 0.09, 0.06, _wood, segments: 6);
    }
    const steps = 9;
    for (var i = 0; i < steps; i++) {
      k.rod(at(i / steps), at((i + 1) / steps), 0.025, _woodDark);
      if (i == 0) continue;
      final p = at(i / steps);
      k.cylinder(
        p - vm.Vector3(0, 0.22, 0),
        0.2,
        0.02,
        0.02,
        _woodDark,
        segments: 5,
      );
      glazed.ball(
        p - vm.Vector3(0, 0.42, 0),
        vm.Vector3(0.17, 0.22, 0.17),
        _awningColors[i % _awningColors.length],
        segments: 8,
        rings: 6,
      );
    }
  }

  /// Joyida turadigan to'siq (ot-arava alohida, `carriage.dart` da): old tomoni
  /// z = 0 da, uzunligi -Z bo'ylab.
  ModelPart obstacle(ObstacleKind kind) {
    final k = MeshKit(snow: theme.snowy ? 0.95 : 0);
    switch (kind) {
      case ObstacleKind.crates:
        _crates(k);
      case ObstacleKind.carpet:
        _carpet(k);
      case ObstacleKind.cart:
        _cart(k);
      case ObstacleKind.wagon:
        _wagon(k);
      case ObstacleKind.carriage:
        throw ArgumentError.value(kind, 'kind', 'harakatlanadi');
    }
    return k.part(materials.matte, Detail.prop);
  }

  void _crates(MeshKit k) {
    for (final x in [-0.43, 0.43]) {
      const w = 0.82;
      k.box(vm.Vector3(x, 0.28, -0.45), vm.Vector3(w, 0.5, 0.8), _woodDark);
      for (final y in [0.12, 0.3, 0.48]) {
        k.box(vm.Vector3(x, y, -0.04), vm.Vector3(w, 0.13, 0.06), _saffron);
        k.box(vm.Vector3(x, y, -0.86), vm.Vector3(w, 0.13, 0.06), _saffron);
      }
      for (final (dx, dz) in const [
        (-0.2, -0.27),
        (0.2, -0.27),
        (-0.2, -0.64),
        (0.2, -0.64),
      ]) {
        final center = vm.Vector3(x + dx, 0.68, dz);
        k.ball(center, vm.Vector3(0.21, 0.2, 0.2), _green, segments: 10);
        k.ball(
          center + vm.Vector3(0, 0.01, 0),
          vm.Vector3(0.06, 0.205, 0.215),
          _greenDark,
          segments: 8,
        );
      }
    }
  }

  void _carpet(MeshKit k) {
    const z = -0.175;
    for (final x in [-0.98, 0.98]) {
      k.cylinder(vm.Vector3(x, 0, z), 2.85, 0.065, 0.055, _wood, segments: 8);
      k.ball(
        vm.Vector3(x, 2.88, z),
        vm.Vector3.all(0.1),
        _saffron,
        segments: 8,
        rings: 6,
      );
      k.cylinder(vm.Vector3(x, 0, z), 0.12, 0.2, 0.14, _sandDark, segments: 8);
    }
    k.rod(vm.Vector3(-1, 2.66, z), vm.Vector3(1, 2.66, z), 0.045, _wood);
    // Gilam qatlam-qatlam ramkalardan iborat.
    void layer(double w, double h, double depth, Color c, [double y = 1.86]) {
      k.box(vm.Vector3(0, y, z), vm.Vector3(w, h, depth), c);
    }

    layer(1.72, 1.6, 0.08, _red);
    layer(1.5, 1.38, 0.1, _saffron);
    layer(1.4, 1.28, 0.12, _cobalt);
    layer(1.14, 1.02, 0.14, _cream);
    layer(1.06, 0.94, 0.16, _red);
    for (final (size, depth, c) in const [
      (0.56, 0.18, _saffron),
      (0.42, 0.2, _cobalt),
      (0.22, 0.22, _cream),
    ]) {
      k.box(
        vm.Vector3(0, 1.86, z),
        vm.Vector3(size, size, depth),
        c,
        roll: math.pi / 4,
      );
    }
    for (var i = 0; i < 12; i++) {
      k.box(
        vm.Vector3(-0.8 + i * 1.6 / 11, 0.99, z),
        vm.Vector3(0.05, 0.14, 0.05),
        _cream,
      );
    }
  }

  void _cart(MeshKit k) {
    k.box(vm.Vector3(0, 0.78, -1.35), vm.Vector3(1.36, 0.16, 2.4), _wood);
    for (final x in [-0.66, 0.66]) {
      k.box(vm.Vector3(x, 1.05, -1.35), vm.Vector3(0.08, 0.4, 2.4), _saffron);
      k.wheel(vm.Vector3(x * 1.17, 0.58, -1.4), 0.58, 0.12, _woodDark, _wood);
      k.box(
        vm.Vector3(x * 0.75, 0.66, -0.1),
        vm.Vector3(0.09, 0.09, 0.5),
        _woodDark,
      );
    }
    k.box(vm.Vector3(0, 1.05, -0.17), vm.Vector3(1.4, 0.4, 0.08), _turquoise);
    k.box(vm.Vector3(0, 1.05, -0.12), vm.Vector3(0.9, 0.16, 0.08), _cream);
    if (theme.green) return SpringModels.flowerLoad(k);
    final hay = theme.load;
    final hayDark = theme.loadDark;
    k.ball(
      vm.Vector3(0, 1.5, -1.35),
      vm.Vector3(0.78, 0.75, 1.18),
      hay,
      segments: 11,
      rings: 7,
    );
    k.ball(
      vm.Vector3(0.12, 1.98, -1.2),
      vm.Vector3(0.52, 0.52, 0.75),
      hayDark,
      segments: 10,
      rings: 6,
    );
    k.ball(
      vm.Vector3(-0.1, 2.15, -1.55),
      vm.Vector3(0.42, 0.42, 0.55),
      hay,
      segments: 10,
      rings: 6,
    );
  }

  void _wagon(MeshKit k) {
    k.box(vm.Vector3(0, 0.95, -3.25), vm.Vector3(1.6, 0.7, 6.4), _terracotta);
    k.box(vm.Vector3(0, 0.62, -3.25), vm.Vector3(1.66, 0.12, 6.46), _woodDark);
    k.box(vm.Vector3(0, 1.32, -3.25), vm.Vector3(1.7, 0.1, 6.46), _saffron);
    for (final z in [-1.15, -5.35]) {
      for (final x in [-0.8, 0.8]) {
        k.wheel(vm.Vector3(x, 0.52, z), 0.52, 0.13, _woodDark, _saffron);
      }
    }
    // Yarim aylana soyabon, rangli bo'laklardan.
    const arcs = 10;
    const bands = 7;
    const bandLength = 6.3 / bands;
    vm.Vector3 rim(int i, double z) {
      final a = math.pi * i / arcs;
      return vm.Vector3(math.cos(a) * 0.84, 1.37 + math.sin(a) * 1.68, z);
    }

    for (var b = 0; b < bands; b++) {
      final z0 = -0.1 - b * bandLength;
      final z1 = z0 - bandLength;
      final color = b.isEven ? _cream : _turquoise;
      for (var i = 0; i < arcs; i++) {
        k.quad(rim(i, z0), rim(i, z1), rim(i + 1, z1), rim(i + 1, z0), color);
      }
    }
    for (final (z, front) in const [(-0.1, true), (-6.4, false)]) {
      for (var i = 0; i < arcs; i++) {
        final center = vm.Vector3(0, 1.37, z);
        final a = rim(i, z);
        final b = rim(i + 1, z);
        // Ikki uchburchak o'rniga o'rtasi bo'lingan to'rtburchak.
        final mid = (a + b) * 0.5;
        if (front) {
          k.quad(center, a, mid, b, i.isEven ? _red : _terracotta);
        } else {
          k.quad(center, b, mid, a, _terracotta);
        }
      }
    }
    k.ball(vm.Vector3(0, 1.9, -0.12), vm.Vector3(0.24, 0.24, 0.08), _saffron);
  }

  /// Tanga: chekkasi bo'rtgan yupqa disk, o'qi Z bo'ylab.
  static Geometry coin() {
    final k = MeshKit();
    final m = vm.Matrix4.rotationX(math.pi / 2);
    k.lathe(
      [
        vm.Vector2(0, -0.035),
        vm.Vector2(0.23, -0.035),
        vm.Vector2(0.25, -0.06),
        vm.Vector2(0.33, -0.06),
        vm.Vector2(0.35, -0.03),
        vm.Vector2(0.35, 0.03),
        vm.Vector2(0.33, 0.06),
        vm.Vector2(0.25, 0.06),
        vm.Vector2(0.23, 0.035),
        vm.Vector2(0, 0.035),
      ],
      m,
      const Color(0xFFFFFFFF),
      segments: 20,
    );
    k.box(
      vm.Vector3.zero(),
      vm.Vector3(0.17, 0.17, 0.11),
      const Color(0xFFFFFFFF),
      roll: math.pi / 4,
    );
    return k.build();
  }
}
