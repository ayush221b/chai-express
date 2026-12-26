import 'package:flutter_scene/physics.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene_rapier/flutter_scene_rapier.dart';
import 'package:vector_math/vector_math.dart';

import 'rules.dart';

class Glass extends Component {
  final body = RigidBody(
    linearAxisLocks: Vector3(1, 1, 0),
    angularAxisLocks: Vector3(0, 0, 1),
    linearDamping: .18,
    angularDamping: 1.9,
  );
  double wind = 0;

  Node spawn(double x, double y) => Node()
    ..position = Vector3(x, y, 0)
    ..addComponent(body)
    ..addComponent(
      Collider(
        // The locked depth makes this the glass silhouette in the play plane.
        // Flat faces keep centered impacts stable (see docs/PITFALLS.md).
        shape: BoxShape(halfExtents: Vector3(.42, .5, .31)),
        material: const PhysicsMaterial(friction: .82, restitution: .025),
      ),
    )
    ..addComponent(this);

  @override
  void fixedUpdate(double fixedDt) {
    if (wind != 0 && !body.isSleeping) {
      body.applyForce(Vector3(wind, 0, 0));
    }
  }

  Reading read() {
    final p = node.position;
    return Reading(
      p.x,
      p.y,
      node.up.y,
      body.linearVelocity.length,
      body.angularVelocity.length,
    );
  }
}

PhysicsWorld makeWorld() =>
    PhysicsWorld(RapierWorld(gravity: Vector3(0, -16, 0)))
      ..fixedTimestep = 1 / 120
      ..maxSubsteps = 12;

Node makeTable() => Node()
  ..position = Vector3(0, -.15, 0)
  ..addComponent(RigidBody(type: BodyType.fixed))
  ..addComponent(
    Collider(
      shape: BoxShape(halfExtents: Vector3(Round.halfTable, .15, 1.25)),
      material: const PhysicsMaterial(friction: .9),
    ),
  );
