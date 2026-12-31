import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart' show MeshData;
import 'package:vector_math/vector_math.dart' as vm;

import '../game/config.dart';
import 'bazaar_models.dart';
import 'mesh_kit.dart';
import 'sculpt.dart';

/// Bahorgi yashil shaharga xos yer, daraxtlar va gullar.
abstract final class SpringModels {
  static const _leaf = Color(0xFF6FAE3E);
  static const _leafDark = Color(0xFF3F7F35);
  static const _leafLight = Color(0xFF9CCB57);
  static const _pink = Color(0xFFF79CBE);
  static const _pinkLight = Color(0xFFFFD3E0);
  static const _white = Color(0xFFFFF7F2);
  static const _bark = Color(0xFF6A4A36);
  static const _stone = Color(0xFFE7DCC6);
  static const _red = Color(0xFFE23A33);
  static const _yellow = Color(0xFFFFCF3A);
  static const _purple = Color(0xFF9A62C9);

  static const _flowers = [_red, _yellow, _pink, _white, _purple];

  static double _step(double from, double to, double v) {
    final t = ((v - from) / (to - from)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  // Ariq: yo'l bilan yo'lka orasidagi suv.
  static const double _ditchFrom = BazaarModels.roadEdge + 0.12;
  static const double _ditchTo = BazaarModels.roadEdge + 0.52;

  static double _bumps(double x, double z) =>
      0.012 * BazaarModels.wave(z, 5, x * 1.9) +
      0.01 * BazaarModels.wave(z, 9, -x * 2.7);

  /// Tuproq yo'l: g'ildirak izlari va yon tomondagi ariq o'zani.
  static double pathHeight(double x, double z) {
    final a = x.abs();
    final ditch =
        _step(_ditchFrom - 0.12, _ditchFrom + 0.04, a) *
        (1 - _step(_ditchTo - 0.04, _ditchTo + 0.12, a));
    return _bumps(x, z) - 0.035 * BazaarModels.rut(x, z) - 0.2 * ditch;
  }

  /// Maysa: yo'lkada, ariq bo'yida va yo'laklar orasida yo'ldan baland chiqadi.
  static double lawnHeight(double x, double z) =>
      pathHeight(x, z) + lawnAbovePath(x, z);

  /// Maysa yo'ldan qancha baland. Manfiy bo'lsa, u tuproq ostida.
  static double lawnAbovePath(double x, double z) {
    final a = x.abs();
    final ragged =
        0.06 * BazaarModels.wave(z, 7, x) +
        0.05 * BazaarModels.wave(z, 13, x * 2) +
        0.03 * BazaarModels.wave(z, 29, x * 3);
    final between = (a - GameConfig.laneWidth / 2).abs();
    final strip = 1 - _step(0.2, 0.42, between + ragged);
    final edge =
        _step(
          BazaarModels.roadEdge - 0.42,
          BazaarModels.roadEdge - 0.16,
          a + ragged,
        ) *
        (1 - _step(_ditchFrom - 0.1, _ditchFrom, a));
    final walk = _step(_ditchTo, _ditchTo + 0.1, a);
    final cover = math.max(walk, math.max(strip, edge));
    return -0.05 + 0.085 * cover + 0.05 * walk;
  }

  static Color lawnTint(double x, double z) {
    final patch =
        0.5 +
        0.5 * BazaarModels.wave(z, 3, x * 0.8) * BazaarModels.wave(z, 2, x);
    return Color.from(
      alpha: 1,
      red: 0.88 + 0.12 * patch,
      green: 0.9 + 0.1 * patch,
      blue: 0.82,
    );
  }

  /// Ariq, uning toshlari, maysa tutamlari va gullar.
  static void verge(MeshKit k, MeshKit wet, math.Random random) {
    const length = BazaarModels.chunkLength;
    double jitter(double amount) => (random.nextDouble() - 0.5) * 2 * amount;
    for (final side in const [-1.0, 1.0]) {
      final inner = side * _ditchFrom, outer = side * _ditchTo;
      wet.floor(
        math.min(inner, outer),
        math.max(inner, outer),
        -length,
        0,
        -0.07,
        const Color(0xFF4FA9BE),
      );
      const stones = 30;
      for (var i = 0; i < stones; i++) {
        for (final x in [inner, outer]) {
          k.ball(
            vm.Vector3(
              x + jitter(0.02),
              -0.02 + jitter(0.012),
              -(i + 0.5) * length / stones + jitter(0.05),
            ),
            vm.Vector3(0.1, 0.09, 0.36 + jitter(0.06)),
            BazaarModels.vary(_stone, random, 0.22),
            segments: 7,
            rings: 4,
          );
        }
      }
      // Yo'lkadagi gullar.
      for (var i = 0; i < 46; i++) {
        final x = side * (_ditchTo + 0.2 + random.nextDouble() * 1.25);
        _flower(k, x, -random.nextDouble() * length, random);
      }
    }
    // Yo'laklar orasidagi va chetdagi maysa tutamlari.
    for (var i = 0; i < 120; i++) {
      final side = random.nextBool() ? 1.0 : -1.0;
      final x =
          side *
          (i % 3 == 0
              ? GameConfig.laneWidth / 2 + jitter(0.24)
              : _ditchTo + 0.12 + random.nextDouble() * 1.4);
      final z = -random.nextDouble() * length;
      final from = vm.Vector3(x, lawnHeight(x, z) - 0.01, z);
      for (var b = 0; b < 5; b++) {
        k.blade(
          from + vm.Vector3(jitter(0.04), 0, jitter(0.04)),
          from +
              vm.Vector3(
                jitter(0.11),
                (i % 3 == 0 ? 0.07 : 0.13) + random.nextDouble() * 0.08,
                jitter(0.11),
              ),
          0.022,
          BazaarModels.vary(b.isEven ? _leaf : _leafLight, random, 0.25),
        );
      }
    }
  }

  /// Lola: poya, ikki barg va kosacha.
  static void _flower(MeshKit k, double x, double z, math.Random random) {
    final base = vm.Vector3(x, lawnHeight(x, z), z);
    final height = 0.16 + random.nextDouble() * 0.12;
    final top = base + vm.Vector3(0.02, height, 0.01);
    k
      ..blade(base, top, 0.016, _leafDark)
      ..blade(base, base + vm.Vector3(0.07, height * 0.6, 0.03), 0.03, _leaf)
      ..blade(base, base + vm.Vector3(-0.06, height * 0.5, 0.04), 0.03, _leaf)
      ..ball(
        top + vm.Vector3(0, 0.025, 0),
        vm.Vector3(0.036, 0.046, 0.036),
        BazaarModels.vary(
          _flowers[random.nextInt(_flowers.length)],
          random,
          0.1,
        ),
        segments: 6,
        rings: 4,
      );
  }

  /// Daraxt toji qoliplari: bir marta yasalib, ko'p joyga qo'yiladi.
  static final List<MeshData> _crowns = [
    for (final (light, dark) in const [
      (_pinkLight, _pink),
      (_white, _pinkLight),
      (_leafLight, _leaf),
    ])
      _crown(light, dark),
  ];

  static MeshData _crown(Color light, Color dark) {
    final random = math.Random(light.toARGB32() & 0xffff);
    final sculpt = Sculpt(fur: 1.6)
      ..blob(vm.Vector3.zero(), vm.Vector3(0.8, 0.62, 0.8), dark);
    for (var i = 0; i < 11; i++) {
      final a = i * 2.4;
      final y = -0.35 + i * 0.09;
      final out = 0.62 * math.sqrt(math.max(0, 1 - y * y));
      sculpt.blob(
        vm.Vector3(math.cos(a) * out, y, math.sin(a) * out),
        vm.Vector3.all(0.3 + random.nextDouble() * 0.14),
        i.isEven ? light : dark,
        blend: 0.05,
        edge: 0.12,
      );
    }
    return sculpt.build(cell: 0.13);
  }

  /// [kind]: 0 pushti gulli, 1 oq gulli, 2 yashil.
  static void tree(
    MeshKit k,
    vm.Vector3 at,
    int kind,
    double size,
    math.Random random,
  ) {
    final top = at + vm.Vector3(0.06, 2.1, 0) * size;
    k.cylinder(at, 1.9 * size, 0.13 * size, 0.08 * size, _bark, segments: 7);
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2 + 0.5;
      k.rod(
        at + vm.Vector3(0, 1.5 * size, 0),
        top + vm.Vector3(math.cos(a) * 0.5, 0.35, math.sin(a) * 0.5) * size,
        0.045 * size,
        _bark,
      );
    }
    k.stamp(
      _crowns[kind],
      vm.Matrix4.compose(
        top + vm.Vector3(0, 0.55 * size, 0),
        vm.Quaternion.axisAngle(
          vm.Vector3(0, 1, 0),
          random.nextDouble() * 2 * math.pi,
        ),
        vm.Vector3(1.08, 0.95, 1.08) * size,
      ),
    );
    // Tagiga to'kilgan yaproqlar.
    if (kind == 2) return;
    for (var i = 0; i < 16; i++) {
      final a = random.nextDouble() * 2 * math.pi;
      final r = random.nextDouble() * 1.1 * size;
      final x = at.x + math.cos(a) * r, z = at.z + math.sin(a) * r;
      k.ball(
        vm.Vector3(x, lawnHeight(x, z) + 0.012, z),
        vm.Vector3(0.04, 0.008, 0.03),
        kind == 0 ? _pink : _white,
        segments: 5,
        rings: 3,
      );
    }
  }

  /// Sopol cherepitsali nishab tom.
  static void roof(
    MeshKit k,
    double side,
    double cz,
    double width,
    double height,
    Color color,
  ) {
    const front = BazaarModels.front;
    final eave = side * (front - 0.42);
    final ridge = side * (front + 2.5);
    final back = side * (front + 5.3);
    final half = width / 2 + 0.05;
    final top = height + 1.35;
    vm.Vector3 p(double x, double y, double z) => vm.Vector3(x, y, cz + z);

    void slope(double low) {
      final a = p(low, height, half), b = p(low, height, -half);
      final c = p(ridge, top, -half), d = p(ridge, top, half);
      k.quad(a, b, c, d, color, doubleSided: true);
    }

    slope(eave);
    slope(back);
    for (final z in [-half + 0.06, half - 0.06]) {
      k.quad(
        p(side * front, height, z),
        p(ridge, top - 0.05, z),
        p(ridge, top - 0.05, z),
        p(back, height, z),
        const Color(0xFFF3E6CC),
        doubleSided: true,
      );
    }
    // Cherepitsa qatorlari.
    final rows = (width / 0.42).floor();
    for (var i = 0; i <= rows; i++) {
      final z = -half + i * 2 * half / rows;
      k.rod(
        p(eave, height + 0.02, z),
        p(ridge, top + 0.02, z),
        0.055,
        i.isEven ? color : Color.lerp(color, const Color(0xFFFFC9A0), 0.22)!,
      );
    }
    k
      ..rod(p(ridge, top + 0.04, -half), p(ridge, top + 0.04, half), 0.1, color)
      ..box(
        p(side * (front - 0.36), height - 0.06, 0),
        vm.Vector3(0.1, 0.13, width),
        const Color(0xFF7D4E2D),
      );
  }

  /// Uy oldidagi daraxt, devorga chirmashgan pechak va deraza tagidagi gullar.
  static void houseGreenery(
    MeshKit k,
    double side,
    double cz,
    double width,
    double height,
    math.Random random,
  ) {
    const front = BazaarModels.front;
    tree(
      k,
      vm.Vector3(side * 4.72, 0.05, cz + width / 2 - 0.35),
      random.nextInt(3),
      0.92 + random.nextDouble() * 0.2,
      random,
    );
    // Pechak burchakdan yuqoriga siyraklashib boradi.
    for (var i = 0; i < 54; i++) {
      final up = math.pow(random.nextDouble(), 1.3) * (height - 0.7);
      final spread = 1.25 * (1 - up / height) + 0.25;
      final r = 0.09 + random.nextDouble() * 0.09;
      k.ball(
        vm.Vector3(
          side * (front - 0.03),
          0.1 + up,
          cz - width / 2 + 0.1 + random.nextDouble() * spread,
        ),
        vm.Vector3(0.07, r, r * 1.1),
        BazaarModels.vary(i % 3 == 0 ? _leafLight : _leafDark, random, 0.25),
        segments: 6,
        rings: 4,
      );
    }
    if (height <= 4.4) return;
    for (final offset in const [-0.28, 0.04, 0.33]) {
      final z = cz + width * offset;
      final y = height - 2.02;
      k.box(
        vm.Vector3(side * (front - 0.17), y, z),
        vm.Vector3(0.24, 0.16, 0.86),
        const Color(0xFF8A5632),
      );
      for (var i = 0; i < 9; i++) {
        k.ball(
          vm.Vector3(
            side * (front - 0.17 - random.nextDouble() * 0.09),
            y + 0.12 + random.nextDouble() * 0.09,
            z - 0.36 + i * 0.09,
          ),
          vm.Vector3.all(0.065),
          i.isEven ? _leaf : _flowers[random.nextInt(_flowers.length)],
          segments: 6,
          rings: 4,
        );
      }
    }
  }

  /// Past g'ishtin devorsiz, ochiq gullagan bog'.
  static void garden(
    MeshKit k,
    double side,
    double z,
    double length,
    math.Random random,
  ) {
    const front = BazaarModels.front;
    final cz = -z - length / 2;
    // Tekis qirqilgan butazor.
    k.sculpt(
      Sculpt(fur: 1.5)..limb(
        vm.Vector3(side * (front + 0.1), 0.32, -z - 0.4),
        vm.Vector3(side * (front + 0.1), 0.32, -z - length + 0.4),
        0.36,
        0.36,
        _leafDark,
      ),
      cell: 0.12,
    );
    final count = (length / 2.1).floor();
    for (var i = 0; i < count; i++) {
      tree(
        k,
        vm.Vector3(
          side * (front + 1.6 + (i.isOdd ? 1.7 : 0)),
          0.05,
          -z - (i + 0.5) * length / count,
        ),
        i % 3,
        1.15 + random.nextDouble() * 0.3,
        random,
      );
    }
    // Lola pushtalari.
    for (var row = 0; row < 3; row++) {
      final color = [_red, _yellow, _pink][row];
      final n = (length / 0.24).floor();
      for (var i = 0; i < n; i++) {
        final x = side * (front - 0.42 - row * 0.19);
        final fz = cz + (i - n / 2 + 0.5) * 0.24;
        final base = vm.Vector3(x, lawnHeight(x, fz), fz);
        k
          ..blade(base, base + vm.Vector3(0.01, 0.24, 0), 0.03, _leafDark)
          ..ball(
            base + vm.Vector3(0.01, 0.27, 0),
            vm.Vector3(0.045, 0.06, 0.045),
            BazaarModels.vary(color, random, 0.14),
            segments: 6,
            rings: 4,
          );
      }
    }
  }

  /// Yo'l ustidagi arkaning chetlari va tepasiga chirmashgan gullar.
  static void passageVines(MeshKit k, double outer, double top) {
    final random = math.Random(8);
    for (var i = 0; i < 110; i++) {
      final side = i.isEven ? 1.0 : -1.0;
      // Pastda qalin, tepada siyrak; ravoqlar oldi ochiq qoladi.
      final climb = i % 3 > 0;
      final x = climb
          ? side * (outer - random.nextDouble() * 0.34)
          : side * random.nextDouble() * outer;
      final y = climb
          ? top * math.pow(random.nextDouble(), 1.3)
          : top + 0.02 + random.nextDouble() * 0.16;
      final r = 0.09 + random.nextDouble() * 0.1;
      k.ball(
        vm.Vector3(x, y, 0.08 + random.nextDouble() * 0.06),
        vm.Vector3(r, r, 0.08),
        i % 5 == 0
            ? (i % 10 == 0 ? _pink : _white)
            : BazaarModels.vary(i % 4 < 2 ? _leaf : _leafDark, random, 0.2),
        segments: 7,
        rings: 4,
      );
    }
  }

  /// Darvozaga chirmashgan gulli tok.
  static void gateVines(MeshKit k, double z) {
    final random = math.Random(3);
    for (var i = 0; i < 150; i++) {
      final t = random.nextDouble();
      // Bir ustundan tepaga, u yerdan ikkinchi ustunga.
      final (x, y) = t < 0.3
          ? (-3.75 + random.nextDouble() * 0.3, t / 0.3 * 6.1)
          : t > 0.7
          ? (3.75 - random.nextDouble() * 0.3, (1 - t) / 0.3 * 6.1)
          : (-3.9 + (t - 0.3) / 0.4 * 7.8, 6.12 + random.nextDouble() * 0.3);
      final r = 0.1 + random.nextDouble() * 0.12;
      k.ball(
        vm.Vector3(x, y, z + 0.8 + random.nextDouble() * 0.08),
        vm.Vector3(r, r, 0.09),
        i % 4 == 0
            ? (i % 8 == 0 ? _pink : _white)
            : BazaarModels.vary(i.isEven ? _leaf : _leafDark, random, 0.2),
        segments: 7,
        rings: 4,
      );
    }
  }

  /// Aravadagi gullar uyumi. O'lchami yoz faslidagi somon bilan bir xil.
  static void flowerLoad(MeshKit k) {
    k.sculpt(
      Sculpt(fur: 1.4)
        ..blob(
          vm.Vector3(0, 1.5, -1.35),
          vm.Vector3(0.74, 0.7, 1.14),
          _leafDark,
        )
        ..blob(vm.Vector3(0, 2.05, -1.35), vm.Vector3(0.5, 0.5, 0.72), _leaf),
      cell: 0.1,
    );
    final random = math.Random(9);
    for (var i = 0; i < 120; i++) {
      final a = random.nextDouble() * 2 * math.pi;
      final up = random.nextDouble();
      final upper = i % 3 == 0;
      final ring = math.sqrt(1 - up * up);
      final center = upper
          ? vm.Vector3(
              math.cos(a) * ring * 0.52,
              2.05 + up * 0.52,
              -1.35 + math.sin(a) * ring * 0.74,
            )
          : vm.Vector3(
              math.cos(a) * ring * 0.76,
              1.5 + up * 0.72,
              -1.35 + math.sin(a) * ring * 1.17,
            );
      k.ball(
        center,
        vm.Vector3.all(0.075 + random.nextDouble() * 0.04),
        _flowers[i % _flowers.length],
        segments: 6,
        rings: 4,
      );
    }
  }
}
