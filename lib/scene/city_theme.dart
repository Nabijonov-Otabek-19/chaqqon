import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../game/city.dart';
import 'model_part.dart';

/// Shaharning ranglari, osmoni va yorug'ligi.
class CityTheme {
  const CityTheme._({
    required this.kind,
    required this.houses,
    required this.roof,
    required this.lanes,
    required this.load,
    required this.loadDark,
    required this.grain,
    required this.zenith,
    required this.horizon,
    required this.ground,
    required this.sunColor,
    required this.sunPower,
    required this.fogStart,
    required this.fogEnd,
    this.ambient = 0.9,
    this.saturation = 1.12,
  });

  static CityTheme of(CityKind kind) => switch (kind) {
    CityKind.karvon => _karvon,
    CityKind.qorli => _qorli,
    CityKind.gulobod => _gulobod,
  };

  static const _karvon = CityTheme._(
    kind: CityKind.karvon,
    houses: [
      Color(0xFFD8A56C),
      Color(0xFFF0D9B0),
      Color(0xFFE3BE88),
      Color(0xFFE6B07C),
    ],
    roof: Color(0xFFC4683F),
    lanes: [Color(0xFF17A2A8), Color(0xFFFFF1D6)],
    load: Color(0xFFE8BE4C),
    loadDark: Color(0xFFCB9A2F),
    grain: Color(0xFFEACB97),
    zenith: (0.10, 0.34, 0.72),
    horizon: (0.95, 0.74, 0.50),
    ground: (0.52, 0.38, 0.24),
    sunColor: (1.0, 0.87, 0.68),
    sunPower: 3.4,
    fogStart: 45,
    fogEnd: 125,
  );

  static const _qorli = CityTheme._(
    kind: CityKind.qorli,
    houses: [
      Color(0xFFC99B6B),
      Color(0xFFDCC4A0),
      Color(0xFFD0AC7E),
      Color(0xFFCF9C70),
    ],
    roof: Color(0xFFB05C3A),
    // Oq qorda ko'rinib turadigan ranglar.
    lanes: [Color(0xFF117F95), Color(0xFFC9402F)],
    load: Color(0xFFD9AE48),
    loadDark: Color(0xFFB88A2C),
    grain: Color(0xFFF6FAFF),
    zenith: (0.30, 0.46, 0.70),
    horizon: (0.80, 0.86, 0.94),
    ground: (0.62, 0.68, 0.78),
    sunColor: (1.0, 0.92, 0.82),
    sunPower: 2.5,
    fogStart: 28,
    fogEnd: 105,
    ambient: 0.82,
    saturation: 1.1,
  );

  static const _gulobod = CityTheme._(
    kind: CityKind.gulobod,
    houses: [
      Color(0xFFFBF3E0),
      Color(0xFFDDEBCB),
      Color(0xFFF7E3CF),
      Color(0xFFE6EFE2),
    ],
    roof: Color(0xFFB9593B),
    lanes: [Color(0xFFFFF1D6), Color(0xFFF2A7BE)],
    load: Color(0xFFF7A8C4),
    loadDark: Color(0xFFFFD9E4),
    grain: Color(0xFF8A6A48),
    zenith: (0.10, 0.40, 0.86),
    horizon: (0.66, 0.85, 0.95),
    ground: (0.30, 0.42, 0.20),
    sunColor: (1.0, 0.95, 0.82),
    sunPower: 3.5,
    fogStart: 55,
    fogEnd: 140,
    saturation: 1.14,
  );

  final CityKind kind;
  final List<Color> houses;
  final Color roof;

  /// Yo'lak chegarasidagi plitalar.
  final List<Color> lanes;

  /// Aravadagi yuk: somon yoki gullar.
  final Color load;
  final Color loadDark;

  /// Oyoq ostidan sachraydigan zarralar.
  final Color grain;

  final (double, double, double) zenith;
  final (double, double, double) horizon;
  final (double, double, double) ground;
  final (double, double, double) sunColor;
  final double sunPower;
  final double fogStart;
  final double fogEnd;
  final double ambient;
  final double saturation;

  bool get snowy => kind == CityKind.qorli;
  bool get green => kind == CityKind.gulobod;

  static vm.Vector3 _vector((double, double, double) v) =>
      vm.Vector3(v.$1, v.$2, v.$3);

  /// Quyosh, osmon va tumanni sahnaga o'rnatadi.
  void light(Scene scene) {
    final sun = vm.Vector3(-0.55, 0.62, 0.45)..normalize();
    final sky = GradientSkySource(
      zenithColor: _vector(zenith),
      horizonColor: _vector(horizon),
      groundColor: _vector(ground),
      sunDirection: sun,
    );
    scene
      ..directionalLight = DirectionalLight(
        direction: -sun,
        color: _vector(sunColor),
        intensity: sunPower,
        castsShadow: true,
        // Bitta aniq xarita ikkita kichigidan arzon: har model bir marta
        // chiziladi. Filtr ham eng yengili, chetlari silliq.
        shadowCascadeCount: 1,
        shadowMaxDistance: DetailRanges.shadowDistance,
        shadowMapResolution: 2048,
        shadowFilter: DirectionalShadowFilter.bilinearPcf,
      )
      ..environmentSettings = EnvironmentSettings(
        skybox: Skybox(sky),
        skyEnvironment: SkyEnvironment(sky),
        toneMapping: ToneMappingMode.pbrNeutral,
        environmentIntensity: ambient,
        exposure: 1.0,
        colorGradingEnabled: true,
        saturation: saturation,
        contrast: 1.04,
        fogEnabled: true,
        fogMode: FogMode.linear,
        fogColor: _vector(horizon),
        fogStart: fogStart,
        fogEnd: fogEnd,
        fogCutoffDistance: 200,
      );
  }
}
