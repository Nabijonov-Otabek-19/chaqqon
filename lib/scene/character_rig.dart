import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'mesh_kit.dart';
import 'model_part.dart';
import 'snack_act.dart';

/// Bir kadrda personaj qanday holatda ekani.
class RigPose {
  const RigPose({
    required this.x,
    required this.z,
    this.y = 0,
    this.velocityY = 0,
    this.lean = 0,
    this.speed = 0,
    this.running = false,
    this.sliding = false,
    this.fallen = false,
    this.yaw = 0,
    this.headYaw = 0,
    this.headPitch = 0,
    this.mouth = 0,
    this.alarm = 0,
    this.reach = 0,
    this.reachPoint,
    this.toMouth = 0,
  });

  final double x;
  final double y;
  final double z;
  final double velocityY;

  /// Yon tomonga siljish tezligi belgisi, -1 dan 1 gacha.
  final double lean;
  final double speed;
  final bool running;
  final bool sliding;

  /// Urilib, chalqancha yiqilgan.
  final bool fallen;
  final double yaw;

  /// Boshning tinch holatdagi qo'shimcha burilishi.
  final double headYaw;
  final double headPitch;

  /// Og'izning ochilishi va xavotir (ko'z katta, qosh ko'tarilgan), 0 dan 1.
  final double mouth;
  final double alarm;

  /// Chap qo'l [reachPoint] ga (sahna koordinatasi) qanchalik cho'zilgan,
  /// [toMouth] 1 bo'lsa, qo'l og'iz oldida.
  final double reach;
  final vm.Vector3? reachPoint;
  final double toMouth;
}

/// Prujina: quloq va gavda harakatdan keyin ham biroz tebranib turadi.
class _Spring {
  _Spring(this._stiffness, this._damping);

  final double _stiffness;
  final double _damping;
  double value = 0;
  double velocity = 0;

  void update(double target, double dt) {
    var left = math.min(dt, 0.1);
    while (left > 0) {
      final step = math.min(left, 1 / 120);
      velocity += ((target - value) * _stiffness - velocity * _damping) * step;
      value += velocity * step;
      left -= step;
    }
  }
}

/// Bir ko'z: olma, qorachiq va yumiladigan qovoq.
class _Eye {
  const _Eye(this.ball, this.lid);

  final Node ball;
  final Node lid;
}

/// Barcha personajlar uchun umumiy skelet va animatsiya.
///
/// Suyaklar o'rniga tugunlar ierarxiyasi ishlatiladi, animatsiya to'liq kodda.
/// Model -Z tomonga (yugurish yo'nalishiga) qaraydi.
class CharacterRig {
  CharacterRig(
    this._materials, {
    double scale = 1,
    vm.Vector3? mouth,
    this.heft = 0,
    int seed = 1,
  }) : _mouth = mouth ?? vm.Vector3(0, 0, -0.46),
       _random = math.Random(seed) {
    _pelvis.position = vm.Vector3(0, _hipHeight, 0);
    _pelvis.add(body);
    _scaled
      ..scale = vm.Vector3.all(scale)
      ..add(_pelvis);
    body.add(head);
    node.add(_scaled);
  }

  static const double _hipHeight = 0.72;
  static const double _upperArm = 0.15;
  static const double _foreArm = 0.15;
  static const double _thigh = 0.25;
  static const double _shin = 0.24;

  /// Meva kaft markazidan shuncha narida turadi.
  static const double _grip = 0.12;

  /// Qo'ldagi meva yuzni to'sib qo'ymasligi uchun kichikroq.
  static const double snackScale = 0.78;

  final SceneMaterials _materials;
  final math.Random _random;

  /// Og'irlik: 0 yengil va chaqqon, 1 og'ir, lapanglab yuradi.
  final double heft;

  /// Og'iz oldidagi nuqta, boshga nisbatan.
  final vm.Vector3 _mouth;
  final Node node = Node();
  final Node _scaled = Node();
  final Node _pelvis = Node();

  /// Ko'krak: bosh, qo'llar va dum shunga ulanadi.
  final Node body = Node();
  final Node head = Node()..position = vm.Vector3(0, 0.33, -0.04);

  final List<Node> _ears = [];
  final List<Node?> _earTips = [];
  final List<_Spring> _earSprings = [];
  final List<_Eye> _eyes = [];
  final List<Node> _brows = [];
  final List<vm.Vector3> _browAt = [];
  final List<Node> _arms = [];
  final List<Node> _forearms = [];
  final List<Node> _hands = [];
  final Map<SnackStage, Node> _snacks = {};
  final List<Node> _thighs = [];
  final List<Node> _shins = [];
  final List<Node> _feet = [];
  final List<Node> _tail = [];
  final List<Node> _ribbons = [];
  Node? _jaw;
  Node? _nose;

  /// O'ng qo'lning doimiy ko'tarilishi (mirshab tayoqchasi uchun).
  double raisedArm = 0;

  /// Qoshlarning doimiy chimirilishi: musbat jahldor, manfiy muloyim.
  double temper = 0;

  /// Qovoqning tinch holatda yumilganligi (uyquchan ko'z).
  double drowsy = 0;

  double _phase = 0;
  double _slide = 0;
  double _air = 0;
  double _fall = 0;
  double _lean = 0;
  double _time = 0;
  double _hop = 0;
  double _open = 0;
  double _alarm = 0;
  bool _wasAirborne = false;
  final _Spring _squash = _Spring(260, 15);

  double _blinkIn = 1.5;
  double _blink = 0;
  double _gazeIn = 1;
  vm.Vector2 _gazeGoal = vm.Vector2.zero();
  vm.Vector2 _gaze = vm.Vector2.zero();
  double _twitchIn = 2;
  double _twitch = 0;
  int _twitchEar = 0;
  final List<double> _steps = [];

  /// Chizilgan shaklni [parent] ga ulaydi.
  Node addPart(
    Node parent,
    void Function(MeshKit kit) draw, {
    vm.Vector3? at,
    bool glazed = false,
  }) => _part(parent, draw, glazed ? _materials.glazed : _materials.matte, at);

  static Node _part(
    Node parent,
    void Function(MeshKit kit) draw,
    Material material,
    vm.Vector3? at,
  ) {
    final kit = MeshKit();
    draw(kit);
    final node = kit.part(material, Detail.character, shadowFrom: 0.1).node();
    if (at != null) node.position = at;
    parent.add(node);
    return node;
  }

  /// Quloq. [tip] berilsa, uchi alohida bo'g'im bo'lib egiladi.
  void addEar(
    double side,
    void Function(MeshKit kit) draw,
    vm.Vector3 at, {
    void Function(MeshKit kit)? tip,
    double tipAt = 0,
  }) {
    final ear = addPart(head, draw, at: vm.Vector3(side * at.x, at.y, at.z));
    _ears.add(ear);
    _earTips.add(
      tip == null ? null : addPart(ear, tip, at: vm.Vector3(0, tipAt, 0)),
    );
    // Ikki quloq bir xil tebranmaydi.
    _earSprings.add(_Spring(side < 0 ? 150 : 128, side < 0 ? 9 : 8));
  }

  /// Ko'z olmasi, rangli gardish, qorachiq, yaltiroq nuqta va qovoqlar.
  void addEye(
    double side,
    vm.Vector3 at,
    double radius, {
    required Color iris,
    required Color lid,
    double pupil = 0.44,
    void Function(MeshKit kit, double side, double radius)? lashes,
  }) {
    const dark = Color(0xFF17100E);
    const white = Color(0xFFFFFFFF);
    final front = vm.Vector3(0, 0, -1);
    final socket = Node()..position = vm.Vector3(side * at.x, at.y, at.z);
    head.add(socket);
    final ball = _part(
      socket,
      (k) => k
        ..ball(
          vm.Vector3.zero(),
          vm.Vector3.all(radius),
          const Color(0xFFFBF7EF),
          segments: 20,
          rings: 14,
        )
        ..cap(vm.Vector3.zero(), radius * 1.012, 0.72, dark, axis: front)
        ..cap(vm.Vector3.zero(), radius * 1.022, 0.64, iris, axis: front)
        ..cap(vm.Vector3.zero(), radius * 1.032, pupil, dark, axis: front)
        ..ball(
          vm.Vector3(-0.3, 0.36, -0.9) * radius,
          vm.Vector3.all(radius * 0.2),
          white,
          segments: 10,
          rings: 6,
        )
        ..ball(
          vm.Vector3(0.24, -0.26, -0.96) * radius,
          vm.Vector3.all(radius * 0.09),
          white,
          segments: 8,
          rings: 5,
        ),
      _materials.wet,
      null,
    );
    final shell = radius * 1.09;
    final upper = addPart(socket, (k) {
      k.cap(vm.Vector3.zero(), shell, math.pi / 2, lid);
      lashes?.call(k, side, shell);
    });
    addPart(
      socket,
      (k) => k.cap(
        vm.Vector3.zero(),
        shell,
        1.32,
        lid,
        axis: vm.Vector3(0, -0.8, 0.6),
      ),
    );
    _eyes.add(_Eye(ball, upper));
  }

  void addBrow(double side, void Function(MeshKit kit) draw, vm.Vector3 at) {
    final place = vm.Vector3(side * at.x, at.y, at.z);
    _brows.add(addPart(head, draw, at: place));
    _browAt.add(place);
  }

  /// Pastki jag': [at] nuqtada osilib, og'iz ochilganda tushadi.
  void addJaw(void Function(MeshKit kit) draw, vm.Vector3 at) =>
      _jaw = addPart(head, draw, at: at);

  void addNose(void Function(MeshKit kit) draw, vm.Vector3 at) =>
      _nose = _part(head, draw, _materials.wet, at);

  /// Tirsakli qo'llar va uch bo'g'imli oyoqlar.
  ///
  /// Har qism o'z bo'g'imidan pastga (-Y) qarab chiziladi, [side] -1 yoki 1.
  void addLimbs({
    required vm.Vector3 shoulder,
    required void Function(MeshKit kit, double side) upperArm,
    required void Function(MeshKit kit, double side) foreArm,
    required void Function(MeshKit kit, double side) hand,
    required void Function(MeshKit kit, double side) thigh,
    required void Function(MeshKit kit, double side) shin,
    required void Function(MeshKit kit, double side) foot,
    double hipX = 0.15,
  }) {
    for (final side in [-1.0, 1.0]) {
      final arm = addPart(
        body,
        (k) => upperArm(k, side),
        at: vm.Vector3(side * shoulder.x, shoulder.y, shoulder.z),
      );
      final fore = addPart(
        arm,
        (k) => foreArm(k, side),
        at: vm.Vector3(0, -_upperArm, 0),
      );
      _arms.add(arm);
      _forearms.add(fore);
      _hands.add(
        addPart(fore, (k) => hand(k, side), at: vm.Vector3(0, -_foreArm, 0)),
      );
      final leg = addPart(
        _pelvis,
        (k) => thigh(k, side),
        at: vm.Vector3(side * hipX, -0.18, 0.02),
      );
      final knee = addPart(
        leg,
        (k) => shin(k, side),
        at: vm.Vector3(0, -_thigh, 0),
      );
      _thighs.add(leg);
      _shins.add(knee);
      _feet.add(
        addPart(knee, (k) => foot(k, side), at: vm.Vector3(0, -_shin, 0)),
      );
    }
  }

  /// Qo'l kaftiga ushlatilgan buyum. [side]: 0 chap, 1 o'ng.
  void addToHand(
    int side,
    void Function(MeshKit kit) draw, {
    bool glazed = false,
  }) => addPart(
    _hands[side],
    draw,
    at: vm.Vector3(0, -0.06, -0.02),
    glazed: glazed,
  );

  /// Chap qo'lda ushlab yeyiladigan meva ko'rinishlari.
  void addSnack(SnackStage stage, Node snack) {
    snack
      ..visible = false
      ..scale = vm.Vector3.all(snackScale)
      ..position = vm.Vector3(0, -_grip, 0);
    _hands[0].add(snack);
    _snacks[stage] = snack;
  }

  void showSnack(SnackStage stage) {
    for (final MapEntry(:key, :value) in _snacks.entries) {
      value.visible = key == stage;
    }
  }

  vm.Matrix4 get _toScene =>
      node.localTransform *
              _scaled.localTransform *
              _pelvis.localTransform *
              body.localTransform
          as vm.Matrix4;

  /// Chap qo'l kaftining ko'krakka nisbatan o'rni.
  vm.Vector3 get _handInBody => _arms[0].localTransform.transformed3(
    _forearms[0].localTransform.transformed3(_hands[0].position),
  );

  /// Chap qo'l kaftining sahnadagi o'rni.
  vm.Vector3 get handPosition => _toScene.transformed3(_handInBody);

  /// So'nggi kadrda yerga tekkan oyoqlar (har biri -1 yoki 1).
  List<double> takeSteps() {
    final result = [..._steps];
    _steps.clear();
    return result;
  }

  /// Chap qo'lni nishonga cho'zadi: tirsak o'zi bukiladi, yetmasa qo'l uzayadi.
  void _reach(RigPose pose) {
    final arm = _arms[0];
    final fore = _forearms[0];
    final hand = _hands[0];
    void stretch(double by) {
      arm.scale = vm.Vector3(1, by, 1);
      hand.scale = vm.Vector3(1, 1 / by, 1);
    }

    stretch(1);
    final point = pose.reachPoint;
    if (point == null || pose.reach < 0.001) return;

    final rest = _handInBody;
    final pile = vm.Matrix4.inverted(_toScene).transformed3(point);
    final mouth = head.localTransform.transformed3(_mouth);
    final goal =
        pile +
        (mouth - pile) * pose.toMouth +
        // Gavdani kesib o'tmasligi uchun oldinga yoy chizadi.
        vm.Vector3(0, 0.04, -0.22) *
            (4 * pose.toMouth * (1 - pose.toMouth)).clamp(0.0, 1.0);
    final offset = rest + (goal - rest) * pose.reach - arm.position;
    const a = _upperArm, b = _foreArm;
    final length = math.max(0.08, offset.length - _grip * pose.reach);
    final by = math.max(1.0, length / (a + b));
    final span = math.min(length, a + b - 1e-4);
    final shoulder = math.acos(
      ((a * a + span * span - b * b) / (2 * a * span)).clamp(-1.0, 1.0),
    );
    final elbow =
        math.pi -
        math.acos(((a * a + b * b - span * span) / (2 * a * b)).clamp(-1, 1));

    // Oddiy holatdan sakrashsiz o'tadi.
    final blend = (pose.reach * 4).clamp(0.0, 1.0);
    final aim =
        vm.Quaternion.fromTwoVectors(
          vm.Vector3(0, -1, 0),
          offset.normalized(),
        ) *
        _rot(-shoulder);
    arm.rotation = arm.rotation.slerp(aim, blend);
    fore.rotation = fore.rotation.slerp(_rot(elbow), blend);
    stretch(1 + (by - 1) * blend);
    final upright = (arm.rotation * fore.rotation).conjugated();
    for (final snack in _snacks.values) {
      snack.rotation = upright;
    }
  }

  /// Zanjir dum: har bo'g'im o'zidan oldingisiga ulanadi.
  void addTail(
    int count,
    double step,
    vm.Vector3 root,
    void Function(MeshKit kit, int index) draw,
  ) {
    Node parent = body;
    for (var i = 0; i < count; i++) {
      final segment = addPart(
        parent,
        (k) => draw(k, i),
        at: i == 0 ? root : vm.Vector3(0, 0, step),
      );
      _tail.add(segment);
      parent = segment;
    }
  }

  /// Orqada hilpirab turadigan mato uchlari.
  void addRibbon(void Function(MeshKit kit) draw, vm.Vector3 at) =>
      _ribbons.add(addPart(body, draw, at: at));

  /// Quvnoq sakrab qo'yadi (tanlanganda).
  void greet() => _hop = 1;

  static vm.Quaternion _rot(double x, [double y = 0, double z = 0]) =>
      vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), y) *
      vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), x) *
      vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), z);

  double _between(double from, double to) =>
      from + _random.nextDouble() * (to - from);

  /// Ko'z pirpiratish, alanglash va quloq qimirlashi: tasodifiy vaqtlarda.
  void _fidget(double dt) {
    _blinkIn -= dt;
    if (_blinkIn <= 0) {
      _blink = 1;
      // Ba'zan ketma-ket ikki marta pirpiratadi.
      _blinkIn = _random.nextInt(4) == 0 ? 0.28 : _between(1.8, 4.6);
    }
    _blink = math.max(0, _blink - dt * 5.5);
    _gazeIn -= dt;
    if (_gazeIn <= 0) {
      _gazeIn = _between(0.7, 2.4);
      _gazeGoal = vm.Vector2(_between(-0.32, 0.32), _between(-0.12, 0.14));
    }
    _twitchIn -= dt;
    if (_twitchIn <= 0) {
      _twitchIn = _between(1.6, 4);
      _twitch = 1;
      _twitchEar = _random.nextInt(2);
    }
    _twitch = math.max(0, _twitch - dt * 2.6);
  }

  void update(RigPose pose, double dt) {
    double approach(double value, double target, double rate) =>
        value + (target - value) * (1 - math.exp(-rate * dt));

    _time += dt;
    _fidget(dt);
    _hop = math.max(0, _hop - dt * 1.9);
    final before = _phase;
    if (pose.running) _phase += dt * (7.5 + pose.speed * 0.42);

    // Yashik ustida yiqilib yotgan qahramon balandda, lekin havoda emas.
    final resting = pose.fallen && pose.velocityY == 0;
    final airborne = (pose.y > 0.001 && !resting) || pose.velocityY > 0;
    // Sakrashda cho'ziladi, tushganda ezilib, yana tiklanadi.
    if (airborne != _wasAirborne) _squash.velocity += airborne ? 2.4 : -3.4;
    _wasAirborne = airborne;
    _squash.update(0, dt);
    _slide = approach(_slide, pose.sliding && !pose.fallen ? 1 : 0, 20);
    _air = approach(_air, airborne ? 1 : 0, 18);
    _fall = approach(_fall, pose.fallen ? 1 : 0, 9);
    _lean = approach(_lean, pose.lean * 0.45, 16);
    _alarm = approach(_alarm, pose.alarm, 10);

    final run = pose.running ? (1 - _slide) * (1 - _air) : 0.0;
    final idle = pose.running || pose.fallen ? 0.0 : 1.0;
    final swing = math.sin(_phase);
    final bounce = swing.abs();
    final breathe = math.sin(_time * (pose.running ? 9 : 2.6));
    // Tinch turganda og'irlik oyoqdan oyoqqa ko'chadi.
    final sway = idle * math.sin(_time * 1.15);
    final hop = math.sin(math.pi * _hop);
    if (run > 0.5) {
      for (final (i, side) in const [(0, -1.0), (1, 1.0)]) {
        final shift = i * math.pi + math.pi / 2;
        final passed =
            ((_phase + shift) / (2 * math.pi)).floor() -
            ((before + shift) / (2 * math.pi)).floor();
        if (passed > 0) _steps.add(side);
      }
    }

    node
      ..position = vm.Vector3(pose.x, pose.y + hop * 0.34, pose.z)
      ..rotation = _rot(0, pose.yaw - _lean * 1.2, -_lean * 0.6);

    // Yugurishda oldinga engashadi, sirpanishda yotadi, urilganda ag'dariladi.
    final hips = swing * run * (0.12 + heft * 0.05);
    _pelvis
      ..position = vm.Vector3(
        sway * 0.022 + run * swing * heft * 0.05,
        _hipHeight +
            run * (bounce * (0.12 - heft * 0.03) - 0.02) -
            _slide * 0.42 -
            _fall * 0.3 -
            idle * 0.008,
        _fall * 0.7,
      )
      ..rotation = _rot(
        -0.2 * run + _slide * 1.05 + _fall * 1.45,
        -hips,
        run * swing * (0.05 + heft * 0.06) + sway * 0.025,
      );

    // Ko'krak tosga qarama-qarshi buriladi, nafas olganda kengayadi.
    final twist = swing * run * 0.3;
    final squash = _squash.value + hop * 0.05;
    final chest = breathe * (idle * 0.014 + run * 0.01);
    body
      ..rotation = _rot(
        run * (0.05 * math.cos(_phase * 2) - 0.05) + idle * breathe * 0.012,
        twist + hips,
        -run * swing * 0.05 - sway * 0.045,
      )
      ..scale = vm.Vector3(
        1 - squash * 0.5 + chest,
        1 + squash + chest * 0.4,
        1 - squash * 0.5 + chest,
      );

    final glance = idle * math.sin(_time * 0.9) * 0.3 * (1 - pose.reach);
    head.rotation = _rot(
      0.2 * run -
          _slide * 0.75 +
          _air * 0.15 +
          math.cos(_phase * 2) * 0.05 * run +
          idle * math.sin(_time * 1.7) * 0.03 +
          pose.headPitch,
      glance + pose.headYaw - twist,
      sway * 0.05 + glance * 0.18 - _lean * 0.25,
    );

    _face(pose, run, idle, approach);

    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1.0 : 1.0;
      final s = i == 0 ? swing : -swing;
      final lift = math.max(0.0, math.cos(_phase + i * math.pi));
      final raise = i == 1 ? raisedArm * (1 - _slide) : 0.0;
      final free = 1 - raise;
      final straight = i == 0 ? 0.0 : 1.0;
      _thighs[i].rotation = _rot(
        run * (0.14 + s * 0.88) +
            idle * 0.16 +
            _air * (0.45 + 0.6 * (1 - straight)) +
            _slide * (0.45 + 0.45 * (1 - straight)) +
            _fall * 0.5 * straight,
        0,
        side * (0.05 + _fall * 0.25) - sway * 0.03,
      );
      _shins[i].rotation = _rot(
        -(run * (0.28 + lift * 1.25) +
            idle * 0.3 +
            _air * (0.9 + 0.35 * straight) +
            _slide * (0.95 * (1 - straight) + 0.1) +
            _fall * 0.5),
      );
      _feet[i].rotation = _rot(
        run * (s > 0 ? -0.35 * s : -0.3 * s) +
            idle * 0.14 -
            _air * 0.35 +
            _slide * 0.15,
        side * -0.08,
      );
      _arms[i].rotation = _rot(
        free * (-run * s * 0.95 + _air * 1.1 + idle * 0.06) +
            raise * (2.15 + math.sin(_time * 11) * 0.22) +
            _slide * 2 +
            _fall * 2.4 +
            hop * 2.4,
        -side * run * free * 0.25,
        side *
            (0.2 +
                idle * (0.05 + breathe * 0.02) +
                _air * 0.8 +
                _fall * 0.6 +
                hop * 0.4 +
                raise * 0.25),
      );
      _forearms[i].rotation = _rot(
        free * (run * (1.35 + s * 0.25) + _air * 0.6 + idle * 0.42) +
            raise * (0.45 + math.sin(_time * 11 - 0.9) * 0.3) +
            _slide * 0.4 +
            _fall * 0.5,
        0,
        -side * run * 0.2,
      );
      // Tayoqcha tepaga qarab turadi.
      _hands[i].rotation = _rot(-raise * 0.95);
    }

    _reach(pose);

    for (var i = 0; i < _ears.length; i++) {
      final side = i == 0 ? -1.0 : 1.0;
      final flick = _twitchEar == i
          ? math.sin(_twitch * math.pi * 3) * _twitch * idle
          : 0.0;
      final spring = _earSprings[i]
        ..update(
          run * (0.1 + bounce * 0.3) -
              _air * pose.velocityY * 0.055 +
              _slide * 0.7 +
              _fall * 0.5 -
              _alarm * 0.12 +
              idle * breathe * 0.03,
          dt,
        );
      _ears[i].rotation = _rot(
        spring.value,
        side * flick * 0.35,
        -side * (0.22 + idle * breathe * 0.03 + flick * 0.12) - _lean * 0.35,
      );
      // Uchi kechikib ergashadi.
      _earTips[i]?.rotation = _rot(
        (spring.velocity * 0.05).clamp(-0.6, 0.6) +
            run * 0.06 +
            idle * (0.1 + breathe * 0.03),
        0,
        side * (0.06 - flick * 0.3),
      );
    }
    for (var i = 0; i < _ribbons.length; i++) {
      _ribbons[i].rotation = _rot(
        // Tinch turganda pastga osilib turadi.
        1.3 * idle + (1 - idle) * (0.12 + math.sin(_time * 15 + i * 1.7) * 0.2),
        math.sin(_time * 11 + i) * 0.16 * (1 - idle),
      );
    }
    for (var i = 0; i < _tail.length; i++) {
      final wave = math.sin(_time * (pose.running ? 9 : 2.2) - i * 0.75);
      final base = i == 0 ? -0.35 : (i < 3 ? -0.2 : 0.22);
      _tail[i].rotation = _rot(
        base +
            _air * 0.12 +
            _slide * (i == 0 ? -0.6 : 0.1) +
            run * math.sin(_phase * 2 - i * 0.9) * 0.07,
        wave * 0.15 + _lean * 0.35 - hips * 0.5,
      );
    }
  }

  void _face(
    RigPose pose,
    double run,
    double idle,
    double Function(double value, double target, double rate) approach,
  ) {
    // Yugurganda hansiraydi, yiqilganda og'zi ochilib qoladi.
    final panting = run * (0.3 + 0.18 * math.sin(_time * 9));
    _open = approach(
      _open,
      math
          .max(
            pose.mouth,
            math.max(panting, math.max(_air * 0.55, _fall * 0.9)),
          )
          .toDouble(),
      22,
    );
    _jaw?.rotation = _rot(-0.5 * _open);
    final sniff = math.max(0.0, math.sin(_time * 1.3)) * idle;
    _nose?.scale = vm.Vector3(
      1 + sniff * math.sin(_time * 24) * 0.07,
      1 - sniff * math.sin(_time * 24) * 0.05,
      1,
    );

    _gaze = _gaze + ((_gazeGoal * idle) - _gaze) * approach(0, 1, 26);
    final lidPulse = math.sin(math.pi * _blink);
    final shut = math.max(
      math.max(lidPulse, _fall * 0.72),
      drowsy * (1 - _alarm),
    );
    for (final eye in _eyes) {
      eye.ball.rotation = _rot(
        _gaze.y,
        (_gaze.x + pose.headYaw * 0.3).clamp(-0.45, 0.45),
      );
      eye.lid.rotation = _rot(
        (0.72 + 0.25 * _alarm) * (1 - shut) - 0.52 * shut,
      );
    }
    for (var i = 0; i < _brows.length; i++) {
      final side = i == 0 ? -1.0 : 1.0;
      final lively = idle * math.sin(_time * 0.8 + i) * 0.006;
      _brows[i]
        ..position =
            _browAt[i] +
            vm.Vector3(0, _alarm * 0.035 - lidPulse * 0.008 + lively, 0)
        ..rotation = _rot(
          0,
          0,
          side * (temper * (1 + 0.15 * run) - _alarm * 0.3),
        );
    }
  }
}
