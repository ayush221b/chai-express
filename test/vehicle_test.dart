import 'package:chai_express/vehicle.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene_rapier/flutter_scene_rapier.dart';
import 'package:flutter_test/flutter_test.dart';
// Node.debugMountInto needs this type, which scene3d doesn't re-export.
// ignore: implementation_imports
import 'package:scene3d/src/render/render_scene.dart';
import 'package:vector_math/vector_math.dart';

class Track {
  final world = makeWorld();
  final van = Van();
  final glasses = List.generate(6, (_) => Glass(), growable: true);
  final lost = <int>{};
  late final root = Node()
    ..debugMountInto(RenderScene())
    ..addComponent(world)
    ..add(
      Node()
        ..position = Vector3(0, -.5, 0)
        ..addComponent(box(600, 1, 600)),
    )
    ..add(van.spawn(Vector3(0, .69, 0)));
  Future<void> ready() async {
    for (final (i, g) in glasses.indexed) {
      root.add((g..load(van, i)).node);
    }
    await Future<void>.delayed(Duration.zero);
    run(2);
  }

  void run(double seconds, [Set<Control> controls = const {}]) {
    van.buttons
      ..clear()
      ..addAll(controls);
    final dt = world.fixedTimestep;
    for (var i = 0; i < (seconds / dt).round(); i++) {
      root.sceneFixedPass(dt);
      world.simulation.step(dt);
      world.simulation.interpolatePoses(1);
      final inverse = Matrix4.inverted(van.node.globalTransform);
      for (final (slot, g) in glasses.indexed) {
        if (g.lost(inverse)) lost.add(slot);
      }
    }
  }

  void dispose() {
    root.removeAll();
    root.removeComponent(world);
  }
}

void main() {
  setUpAll(RapierWorld.ensureInitialized);
  late Track track;
  late Van van;
  setUp(() async {
    track = Track();
    van = track.van;
    await track.ready();
  });
  tearDown(() => track.dispose());

  test('four springs settle above ground with a full tray', () {
    expect(van.node.position.y, closeTo(.68, .03));
    final atRest = van.node.position;
    track.run(1);
    expect(van.node.position.distanceTo(atRest), lessThan(.002));
    expect(van.travel.every((h) => h > .62 && h < .72), isTrue);
    expect(track.lost, isEmpty);
  });
  test('accelerates straight, brakes to rest, then reverses', () {
    track.run(2, {Control.gas});
    expect(van.speed, greaterThan(14));
    expect(van.node.position.x.abs(), lessThan(.25));
    expect(track.lost, isEmpty);
    track.run(2.5, {Control.brake});
    expect(van.speed.abs(), lessThan(.3));
    track.run(1, {Control.reverse});
    expect(van.speed, lessThan(-4));
  });
  test('gentle corner keeps the wheels down and six glasses aboard', () {
    track.run(.85, {Control.gas});
    track.run(.8, {Control.left});
    expect(van.node.forward.x, lessThan(-.4));
    expect(van.node.up.y, greaterThan(.94));
    expect(track.lost, isEmpty);
  });
  test('recovering under throttle keeps the fresh load', () async {
    track.run(2, {Control.gas});
    for (final g in track.glasses) {
      track.root.remove(g.node);
    }
    track.glasses.clear();
    van.reset(Vector3(6, Van.rideHeight, 65), 0);
    for (var i = 0; i < 6; i++) {
      final g = Glass()..load(van, i);
      track.glasses.add(g);
      track.root.add(g.node);
    }
    await Future<void>.delayed(Duration.zero);
    track.run(2, {Control.gas});
    expect(track.lost, isEmpty);
    expect(track.glasses.every((g) => g.node.up.y > .95), isTrue);
  });
  test('ramp launches a loaded van, sheds cargo and lands upright', () async {
    track.root.add(
      Node()
        ..position = Vector3(0, rampHeight(.32), -45)
        ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), .32)
        ..addComponent(box(6, .54, 9)),
    );
    await Future<void>.delayed(Duration.zero);
    track.run(4, {Control.gas});
    expect(van.travel, everyElement(.86));
    expect(van.node.position.y, greaterThan(4));
    track.run(1.65, {Control.gas});
    expect(track.lost, isNotEmpty);
    expect(van.node.up.y, greaterThan(.96));
    expect(van.node.position.y, closeTo(Van.rideHeight, .04));
    final fallen = track.glasses[track.lost.first];
    expect(fallen.body.handle, isNotNull);
    expect(fallen.node.position.distanceTo(van.node.position), greaterThan(5));
  });

  test('hard turn sends real glass bodies out of the tray', () {
    track.run(3, {Control.gas});
    expect(track.lost, isEmpty);
    track.run(1.1, {Control.right, Control.brake});
    expect(track.lost, isNotEmpty);
    expect(
      track.glasses[track.lost.first].node.position.distanceTo(
        van.node.position,
      ),
      greaterThan(2),
    );
  });
  test('continuous collision catches a wall thinner than one step', () async {
    track.root.add(
      Node()
        ..position = Vector3(0, 2, -5)
        ..addComponent(box(30, 6, .08)),
    );
    await Future<void>.delayed(Duration.zero);
    for (final g in track.glasses) {
      track.root.remove(g.node);
    }
    track.glasses.clear();
    van.body.linearVelocity = Vector3(0, 0, -540);
    track.run(1 / 120);
    expect(van.node.position.z, lessThan(-2));
    track.run(.1);
    expect(van.node.position.z, greaterThan(-5));
  });
}
