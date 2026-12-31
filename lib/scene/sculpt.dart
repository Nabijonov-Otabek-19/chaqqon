import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart' show MeshData;
import 'package:vector_math/vector_math.dart' as vm;

/// Bir-biriga silliq qo'shilib ketadigan shakllardan yaxlit model yasaydi.
///
/// Har shakl masofa funksiyasi bilan beriladi, sirt esa "surface nets" usulida
/// to'rga aylantiriladi. Shuning uchun bo'yin, yelka va yonoqlarda chok yo'q.
class Sculpt {
  Sculpt({this.fur = 0});

  /// Yung tolalarining kuchi: 0 silliq, 1 qalin yung.
  final double fur;

  final List<_Form> _forms = [];

  /// Ellipsoid. [blend] qo'shni shaklga qanchalik yumshoq ulanishi, [edge]
  /// ranglar orasidagi o'tish kengligi.
  void blob(
    vm.Vector3 center,
    vm.Vector3 radii,
    Color color, {
    vm.Quaternion? rotation,
    double blend = 0.06,
    double edge = 0.02,
    double? fur,
  }) => _forms.add(
    _Form.ellipsoid(
      _Mode.add,
      center,
      radii,
      color,
      rotation,
      blend,
      edge,
      fur ?? this.fur,
    ),
  );

  /// Ikki uchi har xil qalinlikdagi tayoq: qo'l, oyoq, tumshuq.
  void limb(
    vm.Vector3 from,
    vm.Vector3 to,
    double fromRadius,
    double toRadius,
    Color color, {
    double blend = 0.05,
    double edge = 0.02,
    double? fur,
  }) => _forms.add(
    _Form.cone(
      from,
      to,
      fromRadius,
      toRadius,
      color,
      blend,
      edge,
      fur ?? this.fur,
    ),
  );

  /// Shaklni o'yib oladi, ichini [color] ga bo'yaydi.
  void carve(
    vm.Vector3 center,
    vm.Vector3 radii,
    Color color, {
    double blend = 0.02,
  }) => _forms.add(
    _Form.ellipsoid(_Mode.carve, center, radii, color, null, blend, 0.012, 0),
  );

  /// Shaklni o'zgartirmay, ellipsoid ichiga tushgan joyni bo'yaydi.
  void paint(
    vm.Vector3 center,
    vm.Vector3 radii,
    Color color, {
    vm.Quaternion? rotation,
    double edge = 0.025,
    double amount = 1,
  }) => _forms.add(
    _Form.ellipsoid(
      _Mode.paint,
      center,
      radii,
      color,
      rotation,
      0,
      edge,
      amount,
    ),
  );

  double _distance(double x, double y, double z) {
    var d = 1e9;
    for (final f in _forms) {
      if (f.mode == _Mode.paint) continue;
      final di = f.distance(x, y, z);
      if (f.mode == _Mode.add) {
        if (d > 1e8) {
          d = di;
          continue;
        }
        final h = _unit(0.5 + 0.5 * (d - di) / f.blend);
        d = d + (di - d) * h - f.blend * h * (1 - h);
      } else {
        final h = _unit(0.5 - 0.5 * (d + di) / f.blend);
        d = d + (-di - d) * h + f.blend * h * (1 - h);
      }
    }
    return d;
  }

  /// Sirt nuqtasining rangi (chiziqli fazoda) va yungligi [out] ga yoziladi.
  void _shade(double x, double y, double z, Float64List out) {
    var d = 1e9;
    for (final f in _forms) {
      final di = f.distance(x, y, z);
      double weight;
      switch (f.mode) {
        case _Mode.add:
          weight = d > 1e8 ? 1 : _smooth(_unit(0.5 + 0.5 * (d - di) / f.edge));
          d = math.min(d, di);
        case _Mode.carve:
          weight = _smooth(_unit(1 - di / f.edge));
        case _Mode.paint:
          weight = _smooth(_unit(0.5 - 0.5 * di / f.edge)) * f.fur;
      }
      out[0] += (f.r - out[0]) * weight;
      out[1] += (f.g - out[1]) * weight;
      out[2] += (f.b - out[2]) * weight;
      if (f.mode != _Mode.paint) out[3] += (f.fur - out[3]) * weight;
    }
  }

  /// [cell]: to'r katagining o'lchami, kichigi aniqroq va og'irroq.
  MeshData build({double cell = 0.014}) {
    final low = vm.Vector3.all(1e9);
    final high = vm.Vector3.all(-1e9);
    for (final f in _forms.where((f) => f.mode == _Mode.add)) {
      vm.Vector3.min(low, f.low, low);
      vm.Vector3.max(high, f.high, high);
    }
    final pad = cell * 2 + 0.02;
    final ox = low.x - pad, oy = low.y - pad, oz = low.z - pad;
    final nx = ((high.x + pad - ox) / cell).ceil() + 1;
    final ny = ((high.y + pad - oy) / cell).ceil() + 1;
    final nz = ((high.z + pad - oz) / cell).ceil() + 1;

    final field = Float32List(nx * ny * nz);
    for (var k = 0; k < nz; k++) {
      for (var j = 0; j < ny; j++) {
        final row = (k * ny + j) * nx;
        var i = 0;
        while (i < nx) {
          final d = _distance(ox + i * cell, oy + j * cell, oz + k * cell);
          field[row + i++] = d;
          // Sirtdan uzoqda qadam kattalashadi: hisob bir necha baravar kam.
          var skip = (d.abs() * 0.55 / cell).floor() - 1;
          while (skip-- > 0 && i < nx) {
            field[row + i++] = d;
          }
        }
      }
    }

    final positions = <double>[];
    final cells = Int32List(nx * ny * nz)..fillRange(0, nx * ny * nz, -1);
    final corner = Float64List(8);
    for (var k = 0; k + 1 < nz; k++) {
      for (var j = 0; j + 1 < ny; j++) {
        for (var i = 0; i + 1 < nx; i++) {
          final at = (k * ny + j) * nx + i;
          var inside = 0;
          for (var c = 0; c < 8; c++) {
            final v =
                field[at +
                    (c & 1) +
                    ((c >> 1) & 1) * nx +
                    ((c >> 2) & 1) * nx * ny];
            corner[c] = v;
            if (v < 0) inside++;
          }
          if (inside == 0 || inside == 8) continue;
          var px = 0.0, py = 0.0, pz = 0.0;
          var crossings = 0;
          for (var a = 0; a < 8; a++) {
            for (final bit in const [1, 2, 4]) {
              if (a & bit != 0) continue;
              final va = corner[a], vb = corner[a | bit];
              if ((va < 0) == (vb < 0)) continue;
              final t = va / (va - vb);
              px += (a & 1) + (bit == 1 ? t : 0);
              py += ((a >> 1) & 1) + (bit == 2 ? t : 0);
              pz += ((a >> 2) & 1) + (bit == 4 ? t : 0);
              crossings++;
            }
          }
          cells[at] = positions.length ~/ 3;
          positions
            ..add(ox + (i + px / crossings) * cell)
            ..add(oy + (j + py / crossings) * cell)
            ..add(oz + (k + pz / crossings) * cell);
        }
      }
    }

    final indices = <int>[];
    void face(int a, int b, int c, int d, bool outward) {
      final q = [cells[a], cells[b], cells[c], cells[d]];
      if (q.contains(-1)) return;
      indices.addAll(
        outward
            ? [q[0], q[1], q[2], q[0], q[2], q[3]]
            : [q[0], q[2], q[1], q[0], q[3], q[2]],
      );
    }

    final sy = nx, sz = nx * ny;
    for (var k = 1; k + 1 < nz; k++) {
      for (var j = 1; j + 1 < ny; j++) {
        for (var i = 1; i + 1 < nx; i++) {
          final at = (k * ny + j) * nx + i;
          final inside = field[at] < 0;
          if (inside != field[at + 1] < 0) {
            face(at - sy - sz, at - sz, at, at - sy, inside);
          }
          if (inside != field[at + sy] < 0) {
            face(at - sz - 1, at - 1, at, at - sz, inside);
          }
          if (inside != field[at + sz] < 0) {
            face(at - 1 - sy, at - sy, at, at - 1, inside);
          }
        }
      }
    }
    return _finish(positions, indices, cell);
  }

  MeshData _finish(List<double> positions, List<int> indices, double cell) {
    final count = positions.length ~/ 3;
    final normals = Float32List(count * 3);
    final colors = Float32List(count * 4);
    final shade = Float64List(4);
    final e = cell * 0.6;
    for (var i = 0; i < count; i++) {
      final x = positions[i * 3];
      final y = positions[i * 3 + 1];
      final z = positions[i * 3 + 2];
      shade.fillRange(0, 4, 0);
      _shade(x, y, z, shade);
      final n = vm.Vector3(
        _distance(x + e, y, z) - _distance(x - e, y, z),
        _distance(x, y + e, z) - _distance(x, y - e, z),
        _distance(x, y, z + e) - _distance(x, y, z - e),
      )..normalize();

      // Burma va chuqurchalar biroz to'qroq: hajm aniq ko'rinadi.
      final open = _unit(
        _distance(x + n.x * 0.05, y + n.y * 0.05, z + n.z * 0.05) / 0.05,
      );
      var light = 0.68 + 0.32 * open;
      final furry = shade[3];
      if (furry > 0.01) {
        // Tolalar pastga qarab cho'zilgan.
        final strand = _noise(x * 62, y * 17, z * 62);
        final clump = _noise(x * 21 + 9, y * 8, z * 21);
        light *= 1 + furry * (strand * 0.12 + clump * 0.08);
        // Ustki tomon to'qroq, qorin tomon ochroq.
        light *= 1 - furry * 0.08 * n.y;
        n
          ..x += furry * 0.2 * _noise(x * 62 + 31, y * 17, z * 62)
          ..z += furry * 0.2 * _noise(x * 62, y * 17 + 47, z * 62)
          ..normalize();
      }
      normals
        ..[i * 3] = n.x
        ..[i * 3 + 1] = n.y
        ..[i * 3 + 2] = n.z;
      for (var c = 0; c < 3; c++) {
        colors[i * 4 + c] = _unit(shade[c] * light);
      }
      colors[i * 4 + 3] = 1;
    }
    return MeshData(
      positions: Float32List.fromList(positions),
      vertexCount: count,
      normals: normals,
      colors: colors,
      indices: indices,
    );
  }

  static double _unit(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

  static double _smooth(double t) => t * t * (3 - 2 * t);

  static double _hash(int x, int y, int z) {
    var h = (x * 374761393 + y * 668265263 + z * 1274126177) & 0x7fffffff;
    h = ((h ^ (h >> 13)) * 1103515245) & 0x7fffffff;
    return ((h ^ (h >> 16)) & 0xffff) / 32767.5 - 1;
  }

  /// Silliq shovqin, -1 dan 1 gacha.
  static double _noise(double x, double y, double z) {
    final ix = x.floor(), iy = y.floor(), iz = z.floor();
    final fx = _smooth(x - ix), fy = _smooth(y - iy), fz = _smooth(z - iz);
    double mix(double a, double b, double t) => a + (b - a) * t;
    double plane(int dz) => mix(
      mix(_hash(ix, iy, iz + dz), _hash(ix + 1, iy, iz + dz), fx),
      mix(_hash(ix, iy + 1, iz + dz), _hash(ix + 1, iy + 1, iz + dz), fx),
      fy,
    );
    return mix(plane(0), plane(1), fz);
  }
}

enum _Mode { add, carve, paint }

class _Form {
  _Form.ellipsoid(
    this.mode,
    this._a,
    vm.Vector3 radii,
    Color color,
    vm.Quaternion? rotation,
    this.blend,
    this.edge,
    this.fur,
  ) : _radii = radii,
      _b = null,
      _ra = 0,
      _rb = 0,
      _turn = rotation?.conjugated().asRotationMatrix(),
      r = _linear(color.r),
      g = _linear(color.g),
      b = _linear(color.b) {
    final reach = rotation == null
        ? radii
        : vm.Vector3.all(math.max(radii.x, math.max(radii.y, radii.z)));
    low = _a - reach;
    high = _a + reach;
  }

  _Form.cone(
    this._a,
    vm.Vector3 to,
    this._ra,
    this._rb,
    Color color,
    this.blend,
    this.edge,
    this.fur,
  ) : mode = _Mode.add,
      _b = to - _a,
      _radii = null,
      _turn = null,
      r = _linear(color.r),
      g = _linear(color.g),
      b = _linear(color.b) {
    low = vm.Vector3.zero();
    high = vm.Vector3.zero();
    vm.Vector3.min(_a - vm.Vector3.all(_ra), to - vm.Vector3.all(_rb), low);
    vm.Vector3.max(_a + vm.Vector3.all(_ra), to + vm.Vector3.all(_rb), high);
  }

  final _Mode mode;
  final vm.Vector3 _a;
  final vm.Vector3? _b;
  final double _ra;
  final double _rb;
  final vm.Vector3? _radii;
  final vm.Matrix3? _turn;
  final double blend;
  final double edge;

  /// Yung kuchi, bo'yoq uchun esa qoplash kuchi.
  final double fur;
  final double r;
  final double g;
  final double b;
  late final vm.Vector3 low;
  late final vm.Vector3 high;

  static double _linear(double v) =>
      v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

  double distance(double px, double py, double pz) {
    var x = px - _a.x, y = py - _a.y, z = pz - _a.z;
    final axis = _b;
    if (axis != null) {
      var t = (x * axis.x + y * axis.y + z * axis.z) / axis.length2;
      t = t < 0 ? 0 : (t > 1 ? 1 : t);
      x -= axis.x * t;
      y -= axis.y * t;
      z -= axis.z * t;
      return math.sqrt(x * x + y * y + z * z) - (_ra + (_rb - _ra) * t);
    }
    final turn = _turn;
    if (turn != null) {
      final m = turn.storage;
      final tx = m[0] * x + m[3] * y + m[6] * z;
      final ty = m[1] * x + m[4] * y + m[7] * z;
      final tz = m[2] * x + m[5] * y + m[8] * z;
      x = tx;
      y = ty;
      z = tz;
    }
    final radii = _radii!;
    final ux = x / radii.x, uy = y / radii.y, uz = z / radii.z;
    final k0 = math.sqrt(ux * ux + uy * uy + uz * uz);
    if (k0 < 1e-6) {
      return -math.min(radii.x, math.min(radii.y, radii.z));
    }
    final vx = ux / radii.x, vy = uy / radii.y, vz = uz / radii.z;
    return k0 * (k0 - 1) / math.sqrt(vx * vx + vy * vy + vz * vz);
  }
}
