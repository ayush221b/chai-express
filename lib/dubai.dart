import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import 'framing.dart';
import 'models.dart';

Vector4 _rgb(int hex) => Color(0xff000000 | hex).toLinearRgba();

InstancedMesh _batch(Node parent, Material material, {Geometry? shape}) {
  final batch = InstancedMesh(
    geometry: shape ?? CuboidGeometry(Vector3.all(1)),
    material: material,
  );
  parent.add(
    Node()
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(batch)),
  );
  return batch;
}

Matrix4 _box(double x, double y, double z, double w, double h, double d) =>
    Matrix4.translationValues(x, y, z)..scaleByDouble(w, h, d, 1);

class Dubai {
  final _horizon = Node();
  final _city = Node();
  final _sky = Node();
  final _night = UnlitMaterial()..alphaMode = AlphaMode.blend;
  final _windows = UnlitMaterial();
  final _stars = UnlitMaterial();
  final _buildings = PhysicallyBasedMaterial()..roughnessFactor = .88;
  final _wind = [Node(), Node()];

  void mount(Scene scene, Models models) {
    final yaw = Quaternion.axisAngle(Vector3(0, 1, 0), Framing.yaw);
    final roof = Node()..rotation = yaw;
    scene.add(roof);
    _terrace(roof, models);
    _horizon.rotation = yaw;
    _sky.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), -Framing.pitch);
    _horizon
      ..add(_sky)
      ..add(_city);
    scene.add(_horizon);
    _dome();
    _skyline();
    _lights();
    final trail = CylinderGeometry(
      bottomRadius: .002,
      topRadius: .018,
      height: 1,
      radialSegments: 6,
    );
    final air = UnlitMaterial()..baseColorFactor = _rgb(0xffddac);
    for (final group in _wind) {
      _horizon.add(group);
      final trails = _batch(group, air, shape: trail);
      for (var i = 0; i < 3; i++) {
        trails.addInstance(
          Matrix4.translationValues(.12 * i, .14 * i, 0)
            ..rotateZ(-math.pi / 2)
            ..scaleByDouble(1, i == 1 ? .69 : .41, 1, 1),
        );
      }
    }
    frame(Framing(0, 1), 0);
    update(scene, 0, (x: 0, z: 0), 0);
  }

  // Keep the distant city at a smaller parallax than the real rooftop.
  void frame(Framing f, double lift) {
    _horizon.position = Vector3(0, f.aim, 0);
    _horizon.scale = Vector3.all(f.height / 10);
    _city.position = Vector3(0, -math.min(1.15, lift * .125), 0);
  }

  void update(
    Scene scene,
    double night,
    ({double x, double z}) wind,
    double time,
  ) {
    _night.baseColorFactor = Vector4(1, 1, 1, night);
    _buildings.baseColorFactor = Vector4(
      1 - night * .68,
      1 - night * .33,
      1,
      1,
    );
    _buildings.emissiveFactor = Vector4(
      .018 - night * .011,
      .009 + night * .004,
      .024 + night * .022,
      1,
    );
    final glow = .3 + night * .58;
    _windows.baseColorFactor = Vector4.all(glow)..a = 1;
    _stars.baseColorFactor = Vector4.all(.29 + night)..a = 1;
    scene.directionalLight!
      ..intensity = 3.2 - .98 * night
      ..color = Vector3(1 - .35 * night, .8, .64 + night * .36);
    final speed = math.sqrt(wind.x * wind.x + wind.z * wind.z);
    for (final group in _wind) {
      group.visible = speed > .08;
    }
    if (speed <= .08) return;
    final dx = wind.x * math.cos(Framing.yaw) - wind.z * math.sin(Framing.yaw);
    final dz = wind.z * math.cos(Framing.yaw) + wind.x * math.sin(Framing.yaw);
    for (final (i, group) in _wind.indexed) {
      final drift = ((time * .94 + i * .37) % 1) - .5;
      group.position = Vector3(
        (i == 0 ? -2.82 : 2.82) + dx * drift,
        .19 + .45 * i,
        -1 + dz * drift,
      );
      group.rotation = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        -math.atan2(dz, dx),
      );
      group.scale = Vector3.all(
        math.min(1.25, speed) * math.cos(drift * math.pi),
      );
    }
  }

  void _terrace(Node roof, Models m) {
    final stone = _batch(
      roof,
      PhysicallyBasedMaterial()..roughnessFactor = .92,
    );
    stone.addInstance(_box(0, -2.57, 8, 84, .22, 24), color: _rgb(0x382636));
    for (var i = -14; i <= 14; i++) {
      for (var j = -2; j <= 6; j++) {
        stone.addInstance(
          _box(i * 1.55, -2.435, j * 1.55, 1.528, .07, 1.528),
          color: _rgb((i + j).isEven ? 0x655167 : 0x584a61),
        );
      }
    }
    stone.addInstance(
      _box(0, -1.9, -3.55, 84, 1.16, .34),
      color: _rgb(0x935266),
    );
    stone.addInstance(
      _box(0, -1.27, -3.55, 84, .1, .44),
      color: _rgb(0xd47d50),
    );
    stone.addInstance(
      _box(0, -1.43, -3.37, 84, .04, .05),
      color: _rgb(0xf3ad5a),
    );
    for (var i = -15; i <= 15; i++) {
      for (final (size, z, color) in [
        (.43, -3.37, 0xbe7254),
        (.32, -3.35, 0x60333e),
      ]) {
        stone.addInstance(
          Matrix4.translationValues(i * 1.1, -1.92, z)
            ..rotateZ(math.pi / 4)
            ..scaleByDouble(size, size, .025, 1),
          color: _rgb(color),
        );
      }
    }
    for (final side in [-1, 1]) {
      roof.add(m.planter(side, 5.15));
    }
  }

  // Vertex colors on two curved shells let the sky cross-fade without
  // rebaking a cubemap. Orthographic rays all have the same direction.
  void _dome() {
    void shell(List<int> stops, double z, UnlitMaterial material) {
      final builder = GeometryBuilder();
      const ys = [-7.0, -2.4, -.6, 1.9, 4.8, 7.0];
      for (var row = 0; row < ys.length; row++) {
        builder.color(_rgb(stops[row]));
        for (var i = -12; i <= 12; i++) {
          final v = builder.addVertex(
            Vector3(i * 2, ys[row], z + i * i * .018),
          );
          if (i > -12 && row > 0) {
            builder
              ..addTriangle(v - 26, v - 25, v)
              ..addTriangle(v - 26, v, v - 1);
          }
        }
      }
      _sky.add(
        Node(mesh: Mesh(builder.build(), material))
          ..shadowCastingMode = ShadowCastingMode.off,
      );
    }

    shell(
      [0xffc783, 0xffbe77, 0xe38174, 0x7d5877, 0x373854, 0x262843],
      -23,
      UnlitMaterial(),
    );
    shell(
      [0x9a6684, 0x7f7594, 0x3f5376, 0x2a3b5c, 0x222c45, 0x11152a],
      -22.8,
      _night,
    );
    final rng = math.Random(91);
    final stars = _batch(
      _sky,
      _stars,
      shape: SphereGeometry(segments: 6, rings: 4),
    );
    for (var i = 0; i < 220; i++) {
      final r = .009 + rng.nextDouble() * .014;
      stars.addInstance(
        _box(
          rng.nextDouble() * 23 - 11.5,
          rng.nextDouble() * 6 - 1,
          -20,
          r,
          r,
          r,
        ),
      );
    }
    final moon = PhysicallyBasedMaterial()
      ..baseColorFactor = _rgb(0xc28c51)
      ..emissiveFactor = Vector4(1.48, .95, .42, 1);
    _sky.add(
      Node(
          mesh: Mesh(
            SphereGeometry(radius: .59, segments: 36, rings: 24),
            moon,
          ),
        )
        ..position = Vector3(4.52, 1.96, -18)
        ..shadowCastingMode = ShadowCastingMode.off,
    );
  }

  void _lights() {
    final bulbs = _batch(
      _sky,
      UnlitMaterial()..baseColorFactor = Vector4(6, 2, .45, 1),
      shape: SphereGeometry(segments: 12, rings: 8),
    );
    final wire = _batch(
      _sky,
      UnlitMaterial()..baseColorFactor = _rgb(0x422536),
    );
    for (final side in [-1, 1]) {
      final points = <Vector3>[];
      for (var i = -7; i <= 9; i++) {
        final x = i * .68;
        final p = Vector3(side * (5.9 + x), 3.59 + .119 * x * x, -5);
        points.add(p);
        bulbs.addInstance(_box(p.x, p.y - .23, p.z, .068, .092, .068));
        wire.addInstance(_box(p.x, p.y - .08, p.z, .025, .16, .025));
      }
      _sky.add(
        Node(
          mesh: Mesh(
            TubeGeometry(
              CatmullRomPath(points),
              radius: .019,
              radialSegments: 6,
            ),
            wire.material,
          ),
        )..shadowCastingMode = ShadowCastingMode.off,
      );
    }
  }

  void _skyline() {
    final towers = _batch(_city, _buildings);
    final windows = _batch(_city, _windows);
    final crowns = _batch(
      _city,
      _buildings,
      shape: WedgeGeometry(Vector3.all(1)),
    );
    final rng = math.Random(229);
    // Stagger streets and leave a valley behind the landing area.
    for (var street = 0; street < 3; street++) {
      final z = -13.0 + 2.45 * street;
      final color = _rgb([0xab8094, 0x766185, 0x443958][street]);
      var x = -14.0;
      while (x < 14) {
        final width = .43 + rng.nextDouble() * .64;
        final depth = width * .77;
        x += width * .56;
        final height =
            math.min(1.0, x.abs() / 3.8) * 1.35 +
            rng.nextDouble() * 1.8 -
            2.19 -
            street * .77;
        final top = height + z * math.tan(Framing.pitch);
        final base = Matrix4.translationValues(x, top, z)..rotateY(-.39);
        void block(double w, double h, double d, double y) {
          towers.addInstance(
            base.clone()
              ..translateByDouble(0, y, 0, 1)
              ..scaleByDouble(w, h, d, 1),
            color: color,
          );
        }

        block(width, 7, depth, -3.5);
        if (width > .89) {
          crowns.addInstance(
            base.clone()
              ..rotateY(math.pi / 2)
              ..scaleByDouble(depth, .53, width, 1),
            color: color,
          );
        } else if (rng.nextBool()) {
          block(width * .63, .19, depth * .65, .095);
          block(.027, .32, .027, .35);
        }
        if (street > 0) {
          for (var row = 0; row < 22; row++) {
            for (var col = 0; col < 5; col++) {
              if (rng.nextDouble() > .37) continue;
              windows.addInstance(
                base.clone()
                  ..translateByDouble(
                    (col - 2) * width * .176,
                    -.12 - row * .144,
                    depth / 2 + .009,
                    1,
                  )
                  ..scaleByDouble(width * .089, .043, .012, 1),
                color: _rgb(rng.nextBool() ? 0xffb967 : 0x92c9e8),
              );
            }
          }
        }
        x += width * .56 + .06;
      }
    }
    // Stepped setbacks and a narrow illuminated spire above downtown.
    const z = -6.85;
    final baseY = z * math.tan(Framing.pitch) - 4;
    for (var tier = 0; tier < 12; tier++) {
      final width = .88 - tier * .069;
      final x = -4.65 + tier * .013;
      final y = baseY + tier * .525;
      towers.addInstance(
        _box(x, y + .2625, z, width, .525, width * .82),
        color: _rgb(0x463958),
      );
      for (var floor = 0; floor < 4; floor++) {
        windows.addInstance(
          _box(
            x - .06 * width,
            y + .06 + floor * .123,
            z + width * .41 + .009,
            width * .76,
            .022,
            .012,
          ),
          color: _rgb(0xffc98e),
        );
      }
      windows.addInstance(
        _box(
          x + width * .22,
          y + .2625,
          z + width * .41 + .013,
          .017,
          .525,
          .018,
        ),
        color: _rgb(0xffdea9),
      );
    }
    towers.addInstance(
      _box(-4.5, baseY + 6.77, z, .032, .94, .032),
      color: _rgb(0x432849),
    );
    windows.addInstance(
      _box(-4.5, baseY + 7.25, z, .053, .053, .053),
      color: Vector4(4, .3, .1, 1),
    );
  }
}
