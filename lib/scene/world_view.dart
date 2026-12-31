import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../game/character.dart';
import '../game/chaser.dart';
import '../game/city.dart';
import '../game/config.dart';
import '../game/run_simulation.dart';
import 'bazaar_models.dart';
import 'camera_path.dart';
import 'character_models.dart';
import 'character_rig.dart';
import 'city_stage.dart';
import 'intro_stall.dart';
import 'mesh_kit.dart';
import 'snack_act.dart';

/// Sahnadagi yagona yorug'lik imkoniyati soya. Profil va release yig'ishda
/// shaderlar faqat shu bilan tuziladi, qolgani GPU'ni band qilmaydi.
final SceneFeatures _features = SceneFeatures.define(const {
  SceneFeature.shadows,
});

/// Kamera qaysi ko'rinishda turishi.
enum StageView { intro, characters, cities, run }

/// Simulyatsiya holatini 3D sahnaga ko'chiradi.
///
/// Qahramon doim z = 0 da turadi, dunyo unga qarab suriladi: shunda uzoq
/// masofada ham koordinatalar aniqligi yo'qolmaydi.
class WorldView {
  WorldView({
    required this._character,
    required CityKind city,
    required this._materials,
  }) {
    // Telefon 60 kadrga ulgurmasa, tasvir o'lchami vaqtincha kichrayadi:
    // sal xiraroq, lekin silliq.
    scene.renderQuality
      ..adaptive = true
      ..minRenderScale = 0.7;
    // Android'da sukut bo'yicha 1: GPU har kadrdan keyin ish kutib qoladi va
    // telefon uning chastotasini tushiradi. 2 bilan tezlik 1.6 barobar oshadi
    // (Galaxy A56 da o'lchangan).
    scene.maxGpuFramesInFlight = 2;
    if (defaultTargetPlatform == TargetPlatform.android) {
      scene.renderQuality
        // Android GPU'larida MSAA qimmat: qirralarni FXAA silliqlaydi.
        ..tier = RenderQualityTier.medium
        // To'liq o'lchamga ulgurish-ulgurmasligini sinab ko'rish har safar
        // kadrni to'xtatadi. Bu o'lchamda farqi bilinmaydi, telefon ham
        // kamroq qiziydi.
        ..maxRenderScale = 0.85;
    }
    _setUpCoins();
    _setUpSparks();
    showCity(city);
    for (final MapEntry(:key, :value) in _heroes.entries) {
      value.node.visible = key == _character;
      scene.add(value.node);
    }
    scene
      ..add(_mirshab.node)
      ..add(_stall.node);
  }

  /// Bir vaqtda ko'pi bilan 52 ta uchraydi (200 ta yo'lda o'lchangan).
  static const int _maxCoins = 90;
  static const int _maxSparks = 48;
  static const int _maxGrains = 90;

  final Scene scene = Scene()..features = _features;
  final SceneMaterials _materials;
  late final Map<CharacterKind, CharacterRig> _heroes = {
    for (final kind in CharacterKind.values)
      kind: CharacterModels.hero(kind, _materials),
  };
  late final CharacterRig _mirshab = CharacterModels.mirshab(_materials);
  late final IntroStall _stall = IntroStall(_materials);
  final SnackAct _snack = SnackAct();
  CharacterKind _character;

  final Map<CityKind, CityStage> _cities = {};
  final Map<CityKind, InstancedMesh> _bursts = {};
  CityStage? _city;
  late final InstancedMesh _coins;
  final _DrawCount _coinCount = _DrawCount();
  final Map<InstancedMesh, _DrawCount> _burstCounts = {};
  late final InstancedMesh _sparks;
  final List<_Spark> _sparkStates = [];
  late InstancedMesh _grains;
  final List<_Spark> _grainStates = [];
  bool _heroAirborne = false;
  final math.Random _random = math.Random();

  double _spin = 0;
  double _shake = 0;
  double _cameraX = 0;
  double _cameraBlend = 0;
  double _selectBlend = 0;
  double _cityBlend = 0;
  double _chaseBlend = 0;
  double _time = 0;

  final PerspectiveCamera camera = PerspectiveCamera(
    fovRadiansY: 66 * vm.degrees2Radians,
    fovFar: 260,
  );

  /// Shaharni almashtiradi: ko'cha, to'siqlar, osmon va ob-havo birga.
  void showCity(CityKind kind) {
    _city?.node.visible = false;
    final city = _cities[kind] ??= () {
      final stage = CityStage(kind, _materials);
      scene.add(stage.node);
      return stage;
    }();
    city
      ..node.visible = true
      ..theme.light(scene);
    if (identical(city, _city)) return;
    _city = city;
    _grainStates.clear();
    final grain = MeshKit()
      ..ball(
        vm.Vector3.zero(),
        vm.Vector3.all(0.5),
        city.theme.grain,
        segments: 6,
        rings: 4,
      );
    _grains = _bursts[kind] ??= _burst(grain, _materials.matte, _maxGrains);
  }

  void _setUpCoins() {
    _coins = InstancedMesh(
      geometry: BazaarModels.coin(),
      material: _materials.gold,
    );
    _coins.drawSelector = _coinCount.select;
    for (var i = 0; i < _maxCoins; i++) {
      _coins.addInstance(_hidden);
    }
    scene.add(
      Node()
        ..frustumCulled = false
        ..addComponent(InstancedMeshComponent(_coins)),
    );
  }

  void _setUpSparks() {
    final cube = MeshKit()
      ..box(vm.Vector3.zero(), vm.Vector3.all(1), const Color(0xFFFFFFFF));
    _sparks = _burst(cube, _materials.gold, _maxSparks);
  }

  InstancedMesh _burst(MeshKit kit, Material material, int count) {
    final mesh = InstancedMesh(geometry: kit.build(), material: material);
    mesh.drawSelector = (_burstCounts[mesh] = _DrawCount()).select;
    for (var i = 0; i < count; i++) {
      mesh.addInstance(_hidden);
    }
    scene.add(
      Node()
        ..frustumCulled = false
        ..shadowCastingMode = ShadowCastingMode.off
        ..addComponent(InstancedMeshComponent(mesh)),
    );
    return mesh;
  }

  /// Ko'rinmas nusxa: yer ostida, juda kichik.
  static final vm.Matrix4 _hidden = vm.Matrix4.compose(
    vm.Vector3(0, -30, 0),
    vm.Quaternion.identity(),
    vm.Vector3.all(0.001),
  );

  void shake(double amount) => _shake = math.max(_shake, amount);

  void coinBurst(RunSimulation sim) {
    for (var i = 0; i < 6; i++) {
      if (_sparkStates.length >= _maxSparks) _sparkStates.removeAt(0);
      final angle = _random.nextDouble() * math.pi * 2;
      _sparkStates.add(
        _Spark(
          vm.Vector3(sim.x, sim.y + 0.9, -0.2),
          vm.Vector3(
            math.cos(angle) * 2.6,
            1.5 + _random.nextDouble() * 3,
            math.sin(angle) * 2.6,
          ),
        ),
      );
    }
  }

  /// Oyoq ostidan qum sachraydi.
  void _kickSand(double x, double z, int count, double speed) {
    for (var i = 0; i < count; i++) {
      if (_grainStates.length >= _maxGrains) _grainStates.removeAt(0);
      _grainStates.add(
        _Spark(
          vm.Vector3(x + (_random.nextDouble() - 0.5) * 0.16, 0.04, z),
          vm.Vector3(
            (_random.nextDouble() - 0.5) * 2.2,
            0.9 + _random.nextDouble() * 1.7,
            // Dunyo orqaga surilgani uchun qum ham orqada qoladi.
            speed * (0.35 + _random.nextDouble() * 0.4),
          ),
        ),
      );
    }
  }

  void _syncSand(RunSimulation sim, Chaser chaser, StageView view) {
    final heroSteps = _heroes[_character]!.takeSteps();
    final guardSteps = _mirshab.takeSteps();
    final airborne = sim.y > 0.001;
    if (view == StageView.run && !sim.crashed) {
      for (final side in heroSteps) {
        _kickSand(sim.x + side * 0.14, 0.1, 5, sim.speed);
      }
      if (_heroAirborne && !airborne) _kickSand(sim.x, 0, 16, sim.speed);
      if (sim.sliding && !airborne) _kickSand(sim.x, -0.3, 2, sim.speed);
      if (chaser.visible) {
        final x = chaser.shownX(sim);
        for (final side in guardSteps) {
          _kickSand(x + side * 0.2, chaser.gap, 6, sim.speed);
        }
      }
    }
    _heroAirborne = airborne;
  }

  /// Sahnadagi qahramonni almashtiradi.
  void showCharacter(CharacterKind kind) {
    _heroes[_character]!
      ..node.visible = false
      ..showSnack(SnackStage.none);
    _character = kind;
    _heroes[kind]!
      ..node.visible = true
      ..greet();
  }

  void reset() {
    _sparkStates.clear();
    _grainStates.clear();
    _shake = 0;
  }

  void sync(
    RunSimulation sim,
    Chaser chaser,
    double dt, {
    required StageView view,
  }) {
    _time += dt;
    _snack.update(dt, active: view == StageView.intro);
    _syncHero(sim, chaser, dt, view);
    _stall.update(sim.shownDistance, dt);
    _syncMirshab(sim, chaser, dt, view);
    _city!.update(sim.shownDistance, sim.track, dt);
    _syncCoins(sim, dt);
    _syncSand(sim, chaser, view);
    _syncBurst(_sparks, _sparkStates, dt, size: 0.09, fade: 2.2);
    _syncBurst(_grains, _grainStates, dt, size: 0.05, fade: 2.6);
    _syncCamera(sim, chaser, dt, view);
  }

  void _syncHero(RunSimulation sim, Chaser chaser, double dt, StageView view) {
    // Mirshab yaqin bo'lsa, yugura turib yelkasi osha qarab qo'yadi.
    final glance = view == StageView.run && !sim.crashed
        ? -1.5 *
              chaser.closeness *
              math.pow(math.max(0, math.sin(_time * 2.1)), 3)
        : 0.0;
    final offset = GameConfig.laneX(sim.lane) - sim.x;
    final hero = _heroes[_character]!;
    // Qo'ldan chiqqan meva o'z o'rnidan uchadi, shuning uchun avval tekshiriladi.
    final tossed = _snack.takeTossed();
    if (tossed != null) {
      _stall.toss(tossed, hero.handPosition, sim.shownDistance);
    }
    hero.showSnack(_snack.stage);
    hero.update(
      RigPose(
        x: sim.x,
        y: sim.y,
        z: 0,
        velocityY: sim.velocityY,
        lean: (offset * 0.8).clamp(-1.0, 1.0),
        speed: sim.speed,
        running: view == StageView.run && !sim.crashed,
        sliding: sim.sliding,
        fallen: sim.crashed,
        // Tanlash oynasida ikki tomonga asta buriladi.
        yaw: _selectBlend * math.sin(_time * 0.9) * 0.6 + _snack.yaw,
        headYaw: _snack.headYaw + glance,
        headPitch: _snack.headPitch,
        mouth: _snack.mouth,
        alarm: math.max(_snack.alarm, glance.abs()),
        reach: _snack.arm,
        reachPoint: IntroStall.pile,
        toMouth: _snack.toMouth,
      ),
      dt,
    );
  }

  void _syncMirshab(
    RunSimulation sim,
    Chaser chaser,
    double dt,
    StageView view,
  ) {
    final visible = chaser.visible;
    _mirshab.node.visible = visible;
    if (!visible) return;
    final caught = chaser.hasCaught(sim);
    _mirshab.raisedArm = view == StageView.run ? 1 : 0;
    _mirshab.update(
      RigPose(
        x: chaser.shownX(sim),
        y: chaser.y,
        z: chaser.gap,
        velocityY: chaser.velocityY,
        speed: sim.speed,
        running: view == StageView.run && !caught,
        sliding: chaser.sliding,
        // Tutganda qahramonga qarab turadi.
        yaw: caught ? chaser.sideOffset.sign * 0.9 : 0,
      ),
      dt,
    );
  }

  void _syncCoins(RunSimulation sim, double dt) {
    _spin += dt * 3.6;
    final distance = sim.shownDistance;
    var slot = 0;
    _coins.updateInstanceTransforms((transforms) {
      for (final coin in sim.track.coins) {
        if (slot >= transforms.length) break;
        if (coin.collected) continue;
        transforms[slot++]
          ..setRotationY(_spin + coin.distance * 0.18)
          ..setTranslationRaw(coin.x, coin.y, distance - coin.distance);
      }
      _coinCount.hideRest(transforms, slot);
    }, recomputeWinding: false);
  }

  void _syncBurst(
    InstancedMesh mesh,
    List<_Spark> states,
    double dt, {
    required double size,
    required double fade,
  }) {
    for (final spark in states) {
      spark.life -= dt * fade;
      spark.velocity.y -= 12 * dt;
      spark.position.addScaled(spark.velocity, dt);
    }
    states.removeWhere((s) => s.life <= 0);
    final count = _burstCounts[mesh]!;
    if (states.isEmpty && count.value == 0) return;
    mesh.updateInstanceTransforms((transforms) {
      for (var i = 0; i < states.length; i++) {
        final spark = states[i];
        transforms[i].setFromTranslationRotationScale(
          spark.position,
          vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), spark.life * 9),
          vm.Vector3.all(size * spark.life + 0.005),
        );
      }
      count.hideRest(transforms, states.length);
    }, recomputeWinding: false);
  }

  void _syncCamera(
    RunSimulation sim,
    Chaser chaser,
    double dt,
    StageView view,
  ) {
    double approach(double from, double to, double rate) =>
        from + (to - from) * (1 - math.exp(-rate * dt));

    // Introda kamera qahramonning old tomonida, o'yin boshlansa orqaga o'tadi.
    // Shahar tanlashda ham orqada turadi: ko'cha to'liq ko'rinadi.
    final behind = view == StageView.run || view == StageView.cities;
    _cameraBlend = approach(_cameraBlend, behind ? 1 : 0, 3.4);
    _cityBlend = approach(_cityBlend, view == StageView.cities ? 1 : 0, 4);
    _selectBlend = approach(
      _selectBlend,
      view == StageView.characters ? 1 : 0,
      7,
    );
    _chaseBlend = approach(_chaseBlend, chaser.closeness, 5);
    _cameraX = approach(_cameraX, sim.x, 9);
    _shake = math.max(0, _shake - dt * 1.6);

    final t = _cameraBlend * _cameraBlend * (3 - 2 * _cameraBlend);
    final arch =
        t * CameraPath.archBlend(sim.shownDistance, sim.track.passages);
    final path = CameraPath.at(
      run: t,
      select: _selectBlend,
      chase: _chaseBlend,
      city: _cityBlend,
      arch: arch,
    );
    final wobble = _shake * 0.28;
    final offset = vm.Vector3(
      (_random.nextDouble() - 0.5) * wobble,
      (_random.nextDouble() - 0.5) * wobble,
      0,
    );
    // O'tish paytida nigoh qahramonning o'zida, yugurishda silliq ergashadi.
    // Arka ostida kamera to'liq qahramon ortiga o'tadi, yonidagi ustun
    // ko'rinishni to'smaydi.
    final follow = 0.72 + 0.28 * arch;
    final lookX = sim.x * (1 - t) + _cameraX * (0.8 + 0.2 * arch) * t;
    camera
      ..position =
          path.position +
          vm.Vector3(_cameraX * follow, sim.y * (0.22 - 0.1 * arch) * t, 0) +
          offset
      ..target = path.target + vm.Vector3(lookX, 0, 0) + offset;
  }

  void dispose() => scene.dispose();
}

/// Nusxalardan boshidagi nechtasi chizilishi: qolganlari GPU'ga berilmaydi.
class _DrawCount {
  int value = 0;
  MeshDrawSelection _selection = const MeshDrawSelection(instanceCount: 1);

  MeshDrawSelection select(MeshDrawContext context) => _selection;

  /// Bo'shagan joylar chegara hisobiga ham kirmasligi uchun yashiriladi.
  void hideRest(List<vm.Matrix4> transforms, int used) {
    for (var i = used; i < value; i++) {
      transforms[i].setFrom(WorldView._hidden);
    }
    if (used == value) return;
    value = used;
    // Kamida bittasi (yashirini) chiziladi: shunda shader yuklash paytida
    // tayyorlanadi, birinchi coin olinganda kadr to'xtab qolmaydi.
    _selection = MeshDrawSelection(instanceCount: math.max(1, used));
  }
}

class _Spark {
  _Spark(this.position, this.velocity);

  final vm.Vector3 position;
  final vm.Vector3 velocity;
  double life = 1;
}
