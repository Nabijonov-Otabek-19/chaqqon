import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../audio/game_audio.dart';
import '../game/app_language.dart';
import '../game/character.dart';
import '../game/chaser.dart';
import '../game/city.dart';
import '../game/progress_store.dart';
import '../game/run_simulation.dart';
import '../game/swipe_reader.dart';
import '../scene/world_view.dart';
import 'hud.dart';

enum GamePhase {
  intro,
  characters,
  cities,
  settings,
  running,
  paused,
  countdown,
  crashed,
  gameOver,
}

/// O'yin sikli, boshqaruv va HUD. Fon shaffof: ostida 3D sahna chiziladi.
class RunnerGame extends FlameGame with PanDetector, KeyboardEvents {
  RunnerGame({
    required this.worldView,
    required this.audio,
    required this.store,
    required this.language,
  });

  static const introOverlay = 'intro';
  static const charactersOverlay = 'characters';
  static const citiesOverlay = 'cities';
  static const settingsOverlay = 'settings';
  static const runOverlay = 'run';
  static const pauseOverlay = 'pause';
  static const countdownOverlay = 'countdown';
  static const gameOverOverlay = 'gameOver';

  static const double _crashPause = 1.6;

  /// Pauzadan keyingi sanoq: nechta raqam va har biri qancha turadi.
  static const int _countFrom = 3;
  static const double _countStep = 0.7;

  final WorldView worldView;
  final GameAudio audio;
  final ProgressStore store;

  /// Joriy til. Butun ilova shu qiymatni kuzatadi.
  final ValueNotifier<AppLanguage> language;

  RunSimulation simulation = RunSimulation();
  Chaser chaser = Chaser();
  GamePhase phase = GamePhase.intro;
  bool newRecord = false;

  /// Pauzadan keyin ekranda turgan raqam.
  final ValueNotifier<int> countdown = ValueNotifier(_countFrom);
  double _countTime = 0;

  late final Hud _hud;
  final SwipeReader _swipe = SwipeReader();
  double _crashTime = 0;

  int get distanceMeters => simulation.distance.floor();

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    _hud = Hud();
    camera.viewport.add(_hud);
  }

  /// Ekran o'yig'i (notch) balandligi.
  void setTopInset(double value) => Hud.topInset = value;

  void _resetRun() {
    simulation = RunSimulation();
    chaser = Chaser();
    worldView.reset();
    newRecord = false;
    _crashTime = 0;
  }

  void _show(GamePhase next, String overlay) {
    phase = next;
    overlays
      ..clear()
      ..add(overlay);
  }

  void startRun() {
    _resetRun();
    _show(GamePhase.running, runOverlay);
    audio
      ..whistle()
      ..startMusic();
  }

  void goToIntro() {
    _resetRun();
    _show(GamePhase.intro, introOverlay);
    audio.pauseMusic();
  }

  void openCharacters() => _show(GamePhase.characters, charactersOverlay);

  void closeCharacters() => _show(GamePhase.intro, introOverlay);

  void openCities() => _show(GamePhase.cities, citiesOverlay);

  void closeCities() => _show(GamePhase.intro, introOverlay);

  void openSettings() => _show(GamePhase.settings, settingsOverlay);

  void closeSettings() => _show(GamePhase.intro, introOverlay);

  void selectLanguage(AppLanguage value) {
    store.language = value;
    language.value = value;
  }

  void selectCity(CityKind kind) {
    store.city = kind;
    worldView.showCity(kind);
  }

  void selectCharacter(CharacterKind kind) {
    store.character = kind;
    worldView.showCharacter(kind);
  }

  void toggleSound() {
    final on = !store.soundOn;
    store.soundOn = on;
    audio.setSoundOn(on);
  }

  void pauseRun() {
    if (phase != GamePhase.running && phase != GamePhase.countdown) return;
    _show(GamePhase.paused, pauseOverlay);
    audio.pauseMusic();
  }

  void resumeRun() {
    if (phase != GamePhase.paused) return;
    _countTime = 0;
    countdown.value = _countFrom;
    _show(GamePhase.countdown, countdownOverlay);
  }

  void _count(double dt) {
    _countTime += dt;
    final left = _countFrom - (_countTime / _countStep).floor();
    if (left > 0) {
      countdown.value = left;
      return;
    }
    _show(GamePhase.running, runOverlay);
    audio.startMusic();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (phase == GamePhase.paused) return;
    if (phase == GamePhase.countdown) return _count(dt);
    audio.update(dt);

    if (phase == GamePhase.running) {
      simulation.update(dt);
      simulation.takeEvents().forEach(_handleEvent);
    } else if (phase == GamePhase.crashed) {
      simulation.update(dt);
      _crashTime += dt;
      if (_crashTime >= _crashPause) _finishRun();
    }

    // Introda mirshab joyida turib, qahramonni poylaydi.
    final onStage = switch (phase) {
      GamePhase.intro ||
      GamePhase.characters ||
      GamePhase.cities ||
      GamePhase.settings => true,
      _ => false,
    };
    if (!onStage) chaser.update(simulation, dt);
    worldView.sync(
      simulation,
      chaser,
      dt,
      view: switch (phase) {
        GamePhase.intro => StageView.intro,
        // Sozlamalarda ham qahramon oyna tepasida ko'rinib turadi.
        GamePhase.characters || GamePhase.settings => StageView.characters,
        GamePhase.cities => StageView.cities,
        _ => StageView.run,
      },
    );
    _hud.show(
      visible: !onStage && phase != GamePhase.gameOver,
      coins: simulation.coins,
      meters: distanceMeters,
      language: language.value,
    );
  }

  void _handleEvent(RunEvent event) {
    audio.play(event);
    switch (event) {
      case RunEvent.coin:
        worldView.coinBurst(simulation);
        _hud.pulse();
      case RunEvent.stumble:
        worldView.shake(0.7);
        audio.whistle();
        HapticFeedback.mediumImpact();
      case RunEvent.crash:
        worldView.shake(1.3);
        HapticFeedback.heavyImpact();
        phase = GamePhase.crashed;
        overlays.remove(runOverlay);
        audio.pauseMusic();
      case RunEvent.jump || RunEvent.slide || RunEvent.land:
      case RunEvent.laneChange:
        break;
    }
  }

  void _finishRun() {
    newRecord = store.saveRun(
      coins: simulation.coins,
      distance: distanceMeters,
    );
    _show(GamePhase.gameOver, gameOverOverlay);
  }

  // Boshqaruv: surish chegaradan oshishi bilan darrov ishlaydi.

  @override
  void onPanDown(DragDownInfo info) {
    _swipe.start();
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (phase != GamePhase.running) return;
    final delta = info.delta.global;
    final direction = _swipe.move(delta.x, delta.y);
    if (direction != null) _steer(direction);
  }

  void _steer(SwipeDirection direction) {
    if (phase != GamePhase.running) return;
    switch (direction) {
      case SwipeDirection.left:
        simulation.moveLeft();
      case SwipeDirection.right:
        simulation.moveRight();
      case SwipeDirection.up:
        simulation.jump();
      case SwipeDirection.down:
        simulation.slide();
    }
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      _steer(SwipeDirection.left);
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      _steer(SwipeDirection.right);
    } else if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.keyW) {
      _steer(SwipeDirection.up);
    } else if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.keyS) {
      _steer(SwipeDirection.down);
    } else if (key == LogicalKeyboardKey.escape) {
      phase == GamePhase.paused ? resumeRun() : pauseRun();
    } else if (key == LogicalKeyboardKey.space &&
        (phase == GamePhase.intro || phase == GamePhase.gameOver)) {
      startRun();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (state != AppLifecycleState.resumed) pauseRun();
  }
}
