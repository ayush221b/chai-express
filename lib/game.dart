import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_scene/physics.dart';
import 'package:flutter_scene/scene.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vector_math/vector_math.dart';

import 'dubai.dart';
import 'effects.dart';
import 'models.dart';
import 'orders.dart';
import 'sound.dart';
import 'vehicle.dart';

class Game extends ChangeNotifier {
  Game(this._prefs) : best = _prefs?.getInt(_record) ?? 0 {
    scene.root.addComponent(world);
    dubai.mount(scene, models);
    scene.add(van.spawn(_start)..add(models.van()));
    effects = Effects(scene);
    _events = world.collisions.listen(_contact);
    if (!kIsWeb) unawaited(sound.load(scene.root));
    _load();
  }

  static const _record = 'expressBest';
  final SharedPreferences? _prefs;
  final scene = Scene();
  final world = makeWorld();
  final van = Van();
  final models = Models();
  final sound = Sound();
  final dubai = Dubai();
  final chase = Chase();
  late final Effects effects;
  late final StreamSubscription<CollisionEvent> _events;
  final cargo = <int, Glass>{};
  final _all = <Node>{};
  var run = Run()..update(0, stall.x, stall.z);
  int best;
  double time = 0, _lastClink = -1, _lastCrash = -1, _refresh = 0;
  Event? message;
  double flash = 0;
  Vector3 get _start => Vector3(stall.x, Van.rideHeight, stall.z);
  Vector3 get position => van.node.position;
  int get distance => run.distance(position.x, position.z).round();
  double get direction =>
      math.atan2(run.target.x - position.x, position.z - run.target.z) +
      chase.yaw +
      (van.buttons.contains(Control.look) ? math.pi : 0);

  void _contact(CollisionEvent e) {
    if (e is! CollisionBegan) return;
    final force = e.contacts.fold<double>(0, (sum, c) => sum + c.impulse);
    if (_all.contains(e.nodeA) &&
        _all.contains(e.nodeB) &&
        time - _lastClink > .1) {
      _lastClink = time;
      sound.play(Effect.glass, (.23 + force * .12).clamp(.23, .82));
    }
    if ((e.nodeA == van.node || e.nodeB == van.node) &&
        force > 110 &&
        time - _lastCrash > .24) {
      final other = e.nodeA == van.node ? e.nodeB : e.nodeA;
      other.getComponent<Taxi>()?.yieldLane();
      _lastCrash = time;
      chase.shake.addTrauma((force / 800).clamp(.22, .85));
      sound.play(Effect.impact);
    }
  }

  void _load() {
    for (final i in run.aboard) {
      final g = Glass()..load(van, i);
      scene.add(g.node..add(models.glass()));
      cargo[i] = g;
      _all.add(g.node);
    }
  }

  void _unload() {
    for (final glass in cargo.values) {
      _all.remove(glass.node);
      scene.remove(glass.node);
    }
    cargo.clear();
  }

  void press(Control button, bool down) {
    if (!down) {
      van.buttons.remove(button);
      return;
    }
    if (run.over) return;
    unawaited(sound.load(scene.root));
    if (button == Control.gas || button == Control.reverse) run.started = true;
    van.buttons.add(button);
    notifyListeners();
  }

  Future<void> horn() async {
    await sound.load(scene.root);
    sound.play(Effect.horn);
  }

  void toggleSound() {
    unawaited(sound.load(scene.root));
    sound.toggle();
    notifyListeners();
  }

  void reset() {
    if (run.over) return;
    final p = position;
    double closest(List<double> lines, double v) =>
        lines.reduce((a, b) => (v - a).abs() < (v - b).abs() ? a : b);
    final x = closest(streets, p.x), z = closest(avenues, p.z);
    final vertical = (p.x - x).abs() <= (p.z - z).abs();
    // Stay on the current street, avoiding the island, bumps and ramps.
    final north = run.target.z < p.z, east = run.target.x > p.x;
    final safe = vertical
        ? Vector3(
            x + (north ? 5.8 : -5.8),
            Van.rideHeight,
            p.z.clamp(-98.0, 98.0),
          )
        : Vector3(
            p.x.clamp(-104.0, 104.0),
            Van.rideHeight,
            z + (east ? 5.8 : -5.8),
          );
    if (vertical && x != 0) {
      for (final hazard in [49, 66, 71, -17]) {
        if ((safe.z - hazard).abs() < 6) safe.z = hazard - 8.0;
      }
    }
    final yaw = vertical
        ? (north ? 0.0 : math.pi)
        : (east ? -math.pi / 2 : math.pi / 2);
    _unload();
    van.reset(safe, yaw);
    chase.yaw = yaw;
    if (run.loaded) _load();
    notifyListeners();
  }

  void restart() {
    van.buttons.clear();
    for (final n in _all) {
      scene.remove(n);
    }
    _all.clear();
    cargo.clear();
    van.reset(_start, 0);
    run = Run()..update(0, stall.x, stall.z);
    flash = time = 0;
    message = null;
    chase.yaw = 0;
    _lastClink = _lastCrash = -1;
    _load();
    notifyListeners();
  }

  Future<void> _save(int score) async {
    try {
      final saved = await _prefs?.setInt(_record, score);
      if (saved == false) debugPrint('Could not save score');
    } catch (error) {
      debugPrint('Score storage unavailable: $error');
    }
  }

  void tick(Duration elapsed, double delta) {
    if (run.over) {
      // A render without an explicit update advances physics on wall time.
      scene.update(0);
      return;
    }
    final dt = delta.clamp(0.0, .085);
    time += dt;
    scene.update(dt);
    if (van.upsideDown > 2.35 || position.y < -5) reset();
    final p = position;
    final inverse = Matrix4.inverted(van.node.globalTransform);
    final lost = cargo.keys.where((i) => cargo[i]!.lost(inverse)).toList();
    for (final i in lost) {
      cargo.remove(i);
    } // Still mounted and collidable.
    final event = run.update(math.max(0, delta), p.x, p.z, lost: lost);
    flash = math.max(0, flash - dt);
    if (event != null) {
      message = event;
      flash = 2;
      switch (event) {
        case Event.loaded:
          _load();
        case Event.delivered:
          _unload();
          effects.celebrate();
          sound.play(Effect.delivery);
          if (run.score > best) {
            best = run.score;
            unawaited(_save(best));
          }
        case Event.cold:
          _unload();
        case Event.spilled:
          break;
        case Event.finished:
          van.buttons.clear();
      }
    }
    if (van.shock > 1.3) chase.shake.addTrauma(math.min(.64, van.shock * .11));
    van.shock = 0;
    dubai.update(time, p);
    models.drive(van, dt);
    effects.update(van, run, cargo, time, dt);
    chase.update(van, dt, time, run.started);
    sound.drive(van.speed, run.started && !run.over);
    _refresh -= dt;
    if (_refresh <= 0 || event != null || lost.isNotEmpty) {
      _refresh = 1 / 24;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _events.cancel();
    sound.dispose();
    scene.root.removeAll();
    scene.root.removeComponent(world);
    scene.dispose();
    super.dispose();
  }
}
