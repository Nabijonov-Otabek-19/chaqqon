// Reklama videosini suratga oladi: o'yin modellari va fizikasi, lekin
// sahnalashtirilgan yo'l va kino kameralari bilan. Ilovaga kirmaydi.
//
// Ishga tushirish: tool/promo/make.sh
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Matrix4;
import 'package:flutter_scene/scene.dart' hide Material;
import 'package:subway_surf_flutter/game/character.dart';
import 'package:subway_surf_flutter/game/chaser.dart';
import 'package:subway_surf_flutter/game/city.dart';
import 'package:subway_surf_flutter/game/config.dart';
import 'package:subway_surf_flutter/game/run_simulation.dart';
import 'package:subway_surf_flutter/game/track.dart';
import 'package:subway_surf_flutter/scene/character_models.dart';
import 'package:subway_surf_flutter/scene/character_rig.dart';
import 'package:subway_surf_flutter/scene/mesh_kit.dart';
import 'package:subway_surf_flutter/scene/world_view.dart';
import 'package:vector_math/vector_math.dart' as vm;

const double beat = 60 / 116;
const double bar = beat * 4;
const int fps = 60;
const double width = 1080, height = 1920;

/// Har kadr shuncha oraliq holatdan yig'iladi: harakat tabiiy xiralashadi.
const int blurSamples = 8;

vm.Vector3 v(double x, double y, double z) => vm.Vector3(x, y, z);

double smooth(double t) {
  final c = t.clamp(0.0, 1.0);
  return c * c * (3 - 2 * c);
}

double mix(double a, double b, double t) => a + (b - a) * t;

/// [t] ning [from]..[to] oralig'idagi silliq ulushi.
double ramp(double t, double from, double to) =>
    smooth((t - from) / (to - from));

/// Qo'lda ushlangan kameraning yengil tebranishi.
vm.Vector3 handheld(double t, double amount) => v(
  math.sin(t * 2.3) + 0.5 * math.sin(t * 5.1 + 1),
  math.sin(t * 1.9 + 2) + 0.5 * math.sin(t * 6.3),
  0,
).scaled(amount);

/// To'siqlari qo'lda terilgan yo'l.
class ScriptedTrack extends TrackGenerator {
  ScriptedTrack() : super(seed: 1);

  @override
  void update(double distance) {}

  void block(ObstacleKind kind, int lane, double start) =>
      obstacles.add(Obstacle(kind: kind, lane: lane, start: start));

  void arch(PassageKind kind, double start) =>
      passages.add(Passage(kind: kind, start: start));

  void line(int lane, double from, int count, {double y = 0.75}) {
    for (var i = 0; i < count; i++) {
      coins.add(
        Coin(x: GameConfig.laneX(lane), y: y, distance: from + i * 1.7),
      );
    }
  }

  /// Sakrash yoyi bo'ylab coinlar.
  void arc(int lane, double start, double speed) {
    for (var i = -3; i <= 3; i++) {
      final t = i * 1.5 / speed;
      final lift = GameConfig.jumpHeight - 0.5 * GameConfig.gravity * t * t;
      coins.add(
        Coin(
          x: GameConfig.laneX(lane),
          y: 0.75 + math.max(0, lift),
          distance: start + 0.45 + i * 1.5,
        ),
      );
    }
  }
}

class ScriptedRun extends RunSimulation {
  ScriptedRun(this.track, double from) {
    distance = from;
  }

  @override
  // ignore: overridden_fields
  final ScriptedTrack track;
}

/// Kameraning bir lahzadagi holati.
class Look {
  const Look(
    this.position,
    this.target, {
    this.fov = 55,
    this.focus,
    this.blur = 1,
    this.roll = 0,
  });

  final vm.Vector3 position;
  final vm.Vector3 target;
  final double fov;

  /// Fokus masofasi, null bo'lsa hammasi tiniq.
  final double? focus;
  final double blur;
  final double roll;
}

/// Suratga olish maydoni: sahna, yugurish va mirshab.
class Stage {
  Stage(this.world, this.materials) {
    final scene = world.scene;
    scene
      ..maxGpuFramesInFlight = 0
      ..renderQuality.adaptive = false;
    scene.postProcess
      ..bloom.enabled = true
      ..bloom.intensity = 0.12
      ..dither = true;
    final roots = scene.root.children;
    heroNodes = roots.sublist(4, 7);
    stall = roots[8];
    for (final kind in [CharacterKind.zarina, CharacterKind.toshvoy]) {
      final rig = CharacterModels.hero(kind, materials)..node.visible = false;
      extras.add(rig);
      scene.add(rig.node);
    }
  }

  final WorldView world;
  final SceneMaterials materials;
  late final List<Node> heroNodes;
  late final Node stall;
  final List<CharacterRig> extras = [];
  late ScriptedRun sim;
  late Chaser chaser;
  StageView view = StageView.run;

  /// Null bo'lsa, mirshab o'yindagidek yuradi.
  double? gap;
  double speed = 15;
  bool lookBack = false;
  CharacterKind hero = CharacterKind.chaqqon;
  final List<Map<String, Object>> events = [];
  double shotTime = 0;
  bool _ready = false;

  void set(
    CityKind city,
    CharacterKind kind,
    ScriptedTrack track, {
    double from = 240,
    double speed = 15,
    double? gap = 100,
    int lane = 1,
    StageView view = StageView.run,
    bool lookBack = false,
    bool frontLight = false,
  }) {
    // Oldingi sahnadan qolgan zarralar o'z shahri bilan birga yashirinadi.
    // Yugurish ko'rinishida tozalansa, oyoq ostidan yangi tuproq chiqadi.
    world.reset();
    if (_ready) world.sync(sim, chaser, 0, view: StageView.cities);
    _ready = true;
    world
      ..showCity(city)
      ..showCharacter(kind);
    hero = kind;
    sim = ScriptedRun(track, from)
      ..lane = lane
      ..x = GameConfig.laneX(lane)
      ..time = 10
      ..speed = 0
      ..update(1 / 60);
    chaser = Chaser();
    this.speed = speed;
    this.gap = gap;
    this.view = view;
    this.lookBack = lookBack;
    for (final rig in extras) {
      rig.node.visible = false;
    }
    final light = world.scene.directionalLight!;
    final direction = frontLight
        // Kameraga qaragan yuzlar yorug' chiqishi uchun quyosh old tomonda.
        ? (v(0.5, -0.62, 0.6)..normalize())
        : light.direction;
    world.scene.directionalLight = DirectionalLight(
      direction: direction,
      color: light.color,
      intensity: light.intensity,
      castsShadow: true,
      shadowCascadeCount: 3,
      shadowMaxDistance: 60,
      shadowMapResolution: 2048,
    );
  }

  void step(double dt) {
    if (!sim.crashed) sim.speed = view == StageView.run ? speed : 0;
    if (view == StageView.run) sim.update(dt);
    for (final event in sim.takeEvents()) {
      events.add({'t': shotTime, 'e': event.name});
      if (event == RunEvent.coin) world.coinBurst(sim);
    }
    chaser.update(sim, dt);
    if (gap case final gap?) chaser.gap = gap;
    world.sync(sim, chaser, dt, view: view);
    if (lookBack) _extendBack();
  }

  /// O'yinda orqada ikki bo'lak turadi. Orqaga qaragan kameraga ko'proq kerak.
  void _extendBack() {
    const length = 24.0;
    final stage = world.scene.root.children.firstWhere(
      (n) => n.visible && n.children.length > 40,
    );
    final distance = sim.shownDistance;
    final first = (distance / length).floor() - 6;
    for (var i = 0; i < 9; i++) {
      final index = first + i;
      stage.children[index % 9]
        ..visible = true
        ..position = v(0, 0, distance - index * length);
    }
  }

  void apply(Look look) {
    final forward = (look.target - look.position).normalized();
    final up = vm.Quaternion.axisAngle(forward, look.roll).rotated(v(0, 1, 0));
    world.camera
      ..position = look.position
      ..target = look.target
      ..up = up
      ..fovRadiansY = look.fov * vm.degrees2Radians;
    final focus = look.focus;
    world.scene.depthOfField
      ..enabled = focus != null
      ..focusDistance = focus ?? 10
      ..focusRange = 0.9
      ..fStop = 1.6
      ..blurScale = look.blur * 4;
  }
}

class Shot {
  const Shot(
    this.name,
    this.length, {
    required this.set,
    required this.look,
    this.act,
    this.pace,
    this.paint,
    this.preroll = 0.8,
  });

  final String name;
  final double length;
  final void Function(Stage s) set;
  final Look Function(Stage s, double t) look;
  final void Function(Stage s, double t)? act;

  /// Vaqt tezligi: 1 odatdagi, kichigi sekinlashtirilgan.
  final double Function(Stage s, double t)? pace;
  final void Function(Canvas c, double t)? paint;

  /// Suratga olishdan oldin harakat shu vaqt davomida "qizib" oladi.
  final double preroll;
}

// ---------------------------------------------------------------- yozuvlar

const cream = Color(0xFFFFF4DF);
const ink = Color(0xFF402418);
const gold = Color(0xFFFFC531);

void words(
  Canvas c,
  String text,
  double y, {
  required double size,
  double alpha = 1,
  double scale = 1,
  double spacing = 0,
  Color color = cream,
  FontWeight weight = FontWeight.w900,
}) {
  if (alpha <= 0) return;
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color.withValues(alpha: alpha),
        fontSize: size,
        height: 1.1,
        fontWeight: weight,
        letterSpacing: spacing,
        shadows: [
          Shadow(
            color: ink.withValues(alpha: 0.75 * alpha),
            offset: Offset(0, size * 0.05),
            blurRadius: size * 0.05,
          ),
          Shadow(
            color: Colors.black.withValues(alpha: 0.4 * alpha),
            blurRadius: size * 0.4,
          ),
        ],
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout();
  // Keng yozuv ekran chetiga taqalmaydi.
  final fit = math.min(1.0, (width - 130) / painter.width);
  c
    ..save()
    ..translate(width / 2, y)
    ..scale(scale * fit);
  painter.paint(c, Offset(-painter.width / 2, -painter.height / 2));
  c.restore();
}

/// Kirish qismidagi sokin satr.
void whisper(Canvas c, String text, double t, double from, double to) => words(
  c,
  text,
  1500,
  size: 62,
  weight: FontWeight.w700,
  spacing: 1 + (t - from) * 0.8,
  alpha: ramp(t, from, from + 0.45) * (1 - ramp(t, to - 0.35, to)),
);

/// Quvishdagi katta so'z: zarb bilan tushadi.
void shout(
  Canvas c,
  String text,
  double t, {
  double from = 0,
  double to = 99,
  double y = 250,
  double size = 150,
  Color color = cream,
}) {
  final life = t - from;
  if (life < 0 || t > to) return;
  final hit = math.exp(-life * 14);
  words(
    c,
    text,
    y,
    size: size,
    color: color,
    scale: 1 + hit * 0.55 + life * 0.025,
    alpha: ramp(t, from, from + 0.07) * (1 - ramp(t, to - 0.12, to)),
  );
}

/// Tepa va pastdagi qora hoshiya, [amount] 1 da to'liq.
void letterbox(Canvas c, double amount) {
  final h = 215 * amount;
  final paint = Paint()..color = Colors.black;
  c
    ..drawRect(Rect.fromLTWH(0, 0, width, h), paint)
    ..drawRect(Rect.fromLTWH(0, height - h, width, h), paint);
}

void cover(Canvas c, Color color, double alpha) {
  if (alpha <= 0) return;
  c.drawRect(
    const Rect.fromLTWH(0, 0, width, height),
    Paint()..color = color.withValues(alpha: alpha.clamp(0, 1)),
  );
}

void flash(Canvas c, double t) =>
    cover(c, Colors.white, 0.75 * math.exp(-t * 11));

final _vignette = Paint()
  ..shader = ui.Gradient.radial(
    const Offset(width / 2, height / 2),
    1180,
    [const Color(0x00000000), const Color(0x00000000), const Color(0x520A0508)],
    [0, 0.55, 1],
  );

// ---------------------------------------------------------------- sahnalar

/// Ikki yon yo'lakda manzara uchun turadigan to'siqlar.
void _sides(ScriptedTrack k, double from) => k
  ..block(ObstacleKind.cart, 0, from + 4)
  ..block(ObstacleKind.crates, 2, from + 13)
  ..block(ObstacleKind.wagon, 0, from + 20)
  ..block(ObstacleKind.cart, 2, from + 30)
  ..block(ObstacleKind.crates, 0, from + 38)
  ..block(ObstacleKind.wagon, 2, from + 44);

/// Oldindan ko'rinish: qahramon kameraga qarab yuguradi.
Look _facing(
  Stage s,
  double t, {
  double from = 2.7,
  double to = 3.7,
  double y = 0.75,
  double side = 0.9,
  double length = bar,
}) {
  final k = smooth(t / length);
  final z = mix(from, to, k);
  final x = s.sim.shownX;
  return Look(
    v(x + side * (1 - k * 0.7), y, -z) + handheld(t * 2.2, 0.025),
    v(x * 1, 0.98, 0.4),
    fov: 58,
    focus: z,
    blur: 0.5,
    roll: 0.05 * math.sin(t * 2.4),
  );
}

void _facingSet(
  Stage s,
  CityKind city,
  CharacterKind kind, {
  double from = 300,
  double? gap = 2.5,
}) {
  final k = ScriptedTrack();
  // Orqada qolayotgan to'siqlar: ular allaqachon o'tib ketilgan.
  _sides(k, from - 34);
  _sides(k, from + 14);
  s.set(
    city,
    kind,
    k,
    from: from,
    speed: 14,
    gap: gap,
    lookBack: true,
    frontLight: true,
  );
}

/// Ko'cha ustidan parvoz.
Look _flight(
  double t,
  double length, {
  double high = 6.2,
  double low = 3.4,
  double run = 26,
  double back = 6,
}) {
  final k = t / length;
  final e = smooth(k);
  final z = back - run * k;
  return Look(
    v(math.sin(k * 2.4) * 0.8, mix(high, low, e), z),
    v(math.sin(k * 2.4 + 0.5) * 0.7, mix(3.0, 2.6, e), z - 13),
    fov: 62,
    roll: 0.05 * math.cos(k * 3),
  );
}

void _flightSet(
  Stage s,
  CityKind city, {
  double from = 264,
  PassageKind arch = PassageKind.gate,
}) {
  final k = ScriptedTrack()
    ..arch(arch, from + 34)
    ..block(ObstacleKind.cart, 0, from + 14)
    ..block(ObstacleKind.wagon, 2, from + 22)
    ..line(1, from + 6, 14);
  s.set(city, CharacterKind.chaqqon, k, from: from, speed: 0);
  for (final node in s.heroNodes) {
    node.visible = false;
  }
}

final List<Shot> shots = [
  // 1. Tong: ko'cha ustidan sokin parvoz.
  Shot(
    '01_kocha',
    bar * 2,
    set: (s) => _flightSet(s, CityKind.karvon, from: 272),
    look: (s, t) => _flight(t, bar * 2, high: 7.6, low: 2.7, run: 23, back: 0),
    paint: (c, t) {
      letterbox(c, 1);
      whisper(c, "Qadimiy bozor ko'chasi…", t, 0.9, 3.9);
      cover(c, Colors.black, 1 - ramp(t, 0, 1.1));
    },
  ),
  // 2. O'g'irlangan olma, oxirida fokus mirshabga ko'chadi.
  Shot(
    '02_olma',
    bar * 2,
    preroll: 0.5,
    set: (s) => s.set(
      CityKind.karvon,
      CharacterKind.chaqqon,
      ScriptedTrack(),
      from: 0,
      gap: GameConfig.chaserStartGap,
      view: StageView.intro,
      lookBack: true,
      frontLight: true,
    ),
    // Mirshab orqada, qahramon va arava orasida ko'rinib turadi.
    act: (s, t) => s.chaser.sideOffset = GameConfig.chaserStartSide,
    look: (s, t) {
      final k = smooth(t / (bar * 2));
      final rack = ramp(t, bar * 2 - 1.1, bar * 2 - 0.5);
      final eye = v(
        mix(mix(1.35, 0.95, k), 1.75, rack),
        mix(1.35, 1.42, k),
        mix(-2.5, -2.1, k),
      );
      final near = (eye - v(0, 1.25, -0.2)).length;
      return Look(
        eye + handheld(t, 0.008),
        v(mix(mix(-0.32, -0.42, k), 0.5, rack), mix(1.06, 1.15, k), 0.1),
        fov: 46 + 7 * rack,
        focus: mix(near, 8.6, rack),
        blur: mix(1, 1.4, rack),
      );
    },
    paint: (c, t) {
      letterbox(c, 1);
      whisper(c, "Bitta o'g'irlangan olma.", t, 0.5, 3.9);
    },
  ),
  // 3. Mirshab yaqindan.
  Shot(
    '03_mirshab',
    bar,
    set: (s) => s.set(
      CityKind.karvon,
      CharacterKind.chaqqon,
      ScriptedTrack(),
      from: 0,
      gap: GameConfig.chaserStartGap,
      view: StageView.intro,
      lookBack: true,
      frontLight: true,
    ),
    look: (s, t) {
      final x = s.chaser.sideOffset;
      final k = ramp(t, 0, bar);
      final jolt = math.exp(-math.max(0, t - beat * 2) * 6);
      return Look(
        v(x + mix(0.75, 0.3, k), mix(0.95, 1.2, k), 6.5 - mix(2.6, 1.95, k)) +
            handheld(t * 14, t > beat * 2 ? 0.02 * jolt : 0),
        v(x, mix(1.2, 1.42, k), 6.5),
        fov: 50,
        focus: mix(2.4, 1.75, k),
        blur: 0.8,
        roll: 0.04,
      );
    },
    paint: (c, t) {
      letterbox(c, 1);
      whisper(c, 'Bitta jahldor mirshab.', t, 0.15, bar + 0.4);
      cover(c, Colors.black, t > bar - beat * 0.5 ? 1 : 0);
    },
  ),
  // 4. Zarba: quvish boshlandi.
  Shot(
    '04_qochish',
    bar,
    set: (s) => _facingSet(s, CityKind.karvon, CharacterKind.chaqqon),
    look: (s, t) => _facing(s, t),
    paint: (c, t) {
      letterbox(c, 1 - ramp(t, 0, 0.35));
      shout(c, 'QOCHING!', t, to: bar);
      flash(c, t);
    },
  ),
  // 5. Sekinlashtirilgan sakrash.
  Shot(
    '05_sakrash',
    bar,
    set: (s) {
      const from = 330.0;
      final k = ScriptedTrack()
        ..block(ObstacleKind.crates, 1, from + 22)
        ..arc(1, from + 22, 15)
        ..block(ObstacleKind.cart, 0, from + 20)
        ..block(ObstacleKind.wagon, 0, from + 2)
        ..block(ObstacleKind.wagon, 0, from - 24);
      s.set(
        CityKind.karvon,
        CharacterKind.chaqqon,
        k,
        from: from,
        lookBack: true,
        frontLight: true,
      );
    },
    act: (s, t) {
      final left = 330 + 22.45 - s.sim.distance;
      if (left < 15 * 0.34 && s.sim.grounded && left > 2) s.sim.jump();
    },
    pace: (s, t) => mix(1, 0.3, ramp(s.sim.shownY, 0.7, 1.5)),
    look: (s, t) {
      final k = t / bar;
      return Look(
        v(mix(2.5, 2.0, k), mix(0.55, 0.8, k), mix(-3.4, -2.3, k)),
        v(0, 0.9 + s.sim.shownY * 0.6, 0.2),
        fov: 60,
        focus: 3.4,
        blur: 0.4,
        roll: -0.06,
      );
    },
    paint: (c, t) => shout(c, 'SAKRANG', t, to: bar),
  ),
  // 6. Gilam tagidan sirpanish.
  Shot(
    '06_sirpanish',
    bar,
    set: (s) {
      const from = 420.0;
      final k = ScriptedTrack()
        ..block(ObstacleKind.carpet, 1, from + 27)
        ..block(ObstacleKind.carpet, 0, from + 27)
        ..block(ObstacleKind.cart, 2, from + 27)
        ..line(1, from + 23, 5, y: 0.45)
        ..line(1, from + 36, 8);
      s.set(CityKind.karvon, CharacterKind.chaqqon, k, from: from);
    },
    act: (s, t) {
      final left = 447 - s.sim.distance;
      if (left < 4.2 && left > 0 && !s.sim.sliding) s.sim.slide();
    },
    pace: (s, t) {
      final left = 447 - s.sim.distance;
      return mix(1, 0.32, ramp(left, 5, 3.4) * ramp(left, -3.6, -1.5));
    },
    look: (s, t) => Look(
      v(0.75, 0.42, 2.5) + handheld(t * 2, 0.012),
      v(-0.1, 0.72, -3),
      fov: 66,
      roll: 0.05,
    ),
    paint: (c, t) => shout(c, 'SIRPANING', t, to: bar),
  ),
  // 7. Qarshidan ot-arava.
  Shot(
    '07_arava',
    bar,
    set: (s) {
      const from = 500.0;
      final k = ScriptedTrack()
        ..block(ObstacleKind.carriage, 1, from + 31)
        ..block(ObstacleKind.wagon, 0, from + 46)
        ..line(2, from + 29, 8);
      s.set(CityKind.karvon, CharacterKind.chaqqon, k, from: from, speed: 17);
    },
    act: (s, t) {
      if (s.sim.distance > 531 - 5.4 && s.sim.lane == 1) s.sim.moveRight();
    },
    pace: (s, t) {
      final left = 531 - s.sim.distance;
      return mix(1, 0.34, ramp(left, 7, 4.5) * ramp(left, -4.5, -2));
    },
    look: (s, t) {
      final x = s.sim.shownX;
      // Avval yelka ortidan arava ko'rinadi, burilgach yonidan o'tadi.
      final k = smooth(x / GameConfig.laneWidth);
      return Look(
        v(x * 0.92 + mix(-1.05, 0.3, k), mix(1.15, 0.95, k), 3.1) +
            handheld(t * 2, 0.015),
        v(mix(0.25, 1.1, k), 1.25, -4),
        fov: 64,
        roll: -0.03 - x * 0.03,
      );
    },
    paint: (c, t) => shout(c, 'CHAP BERING', t, to: bar, size: 128),
  ),
  // 8. Tunnel ichidan.
  Shot(
    '08_tunnel',
    bar,
    set: (s) {
      const from = 600.0;
      final k = ScriptedTrack()
        ..arch(PassageKind.tunnel, from + 26)
        ..block(ObstacleKind.cart, 0, from + 27)
        ..line(1, from + 20, 18)
        ..block(ObstacleKind.wagon, 2, from + 52);
      s.set(CityKind.karvon, CharacterKind.chaqqon, k, from: from, speed: 19);
    },
    look: (s, t) => Look(
      v(-0.55 + t * 0.4, 1.0, 2.7) + handheld(t * 2.4, 0.015),
      v(0, 1.35, -5),
      fov: 68,
      roll: 0.04 * math.sin(t * 2),
    ),
  ),
  // 9-10. Boshqa qahramonlar.
  Shot(
    '09_zarina',
    beat * 2,
    set: (s) => _facingSet(s, CityKind.qorli, CharacterKind.zarina),
    look: (s, t) =>
        _facing(s, t, from: 2.3, to: 2.9, side: 0.8, length: beat * 2),
    paint: (c, t) {
      shout(c, '3 QAHRAMON', t, size: 136);
      flash(c, t);
    },
  ),
  Shot(
    '10_toshvoy',
    beat * 2,
    set: (s) => _facingSet(s, CityKind.gulobod, CharacterKind.toshvoy),
    look: (s, t) =>
        _facing(s, t, from: 2.3, to: 2.9, side: 0.8, length: beat * 2),
    paint: (c, t) => words(c, '3 QAHRAMON', 250, size: 136, scale: 1.026),
  ),
  // 11-13. Shaharlar.
  Shot(
    '11_karvon',
    beat,
    set: (s) => _flightSet(s, CityKind.karvon, from: 192),
    look: (s, t) => _flight(t, beat, high: 5.2, low: 4.6, run: 8, back: 2),
    paint: (c, t) {
      shout(c, '3 SHAHAR', t);
      flash(c, t);
    },
  ),
  Shot(
    '12_qorli',
    beat,
    set: (s) => _flightSet(s, CityKind.qorli, from: 216),
    look: (s, t) => _flight(t, beat, high: 5.2, low: 4.6, run: 8, back: 2),
    paint: (c, t) => words(c, '3 SHAHAR', 250, size: 150, scale: 1.013),
  ),
  Shot(
    '13_gulobod',
    beat * 2,
    set: (s) => _flightSet(s, CityKind.gulobod, from: 192),
    look: (s, t) => _flight(t, beat * 2, high: 5.2, low: 3.8, run: 14, back: 4),
    paint: (c, t) => words(
      c,
      '3 SHAHAR',
      250,
      size: 150,
      scale: 1.026 + t * 0.02,
      alpha: 1 - ramp(t, beat * 2 - 0.15, beat * 2),
    ),
  ),
  // 14. O'yinning o'z kamerasi, tezlik cho'qqisida.
  Shot(
    '14_oyin',
    bar,
    preroll: 2.2,
    set: (s) {
      const from = 700.0;
      const at = from + 24 * 2.2;
      final k = ScriptedTrack()
        ..line(1, at + 4, 4)
        ..block(ObstacleKind.cart, 1, at + 18)
        ..block(ObstacleKind.wagon, 0, at + 14)
        ..line(2, at + 13, 4)
        ..block(ObstacleKind.crates, 2, at + 32)
        ..arc(2, at + 32, 24)
        ..block(ObstacleKind.carriage, 0, at + 40)
        ..block(ObstacleKind.carpet, 1, at + 50)
        ..block(ObstacleKind.wagon, 2, at + 52)
        ..line(1, at + 45, 6, y: 0.5);
      s.set(CityKind.gulobod, CharacterKind.chaqqon, k, from: from, speed: 24);
    },
    act: (s, t) {
      final d = s.sim.distance - (700 + 24 * 2.2);
      if (d > 9 && d < 20 && s.sim.lane == 1) s.sim.moveRight();
      if (d > 32.45 - 24 * 0.34 && d < 27 && s.sim.grounded) s.sim.jump();
      if (d > 39.5 && s.sim.lane == 2) s.sim.moveLeft();
      if (d > 45 && d < 50 && !s.sim.sliding) s.sim.slide();
    },
    look: (s, t) {
      final camera = s.world.camera;
      return Look(camera.position.clone(), camera.target.clone(), fov: 66);
    },
    paint: (c, t) {
      shout(c, "COINLARNI YIG'ING", t, to: bar, size: 100);
      flash(c, t);
    },
  ),
  // 15. Qoqildi: mirshab qo'l cho'zadi.
  Shot(
    '15_qoqilish',
    bar,
    set: (s) {
      const from = 800.0;
      final k = ScriptedTrack()
        ..block(ObstacleKind.wagon, 2, from + 17)
        ..block(ObstacleKind.cart, 2, from + 40)
        ..block(ObstacleKind.cart, 0, from - 12);
      s.set(
        CityKind.karvon,
        CharacterKind.chaqqon,
        k,
        from: from,
        gap: 4.6,
        lookBack: true,
        frontLight: true,
      );
    },
    act: (s, t) {
      if (s.sim.distance > 818.5 && !s.sim.stumbling && t < beat * 1.5) {
        s.sim.moveRight();
      }
      // Mirshab yonidan yetib keladi, qahramon uni to'sib qo'ymaydi.
      s.gap = mix(4.6, 1.35, ramp(t, beat, bar - beat * 0.6));
      s.chaser.sideOffset = mix(0.72, 1.05, t / bar);
    },
    pace: (s, t) => mix(1, 0.3, ramp(t, beat * 1.2, beat * 2)),
    look: (s, t) {
      final k = smooth(t / bar);
      return Look(
        v(mix(0.2, 0.75, k), mix(1.0, 0.85, k), mix(-3.2, -2.5, k)) +
            handheld(t * 1.5, 0.012),
        v(mix(0.1, 0.42, k), 1.12, 0.8),
        fov: 56,
        focus: mix(3.2, 2.7, k),
        blur: 0.35,
        roll: 0.07 * k,
      );
    },
    paint: (c, t) {
      shout(c, 'QOQILMANG…', t, from: beat, to: bar, size: 128);
      cover(c, Colors.black, t > bar - beat * 0.5 ? 1 : 0);
    },
  ),
  // 16. Yakun: uch qahramon va nom.
  Shot(
    '16_nom',
    bar * 2,
    set: (s) {
      const from = 288.0;
      final k = ScriptedTrack()..arch(PassageKind.gate, from - 14);
      s.set(
        CityKind.gulobod,
        CharacterKind.chaqqon,
        k,
        from: from,
        view: StageView.characters,
        lookBack: true,
        frontLight: true,
      );
      for (final rig in s.extras) {
        rig.node.visible = true;
      }
    },
    act: (s, t) {
      for (final (i, rig) in s.extras.indexed) {
        final at = 0.25 + i * 0.22;
        if (t >= at && t < at + 1 / fps / 4) rig.greet();
      }
    },
    look: (s, t) {
      final k = 1 - math.exp(-t * 2.2);
      return Look(
        v(0, mix(0.9, 1.15, k), -mix(3.3, 5.0, k) - t * 0.06),
        v(0, mix(1.2, 1.72, k), 0),
        fov: 50,
        focus: mix(3.3, 5.0, k) + t * 0.06,
        blur: 0.7,
      );
    },
    paint: (c, t) {
      shout(c, 'CHAQQON', t, from: beat * 0.5, y: 420, size: 172);
      final a = ramp(t, beat * 2.5, beat * 3.5);
      words(
        c,
        'Qancha uzoqqa\nqocha olasiz?',
        1690,
        size: 74,
        color: gold,
        alpha: a,
        scale: mix(0.94, 1, a),
      );
      flash(c, t);
      cover(c, Colors.black, ramp(t, bar * 2 - 0.55, bar * 2 - 0.05));
    },
  ),
];

// ---------------------------------------------------------------- yozib olish

class Recorder {
  Recorder(this.stage);

  final Stage stage;
  static final double _size =
      double.tryParse(Platform.environment['SIZE'] ?? '') ?? 1;

  ui.Image _render() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    stage.world.scene.render(
      stage.world.camera,
      canvas,
      viewport: Rect.fromLTWH(0, 0, width * _size, height * _size),
      pixelRatio: 1,
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (width * _size).round(),
      (height * _size).round(),
    );
    picture.dispose();
    return image;
  }

  /// Bitta kadr: harakat [samples] marta suratga olinib, o'rtachasi chiqadi.
  Future<ui.Image> frame(Shot shot, double t, double dt, int samples) async {
    ui.Image? sum;
    // Zatvor kadr vaqtining yarmida ochiq turadi.
    final steps = samples * 2;
    for (var i = 0; i < steps; i++) {
      final at = t + dt * i / steps;
      stage.shotTime = at;
      shot.act?.call(stage, at);
      final pace = shot.pace?.call(stage, at) ?? 1;
      stage.step(dt / steps * pace);
      _extras(dt / steps);
      if (i >= samples) continue;
      stage.apply(shot.look(stage, at));
      final image = _render();
      final last = sum;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      if (last != null) canvas.drawImage(last, Offset.zero, Paint());
      canvas.drawImage(
        image,
        Offset.zero,
        Paint()..color = Color.fromRGBO(0, 0, 0, 1 / (i + 1)),
      );
      final picture = recorder.endRecording();
      sum = await picture.toImage(image.width, image.height);
      picture.dispose();
      image.dispose();
      last?.dispose();
    }

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..drawImage(sum!, Offset.zero, Paint());
    canvas.scale(_size);
    canvas.drawRect(const Rect.fromLTWH(0, 0, width, height), _vignette);
    shot.paint?.call(canvas, t);
    final picture = recorder.endRecording();
    final result = await picture.toImage(sum.width, sum.height);
    picture.dispose();
    sum.dispose();
    return result;
  }

  void _extras(double dt) {
    for (final (i, rig) in stage.extras.indexed) {
      if (!rig.node.visible) continue;
      final side = i == 0 ? -1.0 : 1.0;
      rig.update(RigPose(x: side * 1.0, z: 0.35, yaw: -side * 0.12), dt);
    }
  }

  void prepare(Shot shot) {
    shot.set(stage);
    for (var t = 0.0; t < shot.preroll; t += 1 / 240) {
      stage
        ..shotTime = t - shot.preroll
        ..step(1 / 240);
      _extras(1 / 240);
    }
    stage.events.clear();
  }

  /// Har sahnadan [count] ta namuna kadr.
  Future<void> preview(Shot shot, int count) async {
    prepare(shot);
    final frames = (shot.length * fps).round();
    final wanted = {
      for (var i = 0; i < count; i++) (frames * (i + 0.5) / count).floor(),
    };
    for (var f = 0; f < frames; f++) {
      if (!wanted.contains(f)) {
        for (var i = 0; i < 4; i++) {
          final at = f / fps + i / fps / 4;
          stage.shotTime = at;
          shot.act?.call(stage, at);
          final pace = shot.pace?.call(stage, at) ?? 1;
          stage.step(1 / fps / 4 * pace);
          _extras(1 / fps / 4);
        }
        continue;
      }
      final image = await frame(shot, f / fps, 1 / fps, blurSamples);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File(
        '${Directory.systemTemp.path}/promo_${shot.name}_${f.toString().padLeft(3, '0')}.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    }
    _saveEvents(shot);
  }

  /// Kadrlarni xom holda stdout'ga beradi, siqishni `movie.swift` bajaradi.
  Future<void> film(Shot shot) async {
    prepare(shot);
    final frames = _frameCount(shot);
    for (var f = 0; f < frames; f++) {
      final image = await frame(shot, f / fps, 1 / fps, blurSamples);
      final data = await image.toByteData();
      image.dispose();
      stdout
        ..add(ascii.encode('CHQFRAME'))
        ..add(data!.buffer.asUint8List());
      await stdout.flush();
    }
    _saveEvents(shot);
  }

  /// Yaxlitlash xatosi yig'ilib, musiqadan siljib ketmasligi uchun sahna
  /// oxirlari umumiy vaqt bo'yicha yaxlitlanadi.
  static int _frameCount(Shot shot) {
    var at = 0.0;
    for (final other in shots) {
      if (identical(other, shot)) break;
      at += other.length;
    }
    return ((at + shot.length) * fps).round() - (at * fps).round();
  }

  void _saveEvents(Shot shot) {
    var at = 0.0;
    for (final other in shots) {
      if (identical(other, shot)) break;
      at += other.length;
    }
    File(
      '${Directory.systemTemp.path}/promo_${shot.name}.json',
    ).writeAsStringSync(
      jsonEncode({
        'start': at,
        'length': shot.length,
        'events': [
          for (final e in stage.events) {...e, 't': (e['t']! as double) + at},
        ],
      }),
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox());
  final env = Platform.environment;
  try {
    await Scene.initializeStaticResources();
    final materials = await SceneMaterials.load();
    final stage = Stage(
      WorldView(
        character: CharacterKind.chaqqon,
        city: CityKind.karvon,
        materials: materials,
      ),
      materials,
    );
    final recorder = Recorder(stage);
    final only = env['SHOTS']?.split(',');
    final preview = int.tryParse(env['PREVIEW'] ?? '');
    for (final shot in shots) {
      if (only != null && !only.any(shot.name.startsWith)) continue;
      final watch = Stopwatch()..start();
      preview == null
          ? await recorder.film(shot)
          : await recorder.preview(shot, preview);
      stderr.writeln('TAYYOR ${shot.name} ${watch.elapsedMilliseconds} ms');
    }
  } on Object catch (error, stack) {
    stderr.writeln('XATO $error\n$stack');
    exit(1);
  }
  exit(0);
}
