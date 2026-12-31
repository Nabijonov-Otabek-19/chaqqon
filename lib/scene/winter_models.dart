import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:vector_math/vector_math.dart' as vm;

import 'bazaar_models.dart';
import 'mesh_kit.dart';
import 'sculpt.dart';

/// Qorli shaharga xos bezaklar.
abstract final class WinterModels {
  static const _snow = Color(0xFFF1F6FD);
  static const _ice = Color(0xFFBFE3F5);
  static const _wood = Color(0xFF5E4130);
  static const _coal = Color(0xFF2A211F);

  /// Osilib turgan muz so'zagi: [top] yuqori nuqtasi.
  static void _icicle(MeshKit wet, vm.Vector3 top, double length, double r) =>
      wet.cylinder(
        top - vm.Vector3(0, length, 0),
        length,
        0,
        r,
        _ice,
        segments: 6,
      );

  /// Tomdagi qalin qor va chetidagi muzlar.
  static void roof(
    MeshKit k,
    MeshKit wet,
    double side,
    double cz,
    double width,
    double height,
    math.Random random,
  ) {
    const front = BazaarModels.front;
    // Tishli devor ustidagi qor yostiqchalari.
    final teeth = (width / 1.2).floor();
    for (var i = 0; i < teeth; i++) {
      final z = cz - width / 2 + (i + 0.5) * width / teeth;
      k.ball(
        vm.Vector3(side * (front + 0.1), height + 0.66, z),
        vm.Vector3(0.24, 0.12 + random.nextDouble() * 0.06, 0.36),
        _snow,
        segments: 10,
        rings: 6,
      );
    }
    k.box(
      vm.Vector3(side * (front + 2.6), height + 0.3, cz),
      vm.Vector3(4.6, 0.3, width - 0.1),
      _snow,
    );
    for (var z = -width / 2 + 0.2; z < width / 2; z += 0.3) {
      if (random.nextInt(3) == 0) continue;
      _icicle(
        wet,
        vm.Vector3(side * (front - 0.12), height + 0.02, cz + z),
        0.14 + random.nextDouble() * 0.32,
        0.03,
      );
    }
    // Devor tagiga uyilib qolgan qor.
    for (var i = 0; i < 4; i++) {
      final r = 0.35 + random.nextDouble() * 0.35;
      k.ball(
        vm.Vector3(
          side * (front - 0.05),
          0.18,
          cz + (random.nextDouble() - 0.5) * width * 0.9,
        ),
        vm.Vector3(r * 0.9, r * 0.75, r * 1.7),
        _snow,
        segments: 12,
        rings: 7,
      );
    }
  }

  /// Rasta soyabonini bosgan qor. Rangli hoshiya ochiq qoladi.
  static void awning(
    MeshKit k,
    MeshKit wet,
    double side,
    double cz,
    double width,
    double xLow,
    double xHigh,
  ) {
    final pillow = Sculpt();
    // Pastdan yuqoriga uch qator, orasi silliq qo'shilib ketadi.
    for (final (t, r) in const [(0.3, 0.13), (0.58, 0.17), (0.86, 0.15)]) {
      vm.Vector3 p(double z) =>
          vm.Vector3(xLow + (xHigh - xLow) * t, 2.13 + 0.6 * t, cz + z);
      final half = width / 2 - 0.1;
      pillow
        ..limb(p(-half), p(0.1), r, r * 1.15, _snow, blend: 0.22)
        ..limb(p(0.1), p(half), r * 1.15, r * 0.95, _snow, blend: 0.22);
    }
    k.sculpt(pillow, cell: 0.06);
    for (var i = 0; i < 9; i++) {
      _icicle(
        wet,
        vm.Vector3(xLow, 1.91, cz - width / 2 + 0.15 + i * (width - 0.3) / 8),
        0.1 + 0.12 * (0.5 + 0.5 * math.sin(i * 4.7 + cz)),
        0.02,
      );
    }
  }

  /// Barglari to'kilgan, shoxlarini qor bosgan daraxt.
  static void bareTree(MeshKit k, vm.Vector3 base, math.Random random) {
    void branch(vm.Vector3 from, vm.Vector3 way, double radius, int level) {
      final to = from + way;
      k.rod(from, to, radius, _wood);
      if (level == 0) {
        k.ball(to, vm.Vector3(0.13, 0.08, 0.13), _snow, segments: 7, rings: 5);
        return;
      }
      final turn = random.nextDouble() * math.pi;
      for (var i = 0; i < 3; i++) {
        final a = turn + i * 2 * math.pi / 3;
        final spread = way.length * 0.55;
        branch(
          to,
          vm.Vector3(
            math.cos(a) * spread,
            way.length * (0.42 + random.nextDouble() * 0.2),
            math.sin(a) * spread,
          ),
          radius * 0.6,
          level - 1,
        );
      }
    }

    branch(base, vm.Vector3(0.05, 1.7, 0), 0.13, 3);
  }

  /// Do'ppi kiygan qorbobo.
  static void snowman(MeshKit k, vm.Vector3 at, double side) {
    // Yo'lga (ichkariga) va yuguruvchiga qarab turadi.
    final look = vm.Vector3(-side * 0.75, 0, 0.66);
    final across = vm.Vector3(look.z, 0, -look.x);
    vm.Vector3 p(double out, double right, double y) =>
        at + look * out + across * right + vm.Vector3(0, y, 0);

    k.sculpt(
      Sculpt()
        ..blob(p(0, 0, 0.32), vm.Vector3(0.44, 0.4, 0.44), _snow, blend: 0.05)
        ..blob(p(0, 0, 0.88), vm.Vector3(0.33, 0.31, 0.33), _snow, blend: 0.05)
        ..blob(p(0, 0, 1.32), vm.Vector3(0.235, 0.225, 0.235), _snow),
      cell: 0.035,
    );
    final settled = k.snow;
    k.snow = 0;
    void dot(vm.Vector3 center, double r) =>
        k.ball(center, vm.Vector3.all(r), _coal, segments: 8, rings: 6);
    for (final x in const [-0.085, 0.085]) {
      dot(p(0.205, x, 1.38), 0.028);
    }
    for (var i = -2; i <= 2; i++) {
      dot(p(0.212, i * 0.04, 1.235 + i.abs() * 0.012), 0.014);
    }
    for (final y in const [0.76, 0.9, 1.04]) {
      dot(p(y == 0.9 ? 0.33 : 0.3, 0, y), 0.03);
    }
    k
      ..sculpt(
        Sculpt()..limb(
          p(0.2, 0, 1.31),
          p(0.44, 0, 1.29),
          0.038,
          0.008,
          const Color(0xFFF08A2C),
        ),
        cell: 0.012,
      )
      ..ring(p(0, 0, 1.12), 0.2, 0.055, 0.05, const Color(0xFFD23B2E))
      ..box(
        p(0.27, 0.13, 0.96),
        vm.Vector3(0.1, 0.32, 0.1),
        const Color(0xFFD23B2E),
      )
      ..cylinder(p(0, 0, 1.48), 0.16, 0.2, 0.17, const Color(0xFF1E6B4A))
      ..ring(p(0, 0, 1.495), 0.2, 0.012, 0.016, const Color(0xFFFFFFFF));
    for (final s in const [-1.0, 1.0]) {
      final hand = p(0.1, s * 0.72, 1.14);
      k
        ..rod(p(0, s * 0.28, 0.95), hand, 0.02, _wood)
        ..rod(hand, hand + vm.Vector3(0, 0.12, 0.05), 0.011, _wood)
        ..rod(hand, hand + across * (s * 0.1), 0.011, _wood);
    }
    k.snow = settled;
  }
}
