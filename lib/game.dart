import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_scene/physics.dart';
import 'package:flutter_scene/scene.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vector_math/vector_math.dart';

import 'framing.dart';
import 'models.dart';
import 'physics.dart';
import 'rules.dart';
import 'sound.dart';

typedef Sky = ({double night, double climb});

class Game extends ChangeNotifier {
  Game(this._prefs) : best = _prefs?.getInt('best') ?? 0 {
    scene.root.addComponent(world);
    lightRooftop(scene);
    table.add(models.table()..position = Vector3(0, .15, 0));
    scene.add(table);
    for (final side in [-1, 1]) {
      scene.add(models.planter(side, 4.76));
    }
    scene.add(sling.pendulum.bob);
    sling.sync(0, true);
    _events = world.collisions.listen(_contact);
  }

  final SharedPreferences? _prefs;
  final scene = Scene();
  final world = makeWorld();
  final table = makeTable();
  final models = Models();
  late final sling = Sling(models);
  final sound = Sound();
  final gust = ValueNotifier<double>(0);
  final sky = ValueNotifier<Sky>((night: 0, climb: 0));
  late final StreamSubscription<CollisionEvent> _events;
  final _glasses = <int, Glass>{};
  final _ids = <Node, int>{};
  var _impacts = Impacts();
  var round = Round();
  int best;
  double _lift = 0;
  double _target = 0;
  double _lowerDelay = 0;
  double _night = 0;

  void _contact(CollisionEvent event) {
    if (event is! CollisionBegan) return;
    int? id(Node n) => n == table ? -1 : _ids[n];
    final a = id(event.nodeA), b = id(event.nodeB);
    if (a == null || b == null) return;
    final strength = event.contacts.fold<double>(0, (s, c) => s + c.impulse);
    sound.hit(
      _impacts.volume(a, b, round.elapsed, strength),
      onWood: a == -1 || b == -1,
    );
  }

  void drop() {
    if (round.phase == Phase.over) {
      restart();
      return;
    }
    unawaited(sound.load(scene.root));
    final id = round.drop();
    if (id == null) return;
    final glass = Glass();
    final p = sling.cargo.globalTransform.getTranslation();
    final node = glass.spawn(p.x, p.y, z: p.z)..add(models.glass());
    scene.add(node);
    _glasses[id] = glass;
    _ids[node] = id;
    sling.cargo.visible = false;
    notifyListeners();
  }

  void restart() {
    for (final id in _glasses.keys.toList()) {
      _remove(id);
    }
    round = Round();
    _impacts = Impacts();
    _lift = _target = _lowerDelay = _night = 0;
    sound.wind(0);
    sling.sync(0, true);
    notifyListeners();
  }

  void _remove(int id) {
    final node = _glasses.remove(id)!.node;
    _ids.remove(node);
    scene.remove(node);
  }

  void toggleSound() {
    unawaited(sound.load(scene.root));
    sound.toggle();
    notifyListeners();
  }

  Camera camera(double aspect) {
    final f = Framing(_lift, aspect);
    final aim = f.aim;
    return OrthographicCamera(
      projection: OrthographicProjection(
        size: OrthographicSize.height(f.height),
        far: 50,
      ),
      position: Vector3(0, aim + Framing.elevation, Framing.distance),
      target: Vector3(0, aim, 0),
    );
  }

  void tick(Duration elapsed, double delta) {
    final dt = delta.clamp(0.0, .085);
    final previous = (round.score, round.lives);
    final wind = round.wind;
    for (final g in _glasses.values) {
      g.wind = wind;
    }
    scene.update(dt);
    gust.value = (wind.x * 30).round() / 30;
    final samples = _glasses.map((i, g) => MapEntry(i, g.read()));
    for (final id in round.update(dt, samples)) {
      _remove(id);
    }
    // Let a rocking stack recover before descending after a collapse.
    if (round.pile >= _target - .08) {
      _target = round.pile;
      _lowerDelay = .85;
    } else if ((_lowerDelay -= dt) <= 0) {
      _target = round.pile;
    }
    _lift += (_target - _lift) * (1 - math.exp(-5 * dt));
    _night += (round.night - _night) * (1 - math.exp(-2.5 * dt));
    sky.value = (
      night: (_night * 120).round() / 120,
      climb: (_lift * 50).round() / 50,
    );
    scene.directionalLight?.intensity = 3.2 - .86 * _night;
    sling.sync(_lift, round.loaded);
    if (previous != (round.score, round.lives)) {
      if (round.score > best) {
        best = round.score;
        unawaited(_prefs?.setInt('best', best));
      }
      sound.wind(round.phase == Phase.over ? 0 : round.score);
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
    sky.dispose();
    gust.dispose();
    super.dispose();
  }
}
