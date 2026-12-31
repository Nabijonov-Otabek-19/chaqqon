import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../game/city.dart';
import '../game/track.dart';
import 'bazaar_models.dart';
import 'carriage.dart';
import 'city_theme.dart';
import 'mesh_kit.dart';
import 'model_part.dart';
import 'passage_models.dart';
import 'weather.dart';

/// Bitta shaharning sahnadagi hamma narsasi: ko'cha, to'siqlar, arkalar va
/// ob-havo.
///
/// Birinchi marta tanlanganda yasaladi, keyin faqat ko'rinadi yoki yashirinadi.
class CityStage {
  CityStage(CityKind kind, SceneMaterials materials)
    : theme = CityTheme.of(kind) {
    final models = BazaarModels(theme, materials);
    final variants = [
      for (var i = 0; i < BazaarModels.variantCount; i++) models.chunk(i),
    ];
    // Takrorlangan bo'laklarda geometriya umumiy qoladi.
    for (var i = 0; i < _chunkCount; i++) {
      _chunks.add(_assemble(variants[i % variants.length]));
    }
    node.addAll(_chunks);
    for (final kind in _standing) {
      final model = [models.obstacle(kind)];
      _obstacles[kind] = [
        for (var i = 0; i < 14; i++) _assemble(model)..visible = false,
      ];
      node.addAll(_obstacles[kind]!);
    }
    _carriageParts = CarriageParts(materials, snow: theme.snowy ? 0.95 : 0);
    final passages = PassageModels(theme, materials);
    for (final kind in PassageKind.values) {
      final model = passages.build(kind);
      _passages[kind] = [
        for (var i = 0; i < 2; i++) _assemble(model)..visible = false,
      ];
      node.addAll(_passages[kind]!);
    }
    weather = Weather.of(theme, materials);
    if (weather case final weather?) node.add(weather.node);
  }

  static Node _assemble(List<ModelPart> parts) {
    final node = Node();
    node.addAll([for (final part in parts) ...part.nodes(anchor: node)]);
    return node;
  }

  static const int _chunkCount = 9;

  /// Shu masofadan keyin kamera orqaga qaramaydi: ortda qolgan bo'lak
  /// chizilmaydi. Undan yaqinrog'i qoladi, soyasi oldinga tushadi.
  static const double _introLength = 30;

  /// Joyida turadigan to'siqlar.
  static final List<ObstacleKind> _standing = [
    for (final kind in ObstacleKind.values)
      if (!kind.moves) kind,
  ];

  final CityTheme theme;
  final Node node = Node();
  final List<Node> _chunks = [];
  final Map<ObstacleKind, List<Node>> _obstacles = {};
  final Map<PassageKind, List<Node>> _passages = {};
  late final CarriageParts _carriageParts;
  final List<Carriage> _carriages = [];
  late final Weather? weather;
  double _travelled = 0;
  double _gait = 0;
  double _time = 0;

  void update(double distance, TrackGenerator track, double dt) {
    const length = BazaarModels.chunkLength;
    final first = (distance / length).floor() - 2;
    for (var i = 0; i < _chunks.length; i++) {
      final index = first + i;
      final chunk = _chunks[index % _chunks.length]
        ..visible = i > 0 || distance < _introLength
        ..position = vm.Vector3(0, 0, distance - index * length);
      // Yaqindagi uylar birinchi chiziladi: orqasidagi ko'cha piksellari
      // bekorga bo'yalmaydi. Yo'ldagi narsalar (0) ulardan ham oldin.
      for (final part in chunk.children) {
        part.renderOrder = i + 1;
      }
    }

    final used = {for (final kind in _standing) kind: 0};
    for (final obstacle in track.obstacles) {
      if (obstacle.kind.moves) continue;
      final pool = _obstacles[obstacle.kind]!;
      final index = used[obstacle.kind]!;
      if (index >= pool.length) continue;
      used[obstacle.kind] = index + 1;
      pool[index]
        ..visible = true
        ..position = vm.Vector3(obstacle.x, 0, distance - obstacle.start);
    }
    for (final kind in _standing) {
      final pool = _obstacles[kind]!;
      for (var i = used[kind]!; i < pool.length; i++) {
        pool[i].visible = false;
      }
    }

    // Yangi yugurishda masofa noldan boshlanadi, havo esa orqaga ketmaydi.
    final travel = distance > _travelled ? distance - _travelled : 0.0;
    _travelled = distance;
    weather?.advance(travel, dt);

    // Qahramon to'xtasa, arava ham to'xtaydi: ot asta tik turib qoladi.
    _time += dt;
    _gait += ((travel > 0 ? 1 : 0) - _gait) * (1 - math.exp(-9 * dt));
    _updateCarriages(distance, track.obstacles);
    _updatePassages(distance, track.passages);
  }

  void _updateCarriages(double distance, List<Obstacle> obstacles) {
    var used = 0;
    for (final obstacle in obstacles) {
      if (!obstacle.kind.moves) continue;
      if (used == _carriages.length) {
        _carriages.add(Carriage(_carriageParts));
        node.add(_carriages.last.node);
      }
      final travelled = obstacle.travelledAt(distance);
      _carriages[used++]
        ..node.visible = true
        ..node.position = vm.Vector3(
          obstacle.x,
          0,
          distance - obstacle.frontAt(distance),
        )
        ..update(
          travelled: travelled,
          gait: _gait * math.min(1, travelled / 2),
          time: _time + obstacle.start,
        );
    }
    for (final carriage in _carriages.skip(used)) {
      carriage.node.visible = false;
    }
  }

  void _updatePassages(double distance, List<Passage> passages) {
    for (final kind in PassageKind.values) {
      final visible = passages.where((p) => p.kind == kind).toList();
      for (final (i, node) in _passages[kind]!.indexed) {
        node.visible = i < visible.length;
        if (!node.visible) continue;
        node.position = vm.Vector3(0, 0, distance - visible[i].start);
      }
    }
  }
}
