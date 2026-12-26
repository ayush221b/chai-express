import 'dart:math' as math;

import 'package:chai_tower/physics.dart';
import 'package:chai_tower/rules.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene/physics.dart';
import 'package:flutter_scene_rapier/flutter_scene_rapier.dart';
import 'package:flutter_test/flutter_test.dart';
// Node.debugMountInto needs this type, which scene3d doesn't re-export.
// ignore: implementation_imports
import 'package:scene3d/src/render/render_scene.dart';
import 'package:vector_math/vector_math.dart';

class Rig {
  final world = makeWorld();
  final table = makeTable();
  late final root = Node()
    ..debugMountInto(RenderScene())
    ..addComponent(world)
    ..add(table);
  final round = Round();
  final glasses = <int, Glass>{};
  double get dt => world.fixedTimestep;

  Future<Glass> drop(double y, {double x = 0, double z = 0}) async {
    final glass = Glass();
    glasses[round.drop()!] = glass;
    root.add(glass.spawn(x, y, z: z));
    await Future<void>.delayed(Duration.zero);
    return glass;
  }

  void step() {
    root.sceneFixedPass(dt);
    world.simulation.step(dt);
    world.simulation.interpolatePoses(1);
    round.update(dt, glasses.map((i, b) => MapEntry(i, b.read())));
  }

  void run(double seconds) {
    for (var i = 0; i < (seconds / dt).round(); i++) {
      step();
    }
  }

  Future<void> stack(int count) async {
    for (var level = 1; level <= count; level++) {
      final g = await drop(level + 3.45);
      run(2.5);
      expect(round.stack, level, reason: 'top at ${g.node.position}');
      expect(g.node.position.y, closeTo(level - .5, level * .007));
    }
  }

  void dispose() {
    root.removeAll();
    root.removeComponent(world);
  }
}

void main() {
  setUpAll(RapierWorld.ensureInitialized);
  late Rig rig;
  setUp(() => rig = Rig());
  tearDown(() => rig.dispose());

  test('twelve full 3D drops settle, report impacts and sleep', () async {
    final clinks = <double>[];
    final sub = rig.world.collisions.listen((e) {
      if (e is CollisionBegan && e.nodeA != rig.table && e.nodeB != rig.table) {
        clinks.add(e.contacts.fold<double>(0, (s, c) => s + c.impulse));
      }
    });
    addTearDown(sub.cancel);
    await rig.stack(12);
    rig.run(5);
    await Future<void>.delayed(Duration.zero);
    expect(clinks.where((v) => v > .1).length, greaterThanOrEqualTo(11));
    expect(rig.round.stack, 12);
    expect(rig.glasses.values.every((g) => g.body.isSleeping), isTrue);
  });

  for (final (x, z) in [(0.0, .62), (0.0, -.62), (.62, 0.0)]) {
    test('an edge hit at ($x, $z) wakes and topples the stack', () async {
      await rig.stack(5);
      for (var level = 6; level <= 7; level++) {
        await rig.drop(level + 3.45, x: x.sign * .27, z: z.sign * .27);
        rig.run(2.5);
      }
      rig.run(3);
      expect(rig.round.stack, 7);
      final top = rig.glasses[6]!;
      expect(top.body.isSleeping, isTrue);
      await rig.drop(11.45, x: x, z: z);
      rig.run(3);
      expect(top.node.position.x * x + top.node.position.z * z, greaterThan(1));
      expect(rig.round.stack, lessThanOrEqualTo(5));
      expect(top.read().upright, isFalse);
      expect(top.node.position.y, lessThan(5));
      expect(rig.round.score, 7);
    });
  }

  test('a high release cannot tunnel through the stack', () async {
    await rig.stack(10);
    final high = await rig.drop(46);
    double minGap = double.infinity;
    for (var i = 0; i < 4 / rig.dt; i++) {
      rig.step();
      minGap = math.min(
        minGap,
        high.node.position.y - rig.glasses[9]!.node.position.y,
      );
    }
    expect(minGap, greaterThan(.8));
    expect(rig.round.stack, 11);
  });

  test('CCD catches even a glass moving over a body length per step', () async {
    final g = await rig.drop(2);
    g.body.linearVelocity = Vector3(0, -4 / rig.dt, 0);
    rig.step();
    expect(g.node.position.y, closeTo(.5, .02));
    rig.step();
    expect(g.node.position.y, greaterThan(.3));
    expect(g.body.linearVelocity.y, isPositive);
  });

  test('gravity swings the bob around a fixed Rapier hinge', () async {
    final p = Pendulum();
    rig.root.add(p.bob);
    await Future<void>.delayed(Duration.zero);
    expect(p.hinge.handle, isNotNull);
    var crossings = 0;
    var lastX = p.bob.position.x;
    var peak = 0.0;
    for (var i = 0; i < 24 / rig.dt; i++) {
      rig.step();
      final offset = p.bob.position - p.hinge.localAnchorB;
      expect(offset.length, closeTo(Pendulum.length, .005));
      expect(offset.z, closeTo(0, .001));
      if (lastX.sign != offset.x.sign) {
        crossings++;
        expect(peak, inInclusiveRange(2.8, 3.05));
        peak = 0;
      }
      peak = math.max(peak, offset.x.abs());
      lastX = offset.x;
    }
    expect(crossings, 13);
  });
}
