import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:vector_math/vector_math.dart' as vm;

import '../game/character.dart';
import 'character_rig.dart';
import 'intro_stall.dart';
import 'mesh_kit.dart';
import 'sculpt.dart';
import 'snack_act.dart';

/// Qahramonlar va mirshabning tashqi ko'rinishi.
///
/// Tana, bosh va qo'l-oyoqlar [Sculpt] bilan yaxlit yasaladi, kiyim esa
/// burmali [MeshKit.robe] dan.
abstract final class CharacterModels {
  static const _dark = Color(0xFF2A211F);
  static const _white = Color(0xFFFFFFFF);
  static const _cream = Color(0xFFFFEBCB);
  static const _gold = Color(0xFFF2B233);
  static const _boot = Color(0xFF8C3B2A);
  static const _red = Color(0xFFE2472F);
  static const _turquoise = Color(0xFF17A2A8);
  static const _cobalt = Color(0xFF1F57A8);
  static const _mouthInside = Color(0xFF6E1F22);
  static const _tongue = Color(0xFFE9807C);
  static const _blush = Color(0xFFF08A70);

  static const _sides = [-1.0, 1.0];

  static CharacterRig hero(CharacterKind kind, SceneMaterials materials) {
    final rig = switch (kind) {
      CharacterKind.chaqqon => _chaqqon(materials),
      CharacterKind.zarina => _zarina(materials),
      CharacterKind.toshvoy => _toshvoy(materials),
    };
    for (final stage in SnackStage.values.skip(1)) {
      rig.addSnack(stage, IntroStall.snack(stage, materials));
    }
    return rig;
  }

  static vm.Vector3 _v(double x, double y, double z) => vm.Vector3(x, y, z);

  /// Do'ppi: to'rt qirrali, qalampir nusxa va jiyakli.
  static void _doppi(MeshKit k, Color base, Color pattern, {double y = 0.29}) {
    k
      ..lathe(
        [
          vm.Vector2(0.205, 0),
          vm.Vector2(0.212, 0.03),
          vm.Vector2(0.2, 0.11),
          vm.Vector2(0.185, 0.145),
          vm.Vector2(0.14, 0.168),
          vm.Vector2(0, 0.19),
        ],
        vm.Matrix4.translation(_v(0, y, 0)),
        base,
        segments: 28,
        creaseAngle: null,
      )
      ..ring(_v(0, y + 0.012, 0), 0.208, 0.012, 0.016, pattern);
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      final out = _v(math.cos(a), 0, math.sin(a));
      final turn = vm.Quaternion.axisAngle(_v(0, 1, 0), -a - math.pi / 2);
      final side = _v(-math.sin(a), 0, math.cos(a));
      // Qalampir nusxa: katta tomchi va egilgan uchi.
      k
        ..ball(
          out * 0.2 + _v(0, y + 0.065, 0),
          _v(0.034, 0.03, 0.012),
          pattern,
          segments: 10,
          rings: 6,
          rotation: turn,
        )
        ..ball(
          out * 0.194 + side * 0.028 + _v(0, y + 0.095, 0),
          _v(0.016, 0.024, 0.01),
          pattern,
          segments: 8,
          rings: 5,
          rotation: turn,
        );
      // Tepadagi to'rt qirra choki.
      final b = a + math.pi / 4;
      final edge = _v(math.cos(b), 0, math.sin(b));
      k.rod(
        edge * 0.186 + _v(0, y + 0.146, 0),
        _v(0, y + 0.192, 0),
        0.006,
        pattern,
      );
    }
    for (var i = 0; i < 24; i++) {
      final a = i * math.pi / 12;
      k.ball(
        _v(math.cos(a) * 0.21, y + 0.034, math.sin(a) * 0.21),
        vm.Vector3.all(0.0085),
        pattern,
        segments: 6,
        rings: 4,
      );
    }
  }

  /// Kaft, uch barmoq va bosh barmoq.
  static void _hand(MeshKit k, Color color, {double size = 1, double fur = 0}) {
    final s = Sculpt(fur: fur)
      ..blob(_v(0, -0.03, 0) * size, _v(0.043, 0.05, 0.032) * size, color);
    for (final i in const [-1.0, 0.0, 1.0]) {
      s.limb(
        _v(i * 0.026, -0.055, 0) * size,
        _v(i * 0.032, -0.1 + i.abs() * 0.01, -0.022) * size,
        0.0175 * size,
        0.0145 * size,
        color,
        blend: 0.012,
      );
    }
    s.limb(
      _v(0, -0.025, -0.02) * size,
      _v(0, -0.062, -0.062) * size,
      0.018 * size,
      0.015 * size,
      color,
      blend: 0.02,
    );
    k.sculpt(s, cell: 0.009 * size);
  }

  /// Uchi qayrilgan charm etik.
  static void _bootShape(
    MeshKit k,
    Color color,
    Color trim, {
    double size = 1,
  }) {
    k
      ..sculpt(
        Sculpt()
          ..blob(
            _v(0, -0.012, -0.055) * size,
            _v(0.066, 0.052, 0.135) * size,
            color,
          )
          ..limb(
            _v(0, 0.075, 0.012) * size,
            _v(0, -0.01, 0.01) * size,
            0.058 * size,
            0.056 * size,
            color,
            blend: 0.05,
          )
          ..limb(
            _v(0, -0.005, -0.165) * size,
            _v(0, 0.05, -0.215) * size,
            0.034 * size,
            0.012 * size,
            color,
            blend: 0.04,
          )
          // Taqasi va tagi.
          ..paint(
            _v(0, -0.085, -0.05) * size,
            _v(0.2, 0.045, 0.3) * size,
            _dark,
            edge: 0.01,
          ),
        cell: 0.011 * size,
      )
      ..ring(_v(0, 0.09, 0.012) * size, 0.056 * size, 0.014, 0.018, trim);
  }

  /// Ikki yonoqdagi mo'ylov tuklari.
  static void _whiskers(MeshKit k, vm.Vector3 at, Color color) {
    for (final side in _sides) {
      for (final (dy, dz) in const [
        (0.035, 0.0),
        (0.0, 0.01),
        (-0.035, 0.02),
      ]) {
        k.rod(
          _v(side * at.x, at.y + dy * 0.4, at.z),
          _v(side * (at.x + 0.17), at.y + dy * 1.6, at.z + 0.06 + dz),
          0.0035,
          color,
        );
      }
    }
  }

  static vm.Quaternion _roll(double angle) =>
      vm.Quaternion.axisAngle(_v(0, 0, 1), angle);

  /// Qo'shoyoq: katta quloq, uzun dum, firuza nimcha.
  static CharacterRig _chaqqon(SceneMaterials materials) {
    const fur = Color(0xFFDDA066);
    const furDark = Color(0xFFB97B45);
    const vest = Color(0xFF14807E);
    const inner = Color(0xFFF2A492);
    final rig = CharacterRig(materials, mouth: _v(0, -0.01, -0.43), seed: 3)
      ..temper = -0.12;
    rig.addPart(rig.body, (k) {
      k.sculpt(
        Sculpt(fur: 1)
          ..blob(_v(0, -0.08, -0.005), _v(0.265, 0.27, 0.245), fur)
          ..blob(_v(0, 0.14, 0), _v(0.2, 0.19, 0.175), fur, blend: 0.12)
          ..limb(_v(0, 0.2, 0), _v(0, 0.33, -0.02), 0.13, 0.12, fur)
          ..blob(_v(0.2, 0.15, 0), vm.Vector3.all(0.085), fur, blend: 0.08)
          ..blob(_v(-0.2, 0.15, 0), vm.Vector3.all(0.085), fur, blend: 0.08)
          ..paint(_v(0, -0.02, -0.25), _v(0.17, 0.32, 0.17), _cream),
      );
      const opening = 0.5;
      k
        ..robe(
          [
            vm.Vector2(0.3, -0.24),
            vm.Vector2(0.305, -0.1),
            vm.Vector2(0.285, 0.03),
            vm.Vector2(0.25, 0.14),
            vm.Vector2(0.195, 0.225),
            vm.Vector2(0.16, 0.255),
          ],
          [
            (_gold, 0.09),
            (vest, 2 * math.pi - 2 * opening - 0.18),
            (_gold, 0.09),
          ],
          start: opening,
          folds: 9,
          foldDepth: 0.035,
          depth: 0.94,
        )
        // Belbog': ikki o'ram, tugun va osilgan uchlari.
        ..ring(_v(0, -0.2, 0), 0.285, 0.03, 0.032, _gold)
        ..ring(_v(0, -0.155, 0), 0.283, 0.026, 0.026, const Color(0xFFE29A22))
        ..ball(_v(0.12, -0.18, -0.275), _v(0.04, 0.036, 0.03), _gold)
        ..box(_v(0.1, -0.28, -0.285), _v(0.045, 0.17, 0.014), _gold, roll: 0.16)
        ..box(
          _v(0.15, -0.265, -0.275),
          _v(0.045, 0.15, 0.014),
          const Color(0xFFE29A22),
          roll: -0.18,
        )
        // Bo'yin sharfi.
        ..ring(_v(0, 0.245, -0.005), 0.155, 0.045, 0.045, _red)
        ..ring(_v(0, 0.29, -0.01), 0.14, 0.036, 0.034, const Color(0xFFC93A26));
    });
    rig.addPart(rig.head, (k) {
      final head = Sculpt(fur: 1)
        ..blob(_v(0, 0.13, -0.005), _v(0.245, 0.215, 0.235), fur)
        ..blob(_v(0, 0.05, -0.19), _v(0.115, 0.09, 0.14), fur, blend: 0.09);
      for (final side in _sides) {
        head
          ..blob(_v(side * 0.13, 0.05, -0.08), _v(0.13, 0.11, 0.13), fur)
          // Mo'ylov yostiqchalari.
          ..blob(
            _v(side * 0.045, 0.045, -0.275),
            _v(0.066, 0.055, 0.066),
            _cream,
            blend: 0.03,
            fur: 0.3,
          )
          ..paint(_v(side * 0.12, 0.02, -0.14), _v(0.12, 0.085, 0.16), _cream)
          ..paint(
            _v(side * 0.215, 0.055, -0.15),
            vm.Vector3.all(0.055),
            _blush,
            edge: 0.07,
            amount: 0.75,
          )
          ..paint(
            _v(side * 0.13, 0.26, -0.15),
            _v(0.07, 0.03, 0.08),
            _cream,
            edge: 0.03,
            amount: 0.8,
          );
      }
      head
        ..paint(_v(0, 0.31, -0.02), _v(0.06, 0.2, 0.3), furDark, amount: 0.7)
        ..carve(_v(0, -0.012, -0.24), _v(0.055, 0.032, 0.085), _mouthInside);
      k.sculpt(head);
      // Oldingi ikki tish.
      for (final side in _sides) {
        k.box(
          _v(side * 0.0155, -0.012, -0.315),
          _v(0.027, 0.042, 0.012),
          _white,
          pitch: 0.12,
        );
      }
      _whiskers(k, _v(0.085, 0.045, -0.3), _dark);
      _doppi(k, _dark, _white, y: 0.27);
    });
    rig
      ..addNose(
        (k) => k.ball(_v(0, 0, 0), _v(0.038, 0.028, 0.026), _dark),
        _v(0, 0.088, -0.335),
      )
      ..addJaw(
        (k) => k
          ..sculpt(
            Sculpt(fur: 0.4)..limb(
              _v(0, -0.03, -0.02),
              _v(0, -0.018, -0.15),
              0.05,
              0.036,
              _cream,
            ),
            cell: 0.01,
          )
          ..ball(_v(0, 0.012, -0.11), _v(0.03, 0.014, 0.06), _tongue),
        _v(0, -0.02, -0.13),
      );
    for (final side in _sides) {
      rig
        ..addEye(
          side,
          _v(0.118, 0.155, -0.178),
          0.078,
          iris: const Color(0xFF8A4B1F),
          lid: furDark,
        )
        ..addBrow(
          side,
          (k) => k.ball(
            vm.Vector3.zero(),
            _v(0.05, 0.013, 0.016),
            const Color(0xFF7A4A25),
          ),
          _v(0.125, 0.257, -0.215),
        )
        ..addEar(
          side,
          (k) => k.sculpt(
            Sculpt(fur: 0.6)
              ..blob(_v(0, 0.2, 0), _v(0.092, 0.21, 0.032), fur)
              ..limb(_v(0, -0.02, 0), _v(0, 0.08, 0), 0.045, 0.045, fur)
              // Yuqorisini egiluvchan uchi davom ettiradi.
              ..carve(_v(0, 0.425, 0), _v(0.3, 0.2, 0.3), fur)
              ..paint(_v(0, 0.2, -0.045), _v(0.064, 0.17, 0.045), inner),
          ),
          _v(0.165, 0.27, 0.03),
          tipAt: 0.2,
          tip: (k) => k.sculpt(
            Sculpt(fur: 0.6)
              ..blob(_v(0, 0, 0), _v(0.095, 0.3, 0.034), fur)
              // Pastki yarmi quloq asosining ichida, ko'rinmaydi.
              ..carve(_v(0, -0.22, 0), _v(0.3, 0.2, 0.3), fur)
              ..paint(_v(0, 0, -0.045), _v(0.066, 0.24, 0.045), inner)
              ..paint(_v(0, 0.32, 0), _v(0.12, 0.09, 0.1), furDark),
          ),
        )
        ..addRibbon(
          (k) => k
            ..box(_v(0, 0, 0.11), _v(0.085, 0.024, 0.22), _red)
            ..box(_v(0, 0.01, 0.27), _v(0.11, 0.022, 0.14), _red, pitch: 0.12)
            ..box(_v(0, 0.018, 0.345), _v(0.11, 0.024, 0.02), _gold),
          _v(side * 0.05, 0.27, 0.16),
        );
    }
    rig
      ..addLimbs(
        shoulder: _v(0.245, 0.15, -0.01),
        hipX: 0.14,
        upperArm: (k, _) => k.sculpt(
          Sculpt(fur: 1)
            ..limb(_v(0, 0.01, 0), _v(0, -0.15, 0), 0.072, 0.052, fur),
        ),
        foreArm: (k, _) => k.sculpt(
          Sculpt(fur: 1)
            ..limb(_v(0, 0, 0), _v(0, -0.15, 0), 0.052, 0.038, fur)
            ..paint(_v(0, -0.18, 0), _v(0.1, 0.07, 0.1), _cream),
        ),
        hand: (k, _) => _hand(k, _cream),
        thigh: (k, _) => k.sculpt(
          Sculpt(fur: 1)
            ..blob(_v(0, -0.05, 0.02), _v(0.125, 0.16, 0.145), fur)
            ..limb(_v(0, -0.08, 0), _v(0, -0.25, 0), 0.1, 0.058, fur),
        ),
        shin: (k, _) => k.sculpt(
          Sculpt(fur: 1)..limb(_v(0, 0, 0), _v(0, -0.24, 0), 0.057, 0.036, fur),
        ),
        foot: (k, _) => _bootShape(k, _boot, _gold),
      )
      ..addTail(5, 0.23, _v(0, -0.19, 0.2), (k, i) {
        final s = Sculpt(fur: 1)
          ..limb(
            _v(0, 0, 0),
            _v(0, 0, 0.23),
            0.044 - i * 0.004,
            0.04 - i * 0.004,
            fur,
          );
        if (i == 4) {
          s
            ..blob(_v(0, 0, 0.27), _v(0.075, 0.075, 0.13), _dark, blend: 0.05)
            ..blob(_v(0, 0, 0.38), _v(0.055, 0.055, 0.1), _white, blend: 0.04);
        }
        k.sculpt(s);
      });
    return rig;
  }

  /// Tulki: atlas ko'ylak, zardo'zi do'ppi, momiq dum.
  static CharacterRig _zarina(SceneMaterials materials) {
    const fur = Color(0xFFE47A36);
    const furDark = Color(0xFF6B3219);
    const atlas = [
      Color(0xFFD6246E),
      Color(0xFFFFC93C),
      Color(0xFF17A2A8),
      Color(0xFFFFF1D6),
      Color(0xFF7B2D8E),
      Color(0xFFFFC93C),
    ];
    final rig = CharacterRig(materials, mouth: _v(0, -0.05, -0.5), seed: 5)
      ..temper = 0.1;
    rig.addPart(rig.body, (k) {
      k.sculpt(
        Sculpt(fur: 1)
          ..blob(_v(0, 0.02, 0), _v(0.2, 0.26, 0.18), fur)
          ..limb(_v(0, 0.2, 0), _v(0, 0.33, -0.02), 0.11, 0.105, fur)
          // Oq ko'krak momig'i.
          ..blob(_v(0, 0.24, -0.09), _v(0.1, 0.085, 0.07), _cream, blend: 0.03),
      );
      k.robe(
        [
          vm.Vector2(0.41, -0.35),
          vm.Vector2(0.36, -0.22),
          vm.Vector2(0.275, -0.07),
          vm.Vector2(0.24, 0.04),
          vm.Vector2(0.26, 0.13),
          vm.Vector2(0.21, 0.22),
          vm.Vector2(0.13, 0.27),
        ],
        [for (var i = 0; i < 24; i++) (atlas[i % atlas.length], math.pi / 12)],
        folds: 12,
        foldDepth: 0.07,
        // Abr naqshi: chiziqlar to'lqinli.
        zigzag: 0.045,
        depth: 0.9,
      );
      // Etakdagi jiyak va belbog'.
      k
        ..ring(_v(0, 0.02, 0), 0.232, 0.022, 0.03, _gold)
        ..ball(_v(0, 0.02, -0.235), _v(0.035, 0.035, 0.02), _red);
      // Marjon: ikki qator.
      for (final (r, y, n, size) in const [
        (0.155, 0.262, 18, 0.021),
        (0.19, 0.225, 22, 0.024),
      ]) {
        for (var i = 0; i < n; i++) {
          final a = i * 2 * math.pi / n;
          k.ball(
            _v(
              math.sin(a) * r,
              y - (math.cos(a) > 0 ? math.cos(a) * 0.03 : 0),
              -math.cos(a) * r,
            ),
            vm.Vector3.all(size),
            i.isEven ? _red : _gold,
            segments: 8,
            rings: 6,
          );
        }
      }
    });
    rig.addPart(rig.head, (k) {
      final head = Sculpt(fur: 1)
        ..blob(_v(0, 0.13, 0), _v(0.24, 0.205, 0.215), fur)
        // Ingichka tumshuq.
        ..limb(_v(0, 0.06, -0.15), _v(0, 0.035, -0.385), 0.105, 0.045, fur);
      for (final side in _sides) {
        head
          // Yonoqdagi uchli momiq.
          ..limb(
            _v(side * 0.13, 0.05, -0.04),
            _v(side * 0.29, -0.035, 0.02),
            0.105,
            0.012,
            fur,
            blend: 0.07,
          )
          ..paint(_v(side * 0.17, -0.01, -0.09), _v(0.15, 0.085, 0.17), _cream)
          ..paint(
            _v(side * 0.19, 0.075, -0.15),
            vm.Vector3.all(0.05),
            const Color(0xFFF2785C),
            edge: 0.07,
            amount: 0.7,
          );
      }
      head
        ..paint(_v(0, 0.0, -0.3), _v(0.12, 0.05, 0.2), _cream)
        ..paint(_v(0, 0.24, -0.17), _v(0.035, 0.12, 0.08), _cream, amount: 0.8)
        ..carve(_v(0, -0.012, -0.28), _v(0.042, 0.022, 0.1), _mouthInside);
      k.sculpt(head);
      _whiskers(k, _v(0.05, 0.035, -0.34), _dark);
      _doppi(k, const Color(0xFFB3124F), _gold, y: 0.275);
    });
    rig
      ..addNose(
        (k) => k.ball(_v(0, 0, 0), _v(0.036, 0.028, 0.026), _dark),
        _v(0, 0.06, -0.425),
      )
      ..addJaw(
        (k) => k
          ..sculpt(
            Sculpt(fur: 0.5)..limb(
              _v(0, -0.025, 0),
              _v(0, -0.012, -0.21),
              0.05,
              0.024,
              _cream,
            ),
            cell: 0.01,
          )
          ..ball(_v(0, 0.008, -0.13), _v(0.024, 0.011, 0.08), _tongue),
        _v(0, -0.02, -0.14),
      );
    for (final side in _sides) {
      rig
        ..addEye(
          side,
          _v(0.115, 0.15, -0.162),
          0.074,
          iris: const Color(0xFF3F8F4E),
          lid: const Color(0xFFB9562A),
          // Uzun kiprik: qovoq bilan birga yumiladi.
          lashes: (k, side, radius) {
            for (final a in const [0.15, 0.5, 0.85]) {
              final out = _v(side * math.sin(a), 0.02, -math.cos(a));
              k.rod(
                out * radius,
                out * (radius + 0.036) + _v(side * 0.012, 0.022, 0),
                0.007,
                _dark,
              );
            }
          },
        )
        ..addBrow(
          side,
          (k) => k.ball(vm.Vector3.zero(), _v(0.046, 0.01, 0.014), furDark),
          _v(0.125, 0.25, -0.195),
        )
        ..addEar(
          side,
          (k) => k.sculpt(
            Sculpt(fur: 0.8)
              ..limb(_v(0, 0.02, 0), _v(side * 0.02, 0.29, 0), 0.1, 0.018, fur)
              ..carve(
                _v(side * 0.005, 0.1, -0.095),
                _v(0.05, 0.13, 0.05),
                _cream,
              )
              ..paint(
                _v(side * 0.02, 0.29, 0),
                _v(0.1, 0.1, 0.1),
                furDark,
                edge: 0.04,
              ),
            cell: 0.012,
          ),
          _v(0.165, 0.25, 0.03),
        )
        // Ikki yonida o'rilgan kokil.
        ..addRibbon((k) {
          for (var i = 0; i < 7; i++) {
            final last = i == 6;
            k.ball(
              _v((i.isEven ? 1 : -1) * 0.008, 0, 0.03 + i * 0.058),
              last ? _v(0.03, 0.028, 0.05) : _v(0.038, 0.032, 0.04),
              last ? _red : _dark,
              segments: 10,
              rings: 6,
              rotation: vm.Quaternion.axisAngle(
                _v(0, 1, 0),
                last ? 0 : (i.isEven ? 0.5 : -0.5),
              ),
            );
          }
          k.ring(_v(0, 0, 0.35), 0.02, 0.012, 0.012, _gold);
        }, _v(side * 0.12, 0.34, 0.17));
    }
    rig
      ..addLimbs(
        shoulder: _v(0.225, 0.15, 0),
        hipX: 0.12,
        upperArm: (k, _) => k.sculpt(
          Sculpt()
            // Atlas yeng tirsakka qarab kengayadi.
            ..limb(_v(0, 0.005, 0), _v(0, -0.14, 0), 0.066, 0.074, atlas[0])
            ..paint(_v(0, -0.2, 0), _v(0.2, 0.055, 0.2), _gold, edge: 0.01),
        ),
        foreArm: (k, _) => k.sculpt(
          Sculpt(fur: 1)
            ..limb(_v(0, 0, 0), _v(0, -0.15, 0), 0.046, 0.036, fur)
            ..paint(_v(0, -0.17, 0), _v(0.1, 0.085, 0.1), furDark),
        ),
        hand: (k, _) => _hand(k, furDark, fur: 0.4),
        thigh: (k, _) => k.sculpt(
          Sculpt(fur: 1)
            ..limb(_v(0, 0, 0), _v(0, -0.25, 0), 0.1, 0.055, _white, fur: 0),
        ),
        shin: (k, _) => k.sculpt(
          Sculpt(fur: 1)
            ..limb(_v(0, 0, 0), _v(0, -0.24, 0), 0.055, 0.036, fur)
            ..paint(_v(0, 0.02, 0), _v(0.1, 0.1, 0.1), _white, edge: 0.01),
        ),
        foot: (k, _) =>
            _bootShape(k, const Color(0xFFA3205A), _gold, size: 0.95),
      )
      ..addTail(4, 0.2, _v(0, -0.14, 0.17), (k, i) {
        const radii = [0.07, 0.125, 0.165, 0.15, 0.02];
        k.sculpt(
          Sculpt(fur: 1.5)..limb(
            _v(0, 0, 0),
            _v(0, 0, i == 3 ? 0.36 : 0.2),
            // Bo'g'imda ikki rang ustma-ust tushib miltillamasin.
            radii[i] * 1.05,
            radii[i + 1],
            i == 3 ? _cream : fur,
          ),
          cell: 0.018,
        );
      });
    return rig;
  }

  /// Toshbaqa: kosasi koshinli gumbazdek, oq soqolli.
  static CharacterRig _toshvoy(SceneMaterials materials) {
    const skin = Color(0xFF93AC55);
    const skinDark = Color(0xFF66803A);
    const spot = Color(0xFF78934A);
    final rig = CharacterRig(
      materials,
      mouth: _v(0, 0, -0.44),
      heft: 0.45,
      seed: 7,
    )..drowsy = 0.3;
    // Gumbaz o'qi orqaga (+Z) qaragan.
    vm.Matrix4 shell(double z) => vm.Matrix4.compose(
      _v(0, 0.03, z),
      vm.Quaternion.axisAngle(_v(1, 0, 0), math.pi / 2),
      vm.Vector3.all(1),
    );
    rig.addPart(rig.body, (k) {
      final body = Sculpt()
        ..blob(_v(0, -0.07, 0), _v(0.315, 0.31, 0.26), skin)
        ..limb(_v(0, 0.2, -0.02), _v(0, 0.36, -0.04), 0.13, 0.12, skin)
        ..blob(_v(0.21, 0.13, 0), vm.Vector3.all(0.09), skin, blend: 0.08)
        ..blob(_v(-0.21, 0.13, 0), vm.Vector3.all(0.09), skin, blend: 0.08)
        ..blob(
          _v(0, -0.06, -0.135),
          _v(0.25, 0.265, 0.155),
          _cream,
          blend: 0.02,
          edge: 0.01,
        );
      // Qorin kosasidagi bo'g'inlar.
      for (final y in const [0.09, -0.03, -0.15]) {
        body.paint(
          _v(0, y, -0.29),
          _v(0.3, 0.007, 0.14),
          const Color(0xFFD9B777),
          edge: 0.016,
        );
      }
      // Bo'yin ajinlari.
      for (final y in const [0.235, 0.275, 0.315]) {
        body.paint(_v(0, y, 0), _v(0.3, 0.006, 0.3), skinDark, edge: 0.014);
      }
      k
        ..sculpt(body)
        ..lathe(
          [
            vm.Vector2(0.38, 0),
            vm.Vector2(0.43, 0.015),
            vm.Vector2(0.45, 0.06),
            vm.Vector2(0.43, 0.105),
            vm.Vector2(0.38, 0.12),
          ],
          shell(0),
          _gold,
          segments: 32,
          creaseAngle: null,
          capStart: true,
          capEnd: true,
        )
        ..lathe(
          [vm.Vector2(0.05, 0), vm.Vector2(0, 0.16)],
          shell(0.44),
          _gold,
          segments: 12,
          capStart: true,
        );
    });
    rig.addPart(rig.body, (k) {
      vm.Vector2 dome(double t) => vm.Vector2(
        0.41 * math.cos(t * math.pi / 2),
        0.1 + 0.37 * math.sin(t * math.pi / 2),
      );
      const bands = [
        (0.0, 0.2, _cobalt),
        (0.2, 0.32, _white),
        (0.32, 0.62, _turquoise),
        (0.62, 0.72, _white),
        (0.72, 1.0, _cobalt),
      ];
      for (final (from, to, color) in bands) {
        k.lathe(
          [for (var i = 0; i <= 4; i++) dome(from + (to - from) * i / 4)],
          shell(0),
          color,
          segments: 32,
          creaseAngle: null,
        );
      }
      // Yulduzsimon koshinlar.
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        k.ball(
          _v(math.cos(a) * 0.32, 0.03 + math.sin(a) * 0.32, 0.36),
          _v(0.05, 0.05, 0.03),
          _gold,
          segments: 6,
          rings: 4,
        );
      }
    }, glazed: true);
    rig.addPart(rig.head, (k) {
      final head = Sculpt()
        ..blob(_v(0, 0.14, -0.02), _v(0.235, 0.215, 0.24), skin)
        ..blob(_v(0, 0.07, -0.22), _v(0.155, 0.1, 0.14), skin, blend: 0.08)
        // Tumshug'idagi kichik ilmoq.
        ..blob(_v(0, 0.065, -0.345), _v(0.05, 0.05, 0.03), skin, blend: 0.05);
      for (final side in _sides) {
        head
          ..blob(_v(side * 0.13, 0.055, -0.1), _v(0.115, 0.1, 0.12), skin)
          ..carve(
            _v(side * 0.032, 0.105, -0.367),
            vm.Vector3.all(0.012),
            skinDark,
            blend: 0.008,
          );
        for (final (x, y, z, r) in const [
          (0.2, 0.2, 0.04, 0.045),
          (0.235, 0.1, 0.02, 0.035),
          (0.17, 0.09, 0.15, 0.05),
          (0.1, 0.17, 0.2, 0.04),
        ]) {
          head.paint(_v(side * x, y, z), vm.Vector3.all(r), spot, edge: 0.03);
        }
      }
      head.carve(_v(0, -0.002, -0.25), _v(0.085, 0.022, 0.1), _mouthInside);
      k.sculpt(head);
      final moustache = Sculpt(fur: 1);
      for (final side in _sides) {
        moustache.limb(
          _v(side * 0.012, 0.035, -0.352),
          _v(side * 0.13, -0.02, -0.3),
          0.03,
          0.012,
          _white,
          blend: 0.02,
        );
      }
      k.sculpt(moustache, cell: 0.01);
      _doppi(k, const Color(0xFF1E6B4A), _white, y: 0.305);
    });
    rig.addJaw(
      (k) => k
        ..sculpt(
          Sculpt(fur: 1.3)
            ..blob(_v(0, -0.03, -0.09), _v(0.115, 0.045, 0.12), skin, fur: 0)
            // Uzun soqol jag' bilan birga qimirlaydi.
            ..blob(_v(0, -0.06, -0.15), _v(0.115, 0.075, 0.075), _white)
            ..limb(
              _v(0, -0.08, -0.16),
              _v(0, -0.25, -0.17),
              0.075,
              0.014,
              _white,
            ),
          cell: 0.012,
        )
        ..ball(_v(0, 0.012, -0.12), _v(0.045, 0.014, 0.07), _tongue),
      _v(0, 0, -0.12),
    );
    for (final side in _sides) {
      rig
        ..addEye(
          side,
          _v(0.115, 0.17, -0.185),
          0.076,
          iris: const Color(0xFF8C6A1E),
          lid: spot,
        )
        ..addBrow(
          side,
          (k) => k.sculpt(
            Sculpt(fur: 1)..limb(
              _v(side * -0.045, 0, 0),
              _v(side * 0.075, -0.012, 0.012),
              0.026,
              0.013,
              _white,
            ),
            cell: 0.009,
          ),
          _v(0.115, 0.262, -0.262),
        );
    }
    rig
      ..addLimbs(
        shoulder: _v(0.285, 0.12, -0.03),
        hipX: 0.15,
        upperArm: (k, _) => k.sculpt(
          Sculpt()
            ..limb(_v(0, 0.01, 0), _v(0, -0.15, 0), 0.075, 0.06, skin)
            ..paint(_v(0.05, -0.06, 0.04), vm.Vector3.all(0.035), spot),
        ),
        foreArm: (k, _) => k.sculpt(
          Sculpt()
            ..limb(_v(0, 0, 0), _v(0, -0.15, 0), 0.06, 0.048, skin)
            ..paint(_v(-0.04, -0.07, 0.04), vm.Vector3.all(0.032), spot),
        ),
        hand: (k, _) => _hand(k, skinDark, size: 1.15),
        thigh: (k, _) => k.sculpt(
          Sculpt()..limb(_v(0, 0, 0), _v(0, -0.25, 0), 0.115, 0.075, skin),
        ),
        shin: (k, _) => k.sculpt(
          Sculpt()..limb(_v(0, 0, 0), _v(0, -0.24, 0), 0.073, 0.055, skin),
        ),
        foot: (k, _) => _bootShape(k, _boot, _gold, size: 1.12),
      )
      ..addTail(1, 0.1, _v(0, -0.28, 0.16), (k, i) {
        k.sculpt(
          Sculpt()..limb(_v(0, 0, 0), _v(0, 0, 0.18), 0.06, 0.012, skinDark),
        );
      });
    return rig;
  }

  /// Mirshab: tungi soqchi bo'rsiq. Salla, yo'l-yo'l chopon, tayoq va fonus.
  static CharacterRig mirshab(SceneMaterials materials) {
    const fur = Color(0xFF6D6A72);
    const indigo = Color(0xFF243A78);
    const indigoLight = Color(0xFF3C5DB0);
    const wood = Color(0xFF7D4E2D);
    const cloth = Color(0xFFF3EEE4);
    final rig =
        CharacterRig(
            materials,
            scale: 1.24,
            mouth: _v(0, -0.02, -0.5),
            heft: 1,
            seed: 11,
          )
          ..raisedArm = 1
          ..temper = 0.42;
    rig.addPart(rig.body, (k) {
      k.sculpt(
        Sculpt(fur: 1)
          ..blob(_v(0, -0.06, 0), _v(0.36, 0.32, 0.34), indigo, fur: 0)
          ..limb(_v(0, 0.2, 0), _v(0, 0.36, -0.03), 0.17, 0.15, fur),
        cell: 0.02,
      );
      const opening = 0.05;
      const stripes = 22;
      const width = (2 * math.pi - 2 * opening - 0.2) / stripes;
      k.robe(
        [
          vm.Vector2(0.47, -0.43),
          vm.Vector2(0.43, -0.27),
          vm.Vector2(0.41, -0.14),
          vm.Vector2(0.43, 0.0),
          vm.Vector2(0.39, 0.15),
          vm.Vector2(0.27, 0.27),
          vm.Vector2(0.16, 0.32),
        ],
        [
          (_gold, 0.1),
          for (var i = 0; i < stripes; i++)
            (i.isEven ? indigo : indigoLight, width),
          (_gold, 0.1),
        ],
        start: opening,
        folds: 11,
        foldDepth: 0.075,
        depth: 0.92,
      );
      k
        // Belbog': ikki o'ram, tugun va uchlari.
        ..lathe(
          [
            for (var i = 0; i <= 10; i++)
              vm.Vector2(
                0.405 + 0.032 * math.sin(math.pi * i / 10),
                -0.21 + 0.12 * i / 10 + (i == 5 ? -0.004 : 0),
              ),
          ],
          vm.Matrix4.diagonal3Values(1.02, 1, 0.95),
          _red,
          segments: 32,
          creaseAngle: null,
        )
        ..ball(_v(0.1, -0.16, -0.415), _v(0.055, 0.05, 0.035), _red)
        ..box(_v(0.075, -0.29, -0.43), _v(0.06, 0.22, 0.02), _red, roll: 0.12)
        ..box(
          _v(0.14, -0.28, -0.42),
          _v(0.06, 0.2, 0.02),
          const Color(0xFFC23A25),
          roll: -0.14,
        )
        // Mis nishon.
        ..ball(_v(-0.19, 0.09, -0.355), _v(0.075, 0.075, 0.03), _gold)
        ..ball(_v(-0.19, 0.09, -0.38), _v(0.04, 0.04, 0.018), _red);
    });
    rig.addPart(rig.head, (k) {
      final head = Sculpt(fur: 1)
        ..blob(_v(0, 0.14, 0), _v(0.285, 0.245, 0.27), fur)
        ..limb(_v(0, 0.08, -0.17), _v(0, 0.05, -0.37), 0.135, 0.075, _cream)
        ..paint(_v(0, 0.12, -0.28), _v(0.27, 0.3, 0.15), _cream);
      for (final side in _sides) {
        head
          ..blob(
            _v(side * 0.17, 0.02, -0.06),
            _v(0.14, 0.13, 0.15),
            _cream,
            blend: 0.08,
          )
          // Bo'rsiqning ko'z ustidagi qora yo'li.
          ..paint(
            _v(side * 0.145, 0.19, -0.2),
            _v(0.078, 0.2, 0.2),
            _dark,
            rotation: _roll(side * -0.12),
          );
      }
      head.carve(_v(0, -0.035, -0.33), _v(0.07, 0.03, 0.1), _mouthInside);
      k.sculpt(head, cell: 0.016);
      // Burama mo'ylov.
      final moustache = Sculpt(fur: 0.7);
      for (final side in _sides) {
        moustache
          ..limb(
            _v(side * 0.015, 0.03, -0.43),
            _v(side * 0.15, -0.015, -0.405),
            0.035,
            0.036,
            _dark,
            blend: 0.02,
          )
          ..limb(
            _v(side * 0.15, -0.015, -0.405),
            _v(side * 0.255, 0.02, -0.38),
            0.034,
            0.02,
            _dark,
          )
          ..limb(
            _v(side * 0.255, 0.02, -0.38),
            _v(side * 0.262, 0.09, -0.375),
            0.02,
            0.009,
            _dark,
          );
      }
      k.sculpt(moustache, cell: 0.011);
      // Salla: qiya o'ralgan mato qatlamlari.
      for (final (y, r, h, tilt, turn) in const [
        (0.3, 0.255, 0.052, 0.1, 0.0),
        (0.35, 0.265, 0.054, -0.13, 1.2),
        (0.405, 0.25, 0.052, 0.12, 2.3),
        (0.455, 0.215, 0.05, -0.1, 3.6),
        (0.5, 0.165, 0.047, 0.09, 5.0),
      ]) {
        k.lathe(
          [
            for (var i = 0; i <= 10; i++)
              vm.Vector2(
                r + 0.07 * math.cos(-math.pi + i * 2 * math.pi / 10),
                h * math.sin(-math.pi + i * 2 * math.pi / 10),
              ),
          ],
          vm.Matrix4.compose(
            _v(0, y, 0.01),
            vm.Quaternion.axisAngle(_v(0, 1, 0), turn) * _roll(tilt),
            vm.Vector3.all(1),
          ),
          cloth,
          segments: 28,
          creaseAngle: null,
        );
      }
      k
        ..ball(_v(0, 0.52, 0.01), _v(0.17, 0.1, 0.17), indigo, segments: 20)
        ..ball(_v(0, 0.385, -0.325), _v(0.05, 0.06, 0.03), _gold)
        ..ball(_v(0, 0.385, -0.35), _v(0.034, 0.043, 0.018), _red);
    });
    rig
      ..addNose(
        (k) => k.ball(_v(0, 0, 0), _v(0.06, 0.046, 0.04), _dark),
        _v(0, 0.085, -0.435),
      )
      ..addJaw(
        (k) => k
          ..sculpt(
            Sculpt(fur: 0.7)..limb(
              _v(0, -0.045, 0),
              _v(0, -0.035, -0.19),
              0.085,
              0.055,
              _cream,
            ),
          )
          ..ball(_v(0, 0.01, -0.14), _v(0.042, 0.016, 0.08), _tongue),
        _v(0, -0.045, -0.17),
      );
    for (final side in _sides) {
      rig
        ..addEye(
          side,
          _v(0.142, 0.18, -0.222),
          0.075,
          iris: const Color(0xFFC98A1B),
          lid: const Color(0xFF3A3336),
          pupil: 0.3,
        )
        ..addBrow(
          side,
          (k) => k.sculpt(
            Sculpt(fur: 1)..limb(
              _v(side * -0.065, 0, 0),
              _v(side * 0.08, 0.008, 0.02),
              0.026,
              0.018,
              fur,
            ),
            cell: 0.01,
          ),
          _v(0.14, 0.252, -0.285),
        )
        ..addEar(
          side,
          (k) => k.sculpt(
            Sculpt(fur: 1)
              ..blob(_v(0, 0.03, 0), _v(0.08, 0.09, 0.04), fur)
              ..carve(
                _v(0, 0.035, -0.045),
                _v(0.048, 0.056, 0.03),
                const Color(0xFFD9A79B),
              ),
          ),
          _v(0.285, 0.16, 0.05),
        );
    }
    rig
      ..addRibbon((k) {
        k
          ..box(_v(0, 0, 0.12), _v(0.13, 0.024, 0.26), cloth)
          ..box(_v(0, 0.012, 0.3), _v(0.155, 0.022, 0.15), cloth, pitch: 0.12)
          ..box(_v(0, 0.022, 0.375), _v(0.155, 0.024, 0.022), _cobalt);
      }, _v(0, 0.58, 0.24))
      ..addLimbs(
        shoulder: _v(0.35, 0.14, -0.02),
        hipX: 0.17,
        upperArm: (k, _) => k.sculpt(
          Sculpt()
            ..limb(_v(0, 0, 0), _v(0, -0.15, 0), 0.11, 0.088, indigoLight),
          cell: 0.018,
        ),
        // Keng yeng, uchi zar hoshiyali.
        foreArm: (k, _) => k.sculpt(
          Sculpt()
            ..limb(_v(0, 0, 0), _v(0, -0.1, 0), 0.088, 0.094, indigoLight)
            ..paint(_v(0, -0.2, 0), _v(0.3, 0.06, 0.3), _gold, edge: 0.012),
        ),
        hand: (k, _) => _hand(k, fur, size: 1.5, fur: 0.6),
        thigh: (k, _) => k.sculpt(
          Sculpt()..limb(_v(0, 0, 0), _v(0, -0.25, 0), 0.14, 0.095, cloth),
          cell: 0.018,
        ),
        shin: (k, _) => k.sculpt(
          Sculpt()..limb(_v(0, 0, 0), _v(0, -0.24, 0), 0.094, 0.06, cloth),
        ),
        foot: (k, _) => _bootShape(k, _dark, _red, size: 1.3),
      )
      ..addToHand(1, (k) {
        k
          ..rod(_v(0, 0, 0.12), _v(0, -0.03, -0.5), 0.032, wood)
          ..ball(_v(0, -0.035, -0.55), _v(0.075, 0.075, 0.1), wood)
          ..ring(_v(0, 0, 0), 0.036, 0.012, 0.02, _gold);
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          k.ball(
            _v(math.cos(a) * 0.066, -0.035 + math.sin(a) * 0.066, -0.55),
            vm.Vector3.all(0.018),
            _gold,
            segments: 6,
            rings: 4,
          );
        }
      })
      ..addToHand(0, (k) {
        k
          ..cylinder(_v(0, -0.34, 0), 0.04, 0.1, 0.1, _dark)
          ..cylinder(_v(0, -0.3, 0), 0.17, 0.078, 0.078, _gold)
          ..cylinder(_v(0, -0.13, 0), 0.09, 0.11, 0.02, _dark);
        for (var i = 0; i < 4; i++) {
          final a = i * math.pi / 2 + math.pi / 4;
          final out = _v(math.cos(a), 0, math.sin(a)) * 0.084;
          k.rod(out + _v(0, -0.32, 0), out + _v(0, -0.12, 0), 0.009, _dark);
        }
      }, glazed: true)
      ..addTail(1, 0.1, _v(0, -0.2, 0.38), (k, i) {
        k.sculpt(
          Sculpt(fur: 1.5)
            ..limb(_v(0, 0, 0), _v(0, 0, 0.2), 0.09, 0.05, _cream),
          cell: 0.018,
        );
      });
    return rig;
  }
}
