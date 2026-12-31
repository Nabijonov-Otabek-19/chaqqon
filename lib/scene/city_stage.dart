import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../game/city.dart';
import '../game/track.dart';
import 'bazaar_models.dart';
import 'city_theme.dart';
import 'mesh_kit.dart';
import 'weather.dart';

/// Bitta shaharning sahnadagi hamma narsasi: ko'cha, to'siqlar va ob-havo.
///
/// Birinchi marta tanlanganda yasaladi, keyin faqat ko'rinadi yoki yashirinadi.
class CityStage {
  CityStage(CityKind kind, SceneMaterials materials)
    : theme = CityTheme.of(kind) {
    final models = BazaarModels(theme, materials);
    final variants = [
      for (var i = 0; i < BazaarModels.variantCount; i++) models.chunk(i),
    ];
    // Takrorlangan bo'laklar nusxa: geometriya umumiy qoladi.
    for (var i = 0; i < _chunkCount; i++) {
      _chunks.add(
        i < variants.length
            ? variants[i]
            : variants[i % variants.length].clone(),
      );
    }
    node.addAll(_chunks);
    for (final kind in ObstacleKind.values) {
      final mesh = Mesh(models.obstacle(kind), materials.matte);
      _obstacles[kind] = [
        for (var i = 0; i < 14; i++) Node(mesh: mesh)..visible = false,
      ];
      node.addAll(_obstacles[kind]!);
    }
    weather = Weather.of(theme, materials);
    if (weather case final weather?) node.add(weather.node);
  }

  static const int _chunkCount = 9;

  final CityTheme theme;
  final Node node = Node();
  final List<Node> _chunks = [];
  final Map<ObstacleKind, List<Node>> _obstacles = {};
  late final Weather? weather;
  double _travelled = 0;

  void update(double distance, List<Obstacle> obstacles, double dt) {
    const length = BazaarModels.chunkLength;
    final first = (distance / length).floor() - 2;
    for (var i = 0; i < _chunks.length; i++) {
      final index = first + i;
      _chunks[index % _chunks.length].position = vm.Vector3(
        0,
        0,
        distance - index * length,
      );
    }

    final used = {for (final kind in ObstacleKind.values) kind: 0};
    for (final obstacle in obstacles) {
      final pool = _obstacles[obstacle.kind]!;
      final index = used[obstacle.kind]!;
      if (index >= pool.length) continue;
      used[obstacle.kind] = index + 1;
      pool[index]
        ..visible = true
        ..position = vm.Vector3(obstacle.x, 0, distance - obstacle.start);
    }
    for (final kind in ObstacleKind.values) {
      final pool = _obstacles[kind]!;
      for (var i = used[kind]!; i < pool.length; i++) {
        pool[i].visible = false;
      }
    }

    // Yangi yugurishda masofa noldan boshlanadi, havo esa orqaga ketmaydi.
    final travel = distance > _travelled ? distance - _travelled : 0.0;
    _travelled = distance;
    weather?.advance(travel, dt);
  }
}
