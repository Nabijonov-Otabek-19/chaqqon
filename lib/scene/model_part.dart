import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';

/// Model qanchalik soddalashtirilishi: katak o'lchamlari metrda.
///
/// Katak ichidagi uchlar bittaga birlashadi. Null bo'lsa, o'sha holatda ham
/// to'liq model chiziladi.
class Detail {
  const Detail({this.shadow, this.middle, this.far});

  /// Ko'cha bo'lagi: uzoqdagisi ekranda juda mayda ko'rinadi.
  static const street = Detail(shadow: 0.14, middle: 0.12, far: 0.25);
  static const ground = Detail(middle: 0.3, far: 0.6);

  /// Yo'ldagi to'siq, arka va aravalar.
  static const prop = Detail(shadow: 0.05, middle: 0.04, far: 0.1);

  /// Personaj doim yaqinda, faqat soyasi soddalashadi.
  static const character = Detail(shadow: 0.03);

  final double? shadow;
  final double? middle;
  final double? far;

  /// Kameradan shu masofada o'rtacha, keyin eng sodda ko'rinishga o'tiladi.
  static const double middleFrom = 32;
  static const double farFrom = 72;
}

/// Modelning GPU'dagi bitta qismi. Ko'p joyga qo'yilsa ham geometriya umumiy.
///
/// Sodda ko'rinishlar alohida geometriya emas: o'sha uchlarga ishora qiladigan
/// qisqaroq indekslar ro'yxati. Har chizishda keraklisi tanlanadi.
class ModelPart {
  ModelPart(this._geometry, this._material, this._ranges, {this.shadow = true});

  final MeshGeometry _geometry;
  final Material _material;
  final DetailRanges _ranges;
  final bool shadow;

  /// Sahnaga qo'yiladigan nusxa. Masofa [anchor] ning old chetigacha
  /// o'lchanadi, u sahna ildiziga nisbatan siljiydi.
  Node node({Node? anchor}) {
    final primitive = MeshPrimitive(_geometry, _material);
    if (!_ranges.isPlain) {
      final ranges = _ranges;
      primitive.drawSelector = (context) {
        if (context.pass == MeshDrawPass.shadow) return ranges.shadow;
        if (anchor == null) return ranges.full;
        return ranges.at(context.cameraPosition.z - anchor.position.z);
      };
    }
    return Node(mesh: Mesh.primitives(primitives: [primitive]))
      ..shadowCastingMode = shadow
          ? ShadowCastingMode.on
          : ShadowCastingMode.off;
  }
}

/// Bitta indekslar ro'yxatidagi ko'rinishlar: to'liq, soya, o'rtacha va uzoq.
class DetailRanges {
  DetailRanges._(this.full, this.shadow, this.middle, this.far);

  /// Bundan kichik model soddalashtirilmaydi: yutuq sezilmaydi, bir xil
  /// modellarni bitta chaqiruvga yig'ishga esa xalaqit beradi.
  static const int _worthwhile = 5000;

  final MeshDrawSelection full;
  final MeshDrawSelection shadow;
  final MeshDrawSelection middle;
  final MeshDrawSelection far;

  bool get isPlain => identical(full, shadow) && identical(full, far);

  MeshDrawSelection at(double distance) => distance < Detail.middleFrom
      ? full
      : distance < Detail.farFrom
      ? middle
      : far;

  /// [indices] oxiriga sodda ko'rinishlarni qo'shadi.
  static DetailRanges append(
    Detail detail, {
    required List<double> positions,
    required List<double> normals,
    required List<int> indices,
    List<double> seams = const [],
  }) {
    final count = indices.length;
    final full = MeshDrawSelection(indexCount: count);
    if (count < _worthwhile) return DetailRanges._(full, full, full, full);

    final original = Uint32List.fromList(indices);
    MeshDrawSelection level(double? cell, MeshDrawSelection fallback) {
      if (cell == null) return fallback;
      final simple = simplify(
        positions: positions,
        normals: normals,
        indices: original,
        cell: cell,
        seams: seams,
      );
      if (simple.isEmpty || simple.length > fallback.indexCount! * 0.8) {
        return fallback;
      }
      final range = MeshDrawSelection(
        firstIndex: indices.length,
        indexCount: simple.length,
      );
      indices.addAll(simple);
      return range;
    }

    final middle = level(detail.middle, full);
    return DetailRanges._(
      full,
      level(detail.shadow, full),
      middle,
      level(detail.far, middle),
    );
  }
}

/// Bir katakka tushgan uchlarni birlashtirib, uchburchaklarni kamaytiradi.
///
/// Yangi uch yaratilmaydi: har katakdan o'rtaga eng yaqin bor uch olinadi.
/// Turli tomonga qaragan yuzalar alohida birlashadi, burchaklar o'tkir qoladi.
/// [seams]: qo'shni bo'laklar ulanadigan z tekisliklari. U yerdagi uchlar faqat
/// o'zaro birlashadi, shunda bo'laklar orasida tirqish ochilmaydi.
List<int> simplify({
  required List<double> positions,
  required List<double> normals,
  required List<int> indices,
  required double cell,
  List<double> seams = const [],
}) {
  final count = positions.length ~/ 3;
  int slot(double v) => (v / cell).round() + (1 << 17);

  // Katak o'rtasi: undagi barcha uchlarning o'rtachasi.
  final places = <int, int>{};
  final place = Int32List(count);
  final sums = <double>[];
  for (var i = 0; i < count; i++) {
    final z = positions[i * 3 + 2];
    var seam = 0;
    for (var s = 0; s < seams.length; s++) {
      if ((z - seams[s]).abs() < 1e-3) seam = s + 1;
    }
    final key =
        ((slot(positions[i * 3]) << 18 | slot(positions[i * 3 + 1])) << 18 |
                slot(z)) <<
            2 |
        seam;
    final at = places[key] ??= () {
      sums.addAll(const [0, 0, 0, 0]);
      return sums.length ~/ 4 - 1;
    }();
    place[i] = at;
    sums[at * 4] += positions[i * 3];
    sums[at * 4 + 1] += positions[i * 3 + 1];
    sums[at * 4 + 2] += z;
    sums[at * 4 + 3] += 1;
  }

  // Har katakning har tomonga qaragan yuzasi uchun bittadan vakil.
  final chosen = Int32List(sums.length ~/ 4 * 6)
    ..fillRange(0, sums.length ~/ 4 * 6, -1);
  final nearest = Float64List(chosen.length);
  final group = Int32List(count);
  for (var i = 0; i < count; i++) {
    final x = normals[i * 3], y = normals[i * 3 + 1], z = normals[i * 3 + 2];
    final ax = x.abs(), ay = y.abs(), az = z.abs();
    final facing = ay >= ax && ay >= az
        ? (y < 0 ? 0 : 1)
        : ax >= az
        ? (x < 0 ? 2 : 3)
        : (z < 0 ? 4 : 5);
    final at = place[i];
    final n = sums[at * 4 + 3];
    final dx = positions[i * 3] - sums[at * 4] / n;
    final dy = positions[i * 3 + 1] - sums[at * 4 + 1] / n;
    final dz = positions[i * 3 + 2] - sums[at * 4 + 2] / n;
    final d = dx * dx + dy * dy + dz * dz;
    final g = group[i] = at * 6 + facing;
    if (chosen[g] < 0 || d < nearest[g]) {
      chosen[g] = i;
      nearest[g] = d;
    }
  }

  final result = <int>[];
  final seen = <(int, int, int)>{};
  for (var i = 0; i + 2 < indices.length; i += 3) {
    final a = indices[i], b = indices[i + 1], c = indices[i + 2];
    // Yopilib qolgan uchburchak: ikki uchi bitta katakda.
    if (place[a] == place[b] || place[b] == place[c] || place[a] == place[c]) {
      continue;
    }
    final p = chosen[group[a]], q = chosen[group[b]], r = chosen[group[c]];
    final low = math.min(p, math.min(q, r));
    final triangle = low == p
        ? (p, q, r)
        : low == q
        ? (q, r, p)
        : (r, p, q);
    if (seen.add(triangle)) result.addAll([p, q, r]);
  }
  return result;
}
