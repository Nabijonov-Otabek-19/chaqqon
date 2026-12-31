import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'city_theme.dart';
import 'mesh_kit.dart';

/// Havodagi qor uchqunlari yoki gul yaproqlari.
///
/// Zarralar kamera atrofidagi qutida aylanib yuradi: pastdan chiqqani tepadan,
/// orqada qolgani oldindan qaytib kiradi. Shuning uchun ularning soni doimiy.
class Weather {
  Weather._(MeshKit shape, SceneMaterials materials, this._petals, int count)
    : _mesh = InstancedMesh(
        geometry: shape.build(),
        material: materials.matte,
      ) {
    final random = math.Random(5);
    for (var i = 0; i < count; i++) {
      _flakes.add(
        _Flake(
          vm.Vector3(
            (random.nextDouble() - 0.5) * _width,
            random.nextDouble() * _height,
            _near - random.nextDouble() * _depth,
          ),
          random.nextDouble(),
        ),
      );
      _mesh.addInstance(vm.Matrix4.identity());
    }
    node
      ..frustumCulled = false
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(_mesh));
    advance(0, 0);
  }

  /// Yozda havo toza: null qaytadi.
  static Weather? of(CityTheme theme, SceneMaterials materials) {
    if (theme.snowy) {
      return Weather._(
        MeshKit()..ball(
          vm.Vector3.zero(),
          vm.Vector3.all(0.5),
          const Color(0xFFFFFFFF),
          segments: 6,
          rings: 4,
        ),
        materials,
        false,
        190,
      );
    }
    if (theme.green) {
      return Weather._(
        MeshKit()..ball(
          vm.Vector3.zero(),
          vm.Vector3(0.5, 0.06, 0.32),
          const Color(0xFFFFC4D6),
          segments: 6,
          rings: 4,
        ),
        materials,
        true,
        64,
      );
    }
    return null;
  }

  static const double _width = 15;
  static const double _height = 7.5;
  static const double _near = 4;
  static const double _depth = 30;

  final bool _petals;
  final Node node = Node();
  final InstancedMesh _mesh;
  final List<_Flake> _flakes = [];
  double _time = 0;
  final vm.Quaternion _turn = vm.Quaternion.identity();
  final vm.Vector3 _size = vm.Vector3.zero();

  static double _wrap(double value, double low, double size) =>
      low + (value - low) % size;

  /// [travel]: shu kadrda dunyo kameraga qancha surilgani.
  void advance(double travel, double dt) {
    _time += dt;
    _mesh.updateInstanceTransforms((transforms) {
      for (var i = 0; i < _flakes.length; i++) {
        final flake = _flakes[i];
        final s = flake.seed;
        final p = flake.position;
        final fall = _petals ? 0.45 + s * 0.4 : 0.9 + s * 0.9;
        final drift = _petals ? 0.9 : 0.35;
        final sway = math.sin(_time * (0.9 + s) + s * 40);
        p
          ..x = _wrap(p.x + (drift + sway * 0.5) * dt, -_width / 2, _width)
          ..y = _wrap(p.y - fall * dt, 0, _height)
          ..z = _wrap(p.z + travel, _near - _depth, _depth);
        final size = _petals ? 0.07 + s * 0.04 : 0.025 + s * 0.035;
        // Kadrda yuzlab zarra bor: har biriga yangi obyekt yaratilmaydi.
        if (_petals) {
          _turn.setAxisAngle(flake.axis, _time * (1.2 + s * 2) + s * 20);
        }
        transforms[i].setFromTranslationRotationScale(
          p,
          _turn,
          _size..setValues(size, size, size),
        );
      }
    }, recomputeWinding: false);
  }
}

class _Flake {
  _Flake(this.position, this.seed)
    : axis = vm.Vector3(seed, 0.4, 1 - seed)..normalize();

  final vm.Vector3 position;
  final double seed;
  final vm.Vector3 axis;
}
