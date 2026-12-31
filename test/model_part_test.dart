import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:chaqqon/scene/model_part.dart';
import 'package:chaqqon/scene/sculpt.dart';
import 'package:vector_math/vector_math.dart';

/// [side] x [side] katakli tekis yer, z 0 dan -[side] * [step] gacha.
({List<double> positions, List<double> normals, List<int> indices}) field(
  int side,
  double step,
) {
  final positions = <double>[], normals = <double>[], indices = <int>[];
  for (var r = 0; r <= side; r++) {
    for (var c = 0; c <= side; c++) {
      positions.addAll([c * step, 0, -r * step]);
      normals.addAll([0, 1, 0]);
    }
  }
  for (var r = 0; r < side; r++) {
    for (var c = 0; c < side; c++) {
      final a = r * (side + 1) + c, b = a + side + 1;
      indices.addAll([a, a + 1, b + 1, a, b + 1, b]);
    }
  }
  return (positions: positions, normals: normals, indices: indices);
}

void main() {
  test("soddalashgan haykalcha ancha yengil va shaklini saqlaydi", () {
    final mesh =
        (Sculpt()..blob(
              Vector3.zero(),
              Vector3(0.5, 0.5, 0.5),
              const Color(0xFFFFFFFF),
            ))
            .build(cell: 0.03);
    final simple = simplify(
      positions: mesh.positions,
      normals: mesh.normals!,
      indices: mesh.indices!,
      cell: 0.12,
    );
    expect(simple.length, lessThan(mesh.indices!.length / 6));
    expect(simple.length % 3, 0);

    var top = 0.0;
    for (final i in simple) {
      top = math.max(top, mesh.positions[i * 3 + 1]);
    }
    expect(top, closeTo(0.5, 0.06));
  });

  test("bo'lak cheti joyidan siljimaydi, qo'shnisi bilan tirqish yo'q", () {
    final ground = field(40, 0.1);
    final simple = simplify(
      positions: ground.positions,
      normals: ground.normals,
      indices: ground.indices,
      cell: 0.45,
      seams: const [0, -4],
    );
    List<double> edge(double z) => [
      for (final i in simple.toSet())
        if ((ground.positions[i * 3 + 2] - z).abs() < 1e-6)
          ground.positions[i * 3],
    ]..sort();
    expect(edge(0), isNotEmpty);
    expect(edge(0), edge(-4));
  });

  DetailRanges ranges(int side, {int slices = 1}) {
    final ground = field(side, 0.05);
    return DetailRanges.append(
      const Detail(shadow: 0.2, levels: [(30, 0.2), (70, 0.5)]),
      positions: ground.positions,
      normals: ground.normals,
      indices: ground.indices,
      slices: slices,
      length: side * 0.05,
    );
  }

  test("mayda model o'zgarmaydi, kattasi masofaga qarab yengillashadi", () {
    expect(ranges(10).isPlain, isTrue);
    final large = ranges(60);
    expect(large.isPlain, isFalse);
    int count(double distance) =>
        large.select(0, cameraZ: distance).indexCount!;
    expect(count(5), 60 * 60 * 6);
    expect(count(31), lessThan(count(5) / 4));
    expect(count(71), lessThan(count(31)));
  });

  group("kesmalarga bo'lingan model", () {
    final street = ranges(60, slices: 3);
    List<int> counts(double cameraZ, {double front = 0, bool shadow = false}) =>
        [
          for (var i = 0; i < 3; i++)
            switch (street.select(
              i,
              cameraZ: cameraZ,
              front: front,
              shadow: shadow,
            )) {
              final s when s.instanceCount == 0 => 0,
              final s => s.indexCount!,
            },
        ];

    test("bir xil ko'rinishdagi kesmalar bitta chaqiruvda chiziladi", () {
      expect(counts(6), [60 * 60 * 6, 0, 0]);
      final far = counts(80);
      expect(far.first, greaterThan(0));
      expect(far.skip(1), [0, 0]);
    });

    test("har kesma o'z masofasiga qarab yengillashadi", () {
      // Chegara (30 m) ikkinchi kesma ustiga tushadi.
      final mixed = counts(29.5);
      expect(mixed.first, 60 * 60 * 6 / 3);
      expect(mixed[1], inExclusiveRange(0, mixed.first));
      expect(mixed[2], 0);
    });

    test("ortda qolgan kesma chizilmaydi, soyasi esa yaqinida qoladi", () {
      // Kamera 6 da, bo'lak undan 1.5 m orqada boshlanadi: birinchisi o'tgan.
      expect(counts(6, front: 7.5), [0, 60 * 60 * 6 / 3 * 2, 0]);
      expect(counts(6, front: 12), [0, 0, 0]);
      expect(counts(6, front: 12, shadow: true).first, greaterThan(0));
      expect(counts(6, front: 40, shadow: true), [0, 0, 0]);
    });

    test("introda kamera orqaga qaraydi: hamma kesma joyida", () {
      expect(counts(-3, front: 20), [60 * 60 * 6, 0, 0]);
    });
  });
}
