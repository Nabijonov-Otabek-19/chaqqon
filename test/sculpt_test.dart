import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:subway_surf_flutter/game/config.dart';
import 'package:subway_surf_flutter/scene/bazaar_models.dart';
import 'package:subway_surf_flutter/scene/sculpt.dart';
import 'package:subway_surf_flutter/scene/spring_models.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  test("haykalcha sirti yopiq va tashqariga qaragan", () {
    final sculpt = Sculpt(fur: 1)
      ..blob(Vector3.zero(), Vector3(0.2, 0.3, 0.2), const Color(0xFFDDA066))
      ..limb(
        Vector3(0, 0.1, 0),
        Vector3(0.4, 0.2, 0),
        0.09,
        0.03,
        const Color(0xFFFFFFFF),
      )
      ..carve(
        Vector3(0, 0, -0.2),
        Vector3(0.06, 0.05, 0.08),
        const Color(0xFF6E1F22),
      );
    final mesh = sculpt.build(cell: 0.02);
    final indices = mesh.indices!;
    Vector3 vertex(int i) => Vector3(
      mesh.positions[i * 3],
      mesh.positions[i * 3 + 1],
      mesh.positions[i * 3 + 2],
    );

    // Har qirra ikki uchburchakka tegishli bo'lsa, sirtda teshik yo'q.
    final edges = <(int, int), int>{};
    var volume = 0.0;
    for (var i = 0; i < indices.length; i += 3) {
      final t = [indices[i], indices[i + 1], indices[i + 2]];
      for (var e = 0; e < 3; e++) {
        final key = (t[e], t[(e + 1) % 3]);
        edges[key] = (edges[key] ?? 0) + 1;
      }
      volume += vertex(t[0]).dot(vertex(t[1]).cross(vertex(t[2]))) / 6;
    }
    expect(edges, isNotEmpty);
    for (final (a, b) in edges.keys) {
      expect(edges[(b, a)], edges[(a, b)]);
    }
    // Musbat hajm: uchburchaklar tashqariga qaragan. Ellipsoid ~0.05 m3.
    expect(volume, inInclusiveRange(0.04, 0.07));
    expect(mesh.colors!.every((c) => c >= 0 && c <= 1), isTrue);
  });

  test("yer bo'laklari choksiz ulanadi va yo'laklar tekis", () {
    for (final height in [
      BazaarModels.sandHeight,
      SpringModels.pathHeight,
      SpringModels.lawnHeight,
    ]) {
      for (var x = -5.0; x <= 5; x += 0.25) {
        expect(
          height(x, 0),
          closeTo(height(x, -BazaarModels.chunkLength), 1e-9),
        );
      }
    }
    // Qahramon yuradigan joyda oyoq qumga botib ham, osilib ham qolmaydi.
    for (var lane = 0; lane < GameConfig.laneCount; lane++) {
      for (var z = 0.0; z > -BazaarModels.chunkLength; z -= 0.3) {
        for (final side in [-0.15, 0.0, 0.15]) {
          final x = GameConfig.laneX(lane) + side;
          expect(BazaarModels.sandHeight(x, z).abs(), lessThan(0.05));
          expect(SpringModels.pathHeight(x, z).abs(), lessThan(0.05));
          // Bahorda yuguriladigan joy tuproq: maysa uning tagida qoladi.
          expect(
            SpringModels.lawnHeight(x, z),
            lessThan(SpringModels.pathHeight(x, z)),
          );
        }
      }
    }
  });
}
