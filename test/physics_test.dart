import 'package:chai_tower/physics.dart';
import 'package:chai_tower/rules.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene/physics.dart';
import 'package:flutter_scene_rapier/flutter_scene_rapier.dart';
import 'package:flutter_test/flutter_test.dart';
// Node.debugMountInto needs this type, which scene3d doesn't re-export.
// ignore: implementation_imports
import 'package:scene3d/src/render/render_scene.dart';

void main() {
  test('Rapier stacks straight drops and reports glass impacts', () async {
    await RapierWorld.ensureInitialized();
    final world = makeWorld();
    final root = Node()
      ..debugMountInto(RenderScene())
      ..addComponent(world);
    addTearDown(() {
      root.removeAll();
      root.removeComponent(world);
    });
    final table = makeTable();
    root.add(table);
    final round = Round();
    final bodies = <int, Glass>{};
    final clinks = <double>[];
    final sub = world.collisions.listen((e) {
      if (e is CollisionBegan && e.nodeA != table && e.nodeB != table) {
        clinks.add(e.contacts.fold<double>(0, (s, c) => s + c.impulse));
      }
    });
    addTearDown(sub.cancel);
    for (var count = 1; count <= 5; count++) {
      final g = Glass();
      bodies[round.drop()!] = g;
      root.add(g.spawn(0, count + 3.5));
      await Future<void>.delayed(Duration.zero);
      final dt = world.fixedTimestep;
      for (var step = 0; step < 300; step++) {
        root.sceneFixedPass(dt);
        world.simulation.step(dt);
        world.simulation.interpolatePoses(1);
        round.update(dt, bodies.map((i, b) => MapEntry(i, b.read())));
      }
      await Future<void>.delayed(Duration.zero);
      expect(
        round.stack,
        count,
        reason: 'top at ${g.node.position}, speed ${g.read().speed}',
      );
      expect(g.node.position.y, closeTo(count - .5, .04));
    }
    expect(clinks.where((v) => v > .1).length, greaterThanOrEqualTo(4));
  });
}
