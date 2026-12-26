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

Uint8List breeze() {
  final rng = Random(32);
  double fast = 0, slow = 0;
  return _wav(5, (t) {
    final n = rng.nextDouble() * 2 - 1;
    fast += .21 * (n - fast);
    slow += .05 * (n - slow);
    return (fast - slow) *
        pow(sin(pi * t / 5), 2) *
        (.62 + .32 * sin(2 * pi * t * .6));
  });
}

class Sound {
  final engine = SoloudAudioEngine();
  AudioClip? _glass, _wind;
  bool muted = false;
  bool _disposed = false;
  AudioVoice? _loop;

  bool _started = false;

  // Create the web AudioContext inside the first drop or sound gesture.
  Future<void> load(Node root) async {
    if (_started) return;
    _started = true;
    root.addComponent(engine);
    try {
      final glass = await engine.loadClipFromBytes('clink.wav', clink());
      if (_disposed) return glass.dispose();
      _glass = glass;
      final wind = await engine.loadClipFromBytes('wind.wav', breeze());
      if (_disposed) return wind.dispose();
      _wind = wind;
      engine.masterVolume = muted ? 0 : 1;
    } catch (error) {
      debugPrint('Could not load game audio: $error');
    }
  }

  void toggle() {
    muted = !muted;
    if (_glass != null) engine.masterVolume = muted ? 0 : 1;
  }

  void hit(double gain, {required bool onWood}) {
    if (!muted && _glass != null && gain > 0) {
      engine.playOneShot(
        _glass!,
        volume: gain * (onWood ? .38 : .85),
        pitch: onWood ? .56 : 1,
      );
    }
  }

  void wind(int height) {
    final clip = _wind;
    if (clip == null) return;
    _loop ??= engine.createVoice(clip)
      ..setPositional(false)
      ..looping = true
      ..volume = 0
      ..start();
    _loop!.fadeVolume(
      min(.54, height * .065),
      const Duration(milliseconds: 600),
    );
  }

  void dispose() {
    _disposed = true;
    _wind?.dispose();
    _glass?.dispose();
    if (_started) engine.node.removeComponent(engine);
  }
}
