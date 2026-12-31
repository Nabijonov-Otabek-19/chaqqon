import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'mesh_kit.dart';
import 'model_part.dart';
import 'sculpt.dart';

/// Ot-aravaning qismlari. Bir marta yasaladi, barcha aravalar uchun umumiy.
///
/// Arava Qo'qon aravasiga o'xshaydi: ikki baland g'ildirak, yoy soyabon. Old
/// tomoni (otning tumshug'i) z = 0 da, uzunligi -Z bo'ylab, qahramonga qaraydi.
class CarriageParts {
  CarriageParts(this._materials, {required double snow}) {
    cart = _mesh(_cart(MeshKit(snow: snow)));
    wheels = _mesh(_wheels());
    body = _sculpted(_body, _harness);
    head = _sculpted(_headShape, _bridle);
    tail = _sculpted(_tail);
    for (final front in const [true, false]) {
      upperLegs.add(_sculpted((s) => _upperLeg(s, front)));
      lowerLegs.add(_sculpted(_lowerLeg, _hoof));
    }
  }

  static const _coat = Color(0xFF9C5B33);
  static const _coatLight = Color(0xFFC08A5B);
  static const _mane = Color(0xFF2F1D16);
  static const _hoofColor = Color(0xFF3B2A22);
  static const _white = Color(0xFFFFF6E6);
  static const _wood = Color(0xFF8A5732);
  static const _woodDark = Color(0xFF553320);
  static const _shade = Color(0xFF4A3228);
  static const _red = Color(0xFFC9372C);
  static const _cream = Color(0xFFFFF1D6);
  static const _saffron = Color(0xFFF1A52B);
  static const _turquoise = Color(0xFF17A2A8);
  static const _cobalt = Color(0xFF1F57A8);

  static const double wheelRadius = 0.8;

  /// G'ildirak o'qi va otning o'rni.
  static final vm.Vector3 axle = vm.Vector3(0, wheelRadius, -3.85);
  static final vm.Vector3 horse = vm.Vector3(0, 0, -1.45);

  // Quyidagilar otga nisbatan, u +Z ga qaraydi.
  static final vm.Vector3 neckPivot = vm.Vector3(0, 1.18, 0.46);
  static final vm.Vector3 tailPivot = vm.Vector3(0, 1.27, -0.8);
  static final vm.Vector3 shoulder = vm.Vector3(0.17, 0.98, 0.42);
  static final vm.Vector3 hip = vm.Vector3(0.18, 1.0, -0.52);
  static const double upperLeg = 0.48;

  final SceneMaterials _materials;
  late final ModelPart cart;
  late final ModelPart wheels;
  late final ModelPart body;
  late final ModelPart head;
  late final ModelPart tail;

  /// Avval old, keyin orqa oyoq.
  final List<ModelPart> upperLegs = [];
  final List<ModelPart> lowerLegs = [];

  ModelPart _mesh(MeshKit kit) => kit.part(_materials.matte, Detail.prop);

  ModelPart _sculpted(
    void Function(Sculpt s) shape, [
    void Function(MeshKit k)? extras,
  ]) {
    final sculpt = Sculpt(fur: 0.25);
    shape(sculpt);
    final kit = MeshKit()..sculpt(sculpt, cell: 0.026);
    extras?.call(kit);
    return _mesh(kit);
  }

  static void _body(Sculpt s) {
    s
      ..blob(vm.Vector3(0, 1.04, 0), vm.Vector3(0.3, 0.33, 0.66), _coat)
      ..blob(
        vm.Vector3(0, 1.08, 0.45),
        vm.Vector3(0.28, 0.34, 0.28),
        _coat,
        blend: 0.16,
      )
      ..blob(
        vm.Vector3(0, 1.11, -0.52),
        vm.Vector3(0.31, 0.34, 0.35),
        _coat,
        blend: 0.16,
      )
      ..paint(
        vm.Vector3(0, 0.68, 0),
        vm.Vector3(0.24, 0.2, 0.6),
        _coatLight,
        edge: 0.12,
      )
      // Belidagi hoshiyali yopiq.
      ..paint(vm.Vector3(0, 1.35, -0.08), vm.Vector3(0.6, 0.42, 0.4), _saffron)
      ..paint(vm.Vector3(0, 1.36, -0.08), vm.Vector3(0.6, 0.39, 0.36), _red)
      ..paint(vm.Vector3(0, 1.42, -0.08), vm.Vector3(0.6, 0.3, 0.2), _cobalt);
  }

  /// Bo'yin va bosh, [neckPivot] ga nisbatan.
  static void _headShape(Sculpt s) {
    s
      ..limb(
        vm.Vector3(0, -0.02, 0.0),
        vm.Vector3(0, 0.56, 0.38),
        0.23,
        0.13,
        _coat,
      )
      ..limb(
        vm.Vector3(0, 0.6, 0.4),
        vm.Vector3(0, 0.27, 0.75),
        0.135,
        0.082,
        _coat,
        blend: 0.07,
      )
      ..blob(vm.Vector3(0, 0.25, 0.78), vm.Vector3(0.088, 0.08, 0.09), _coat)
      ..blob(vm.Vector3(0, 0.42, 0.46), vm.Vector3(0.1, 0.12, 0.11), _coat);
    for (final x in const [-1.0, 1.0]) {
      s
        ..limb(
          vm.Vector3(x * 0.075, 0.68, 0.33),
          vm.Vector3(x * 0.1, 0.87, 0.35),
          0.045,
          0.014,
          _coat,
          blend: 0.02,
        )
        ..paint(
          vm.Vector3(x * 0.05, 0.27, 0.86),
          vm.Vector3(0.022, 0.028, 0.03),
          _mane,
        );
    }
    // Peshonasidagi oq qashqa.
    s.paint(
      vm.Vector3(0, 0.5, 0.64),
      vm.Vector3(0.045, 0.24, 0.12),
      _white,
      rotation: vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), -0.75),
    );
    // Yol: bo'yin ustidan peshonagacha.
    for (var i = 0; i < 7; i++) {
      final t = i / 6;
      s.blob(
        vm.Vector3(i.isEven ? 0.025 : -0.025, 0.2 + 0.52 * t, -0.15 + 0.4 * t),
        vm.Vector3(0.055, 0.12, 0.1),
        _mane,
        blend: 0.04,
        fur: 1,
      );
    }
    s.blob(
      vm.Vector3(0, 0.72, 0.42),
      vm.Vector3(0.05, 0.05, 0.09),
      _mane,
      blend: 0.03,
      fur: 1,
    );
  }

  static void _tail(Sculpt s) => s
    ..limb(vm.Vector3.zero(), vm.Vector3(0, -0.12, -0.13), 0.07, 0.08, _mane)
    ..limb(
      vm.Vector3(0, -0.12, -0.13),
      vm.Vector3(0, -0.72, -0.2),
      0.085,
      0.03,
      _mane,
      fur: 1,
    );

  /// Yelka yoki son: bo'g'imdan pastga.
  static void _upperLeg(Sculpt s, bool front) => s
    ..limb(
      vm.Vector3(0, 0.02, 0),
      vm.Vector3(0, -upperLeg, 0),
      front ? 0.13 : 0.17,
      front ? 0.066 : 0.072,
      _coat,
    );

  static void _lowerLeg(Sculpt s) => s
    ..limb(vm.Vector3.zero(), vm.Vector3(0, -0.22, 0), 0.066, 0.052, _coat)
    ..limb(
      vm.Vector3(0, -0.22, 0),
      vm.Vector3(0, -0.4, 0.01),
      0.052,
      0.06,
      _white,
      blend: 0.02,
    );

  static void _hoof(MeshKit k) => k.cylinder(
    vm.Vector3(0, -0.52, 0.02),
    0.12,
    0.092,
    0.066,
    _hoofColor,
    segments: 10,
  );

  /// Istalgan tomonga qaragan halqa.
  static void _band(
    MeshKit k,
    vm.Vector3 center,
    vm.Vector3 axis,
    double radius,
    double thickness,
    Color color, {
    double width = 1,
    double squash = 1,
  }) => k.lathe(
    [
      for (var i = 0; i <= 8; i++)
        vm.Vector2(
          radius + thickness * math.cos(-math.pi + i * math.pi / 4),
          thickness * width * math.sin(-math.pi + i * math.pi / 4),
        ),
    ],
    vm.Matrix4.compose(
      center,
      vm.Quaternion.fromTwoVectors(vm.Vector3(0, 1, 0), axis.normalized()),
      vm.Vector3(squash, 1, 1),
    ),
    color,
    segments: 20,
    creaseAngle: null,
  );

  /// Xomut (bo'yin halqasi), ko'zmunchoqlar va qorin tasmasi.
  static void _harness(MeshKit k) {
    final center = vm.Vector3(0, 1.17, 0.5);
    final axis = vm.Vector3(0, 0.45, 0.9);
    _band(k, center, axis, 0.27, 0.07, _woodDark, width: 1.2);
    _band(k, center + axis * 0.05, axis, 0.285, 0.045, _red, width: 1.2);
    for (var i = 0; i < 9; i++) {
      final a = math.pi * (0.1 + 0.8 * i / 8);
      k.ball(
        center +
            vm.Vector3(
              math.cos(a) * 0.3,
              -math.sin(a) * 0.27,
              0.12 + math.sin(a) * 0.13,
            ),
        vm.Vector3.all(i == 4 ? 0.06 : 0.036),
        i == 4 ? _saffron : (i.isEven ? _turquoise : _cream),
        segments: 8,
        rings: 6,
      );
    }
    _band(
      k,
      vm.Vector3(0, 1.04, 0.24),
      vm.Vector3(0, 0, 1),
      0.32,
      0.022,
      _woodDark,
      width: 1.8,
    );
  }

  /// Yugan, ko'zlar va peshonadagi popuk.
  static void _bridle(MeshKit k) {
    final along = vm.Vector3(0, -0.33, 0.35);
    _band(k, vm.Vector3(0, 0.33, 0.69), along, 0.095, 0.014, _red, width: 1.5);
    _band(k, vm.Vector3(0, 0.55, 0.45), along, 0.137, 0.014, _red, width: 1.5);
    for (final x in const [-1.0, 1.0]) {
      k
        ..rod(
          vm.Vector3(x * 0.135, 0.52, 0.47),
          vm.Vector3(x * 0.1, 0.32, 0.69),
          0.012,
          _red,
        )
        ..rod(
          vm.Vector3(x * 0.1, 0.31, 0.68),
          vm.Vector3(x * 0.27, 0.05, 0.12),
          0.012,
          _woodDark,
        )
        ..ball(
          vm.Vector3(x * 0.105, 0.55, 0.55),
          vm.Vector3(0.034, 0.042, 0.042),
          const Color(0xFF1A100C),
          segments: 10,
          rings: 7,
        )
        ..ball(
          vm.Vector3(x * 0.128, 0.57, 0.575),
          vm.Vector3.all(0.011),
          _white,
          segments: 6,
          rings: 4,
        );
    }
    k
      ..ball(vm.Vector3(0, 0.6, 0.555), vm.Vector3(0.04, 0.04, 0.025), _saffron)
      ..cylinder(vm.Vector3(0, 0.74, 0.36), 0.16, 0.022, 0.06, _red)
      ..ball(
        vm.Vector3(0, 0.9, 0.36),
        vm.Vector3(0.062, 0.035, 0.062),
        _saffron,
      );
  }

  /// O'q markazda, X bo'ylab. Kegaylar rangli: aylanishi uzoqdan ko'rinadi.
  static MeshKit _wheels() {
    final k = MeshKit();
    k.rod(vm.Vector3(-0.8, 0, 0), vm.Vector3(0.8, 0, 0), 0.05, _woodDark);
    for (final x in const [-0.71, 0.71]) {
      final m = vm.Matrix4.translation(vm.Vector3(x, 0, 0))
        ..rotateZ(math.pi / 2);
      void hoop(double inner, double outer, double half, Color color) =>
          k.lathe(
            [
              vm.Vector2(inner, -half),
              vm.Vector2(outer, -half),
              vm.Vector2(outer, half),
              vm.Vector2(inner, half),
              vm.Vector2(inner, -half),
            ],
            m,
            color,
            segments: 28,
          );
      hoop(wheelRadius - 0.12, wheelRadius - 0.02, 0.05, _wood);
      hoop(wheelRadius - 0.03, wheelRadius, 0.055, _woodDark);
      const spokes = 12;
      for (var i = 0; i < spokes; i++) {
        final a = i * 2 * math.pi / spokes;
        final way = vm.Vector3(0, math.cos(a), math.sin(a));
        final center = vm.Vector3(x, 0, 0);
        k.rod(
          center + way * 0.1,
          center + way * (wheelRadius - 0.1),
          0.028,
          i % 3 == 0 ? _red : _saffron,
        );
      }
      k.lathe(
        [vm.Vector2(0.14, -0.1), vm.Vector2(0.14, 0.1)],
        m,
        _woodDark,
        capStart: true,
        capEnd: true,
      );
    }
    return k;
  }

  static MeshKit _cart(MeshKit k) {
    const front = -2.72, back = -5.18;
    const middle = (front + back) / 2, length = front - back;
    // Shotilar: aravadan xomutgacha.
    for (final x in const [-1.0, 1.0]) {
      k
        ..rod(
          vm.Vector3(x * 0.46, 0.98, -3.6),
          vm.Vector3(x * 0.4, 1.02, -0.92),
          0.042,
          _wood,
        )
        ..ball(
          vm.Vector3(x * 0.4, 1.02, -0.9),
          vm.Vector3.all(0.065),
          _saffron,
          segments: 8,
          rings: 6,
        );
    }
    k
      ..box(
        vm.Vector3(0, 1.0, middle),
        vm.Vector3(1.16, 0.12, length),
        _woodDark,
      )
      ..box(vm.Vector3(0, 1.2, front), vm.Vector3(1.2, 0.36, 0.07), _turquoise)
      ..box(vm.Vector3(0, 1.4, front), vm.Vector3(1.28, 0.07, 0.11), _saffron);
    for (var i = -2; i <= 2; i++) {
      k.box(
        vm.Vector3(i * 0.22, 1.2, front + 0.035),
        vm.Vector3(0.12, 0.12, 0.03),
        i.isEven ? _cream : _saffron,
        roll: math.pi / 4,
      );
    }
    for (final x in const [-0.57, 0.57]) {
      k
        ..box(
          vm.Vector3(x, 1.2, middle),
          vm.Vector3(0.06, 0.34, length),
          _turquoise,
        )
        ..box(
          vm.Vector3(x, 1.4, middle),
          vm.Vector3(0.1, 0.07, length + 0.08),
          _saffron,
        );
    }
    // Yuk: o'ralgan gilamlar va ziravor qoplari.
    for (final (x, y, r, color) in const [
      (-0.32, 1.26, 0.19, _red),
      (0.06, 1.26, 0.19, _cobalt),
      (-0.13, 1.57, 0.18, _saffron),
    ]) {
      final m = vm.Matrix4.translation(vm.Vector3(x, y, front - 0.12))
        ..rotateX(-math.pi / 2);
      for (final (scale, c, out) in [
        (1.0, color, 0.0),
        (0.72, _cream, 0.012),
        (0.45, color, 0.024),
        (0.2, _cream, 0.036),
      ]) {
        k.lathe(
          [vm.Vector2(r * scale, -out), vm.Vector2(r * scale, 1.9)],
          m,
          c,
          segments: 14,
          capStart: true,
        );
      }
    }
    k.ball(
      vm.Vector3(0.38, 1.3, front - 0.35),
      vm.Vector3(0.17, 0.27, 0.2),
      const Color(0xFFCDA873),
    );

    // Yoy soyabon: qizil va oq yo'l-yo'l, ichi soyada.
    const arcs = 12, bands = 6;
    vm.Vector3 rim(int i, double z, [double out = 0]) {
      final a = math.pi * i / arcs;
      return vm.Vector3(
        math.cos(a) * (0.62 + out),
        1.42 + math.sin(a) * (1.1 + out),
        z,
      );
    }

    const over = 0.12;
    const from = front + over, step = (length + over * 2) / bands;
    for (var i = 0; i < arcs; i++) {
      for (var b = 0; b < bands; b++) {
        final z0 = from - b * step, z1 = z0 - step;
        k.quad(
          rim(i, z0, 0.02),
          rim(i, z1, 0.02),
          rim(i + 1, z1, 0.02),
          rim(i + 1, z0, 0.02),
          b.isEven ? _red : _cream,
        );
      }
      k
        ..quad(
          rim(i + 1, from),
          rim(i + 1, back),
          rim(i, back),
          rim(i, from),
          _shade,
        )
        // Old hoshiya.
        ..quad(
          rim(i, from + 0.01, -0.03),
          rim(i, from + 0.01, 0.05),
          rim(i + 1, from + 0.01, 0.05),
          rim(i + 1, from + 0.01, -0.03),
          _saffron,
        )
        ..ball(
          rim(i, from + 0.02, -0.06),
          vm.Vector3(0.03, 0.045, 0.03),
          i.isEven ? _turquoise : _red,
          segments: 6,
          rings: 5,
        );
      // Orqa devor.
      final center = vm.Vector3(0, 1.42, back + 0.02);
      final a = rim(i, back + 0.02), b = rim(i + 1, back + 0.02);
      k.quad(center, a, (a + b) * 0.5, b, _shade);
    }
    return k;
  }
}

/// Qahramonga qarab chopib keladigan bitta ot-arava.
class Carriage {
  Carriage(CarriageParts parts) {
    _wheels = parts.wheels.node(anchor: node)..position = CarriageParts.axle;
    _cart = parts.cart.node(anchor: node);
    _horse = Node()..position = CarriageParts.horse;
    _body = parts.body.node(anchor: node);
    _head = parts.head.node(anchor: node)..position = CarriageParts.neckPivot;
    _tail = parts.tail.node(anchor: node)..position = CarriageParts.tailPivot;
    _body
      ..add(_head)
      ..add(_tail);
    for (final front in const [true, false]) {
      final at = front ? CarriageParts.shoulder : CarriageParts.hip;
      final part = front ? 0 : 1;
      for (final side in const [-1.0, 1.0]) {
        final lower = parts.lowerLegs[part].node(anchor: node)
          ..position = vm.Vector3(0, -CarriageParts.upperLeg, 0);
        final upper = parts.upperLegs[part].node(anchor: node)
          ..position = vm.Vector3(at.x * side, at.y, at.z)
          ..add(lower);
        _legs.add((upper, lower));
        _body.add(upper);
      }
    }
    _horse.add(_body);
    node
      ..add(_cart)
      ..add(_wheels)
      ..add(_horse);
  }

  /// Bir sakrashda bosib o'tiladigan yo'l.
  static const double _stride = 3.8;

  /// Oyoqlar navbati: old chap, old o'ng, orqa chap, orqa o'ng.
  static const _beats = [0.45, 0.58, 0.0, 0.13];

  final Node node = Node();
  late final Node _cart;
  late final Node _wheels;
  late final Node _horse;
  late final Node _body;
  late final Node _head;
  late final Node _tail;
  final List<(Node, Node)> _legs = [];

  static vm.Quaternion _pitch(double angle) =>
      vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), angle);

  /// [travelled]: arava bosib o'tgan yo'l. [gait]: 0 tik turibdi, 1 chopyapti.
  void update({
    required double travelled,
    required double gait,
    required double time,
  }) {
    final beat = travelled / _stride;
    final sway = math.sin(beat * 2 * math.pi);
    final idle = (1 - gait) * math.sin(time * 1.7);
    _wheels.rotation = _pitch(travelled / CarriageParts.wheelRadius);
    _cart.rotation = _pitch(sway * 0.008 * gait);
    _body
      ..position = vm.Vector3(0, gait * 0.05 * (1 + sway), 0)
      ..rotation = _pitch(gait * 0.06 * math.cos(beat * 2 * math.pi));
    _head.rotation = _pitch(gait * (0.12 + 0.13 * sway) + idle * 0.05);
    _tail.rotation =
        _pitch(gait * (0.55 + 0.15 * sway)) *
        vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), idle * 0.18);

    for (final (i, (upper, lower)) in _legs.indexed) {
      final front = i < 2;
      final phase = (beat + _beats[i]) * 2 * math.pi;
      final lift = math.max(0.0, math.cos(phase));
      // Orqa oyoq tizzasi tinch turganda ham sal orqaga bukilgan.
      final rest = front ? 0.0 : 0.14;
      upper.rotation = _pitch(
        rest - gait * (math.sin(phase) * 0.62 + (front ? 0.12 : 0.05) * lift),
      );
      lower.rotation = _pitch(-rest + gait * lift * (front ? 1.35 : 1.0));
    }
  }
}
