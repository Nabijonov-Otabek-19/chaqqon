import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'character_rig.dart';
import 'mesh_kit.dart';
import 'snack_act.dart';

/// Intro sahnasi: mevali arava va uloqtirilgan mevalar.
///
/// Qahramon (0, 0, 0) da, arava uning chap yonida. Yugurish boshlangach sahna
/// ko'cha bilan birga orqada qoladi.
class IntroStall {
  IntroStall(SceneMaterials materials) {
    final kit = MeshKit();
    _cart(kit);
    node.add(
      Node(mesh: Mesh(kit.build(), materials.matte))..position = _cartAt,
    );
    for (final stage in SnackStage.values.skip(1)) {
      _thrown[stage] = _Thrown(snack(stage, materials)..visible = false);
      node.add(_thrown[stage]!.node);
    }
  }

  static const _wood = Color(0xFF7D4E2D);
  static const _woodDark = Color(0xFF553320);
  static const _turquoise = Color(0xFF17A2A8);
  static const _cream = Color(0xFFFFF1D6);
  static const _red = Color(0xFFD9352B);
  static const _saffron = Color(0xFFF1A52B);
  static const _green = Color(0xFF4E8B45);
  static const _purple = Color(0xFF6B2D78);

  /// Bundan keyin sahna kamera ortida qoladi.
  static const double _hideAfter = 14;

  static final vm.Vector3 _cartAt = vm.Vector3(-1.24, 0, 0.55);

  /// Qahramon meva oladigan nuqta.
  static final vm.Vector3 pile = vm.Vector3(-0.72, 1.03, 0.12);

  final Node node = Node();
  final Map<SnackStage, _Thrown> _thrown = {};

  /// Olma: butun, tishlangan yoki o'zagi.
  static Node snack(SnackStage stage, SceneMaterials materials) {
    final k = MeshKit();
    final core = stage == SnackStage.core;
    if (core) {
      k
        ..cylinder(vm.Vector3(0, -0.07, 0), 0.14, 0.035, 0.035, _cream)
        ..ball(vm.Vector3(0, -0.07, 0), vm.Vector3(0.065, 0.03, 0.065), _red)
        ..ball(vm.Vector3(0, 0.07, 0), vm.Vector3(0.065, 0.03, 0.065), _red);
    } else {
      k.ball(vm.Vector3.zero(), vm.Vector3(0.115, 0.105, 0.115), _red);
    }
    if (stage == SnackStage.bitten) {
      k.ball(
        // Tishlangan joy kameraga ko'rinadigan tomonda.
        vm.Vector3(0.05, 0.035, -0.02),
        vm.Vector3(0.076, 0.076, 0.076),
        _cream,
      );
    }
    k
      ..rod(vm.Vector3(0, 0.08, 0), vm.Vector3(0.01, 0.17, 0), 0.01, _woodDark)
      ..ball(
        vm.Vector3(-0.045, 0.15, 0),
        vm.Vector3(0.05, 0.015, 0.028),
        _green,
      );
    return Node(mesh: Mesh(k.build(), materials.matte));
  }

  /// Mevani [from] nuqtadan (qahramon koordinatasida) uloqtiradi.
  void toss(SnackStage stage, vm.Vector3 from, double distance) =>
      _thrown[stage]!.start(from - vm.Vector3(0, 0, distance));

  void update(double distance, double dt) {
    node
      ..visible = distance < _hideAfter
      ..position = vm.Vector3(0, 0, distance);
    if (!node.visible) return;
    for (final item in _thrown.values) {
      item.update(dt);
    }
  }

  static void _cart(MeshKit k) {
    const halfX = 0.55;
    const halfZ = 0.85;
    k
      ..box(vm.Vector3(0, 0.62, 0), vm.Vector3(1.1, 0.1, 1.7), _wood)
      ..box(vm.Vector3(0, 0.76, -halfZ), vm.Vector3(1.14, 0.26, 0.06), _wood)
      ..box(vm.Vector3(0, 0.76, halfZ), vm.Vector3(1.14, 0.26, 0.06), _wood);
    for (final x in [-1.0, 1.0]) {
      k
        ..box(
          vm.Vector3(x * halfX, 0.76, 0),
          vm.Vector3(0.06, 0.26, 1.7),
          _turquoise,
        )
        ..wheel(vm.Vector3(x * 0.6, 0.4, 0.2), 0.4, 0.08, _woodDark, _saffron)
        // Orqaga qaragan dastalar.
        ..rod(
          vm.Vector3(x * 0.42, 0.64, 0.8),
          vm.Vector3(x * 0.42, 0.78, 1.5),
          0.035,
          _woodDark,
        )
        ..box(
          vm.Vector3(x * 0.42, 0.3, -0.72),
          vm.Vector3(0.08, 0.6, 0.08),
          _woodDark,
        );
    }
    // Old taxtadagi naqsh.
    for (var i = 0; i < 5; i++) {
      k.box(
        vm.Vector3(-0.4 + i * 0.2, 0.77, -halfZ - 0.035),
        vm.Vector3(0.12, 0.12, 0.02),
        i.isEven ? _saffron : _cream,
        roll: math.pi / 4,
      );
    }
    final random = math.Random(7);
    // Mevalar qavat-qavat uyilgan, har bo'limda o'z mevasi.
    void heap(
      double z,
      int across,
      double radius,
      Color color, {
      double stretch = 1,
      Color? leaf,
      int layers = 3,
    }) {
      for (var layer = 0; layer < layers; layer++) {
        final count = across - layer;
        final step = 0.96 / across;
        for (var i = 0; i < count; i++) {
          final center = vm.Vector3(
            (i - (count - 1) / 2) * step + (random.nextDouble() - 0.5) * 0.02,
            0.7 + radius + layer * radius * 1.45,
            z + (random.nextDouble() - 0.5) * 0.04,
          );
          k.ball(
            center,
            vm.Vector3(radius, radius * 0.94, radius * stretch),
            color,
            segments: 12,
            rings: 8,
          );
          if (leaf != null) {
            k.ball(
              center + vm.Vector3(0.02, radius * 0.97, 0),
              vm.Vector3(0.045, 0.014, 0.025),
              leaf,
              segments: 6,
              rings: 4,
            );
          }
        }
      }
    }

    heap(-0.68, 5, 0.115, _red, leaf: _green);
    heap(-0.46, 5, 0.115, _red, leaf: _green);
    heap(-0.12, 3, 0.18, _saffron, stretch: 1.25, layers: 2);
    heap(0.25, 6, 0.1, _purple);
    heap(0.43, 6, 0.1, _purple);
    heap(0.67, 3, 0.18, _green, layers: 1);
  }
}

/// Uloqtirilgan meva: yoy bo'ylab uchib, yerda bir-ikki sakraydi.
class _Thrown {
  _Thrown(this.node);

  static const double _radius = 0.1;

  final Node node;
  final vm.Vector3 _position = vm.Vector3.zero();
  final vm.Vector3 _velocity = vm.Vector3.zero();
  double _life = 0;
  double _spin = 0;

  void start(vm.Vector3 from) {
    _position.setFrom(from);
    _velocity.setValues(0.9, 2.6, 1.7);
    _life = 2.2;
    node.visible = true;
  }

  void update(double dt) {
    if (_life <= 0) return;
    _life -= dt;
    if (_life <= 0) {
      node.visible = false;
      return;
    }
    _velocity.y -= 11 * dt;
    _position.addScaled(_velocity, dt);
    if (_position.y < _radius) {
      _position.y = _radius;
      _velocity
        ..y = _velocity.y.abs() * 0.4
        ..x *= 0.6
        ..z *= 0.6;
    }
    _spin += dt * _velocity.length * 4;
    node
      ..position = _position.clone()
      ..scale = vm.Vector3.all(
        CharacterRig.snackScale * (_life * 4).clamp(0.01, 1.0),
      )
      ..rotation = vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0.3), _spin);
  }
}
