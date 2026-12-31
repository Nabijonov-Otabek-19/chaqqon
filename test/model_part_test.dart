import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:subway_surf_flutter/scene/model_part.dart';
import 'package:subway_surf_flutter/scene/sculpt.dart';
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

  test("mayda model o'zgarmaydi, kattasi masofaga qarab yengillashadi", () {
    DetailRanges ranges(int side) {
      final ground = field(side, 0.05);
      return DetailRanges.append(
        const Detail(shadow: 0.2, middle: 0.2, far: 0.5),
        positions: ground.positions,
        normals: ground.normals,
        indices: ground.indices,
      );
    }

    expect(ranges(10).isPlain, isTrue);
    final large = ranges(60);
    expect(large.isPlain, isFalse);
    final near = large.at(5).indexCount!;
    final middle = large.at(Detail.middleFrom + 1).indexCount!;
    final far = large.at(Detail.farFrom + 1).indexCount!;
    expect(near, 60 * 60 * 6);
    expect(middle, lessThan(near / 4));
    expect(far, lessThan(middle));
  });
}
