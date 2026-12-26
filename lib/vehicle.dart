import 'dart:math' as math;

import 'package:flutter_scene/physics.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene_rapier/flutter_scene_rapier.dart';
import 'package:vector_math/vector_math.dart';

import 'orders.dart';

PhysicsWorld makeWorld() =>
    PhysicsWorld(RapierWorld(gravity: Vector3(0, -16, 0)))
      ..fixedTimestep = 1 / 120
      ..maxSubsteps = 12;

// Put the leading edge of a 9 m long, 54 cm thick ramp just below grade.
double rampHeight(double pitch) => 4.5 * math.sin(pitch.abs()) - .27;

Collider box(
  double w,
  double h,
  double d, {
  double x = 0,
  double y = 0,
  double z = 0,
  double friction = .7,
  double density = 1,
}) => Collider(
  shape: BoxShape(halfExtents: Vector3(w, h, d)..scale(.5)),
  localPose: Matrix4.translationValues(x, y, z),
  material: PhysicsMaterial(friction: friction, density: density),
);

class Glass {
  final body = RigidBody(ccdEnabled: true, angularDamping: .55);
  late final node = Node()
    ..addComponent(body)
    ..addComponent(box(.45, .62, .45, friction: 1.1, density: 4));

  void load(Van van, int slot) {
    // 26 cm deck + 31 cm half-height. Even a 4 cm drop during a
    // full-throttle reset can pitch the back row over the lip.
    final offset = Vector3((slot % 3 - 1) * .6, .571, .36 + (slot ~/ 3) * .89);
    node
      ..position = van.node.globalTransform.transformed3(offset)
      ..rotation = van.node.rotation;
    body.linearVelocity =
        van.body.linearVelocity +
        van.body.angularVelocity.cross(node.position - van.node.position);
  }

  bool lost(Matrix4 inverse) {
    final p = inverse.transformed3(node.position);
    return offTray(p.x, p.y, p.z);
  }
}

enum Control { gas, reverse, left, right, brake, look }

class Van extends Component {
  // Equilibrium height of the loaded chassis.
  static const rideHeight = .684;
  final body = RigidBody(ccdEnabled: true, angularDamping: .55);
  final buttons = <Control>{};
  double steer = 0, speed = 0, slide = 0, upsideDown = 0, shock = 0;
  double _lastVy = 0;
  final travel = List.filled(4, .68);
  static final hubs = [
    for (final z in [-1.22, 1.22])
      for (final x in [-.92, .92]) Vector3(x, 0, z),
  ];
  // The main box weighs 100 kg. Keep the tall cab light for a low center of mass.
  static const _mass = 104.0;
  Node spawn(Vector3 position) => Node()
    ..position = position
    ..addComponent(body)
    ..addComponent(box(2.12, .52, 3.74, density: 24, friction: .96))
    ..addComponent(box(2, 1.42, 1.49, y: .97, z: -1.05))
    ..addComponent(box(2.12, .09, .08, y: .305, z: 1.83))
    ..addComponent(this);

  void reset(Vector3 position, double yaw) {
    final q = Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
    body.world!.simulation.setBodyPose(body.handle!, position, q);
    node
      ..position = position
      ..rotation = q;
    body
      ..linearVelocity = Vector3.zero()
      ..angularVelocity = Vector3.zero();
    upsideDown = speed = slide = steer = shock = _lastVy = 0;
  }

  @override
  void fixedUpdate(double fixedDt) {
    final dt = fixedDt;
    final world = body.world!;
    // Render poses can be a whole frame behind when substeps accumulate.
    final (p, q) = world.simulation.readBodyPose(body.handle!);
    final basis = q.asRotationMatrix();
    final right = basis.getColumn(0),
        up = basis.getColumn(1),
        forward = -basis.getColumn(2);
    final v = body.linearVelocity, spin = body.angularVelocity;
    speed = v.dot(forward);
    slide = v.dot(right);
    upsideDown = up.y < .35 ? upsideDown + dt : 0;
    if (_lastVy < -2) shock = math.max(shock, v.y - _lastVy);
    _lastVy = v.y;
    if (up.y < .3) return;

    var grounded = 0;
    for (final (i, hub) in hubs.indexed) {
      final arm = basis.transformed(hub);
      final mount = p + arm;
      final hit = world.raycast(
        Ray.originDirection(mount, -up),
        maxDistance: .86,
        includeDynamic: false,
        includeKinematic: false,
      );
      travel[i] = hit?.distance ?? .86;
      if (hit == null || hit.worldNormal.y < .5) continue;
      grounded++;
      final rate = (v + spin.cross(arm)).dot(hit.worldNormal);
      final push = (25 * (.84 - hit.distance) - 3.7 * rate).clamp(0.0, 38.0);
      body.applyImpulse(
        hit.worldNormal * (_mass * push * dt),
        atWorldPoint: mount,
      );
    }
    final turn =
        (buttons.contains(Control.left) ? 1 : 0) -
        (buttons.contains(Control.right) ? 1 : 0);
    steer += (turn - steer) * (1 - math.exp(-8 * dt));
    if (grounded == 0) return;

    final hand = buttons.contains(Control.brake);
    final drive =
        (buttons.contains(Control.gas) ? 1 : 0) -
        (buttons.contains(Control.reverse) ? 1 : 0);
    final cap = drive < 0 ? 10.0 : 32.0;
    final braking = drive * speed < 0;
    final motor = hand
        ? 0.0
        : drive *
              (braking
                  ? 15.0
                  : 9.2 * (1 - math.pow(speed.abs() / cap, 2)).clamp(0.0, 1.0));
    final drag = hand
        ? 9.0
        : drive == 0
        ? 3.6
        : 0.0;
    final thrust = motor - (speed / dt).clamp(-drag, drag);
    final grip = hand ? 2.2 : 9.5;
    final lateral = (-slide * grip).clamp(-22.0, 22.0);
    final traction = grounded / 4;
    final force = forward * thrust + right * lateral;
    body.applyImpulse(
      force * (_mass * dt * traction),
      atWorldPoint: p - up * .49,
    );
    final yaw = steer * (hand ? 2.65 : 1.46) * (speed / 8).clamp(-1.0, 1.0);
    body.applyAngularImpulse(
      up * ((yaw - spin.dot(up)) * _mass * 14 * dt * traction),
    );
  }
}
