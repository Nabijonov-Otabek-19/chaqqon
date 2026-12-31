import 'dart:math' as math;

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_scene/audio.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene_soloud/flutter_scene_soloud.dart';

import '../game/run_simulation.dart';

/// Effektlar SoLoud orqali (kechikishsiz), musiqa flame_audio orqali.
///
/// Ovoz qurilmasi ishlamasa ham o'yin davom etadi.
class GameAudio {
  GameAudio(Scene scene, {bool soundOn = true})
    : _soundOn = ValueNotifier(soundOn) {
    scene.root.addComponent(_engine);
  }

  static const _files = {
    RunEvent.coin: 'coin',
    RunEvent.jump: 'jump',
    RunEvent.slide: 'slide',
    RunEvent.laneChange: 'swish',
    RunEvent.land: 'land',
    RunEvent.stumble: 'bump',
    RunEvent.crash: 'crash',
  };

  /// Barcha ovozlar (effektlar va musiqa) yoniqmi.
  ValueListenable<bool> get soundOn => _soundOn;
  final ValueNotifier<bool> _soundOn;

  final SoloudAudioEngine _engine = SoloudAudioEngine();
  final Map<RunEvent, AudioClip> _clips = {};
  AudioClip? _whistle;
  bool _musicStarted = false;
  bool _musicWanted = false;
  int _coinStreak = 0;
  double _sinceCoin = 10;
  final math.Random _random = math.Random();

  Future<void> load() async {
    await _guard(() async {
      for (final MapEntry(:key, :value) in _files.entries) {
        _clips[key] = await _engine.loadClip('assets/audio/$value.wav');
      }
      _whistle = await _engine.loadClip('assets/audio/whistle.wav');
    });
    await _guard(FlameAudio.bgm.initialize);
  }

  void setSoundOn(bool value) {
    if (value == _soundOn.value) return;
    _soundOn.value = value;
    if (_musicWanted) value ? _playMusic() : _pauseMusic();
    // Intro jim, shuning uchun yoqilgani qisqa ovoz bilan bildiriladi.
    if (value) play(RunEvent.coin);
  }

  void update(double dt) => _sinceCoin += dt;

  void play(RunEvent event) {
    final clip = _clips[event];
    if (clip == null) return;
    var pitch = 1.0;
    if (event == RunEvent.coin) {
      // Ketma-ket coinlar ohangi asta ko'tariladi.
      _coinStreak = _sinceCoin < 0.5 ? (_coinStreak + 1).clamp(0, 10) : 0;
      _sinceCoin = 0;
      pitch = 1 + _coinStreak * 0.035;
    }
    var volume = 0.8;
    if (event == RunEvent.laneChange) {
      // Yo'lak eng ko'p almashadi: ovozi fonda turadi va har safar sal boshqacha.
      volume = 0.45;
      pitch = 0.92 + _random.nextDouble() * 0.16;
    }
    _shoot(clip, pitch: pitch, volume: volume);
  }

  /// Mirshab hushtagi.
  void whistle() {
    final clip = _whistle;
    if (clip != null) _shoot(clip, volume: 0.5);
  }

  void _shoot(AudioClip clip, {double pitch = 1, double volume = 1}) {
    if (!_soundOn.value) return;
    try {
      _engine.playOneShot(clip, pitch: pitch, volume: volume);
    } on Object catch (error) {
      debugPrint('Ovoz ijro etilmadi: $error');
    }
  }

  void startMusic() {
    _musicWanted = true;
    if (_soundOn.value) _playMusic();
  }

  void pauseMusic() {
    _musicWanted = false;
    _pauseMusic();
  }

  void _playMusic() => _guard(() async {
    if (_musicStarted) {
      await FlameAudio.bgm.resume();
    } else {
      _musicStarted = true;
      await FlameAudio.bgm.play('music.wav', volume: 0.35);
    }
  });

  void _pauseMusic() => _guard(() async {
    if (_musicStarted) await FlameAudio.bgm.pause();
  });

  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      debugPrint('Audio xatosi: $error');
    }
  }
}
