import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'model_part.dart';
import 'sculpt.dart';

/// Oddiy shakllarni bo'yab, bitta mesh'ga yig'adi.
///
/// Butun model bitta geometriya bo'lgani uchun GPU uni bitta chaqiruvda chizadi.
/// Ranglar vertex'larda saqlanadi, shuning uchun tekstura kerak emas.
class MeshKit {
  MeshKit({this.snow = 0});

  /// Yuqoriga qaragan yuzalarga tushadigan qor: 0 yo'q, 1 qalin.
  double snow;

  /// Qor ushlab turadigan eng tik yuza (normalning y qismi).
  double snowFrom = 0.35;

  bool get isEmpty => _positions.isEmpty;

  final List<double> _positions = [];
  final List<double> _normals = [];
  final List<double> _colors = [];
  final List<double> _uvs = [];
  final List<int> _indices = [];

  static double _linear(double v) =>
      v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

  void _vertex(vm.Vector3 p, vm.Vector3 n, Color color) {
    _positions.addAll([p.x, p.y, p.z]);
    _normals.addAll([n.x, n.y, n.z]);
    _paint(_linear(color.r), _linear(color.g), _linear(color.b), n.y);
  }

  /// Rangni yozadi, yuza yuqoriga qaragan bo'lsa, ustiga qor tushiradi.
  void _paint(double r, double g, double b, double up) {
    final t = ((up - snowFrom) / 0.4).clamp(0.0, 1.0);
    final w = snow * t * t * (3 - 2 * t);
    _colors
      ..add(r + (0.86 - r) * w)
      ..add(g + (0.91 - g) * w)
      ..add(b + (0.98 - b) * w)
      ..add(1);
  }

  /// To'rtburchak: nuqtalar old tomondan soat miliga teskari beriladi.
  void quad(
    vm.Vector3 a,
    vm.Vector3 b,
    vm.Vector3 c,
    vm.Vector3 d,
    Color color, {
    bool doubleSided = false,
  }) {
    final normal = (b - a).cross(d - a)..normalize();
    final base = _positions.length ~/ 3;
    for (final p in [a, b, c, d]) {
      _vertex(p, normal, color);
    }
    _indices.addAll([base, base + 1, base + 2, base, base + 2, base + 3]);
    if (doubleSided) quad(d, c, b, a, color);
  }

  /// Relyefli yer: [xs] va [zs] to'ridagi har nuqtaning balandligi va rangi
  /// alohida. Tekstura dunyo koordinatasi bo'yicha, har [tile] metrda takror.
  /// [hidden]: shu nuqtani boshqa yer qatlami yopib turibdi. Butunlay yopiq
  /// kataklar chizilmaydi.
  void terrain(
    List<double> xs,
    List<double> zs, {
    required double Function(double x, double z) height,
    required Color Function(double x, double z) color,
    required double tile,
    bool Function(double x, double z)? hidden,
  }) {
    // Chetida zaxira qoladi: uzoqdagi sodda ko'rinishda tirqish ochilmasin.
    bool covered(double x0, double x1, double z0, double z1) {
      if (hidden == null) return false;
      for (var i = 0; i <= 5; i++) {
        for (var j = 0; j <= 5; j++) {
          final x = x0 - 0.2 + (x1 - x0 + 0.4) * i / 5;
          final z = z0 + 0.3 + (z1 - z0 - 0.6) * j / 5;
          if (!hidden(x, z)) return false;
        }
      }
      return true;
    }

    final base = _positions.length ~/ 3;
    const e = 0.05;
    for (final z in zs) {
      for (final x in xs) {
        final normal = vm.Vector3(
          (height(x - e, z) - height(x + e, z)) / (2 * e),
          1,
          (height(x, z - e) - height(x, z + e)) / (2 * e),
        )..normalize();
        _vertex(vm.Vector3(x, height(x, z), z), normal, color(x, z));
        _uvs.addAll([x / tile, z / tile]);
      }
    }
    // Uchlar old tomondan soat miliga teskari bo'lishi uchun zs kamayib boradi.
    final width = xs.length;
    for (var r = 0; r + 1 < zs.length; r++) {
      for (var c = 0; c + 1 < width; c++) {
        if (covered(xs[c], xs[c + 1], zs[r], zs[r + 1])) continue;
        final a = base + r * width + c;
        _indices.addAll([a, a + 1, a + width + 1, a, a + width + 1, a + width]);
      }
    }
  }

  /// Yerda yotgan to'rtburchak (yuqoriga qaragan).
  void floor(
    double x0,
    double x1,
    double z0,
    double z1,
    double y,
    Color color,
  ) {
    quad(
      vm.Vector3(x0, y, z1),
      vm.Vector3(x1, y, z1),
      vm.Vector3(x1, y, z0),
      vm.Vector3(x0, y, z0),
      color,
    );
  }

  void box(
    vm.Vector3 center,
    vm.Vector3 size,
    Color color, {
    vm.Matrix4? transform,
    double yaw = 0,
    double pitch = 0,
    double roll = 0,
  }) {
    final m = vm.Matrix4.translation(center)
      ..rotateY(yaw)
      ..rotateX(pitch)
      ..rotateZ(roll);
    final full = transform == null ? m : transform.multiplied(m);
    final h = size * 0.5;
    vm.Vector3 p(double x, double y, double z) =>
        full.transformed3(vm.Vector3(x * h.x, y * h.y, z * h.z));

    quad(p(-1, -1, 1), p(1, -1, 1), p(1, 1, 1), p(-1, 1, 1), color);
    quad(p(1, -1, -1), p(-1, -1, -1), p(-1, 1, -1), p(1, 1, -1), color);
    quad(p(1, -1, 1), p(1, -1, -1), p(1, 1, -1), p(1, 1, 1), color);
    quad(p(-1, -1, -1), p(-1, -1, 1), p(-1, 1, 1), p(-1, 1, -1), color);
    quad(p(-1, 1, 1), p(1, 1, 1), p(1, 1, -1), p(-1, 1, -1), color);
    quad(p(-1, -1, -1), p(1, -1, -1), p(1, -1, 1), p(-1, -1, 1), color);
  }

  /// Aylanma jism: `(radius, y)` profili pastdan yuqoriga beriladi.
  void lathe(
    List<vm.Vector2> profile,
    vm.Matrix4 transform,
    Color color, {
    int segments = 12,
    double? creaseAngle = math.pi / 3,
    bool capStart = false,
    bool capEnd = false,
  }) {
    final data = MeshData.lathe(
      profile,
      segments: segments,
      creaseAngle: creaseAngle,
      capStart: capStart,
      capEnd: capEnd,
    ).transformed(transform);
    append(data, color);
  }

  void append(MeshData data, Color color) {
    final base = _positions.length ~/ 3;
    final r = _linear(color.r), g = _linear(color.g), b = _linear(color.b);
    final normals = data.normals!;
    _positions.addAll(data.positions);
    _normals.addAll(normals);
    for (var i = 0; i < data.vertexCount; i++) {
      _paint(r, g, b, normals[i * 3 + 1]);
    }
    final indices = data.indices;
    if (indices == null) {
      _indices.addAll([for (var i = 0; i < data.vertexCount; i++) base + i]);
    } else {
      _indices.addAll(indices.map((i) => base + i));
    }
  }

  /// Yaxlit haykalcha: ranglari o'zida.
  void sculpt(Sculpt sculpt, {double cell = 0.014}) =>
      stamp(sculpt.build(cell: cell), vm.Matrix4.identity());

  /// Tayyor haykalchaning nusxasini [at] o'rniga qo'yadi.
  void stamp(MeshData data, vm.Matrix4 at) {
    final base = _positions.length ~/ 3;
    final placed = data.transformed(at);
    final normals = placed.normals!;
    final colors = data.colors!;
    _positions.addAll(placed.positions);
    _normals.addAll(normals);
    for (var i = 0; i < data.vertexCount; i++) {
      _paint(
        colors[i * 4],
        colors[i * 4 + 1],
        colors[i * 4 + 2],
        normals[i * 3 + 1],
      );
    }
    _indices.addAll(placed.indices!.map((i) => base + i));
  }

  /// Yupqa barg: tagidan uchiga torayadi, ikki tomondan ko'rinadi.
  void blade(vm.Vector3 from, vm.Vector3 to, double width, Color color) {
    final side = vm.Vector3(to.z - from.z, 0, from.x - to.x);
    if (side.length2 < 1e-9) side.x = 1;
    side
      ..normalize()
      ..scale(width / 2);
    quad(
      from - side,
      from + side,
      to + side * 0.2,
      to - side * 0.2,
      color,
      doubleSided: true,
    );
  }

  /// Burmali kiyim: `(radius, y)` profili pastdan yuqoriga, burchak bo'ylab
  /// [strips] ranglari `(rang, burchak kengligi)` ketma-ket keladi.
  ///
  /// [start] 0 bo'lsa, birinchi chiziq old tomondan (-Z) boshlanadi. [folds]
  /// ta burma etakka qarab chuqurlashadi, [zigzag] chiziqlarni abr naqshidek
  /// to'lqinlantiradi.
  void robe(
    List<vm.Vector2> profile,
    List<(Color, double)> strips, {
    double start = 0,
    int folds = 0,
    double foldDepth = 0.05,
    double zigzag = 0,
    double depth = 1,
  }) {
    const steps = 4;
    final rows = (profile.length - 1) * steps;
    vm.Vector2 outline(double t) {
      final at = t * (profile.length - 1);
      final i = at.floor().clamp(0, profile.length - 2);
      final f = at - i;
      vm.Vector2 p(int j) => profile[j.clamp(0, profile.length - 1)];
      // Catmull-Rom: nuqtalar orasida silliq egri chiziq.
      return (p(i) * 2 +
              (p(i + 1) - p(i - 1)) * f +
              (p(i - 1) * 2 - p(i) * 5 + p(i + 1) * 4 - p(i + 2)) * (f * f) +
              (p(i) * 3 - p(i - 1) - p(i + 1) * 3 + p(i + 2)) * (f * f * f)) *
          0.5;
    }

    vm.Vector3 point(double angle, double t) {
      final o = outline(t);
      final a = angle + zigzag * math.sin(t * 19);
      final open = (1 - t) * (1 - t);
      final r = o.x * (1 + foldDepth * open * math.cos(folds * angle));
      return vm.Vector3(math.sin(a) * r, o.y, -math.cos(a) * r * depth);
    }

    var from = start;
    for (final (color, width) in strips) {
      final columns = math.max(1, (width / 0.09).ceil());
      final base = _positions.length ~/ 3;
      for (var c = 0; c <= columns; c++) {
        final angle = from + width * c / columns;
        for (var r = 0; r <= rows; r++) {
          final t = r / rows;
          const e = 0.01;
          final low = math.max(0.0, t - e), top = math.min(1.0, t + e);
          final normal = (point(angle, top) - point(angle, low)).cross(
            point(angle + e, t) - point(angle - e, t),
          )..normalize();
          _vertex(point(angle, t), normal, color);
        }
      }
      for (var c = 0; c < columns; c++) {
        for (var r = 0; r < rows; r++) {
          final a = base + c * (rows + 1) + r;
          final b = a + rows + 1;
          _indices.addAll([a, a + 1, b + 1, a, b + 1, b]);
        }
      }
      from += width;
    }
  }

  /// Halqa (sharf, mato o'rami).
  void ring(
    vm.Vector3 center,
    double radius,
    double thickness,
    double height,
    Color color,
  ) {
    lathe(
      [
        for (var i = 0; i <= 10; i++)
          vm.Vector2(
            radius + thickness * math.cos(-math.pi + i * 2 * math.pi / 10),
            height * math.sin(-math.pi + i * 2 * math.pi / 10),
          ),
      ],
      vm.Matrix4.translation(center),
      color,
      segments: 24,
      creaseAngle: null,
    );
  }

  /// Shar bo'lagi: [axis] tomonga qaragan, [angle] radiangacha yoyilgan qobiq.
  void cap(
    vm.Vector3 center,
    double radius,
    double angle,
    Color color, {
    vm.Vector3? axis,
    int segments = 20,
  }) {
    const rings = 7;
    lathe(
      [
        for (var i = rings; i >= 0; i--)
          vm.Vector2(
            i == 0 ? 0 : radius * math.sin(angle * i / rings),
            radius * math.cos(angle * i / rings),
          ),
      ],
      vm.Matrix4.compose(
        center,
        axis == null
            ? vm.Quaternion.identity()
            : vm.Quaternion.fromTwoVectors(vm.Vector3(0, 1, 0), axis),
        vm.Vector3.all(1),
      ),
      color,
      segments: segments,
      creaseAngle: null,
    );
  }

  /// Vertikal silindr yoki konus. [base] pastki markaz.
  void cylinder(
    vm.Vector3 base,
    double height,
    double bottomRadius,
    double topRadius,
    Color color, {
    int segments = 12,
  }) {
    lathe(
      [vm.Vector2(bottomRadius, 0), vm.Vector2(topRadius, height)],
      vm.Matrix4.translation(base),
      color,
      segments: segments,
      capStart: bottomRadius > 0,
      capEnd: topRadius > 0,
    );
  }

  /// Ikki nuqta orasidagi tayoq.
  void rod(vm.Vector3 from, vm.Vector3 to, double radius, Color color) {
    final axis = to - from;
    final length = axis.length;
    final rotation = vm.Quaternion.fromTwoVectors(
      vm.Vector3(0, 1, 0),
      axis.normalized(),
    );
    lathe(
      [vm.Vector2(radius, 0), vm.Vector2(radius, length)],
      vm.Matrix4.compose(from, rotation, vm.Vector3.all(1)),
      color,
      segments: 6,
      capStart: true,
      capEnd: true,
    );
  }

  /// Ellipsoid.
  void ball(
    vm.Vector3 center,
    vm.Vector3 radii,
    Color color, {
    int segments = 14,
    int rings = 9,
    vm.Quaternion? rotation,
  }) {
    lathe(
      [
        for (var i = 0; i <= rings; i++)
          vm.Vector2(
            i == 0 || i == rings ? 0 : math.sin(math.pi * i / rings),
            -math.cos(math.pi * i / rings),
          ),
      ],
      vm.Matrix4.compose(center, rotation ?? vm.Quaternion.identity(), radii),
      color,
      segments: segments,
      creaseAngle: null,
    );
  }

  /// G'ildirak: o'qi X bo'ylab.
  void wheel(
    vm.Vector3 center,
    double radius,
    double width,
    Color rim,
    Color hub,
  ) {
    final m = vm.Matrix4.translation(center)..rotateZ(math.pi / 2);
    lathe(
      [vm.Vector2(radius, -width / 2), vm.Vector2(radius, width / 2)],
      m,
      rim,
      segments: 14,
      capStart: true,
      capEnd: true,
    );
    lathe(
      [
        vm.Vector2(radius * 0.72, -width / 2 - 0.02),
        vm.Vector2(radius * 0.72, width / 2 + 0.02),
      ],
      m,
      hub,
      segments: 14,
      capStart: true,
      capEnd: true,
    );
    lathe(
      [
        vm.Vector2(radius * 0.2, -width / 2 - 0.07),
        vm.Vector2(radius * 0.2, width / 2 + 0.07),
      ],
      m,
      rim,
      segments: 8,
      capStart: true,
      capEnd: true,
    );
  }

  /// Sodda ko'rinishlari ham bor qism. Juda mayda qism ([shadowFrom] dan
  /// kichik) soya tashlamaydi: u baribir katta qism soyasiga tushadi.
  /// [slices]: [length] metrli model nechta kesmaga bo'linadi.
  ModelPart part(
    Material material,
    Detail detail, {
    bool shadow = true,
    double shadowFrom = 0,
    List<double> seams = const [],
    int slices = 1,
    double length = 0,
  }) {
    final ranges = DetailRanges.append(
      detail,
      positions: _positions,
      normals: _normals,
      indices: _indices,
      seams: seams,
      slices: slices,
      length: length,
    );
    return ModelPart(
      build(),
      material,
      ranges,
      shadow: shadow && _largestSide >= shadowFrom,
    );
  }

  double get _largestSide {
    var side = 0.0;
    for (var axis = 0; axis < 3; axis++) {
      var low = double.infinity, high = -double.infinity;
      for (var i = axis; i < _positions.length; i += 3) {
        low = math.min(low, _positions[i]);
        high = math.max(high, _positions[i]);
      }
      side = math.max(side, high - low);
    }
    return side;
  }

  MeshGeometry build() => MeshGeometry.fromMeshData(
    MeshData(
      positions: Float32List.fromList(_positions),
      vertexCount: _positions.length ~/ 3,
      normals: Float32List.fromList(_normals),
      colors: Float32List.fromList(_colors),
      // Faqat yer teksturali, uning kit'ida boshqa shakl bo'lmaydi.
      texCoords: _uvs.isEmpty ? null : Float32List.fromList(_uvs),
      indices: _indices,
    ),
  );
}

/// Umumiy materiallar.
class SceneMaterials {
  SceneMaterials._(this.sand, this.snow, this.grass);

  static Future<SceneMaterials> load() async {
    final (sand, snow, grass) = await (
      _ground('sand', 1.25),
      _ground('snow', 1.1),
      _ground('grass', 1.0),
    ).wait;
    return SceneMaterials._(sand, snow, grass);
  }

  static Future<PhysicallyBasedMaterial> _ground(
    String name,
    double relief,
  ) async {
    final (color, normal) = await (
      Texture2D.fromAsset('assets/textures/$name.png'),
      Texture2D.fromAsset(
        'assets/textures/${name}_normal.png',
        content: TextureContent.normal,
      ),
    ).wait;
    return PhysicallyBasedMaterial(
        baseColorTexture: color,
        normalTexture: normal,
      )
      ..metallicFactor = 0
      ..roughnessFactor = 0.96
      ..normalScale = relief;
  }

  /// Yer: tekstura va relyef xaritasi (`tool/generate_ground.py`).
  final PhysicallyBasedMaterial sand;
  final PhysicallyBasedMaterial snow;
  final PhysicallyBasedMaterial grass;

  /// Nam yaltirash: ko'z, suv va muz.
  final PhysicallyBasedMaterial wet = PhysicallyBasedMaterial()
    ..metallicFactor = 0
    ..roughnessFactor = 0.08;

  /// Chiroq yongan deraza.
  final PhysicallyBasedMaterial glow = PhysicallyBasedMaterial()
    ..metallicFactor = 0
    ..roughnessFactor = 0.6
    ..setEmissiveColor(const Color(0xFFFFA23A).toRgbaColor())
    ..emissiveStrength = 0.9;

  /// Loy, yog'och, mato: rang vertex'dan olinadi.
  final PhysicallyBasedMaterial matte = PhysicallyBasedMaterial()
    ..metallicFactor = 0
    ..roughnessFactor = 0.88;

  /// Sirlangan koshin va gumbazlar.
  final PhysicallyBasedMaterial glazed = PhysicallyBasedMaterial()
    ..metallicFactor = 0
    ..roughnessFactor = 0.28;

  final PhysicallyBasedMaterial gold = PhysicallyBasedMaterial()
    ..setBaseColor(const Color(0xFFFFC531).toRgbaColor())
    ..metallicFactor = 0.55
    ..roughnessFactor = 0.3
    ..setEmissiveColor(const Color(0xFFB36A00).toRgbaColor())
    ..emissiveStrength = 0.55;
}

extension on Color {
  Rgba toRgbaColor() => Rgba(r, g, b, a);
}
