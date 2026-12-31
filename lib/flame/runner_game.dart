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
import '../l10n/app_localizations.dart';
import '../scene/world_view.dart';
import 'hud.dart';

enum GamePhase {
  intro,
  characters,
  cities,
  settings,
  running,
  paused,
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
  static const gameOverOverlay = 'gameOver';

  static const double _swipeThreshold = 22;
  static const double _crashPause = 1.6;

  final WorldView worldView;
  final GameAudio audio;
  final ProgressStore store;

  /// Joriy til. Butun ilova shu qiymatni kuzatadi.
  final ValueNotifier<AppLanguage> language;

  RunSimulation simulation = RunSimulation();
  Chaser chaser = Chaser();
  GamePhase phase = GamePhase.intro;
  bool newRecord = false;

  late final Hud _hud;
  Vector2 _drag = Vector2.zero();
  bool _swipeUsed = false;
  double _crashTime = 0;

  AppLocalizations get _texts =>
      lookupAppLocalizations(Locale(language.value.name));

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
    if (phase != GamePhase.running) return;
    _show(GamePhase.paused, pauseOverlay);
    audio.pauseMusic();
  }

  void resumeRun() {
    if (phase != GamePhase.paused) return;
    _show(GamePhase.running, runOverlay);
    audio.startMusic();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (phase == GamePhase.paused) return;
    audio.update(dt);

    if (phase == GamePhase.running) {
      simulation.update(dt);
      simulation.takeEvents().forEach(_handleEvent);
    } else if (phase == GamePhase.crashed) {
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
      distance: _texts.meters(distanceMeters),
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
    _drag = Vector2.zero();
    _swipeUsed = false;
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (_swipeUsed || phase != GamePhase.running) return;
    _drag += info.delta.global;
    if (_drag.length < _swipeThreshold) return;
    _swipeUsed = true;
    if (_drag.x.abs() > _drag.y.abs()) {
      _drag.x < 0 ? simulation.moveLeft() : simulation.moveRight();
    } else {
      _drag.y < 0 ? simulation.jump() : simulation.slide();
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
      simulation.moveLeft();
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      simulation.moveRight();
    } else if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.keyW) {
      simulation.jump();
    } else if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.keyS) {
      simulation.slide();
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
