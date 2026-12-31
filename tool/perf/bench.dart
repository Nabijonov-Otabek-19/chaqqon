// Unumdorlik o'lchovi: bot bir xil yo'lni yuguradi, kadr vaqtlari logga chiqadi.
//
// Ishlatish: tool/perf/bench.sh. O'yinning o'ziga kirmaydi, rekordni o'zgartirmaydi.
import 'dart:convert';
import 'dart:ui';

import 'package:chaqqon/audio/game_audio.dart';
import 'package:chaqqon/flame/runner_game.dart';
import 'package:chaqqon/game/app_language.dart';
import 'package:chaqqon/game/character.dart';
import 'package:chaqqon/game/city.dart';
import 'package:chaqqon/game/progress_store.dart';
import 'package:chaqqon/game/run_simulation.dart';
import 'package:chaqqon/game/track.dart';
import 'package:chaqqon/l10n/app_localizations.dart';
import 'package:chaqqon/scene/mesh_kit.dart';
import 'package:chaqqon/scene/world_view.dart';
import 'package:chaqqon/ui/overlays.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main(List<String> args) async {
  final options = {
    for (final arg in args)
      if (arg.split('=') case [final key, final value]) key: value,
  };
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final loading = Stopwatch()..start();
  await Scene.initializeStaticResources();
  final world = WorldView(
    character: CharacterKind.chaqqon,
    city: CityKind.fromName(options['city']),
    materials: await SceneMaterials.load(),
  );
  debugPrint('BENCH yuklash ${loading.elapsedMilliseconds} ms');
  final scene = world.scene;
  if (options['scale'] case final scale?) {
    scene.renderQuality.adaptive = false;
    scene.renderScale = double.parse(scale);
  }
  if (options['aa'] case final aa?) {
    scene.antiAliasingMode = AntiAliasingMode.values.byName(aa);
  }
  if (options['inflight'] case final value?) {
    scene.maxGpuFramesInFlight = int.parse(value);
  }
  final sun = scene.directionalLight!;
  if (options['shadow'] == '0') sun.castsShadow = false;
  if (options['filter'] case final value?) {
    sun.shadowFilter = DirectionalShadowFilter.values.byName(value);
  }
  if (options['cascades'] case final value?) {
    sun.shadowCascadeCount = int.parse(value);
  }
  if (options['shadowres'] case final value?) {
    sun.shadowMapResolution = int.parse(value);
  }
  if (options['shadowdist'] case final value?) {
    sun.shadowMaxDistance = double.parse(value);
  }
  // Bot urilsa, o'yin natijani saqlaydi: u telefondagi rekordga tegmasin.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  final audio = GameAudio(scene, soundOn: false);
  await audio.load();
  final game = _BenchGame(
    worldView: world,
    audio: audio,
    store: await ProgressStore.load(),
    language: ValueNotifier(AppLanguage.uz),
    seconds: double.parse(options['seconds'] ?? '10'),
    warm: double.parse(options['warm'] ?? '45'),
    label: args.join(' '),
  );
  runApp(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      home: Stack(
        fit: StackFit.expand,
        children: [
          SceneView(
            scene,
            camera: world.camera,
            warmUp: true,
            maxFrameRate: double.tryParse(options['cap'] ?? ''),
          ),
          GameWidget<RunnerGame>(
            game: game,
            overlayBuilderMap: {
              RunnerGame.runOverlay: (_, game) => RunOverlay(game: game),
              RunnerGame.gameOverOverlay: (_, _) => const SizedBox(),
            },
          ),
        ],
      ),
    ),
  );
}

class _BenchGame extends RunnerGame {
  _BenchGame({
    required super.worldView,
    required super.audio,
    required super.store,
    required super.language,
    required this.seconds,
    required this.warm,
    required this.label,
  });

  /// Boshidagi shuncha soniya hisobga kirmaydi: shaderlar tayyorlanadi,
  /// moslashuvchan sifat joyiga tushadi.
  static const double _settle = 5;

  final double seconds;
  final double warm;
  final String label;

  double _time = 0;
  bool _started = false;
  bool _done = false;
  final List<FrameTiming> _frames = [];
  final List<int> _update = [];

  /// Haqiqatan chizilgan sahna kadrlari orasidagi vaqt. GPU ulgurmasa, dvigatel
  /// eski tasvirni qayta ko'rsatadi: Flutter kadri bor, yangi tasvir yo'q.
  final List<int> _scenePeriod = [];
  final Stopwatch _clock = Stopwatch()..start();
  int _frameAt = 0, _renderedAt = 0, _paced = 0, _held = 0;
  final List<int> _draws = [], _vertices = [], _encode = [];
  final Map<String, List<int>> _passes = {};
  final Map<String, List<int>> _passVertices = {};
  double _scaleSum = 0;
  Size _target = Size.zero;

  bool get _measuring => _time > _settle && !_done;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    SchedulerBinding.instance.addTimingsCallback((timings) {
      if (_measuring) _frames.addAll(timings);
    });
  }

  @override
  void update(double dt) {
    if (!_started) {
      _started = true;
      startRun();
      simulation = RunSimulation(seed: 11);
      for (var t = 0.0; t < warm; t += 1 / 60) {
        _steer(simulation);
        simulation
          ..update(1 / 60)
          ..takeEvents();
      }
    }
    _steer(simulation);
    final watch = Stopwatch()..start();
    super.update(dt);
    _time += dt;
    if (simulation.crashed && !_done) debugPrint('BENCH bot urildi');
    final now = _clock.elapsedMicroseconds;
    final paced = worldView.scene.pacedFrameCount;
    // Hozir oldingi kadrning taqdiri ma'lum: chizildimi yoki ushlab qolindimi.
    if (paced == _paced) {
      if (_measuring && _renderedAt > 0) {
        _scenePeriod.add(_frameAt - _renderedAt);
      }
      _renderedAt = _frameAt;
    } else if (_measuring) {
      _held++;
    }
    _paced = paced;
    _frameAt = now;
    if (!_measuring) return;
    _update.add(watch.elapsedMicroseconds);
    if (worldView.scene.renderStats.latest case final stats?) {
      _draws.add(stats.counters.draws);
      _vertices.add(stats.counters.vertices);
      _encode.add(stats.cpuMicros);
      _scaleSum += worldView.scene.adaptiveRenderScale;
      for (final view in stats.views) {
        _target = Size(view.width.toDouble(), view.height.toDouble());
        for (final pass in view.passes) {
          (_passes[pass.name] ??= []).add(pass.cpuMicros);
          (_passVertices[pass.name] ??= []).add(pass.counters.vertices);
        }
      }
    }
    if (_time > _settle + seconds) _report();
  }

  void _report() {
    _done = true;
    final total = _scenePeriod.fold(0, (a, b) => a + b);
    double share(int limit) =>
        100 * _scenePeriod.where((p) => p > limit).length / _scenePeriod.length;
    final build = [for (final f in _frames) f.buildDuration.inMicroseconds];
    final raster = [for (final f in _frames) f.rasterDuration.inMicroseconds];
    debugPrint(
      'BENCH ${jsonEncode({'run': label, 'scene_fps': _round(_scenePeriod.length * 1e6 / total), 'scene_period_ms': _summary(_scenePeriod), 'held': '$_held/${_update.length}', 'late16_pct': _round(share(18500)), 'late33_pct': _round(share(35000)), 'build_ms': _summary(build), 'raster_ms': _summary(raster), 'update_ms': _summary(_update), 'encode_ms': _summary(_encode), 'draws': _mean(_draws).round(), 'kverts': (_mean(_vertices) / 1000).round(), 'tier': worldView.scene.effectiveRenderQualityTier.name, 'scale': _round(_scaleSum / _draws.length), 'target': '${_target.width.round()}x${_target.height.round()}', 'aa': worldView.scene.effectiveAntiAliasingMode.name})}',
    );
    for (final MapEntry(:key, :value) in _passes.entries) {
      debugPrint(
        'BENCH pass $key cpu=${_round(_mean(value) / 1000)}ms '
        'kverts=${(_mean(_passVertices[key]!) / 1000).round()} n=${value.length}',
      );
    }
    debugPrint('BENCH tugadi');
  }

  static double _mean(List<int> v) =>
      v.isEmpty ? 0 : v.fold(0, (a, b) => a + b) / v.length;

  static double _round(double v) => (v * 100).round() / 100;

  static String _summary(List<int> values) {
    if (values.isEmpty) return '-';
    final sorted = [...values]..sort();
    double at(double q) =>
        _round(sorted[((sorted.length - 1) * q).round()] / 1000);
    return 'mean ${_round(_mean(values) / 1000)} p50 ${at(0.5)} '
        'p90 ${at(0.9)} p99 ${at(0.99)} max ${at(1)}';
  }

  /// Xavfsiz yo'lakdan yuradi (`test/run_simulation_test.dart` dagi bot).
  static void _steer(RunSimulation sim) {
    final row = sim.track.rows.where((r) => r.end + 0.4 > sim.distance).first;
    if (sim.lane < row.safeLane) sim.moveRight();
    if (sim.lane > row.safeLane) sim.moveLeft();
    final kind = row.lanes[row.safeLane];
    final ahead = row.start - sim.distance;
    if (kind == ObstacleKind.crates &&
        ahead > 0 &&
        ahead < sim.speed * 0.27 &&
        sim.grounded) {
      sim.jump();
    }
    if (kind == ObstacleKind.carpet &&
        ahead > 0 &&
        ahead < sim.speed * 0.2 &&
        !sim.sliding) {
      sim.slide();
    }
  }
}
