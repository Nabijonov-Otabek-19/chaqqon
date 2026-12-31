import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';

/// Model qanchalik soddalashtirilishi: katak o'lchamlari metrda.
///
/// Katak ichidagi uchlar bittaga birlashadi. Katak masofaga mos: ekranda bir
/// necha pikseldan oshmasa, farqi sezilmaydi.
class Detail {
  const Detail({this.shadow, this.levels = const []});

  /// Ko'cha bo'lagi. Kadrdagi uchlarning ko'pi shu yerda.
  static const street = Detail(
    shadow: 0.18,
    levels: [(24, 0.12), (44, 0.2), (80, 0.3)],
  );
  static const ground = Detail(levels: [(22, 0.3), (48, 0.6)]);

  /// Yo'ldagi to'siq, arka va aravalar.
  static const prop = Detail(shadow: 0.1, levels: [(22, 0.045), (36, 0.1)]);

  /// Personaj doim ko'z oldida: naqshlari buzilmasligi uchun faqat soyasi
  /// soddalashadi.
  static const character = Detail(shadow: 0.045);

  /// Soyadagi katak. Null bo'lsa, soyada ham to'liq model chiziladi.
  final double? shadow;

  /// Kameradan shu masofadan boshlab shu katak, yaqindan uzoqqa.
  final List<(double from, double cell)> levels;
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

  /// Sahnaga qo'yiladigan nusxalar: har kesma uchun bittadan. Masofa [anchor]
  /// ning old chetigacha o'lchanadi, u sahna ildiziga nisbatan siljiydi.
  List<Node> nodes({Node? anchor}) => [
    for (var slice = 0; slice < _ranges.sliceCount; slice++)
      _node(anchor, slice),
  ];

  /// Kesmalarga bo'linmagan model uchun.
  Node node({Node? anchor}) => nodes(anchor: anchor).single;

  Node _node(Node? anchor, int slice) {
    final primitive = MeshPrimitive(_geometry, _material);
    if (!_ranges.isPlain) {
      final ranges = _ranges;
      primitive.drawSelector = (context) => ranges.select(
        slice,
        cameraZ: context.cameraPosition.z,
        front: anchor?.position.z ?? 0,
        shadow: context.pass == MeshDrawPass.shadow,
      );
    }
    return Node(mesh: Mesh.primitives(primitives: [primitive]))
      ..shadowCastingMode = shadow
          ? ShadowCastingMode.on
          : ShadowCastingMode.off;
  }
}

/// Bitta indekslar ro'yxatidagi ko'rinishlar: to'liq, soddalari va soya.
///
/// Uzun model z bo'ylab kesmalarga bo'linadi: har biri o'z masofasiga qarab
/// yengillashadi. Kesmalar ro'yxatda ketma-ket turadi, shuning uchun bir xil
/// ko'rinishdagi qo'shnilar bitta chaqiruvda chiziladi.
class DetailRanges {
  DetailRanges._(this._levels, this._shadow, this._slices);

  /// Bundan kichik model soddalashtirilmaydi: yutuq sezilmaydi, bir xil
  /// modellarni bitta chaqiruvga yig'ishga esa xalaqit beradi.
  static const int _worthwhile = 5000;

  /// Kamera shundan orqada bo'lsa, u oldinga qaraydi (yugurish ko'rinishi):
  /// ortida qolgan kesmalar chizilmaydi.
  static const double _lookingAhead = 5;

  /// Quyosh orqadan tushadi: ortdagi baland uy soyasi shuncha oldinga yetadi.
  static const double _shadowBehind = 8;

  /// Soyalar kameradan shu masofagacha chiziladi.
  static const double shadowDistance = 40;

  static const MeshDrawSelection _nothing = MeshDrawSelection(instanceCount: 0);

  final List<_Level> _levels;
  final _Level _shadow;
  final List<_Slice> _slices;

  int get sliceCount => _slices.length;

  bool get isPlain =>
      _slices.length == 1 &&
      _levels.length == 1 &&
      identical(_levels.first, _shadow);

  /// Kesma shu kadrda qaysi ko'rinishda. Null: chizilmaydi.
  _Level? _levelOf(int slice, double cameraZ, double front, bool shadow) {
    final part = _slices[slice];
    final ahead = cameraZ - front;
    if (_slices.length > 1) {
      if (cameraZ > _lookingAhead &&
          ahead + part.far + (shadow ? _shadowBehind : 0) < 0) {
        return null;
      }
      if (shadow && ahead + part.near > shadowDistance) return null;
    }
    if (shadow) return _shadow;
    var level = _levels.first;
    for (final next in _levels) {
      if (ahead + part.near < next.from) break;
      level = next;
    }
    return level;
  }

  /// [slice] kesma chizadigan indekslar. Bir xil ko'rinishdagi qo'shnilarning
  /// hammasini birinchisi chizadi, qolganlari bo'sh qaytadi.
  MeshDrawSelection select(
    int slice, {
    required double cameraZ,
    double front = 0,
    bool shadow = false,
  }) {
    final level = _levelOf(slice, cameraZ, front, shadow);
    if (level == null) return _nothing;
    if (slice > 0 &&
        identical(level, _levelOf(slice - 1, cameraZ, front, shadow))) {
      return _nothing;
    }
    var last = slice;
    while (last + 1 < _slices.length &&
        identical(level, _levelOf(last + 1, cameraZ, front, shadow))) {
      last++;
    }
    return level.selection(slice, last);
  }

  /// [indices] ni kesmalar bo'yicha tartiblab, oxiriga sodda ko'rinishlarni
  /// qo'shadi. [slices]: model 0 dan -[length] gacha nechta kesmaga bo'linadi.
  static DetailRanges append(
    Detail detail, {
    required List<double> positions,
    required List<double> normals,
    required List<int> indices,
    List<double> seams = const [],
    int slices = 1,
    double length = 0,
  }) {
    final count = indices.length;
    if (count < _worthwhile) {
      final full = _Level(0, [0, count]);
      return DetailRanges._([full], full, [const _Slice(0, 0)]);
    }
    final original = Uint32List.fromList(indices);

    // Uchburchak o'rtasi qaysi kesmada bo'lsa, o'sha yerga tushadi.
    int sliceOf(int a, int b, int c) {
      if (slices == 1) return 0;
      final z =
          (positions[a * 3 + 2] + positions[b * 3 + 2] + positions[c * 3 + 2]) /
          3;
      return (-z / length * slices).floor().clamp(0, slices - 1);
    }

    _Level add(double from, List<int> source) {
      final parts = [for (var i = 0; i < slices; i++) <int>[]];
      for (var i = 0; i + 2 < source.length; i += 3) {
        final a = source[i], b = source[i + 1], c = source[i + 2];
        parts[sliceOf(a, b, c)]
          ..add(a)
          ..add(b)
          ..add(c);
      }
      final starts = [indices.length];
      for (final part in parts) {
        indices.addAll(part);
        starts.add(indices.length);
      }
      return _Level(from, starts);
    }

    List<int>? simple(double cell, int than) {
      final result = simplify(
        positions: positions,
        normals: normals,
        indices: original,
        cell: cell,
        seams: seams,
      );
      return result.isEmpty || result.length > than * 0.8 ? null : result;
    }

    indices.clear();
    final levels = [add(0, original)];
    for (final (from, cell) in detail.levels) {
      final result = simple(cell, levels.last.count);
      if (result != null) levels.add(add(from, result));
    }
    final dark = detail.shadow == null ? null : simple(detail.shadow!, count);
    final shadow = dark == null ? levels.first : add(0, dark);

    // Kesmaning haqiqiy cheti: uzun devor qo'shni kesmaga ham kirib turadi.
    final far = List.generate(slices, (i) => length * (i + 1) / slices);
    if (slices > 1) {
      final full = levels.first;
      for (var slice = 0; slice < slices; slice++) {
        for (var i = full.starts[slice]; i < full.starts[slice + 1]; i++) {
          far[slice] = math.max(far[slice], -positions[indices[i] * 3 + 2]);
        }
      }
    }
    return DetailRanges._(levels, shadow, [
      for (var i = 0; i < slices; i++) _Slice(length * i / slices, far[i]),
    ]);
  }
}

/// Bitta ko'rinish: kesmalarning indekslar ro'yxatidagi chegaralari.
class _Level {
  const _Level(this.from, this.starts);

  /// Kameradan shu masofadan boshlab ishlatiladi.
  final double from;
  final List<int> starts;

  int get count => starts.last - starts.first;

  MeshDrawSelection selection(int first, int last) => MeshDrawSelection(
    firstIndex: starts[first],
    indexCount: starts[last + 1] - starts[first],
  );
}

/// Kesmaning modeldagi old va orqa cheti, metrda.
class _Slice {
  const _Slice(this.near, this.far);

  final double near;
  final double far;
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
