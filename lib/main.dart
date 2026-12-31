import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart';

import 'audio/game_audio.dart';
import 'flame/runner_game.dart';
import 'game/app_language.dart';
import 'game/progress_store.dart';
import 'l10n/app_localizations.dart';
import 'scene/mesh_kit.dart';
import 'scene/world_view.dart';
import 'ui/character_overlay.dart';
import 'ui/city_overlay.dart';
import 'ui/countdown_overlay.dart';
import 'ui/intro_overlay.dart';
import 'ui/overlays.dart';
import 'ui/settings_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(RunnerApp(store: await ProgressStore.load()));
}

class RunnerApp extends StatefulWidget {
  const RunnerApp({required this.store, super.key});

  final ProgressStore store;

  @override
  State<RunnerApp> createState() => _RunnerAppState();
}

class _RunnerAppState extends State<RunnerApp> {
  late final ValueNotifier<AppLanguage> _language = ValueNotifier(
    widget.store.language ??
        AppLanguage.forDevice(
          WidgetsBinding.instance.platformDispatcher.locales.map(
            (locale) => locale.languageCode,
          ),
        ),
  );

  @override
  void dispose() {
    _language.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _language,
    builder: (_, language, home) => MaterialApp(
      title: 'Chaqqon',
      locale: Locale(language.name),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF14807E)),
      ),
      home: home,
    ),
    child: Scaffold(
      backgroundColor: const Color(0xFF402418),
      body: GameScreen(store: widget.store, language: _language),
    ),
  );
}

/// 3D sahna pastda, Flame qatlami (HUD, boshqaruv, menyular) ustida.
class GameScreen extends StatefulWidget {
  const GameScreen({required this.store, required this.language, super.key});

  final ProgressStore store;
  final ValueNotifier<AppLanguage> language;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  RunnerGame? _game;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final store = widget.store;
      await Scene.initializeStaticResources();
      final world = WorldView(
        character: store.character,
        city: store.city,
        materials: await SceneMaterials.load(),
      );
      final audio = GameAudio(world.scene, soundOn: store.soundOn);
      await audio.load();
      if (!mounted) return world.dispose();
      setState(() {
        _game = RunnerGame(
          worldView: world,
          audio: audio,
          store: store,
          language: widget.language,
        );
      });
    } on Object catch (error, stack) {
      debugPrint('Yuklash xatosi: $error\n$stack');
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    _game?.audio.pauseMusic();
    _game?.worldView.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game == null) {
      return Center(
        child: _error == null
            ? const CircularProgressIndicator(color: Color(0xFFFFC531))
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '${AppLocalizations.of(context).loadFailed}\n$_error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
      );
    }
    game.setTopInset(MediaQuery.paddingOf(context).top);
    return Stack(
      fit: StackFit.expand,
      children: [
        SceneView(
          game.worldView.scene,
          camera: game.worldView.camera,
          warmUp: true,
        ),
        GameWidget<RunnerGame>(
          game: game,
          initialActiveOverlays: const [RunnerGame.introOverlay],
          overlayBuilderMap: {
            RunnerGame.introOverlay: (_, game) => IntroOverlay(game: game),
            RunnerGame.charactersOverlay: (_, game) =>
                CharacterOverlay(game: game),
            RunnerGame.citiesOverlay: (_, game) => CityOverlay(game: game),
            RunnerGame.settingsOverlay: (_, game) =>
                SettingsOverlay(game: game),
            RunnerGame.runOverlay: (_, game) => RunOverlay(game: game),
            RunnerGame.pauseOverlay: (_, game) => PauseOverlay(game: game),
            RunnerGame.countdownOverlay: (_, game) =>
                CountdownOverlay(game: game),
            RunnerGame.gameOverOverlay: (_, game) =>
                GameOverOverlay(game: game),
          },
        ),
      ],
    );
  }
}
