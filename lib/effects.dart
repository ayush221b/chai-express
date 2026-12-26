import 'dart:math' as math;

import 'package:flutter_scene/kit.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import 'orders.dart';
import 'vehicle.dart';

class Chase {
  final shake = CameraShake(decayRate: 2.2, frequency: 34);
  double yaw = 0, _kick = 0, _length = 7, _height = 3.6;
  Vector3 _eye = Vector3(10, 4, 92), _aim = Vector3(6, 1.9, 84);

  void update(Van van, double dt, double time, bool started) {
    final p = van.node.position;
    final dir = van.node.forward;
    final heading = math.atan2(-dir.x, -dir.z);
    final turn = heading - yaw;
    yaw += math.atan2(math.sin(turn), math.cos(turn)) * (1 - math.exp(-5 * dt));
    if (!started) {
      yaw = .68 * math.exp(-time * 1.3) + .14 * math.sin(time * .78);
    }
    final back = van.buttons.contains(Control.look) ? -1.0 : 1.0;
    final boom = Vector3(math.sin(yaw) * back, 0, math.cos(yaw) * back);
    _kick += (van.speed.abs() / 32 - _kick) * (1 - math.exp(-4 * dt));

    // Spring out slowly after a wall. Probe solid Rapier geometry only,
    // so passing through steam, marker rings or palm fronds never zooms in.
    final pivot = p + Vector3(0, 1.33, 0);
    final ray = Ray.originDirection(
      pivot,
      (boom + Vector3(0, .24, 0))..normalize(),
    );
    final hit = van.body.world!.raycast(
      ray,
      maxDistance: 8,
      includeDynamic: false,
      includeKinematic: false,
    );
    final length = math.min(
      7.54 + .3 * _kick,
      hit == null ? 8.0 : math.max(2.35, hit.distance - .45),
    );
    _length = math.min(
      length,
      _length + (length - _length) * (1 - math.exp(-7 * dt)),
    );
    _height += (p.y + 2.96 - _height) * (1 - math.exp(-10 * dt));
    final jolt = shake.update(dt);
    _eye = p + boom * _length
      ..y = _height;
    _eye += jolt.translation;
    _aim = p - boom * 2.4 + Vector3(0, 1.46, 0) + jolt.rotationEuler * 3;
  }

  Camera camera(double aspect) => PerspectiveCamera(
    position: _eye,
    target: _aim,
    fovRadiansY: .97 + .16 * _kick + (.95 - aspect).clamp(0.0, .57) * .9,
  );
}

class Effects {
  final _shadow =
      Node(
          mesh: Mesh(
            DiscGeometry(radius: 1),
            UnlitMaterial()
              ..alphaMode = AlphaMode.blend
              ..baseColorFactor = Vector4(.001, .002, .008, .46)
              ..depthLayer = 2,
          ),
        )
        ..scale = Vector3(1.16, 1, 1.83)
        ..shadowCastingMode = ShadowCastingMode.off;
  final marker = Node(), _arrow = Node();
  final _color = UnlitMaterial();
  final _steam = <Node>[], _dust = <Node>[];
  final _age = List.filled(16, 1.0);
  var _next = 0;
  double _puffTime = 0;

  final _confetti = <Node>[];
  double _celebration = 1;
  void celebrate() => _celebration = 0;

  Effects(Scene scene) {
    final paper = CuboidGeometry(Vector3(.074, .17, .025));
    for (final color in [
      Vector4(2, .97, .08, 1),
      Vector4(.04, 1.46, 1.25, 1),
    ]) {
      final material = UnlitMaterial()..baseColorFactor = color;
      for (var i = 0; i < 18; i++) {
        final n = Node(mesh: Mesh(paper, material))
          ..visible = false
          ..shadowCastingMode = ShadowCastingMode.off;
        scene.add(n);
        _confetti.add(n);
      }
    }
    scene.add(marker);
    scene.add(_shadow);
    marker.add(
      Node(
        mesh: Mesh(
          RingGeometry(innerRadius: 4.55, outerRadius: 4.95, segments: 48),
          _color..depthLayer = 2,
        ),
      )..position = Vector3(0, .024, 0),
    );
    marker.add(_arrow);
    _arrow.add(
      Node(
        mesh: Mesh(
          CylinderGeometry(
            topRadius: 1.13,
            bottomRadius: .016,
            height: 1.38,
            radialSegments: 5,
          ),
          _color,
        ),
      ),
    );
    _arrow.add(
      Node(mesh: Mesh(CuboidGeometry(Vector3(.74, 1.14, .74)), _color))
        ..position = Vector3(0, 1.18, 0),
    );
    final haze = UnlitMaterial()
      ..alphaMode = AlphaMode.blend
      ..baseColorFactor = Vector4(1, .82, .61, .27);
    final dust = UnlitMaterial()
      ..alphaMode = AlphaMode.blend
      ..baseColorFactor = Vector4(.56, .51, .54, .15);
    final shape = SphereGeometry(radius: 1, segments: 7, rings: 4);
    for (var i = 0; i < 18 + 16; i++) {
      final n = Node(mesh: Mesh(shape, i < 18 ? haze : dust))
        ..visible = false
        ..shadowCastingMode = ShadowCastingMode.off;
      scene.add(n);
      (i < 18 ? _steam : _dust).add(n);
    }
  }

  void update(Van van, Run run, Map<int, Glass> cargo, double time, double dt) {
    final p = van.node.position, f = van.node.forward;
    _shadow
      ..position = Vector3(p.x, .016, p.z)
      ..rotation = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        math.atan2(-f.x, -f.z),
      );
    if (_celebration < 1) {
      _celebration = math.min(1, _celebration + dt * .86);
      final u = _celebration;
      for (final (i, n) in _confetti.indexed) {
        final side = i.isEven ? 1 : -1;
        final offset = Vector3(
          side * (.85 + (1 + i % 7) * .57 * u),
          .36 + (8 + i % 5) * u - 10 * u * u,
          1.31 + math.sin(i * 7) * u,
        );
        n
          ..visible = u < 1
          ..position = van.node.globalTransform.transformed3(offset)
          ..rotation = Quaternion.euler(u * 8, i + u * 6, u * 11 + i)
          ..scale = Vector3.all(math.min(1, 4 * (1 - u)));
      }
    }
    final target = run.target;
    marker.position = Vector3(target.x, 0, target.z);
    _color.baseColorFactor = run.loaded
        ? Vector4(.06, 2.8, 1.98, 1)
        : Vector4(3, 1.4, .03, 1);
    _arrow
      ..position = Vector3(0, 3.52 + .45 * math.sin(time * 4), 0)
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), time * 2);
    for (final (i, n) in _steam.indexed) {
      final glass = cargo[i ~/ 3];
      n.visible = glass != null;
      if (glass == null) continue;
      final u = (i * .331 + time * 1.23) % 1;
      final size = .044 * math.sin(u * math.pi);
      n
        ..position =
            glass.node.position +
            Vector3(.054 * math.sin(u * 7 + i), .36 + u * .61, 0) -
            van.node.forward * (u * u * van.speed * .019)
        ..scale = Vector3(size * 1.24, size * 2.62, size);
    }
    _puffTime -= dt;
    if (_puffTime <= 0 &&
        (van.slide.abs() > 2.7 ||
            van.buttons.contains(Control.brake) && van.speed.abs() > 6)) {
      _puffTime = .047;
      for (final side in [-1.0, 1.0]) {
        _next = (_next + 1) % _dust.length;
        _age[_next] = 0;
        _dust[_next].position = van.node.globalTransform.transformed3(
          Vector3(side, -.46, 1.27),
        );
      }
    }
    for (final (i, n) in _dust.indexed) {
      final u = _age[i] += dt * 1.82;
      n.visible = u < 1;
      if (u < 1) {
        n
          ..position += Vector3(math.sin(i) * dt, 1.33 * dt, 0)
          ..scale = Vector3.all(.42 * math.sin(math.pi * u));
      }
    }
  }
}
