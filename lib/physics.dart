import 'dart:math' as math;

import 'package:flutter_scene/physics.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene_rapier/flutter_scene_rapier.dart';
import 'package:vector_math/vector_math.dart';

import 'rules.dart';

class Glass extends Component {
  final body = RigidBody(
    ccdEnabled: true,
    linearDamping: .22,
    angularDamping: .9,
  );
  ({double x, double z}) wind = (x: 0, z: 0);

  Node spawn(double x, double y, {double z = 0}) => Node()
    ..position = Vector3(x, y, z)
    ..addComponent(body)
    ..addComponent(
      Collider(
        // Flat contacts on both axes. Derive mass and inertia together.
        shape: BoxShape(halfExtents: Vector3(.42, .5, .42)),
        material: const PhysicsMaterial(friction: .86, density: 1.4),
      ),
    )
    ..addComponent(this);

  @override
  void fixedUpdate(double fixedDt) {
    // Expose the falling glass without waking a quiet stack on every gust.
    if ((wind.x != 0 || wind.z != 0) &&
        !body.isSleeping &&
        body.linearVelocity.y < -1) {
      body.applyForce(Vector3(wind.x, 0, wind.z)..scale(.32));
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
      z: p.z,
    );
  }
}

/// The hoist carries a fixed pivot. Simulate the swing in the hoist frame
/// so raising the whole rig cannot pump energy into the hinge.
class Pendulum extends Component {
  static const length = 5.25;
  static const angle = .59;
  static const bottom = 5.43;
  static const reach = 2.93;
  final body = RigidBody(linearDamping: .012);
  final hinge = RevoluteJoint(
    axis: Vector3(0, 0, 1),
    localAnchorA: Vector3(0, length, 0),
    localAnchorB: Vector3(0, bottom + length, -.25),
  );
  late final bob = Node()
    ..position = Vector3(
      length * math.sin(angle),
      bottom + length * (1 - math.cos(angle)),
      -.25,
    )
    ..rotation = Quaternion.axisAngle(Vector3(0, 0, 1), angle)
    ..addComponent(body)
    ..addComponent(
      Collider(shape: BoxShape(halfExtents: Vector3.all(.5)), collisionMask: 0),
    )
    ..addComponent(hinge)
    ..addComponent(this);

  double _lastX = reach;

  @override
  void fixedUpdate(double fixedDt) {
    // One small push at each bottom crossing replaces lost energy.
    final x = node.position.x;
    if (x.sign != _lastX.sign && x != 0) {
      final speed = body.linearVelocity.x;
      final boost = (5.32 - speed.abs()).clamp(0.0, .22);
      body.applyImpulse(Vector3(speed.sign * boost, 0, 0));
    }
    if (x != 0) _lastX = x;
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
      shape: BoxShape(
        halfExtents: Vector3(Round.halfTable, .15, Round.halfDepth),
      ),
      material: const PhysicsMaterial(friction: .9),
    ),
  );
