import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_scene/audio.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene_soloud/flutter_scene_soloud.dart';

const _rate = 24000;

// Mono 16-bit PCM with a RIFF header for the same decoder on both platforms.
Uint8List _wav(double seconds, double Function(double) signal) {
  final count = (_rate * seconds).round();
  final data = ByteData(44 + count * 2);
  void word(int offset, int value) =>
      data.setUint32(offset, value, Endian.little);
  void tag(int offset, String text) =>
      data.buffer.asUint8List().setAll(offset, text.codeUnits);
  tag(0, 'RIFF');
  word(4, data.lengthInBytes - 8);
  tag(8, 'WAVEfmt ');
  word(16, 16);
  word(20, 0x10001);
  word(24, _rate);
  word(28, _rate * 2);
  word(32, 0x100002);
  tag(36, 'data');
  word(40, count * 2);
  for (var i = 0; i < count; i++) {
    final t = i / _rate;
    final value = signal(t) * min(1, min(t, seconds - t) * 700);
    data.setInt16(
      44 + i * 2,
      (value.clamp(-1, 1) * 32767).round(),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}

Uint8List clink() => _wav(
  .55,
  (t) =>
      .45 * sin(2 * pi * 1478 * t) * exp(-12 * t) +
      .24 * sin(2 * pi * 2213 * t) * exp(-17 * t) +
      .25 * sin(2 * pi * 3850 * t) * exp(-37 * t),
);

enum Effect { motor, horn, glass, delivery, impact }

Uint8List synthesize(Effect effect) {
  final random = Random(76);
  double tone(double hz, double t) => sin(2 * pi * hz * t);
  return switch (effect) {
    Effect.motor => _wav(
      1,
      (t) =>
          (.42 * tone(48, t) +
              .21 * tone(96, t) +
              .15 * tone(144, t) +
              .09 * tone(240, t) +
              .07 * (random.nextDouble() - .5)) *
          (.78 + .22 * tone(24, t)),
    ),
    Effect.horn => _wav(
      .32,
      (t) =>
          (.32 * tone(390, t) + .3 * tone(479, t) + .18 * tone(780, t)) *
          min(1, (.32 - t) * 20),
    ),
    Effect.glass => clink(),
    Effect.delivery => _wav(
      .66,
      (t) =>
          .42 * tone(660 + t * 880, t) * exp(-6 * t) +
          (t < .16 ? 0 : .46 * tone(1320, t) * exp(-7 * (t - .16))),
    ),
    Effect.impact => _wav(
      .4,
      (t) =>
          (.75 * tone(94 - 150 * t, t) + .5 * (random.nextDouble() - .5)) *
          exp(-14 * t),
    ),
  };
}

class Sound {
  final engine = SoloudAudioEngine();
  final _clips = <Effect, AudioClip>{};
  final _pcm = {for (final effect in Effect.values) effect: synthesize(effect)};
  Future<void>? _loading;
  bool muted = false, _disposed = false;
  AudioVoice? _loop;

  // Chrome needs the engine to mount inside the first user gesture.
  Future<void> load(Node root) => _loading ??= _mount(root);

  Future<void> _mount(Node root) async {
    root.addComponent(engine);
    try {
      for (final effect in Effect.values) {
        final clip = await engine.loadClipFromBytes(
          '${effect.name}.wav',
          _pcm.remove(effect)!,
        );
        if (_disposed) return clip.dispose();
        _clips[effect] = clip;
      }
      engine.masterVolume = muted ? 0 : 1;
      _loop = engine.createVoice(_clips[Effect.motor]!)
        ..setPositional(false)
        ..looping = true
        ..volume = 0
        ..start();
    } catch (error) {
      debugPrint('Could not load game audio: $error');
    }
  }

  void toggle() {
    muted = !muted;
    if (_clips.isNotEmpty) engine.masterVolume = muted ? 0 : 1;
  }

  void play(Effect effect, [double volume = .75]) {
    final clip = _clips[effect];
    if (!_disposed && !muted && clip != null) {
      engine.playOneShot(clip, volume: volume);
    }
  }

  void drive(double speed, bool running) {
    final rev = (speed.abs() / 32).clamp(0.0, 1.0);
    _loop?.pitch = .86 + rev * 2.8;
    _loop?.volume = running ? .19 + rev * .17 : 0;
  }

  void dispose() {
    _disposed = true;
    _loop?.stop();
    for (final clip in _clips.values) {
      clip.dispose();
    }
    if (_loading != null) engine.node.removeComponent(engine);
  }
}
