import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_scene/kit.dart';
import 'package:flutter_scene/physics.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import 'models.dart';
import 'orders.dart';
import 'vehicle.dart';

Vector4 rgb(int hex) => Color(0xff000000 | hex).toLinearRgba();

InstancedMesh batch(Node parent, Material material, {Geometry? shape}) {
  final mesh = InstancedMesh(
    geometry: shape ?? CuboidGeometry(Vector3.all(1)),
    material: material,
  );
  parent.add(
    Node()
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(mesh)),
  );
  return mesh;
}

extension Pieces on InstancedMesh {
  void piece(
    int color,
    double x,
    double y,
    double z,
    double w,
    double h,
    double d, {
    double yaw = 0,
    double pitch = 0,
    double roll = 0,
    double gain = 1,
  }) {
    final m = Matrix4.translationValues(x, y, z);
    if (yaw != 0) m.rotateY(yaw);
    if (pitch != 0) m.rotateX(pitch);
    if (roll != 0) m.rotateZ(roll);
    addInstance(
      m..scaleByDouble(w, h, d, 1),
      color: rgb(color) * gain
        ..a = 1,
    );
  }
}

const _teal = 0x12dcd1, _amber = 0xffb13e, _pole = 0x485171;
const streets = [-106.0, 0.0, 106.0];
const avenues = [-100.0, 0.0, 100.0];

class Dubai {
  final _rng = math.Random(229);
  final _root = Node();
  late final _stone = batch(
    _root,
    PhysicallyBasedMaterial()..roughnessFactor = .78,
  );
  late final _lit = batch(_root, UnlitMaterial());
  late final _paint = batch(_root, PhysicallyBasedMaterial()..depthLayer = 1);
  late final _leaves = batch(
    _root,
    PhysicallyBasedMaterial(),
    shape: SphereGeometry(segments: 7, rings: 4),
  );
  final _bulbs = <Vector3>[];
  final _pools = List.generate(
    3,
    (_) => Node()
      ..addComponent(
        PointLightComponent(
          PointLight(color: Vector3(1, .54, .18), intensity: 118, range: 17),
        ),
      ),
  );
  final _boats = <Node>[];
  final _water = WaterSurfaceComponent();
  final _sky = GradientSkySource(
    zenithColor: Vector3(.002, .005, .036),
    horizonColor: Vector3(.049, .051, .132),
    sunColor: Vector3(2, 1.63, .78),
    sunSharpness: 1400,
  );
  final _night = DayNightCycleComponent(
    latitude: 25,
    timeOfDay: 20.3,
    timeSpeed: .006,
  );

  void mount(Scene scene, Models models) {
    lightStreets(scene);
    scene.skybox = Skybox(_sky);
    scene.fog
      ..enabled = true
      ..start = 35
      ..density = .0028
      ..color = Vector3(.056, .064, .145)
      ..maxOpacity = .72;
    scene.add(_root);
    _root.addComponent(_night);
    _root.addComponent(_water);
    for (final light in _pools) {
      _root.add(light);
    }
    _roads();
    _skyline();
    _creek(models);
    _shops();
    _stall();
    _customers();
    _jumps();
    for (final (i, c) in [0xf5825d, 0x28b3c3, 0xffc549, 0xc7d3fb].indexed) {
      final car = Taxi(i);
      _root.add(car.spawn()..add(models.taxi(c)));
    }
  }

  void update(double time, Vector3 p) {
    // Keep a cool night key even after sunset. The opposite solar arc
    // carries the moon across the sky over the shift.
    _sky.sunDirection = -_night.sunDirection;
    for (final (i, n) in _boats.indexed) {
      final x = (time * (i == 0 ? 5 : -4) + 187 + i * 104) % 350 - 175;
      final z = -49.0 + i * 8;
      final wave = _water.evaluateAt(Vector2(x, z));
      n
        ..position = Vector3(
          x,
          -3.55 + .28 * wave.displacement.y + .13 * math.sin(time * 2 + i),
          z,
        )
        ..rotation = Quaternion.axisAngle(
          Vector3(1, 0, 0),
          .065 * math.sin(time * 1.8 + i),
        );
    }
    _bulbs.sort(
      (a, b) => a.distanceToSquared(p).compareTo(b.distanceToSquared(p)),
    );
    for (final (i, n) in _pools.indexed) {
      n.position = _bulbs[i];
    }
  }

  void _wall(
    double x,
    double y,
    double z,
    double w,
    double h,
    double d, {
    double pitch = 0,
  }) {
    _root.add(
      Node()
        ..position = Vector3(x, y, z)
        ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), pitch)
        ..addComponent(box(w, h, d)),
    );
  }

  void _roads() {
    // One continuous collision plane under the bridge decks.
    _wall(0, -.5, 0, 245, 1, 232);
    const road = 0x363d56;
    _stone.piece(road, 0, -.36, 41, 236, .72, 142);
    _stone.piece(road, 0, -.36, -88, 236, .72, 48);
    for (final s in [-1.0, 1.0]) {
      _wall(117 * s, 1, 0, 1, 3, 224);
      _wall(0, 1, 111 * s, 236, 3, 1);
      _stone.piece(_pole, 117 * s, .58, 0, 1, 1.21, 222);
      _stone.piece(_pole, 0, .58, 111 * s, 234, 1.21, 1);
      _lit.piece(_amber, 116.46 * s, .93, 0, .08, .11, 221);
      _lit.piece(_amber, 0, .93, 110.46 * s, 233, .11, .08);
    }
    for (final x in streets) {
      _stone.piece(road, x, -.36, -47, 21, .72, 34);
      for (var z = -96.0; z <= 96; z += 6) {
        if (z.abs() < 13 || z.abs() > 88) continue;
        _paint.piece(0xffe7ac, x, .004, z, .18, .008, 3);
        for (final s in [-1, 1]) {
          _paint.piece(0xffcc51, x + s * 9.2, .004, z, .15, .008, 6);
        }
      }
      for (final z in [-76.0, -19.0, 26.0, 57.0, 81.0]) {
        _lamp(x + (z == 81 ? -1 : 1) * 9.85, z, z == 81 ? 1 : -1);
        if (z != 81 || x != 0) _palm(x - 10.6, z + 3);
      }
      for (final z in avenues) {
        if (x == 0 && z == 0) continue;
        for (var k = -4; k <= 4; k++) {
          _paint.piece(
            0xb2b8bd,
            x + k * 1.9,
            .004,
            z + (z < 0 ? 11 : -11),
            .87,
            .008,
            2.3,
          );
        }
      }
    }
    for (final z in avenues) {
      for (var x = -90.0; x <= 90; x += 6) {
        if (x.abs() < 14) continue;
        _paint.piece(0xffe7ac, x, .004, z, 3, .008, .18);
        for (final s in [-1, 1]) {
          _paint.piece(0xffcc51, x, .004, z + s * 9.2, 6, .008, .15);
        }
      }
      for (final x in [-77.0, -41.0, 28.0, 66.0]) {
        _lamp(x, z - 9.8, 0);
        _palm(x + 6, z + 10.4);
      }
    }
    final island = CylinderGeometry(
      topRadius: 3.76,
      bottomRadius: 3.85,
      height: .84,
    );
    _root.add(
      Node(
          mesh: Mesh(
            island,
            PhysicallyBasedMaterial()..baseColorFactor = rgb(0x42ac98),
          ),
        )
        ..position = Vector3(0, .39, 0)
        ..addComponent(Collider(shape: island.collisionShape)),
    );
    for (final r in [3.8, 9.0]) {
      _root.add(
        Node(
          mesh: Mesh(
            RingGeometry(innerRadius: r, outerRadius: r + .13, segments: 64),
            UnlitMaterial()
              ..baseColorFactor = rgb(_amber)
              ..depthLayer = 1,
          ),
        )..position = Vector3(0, .011, 0),
      );
    }
    for (var i = 0; i < 32; i++) {
      final a = i * math.pi / 16;
      _lit.piece(
        i.isEven ? _amber : 0x20253c,
        3.8 * math.sin(a),
        .54,
        3.8 * math.cos(a),
        .74,
        .31,
        .16,
        yaw: a,
      );
    }
    _palm(0, 0);
  }

  void _lamp(double x, double z, double dx) {
    final dz = dx == 0 ? 1 : 0;
    _stone.piece(_pole, x, 3.35, z, .15, 6.7, .15);
    _stone.piece(_pole, x, .56, z, .34, 1.12, .34);
    _stone.piece(
      _pole,
      x + dx,
      6.68,
      z + dz,
      .2 + dx.abs() * 2,
      .19,
      .2 + dz * 2,
    );
    _lit.piece(0xffcd76, x + 2 * dx, 6.53, z + 2 * dz, .97, .19, .73, gain: 6);
    _lit.piece(0xffaa44, x, 1.16, z, .36, .12, .36);
    _bulbs.add(Vector3(x + 2 * dx, 6.31, z + 2 * dz));
  }

  void _palm(double x, double z) {
    final h = 5.55 + _rng.nextDouble() * 2.9;
    _stone.piece(0xb06844, x, h / 2, z, .43, h, .43);
    for (var i = 0; i < 9; i++) {
      final a = i * 2.4, r = i.isEven ? 1.6 : 1.28;
      _leaves.piece(
        i.isEven ? 0x238366 : 0x54bd71,
        x + math.sin(a) * r,
        h + (i.isEven ? -.29 : .41),
        z + math.cos(a) * r,
        .86,
        .38,
        r * 2.36,
        yaw: a,
        pitch: i.isEven ? .23 : -.38,
      );
    }
    for (var i = 0; i < 6; i++) {
      _lit.piece(
        0xffb650,
        x,
        h * .65 - i * .42,
        z,
        .45,
        .06,
        .45,
        roll: .21,
        gain: 1.65,
      );
    }
  }

  void _creek(Models models) {
    _stone.piece(0x10668b, 0, -4.12, -47, 420, .3, 34);
    for (var i = 0; i < 220; i++) {
      _lit.piece(
        i.isEven ? 0x3b80ad : 0x1da4ae,
        _rng.nextDouble() * 290 - 145,
        -3.95,
        -63 + _rng.nextDouble() * 32,
        1 + _rng.nextDouble() * 4,
        .02,
        .09,
      );
    }
    for (final x in streets) {
      for (final s in [-1, 1]) {
        _wall(x + s * 10, .54, -47, .44, 1.2, 34);
        _stone.piece(0x496386, x + s * 10, .28, -47, .49, .56, 34);
        _lit.piece(_teal, x + s * 10, .99, -47, .21, .1, 34, gain: 2);
        for (var z = -63.0; z < -30; z += 4) {
          _stone.piece(0xbbc6ff, x + s * 10, .78, z, .25, .49, .25);
        }
        for (final z in [-60.0, -34.0]) {
          _stone.piece(0xabb3c1, x + s * 9.9, 3, z, .72, 16, 1);
          _lit.piece(_amber, x + s * 9.9, 11.09, z, 1, .28, 1.13, gain: 3);
          _stone.piece(0x8592a4, x + s * 5, 10, z, 10, .59, .76);
          _lit.piece(_teal, x + s * 5, 9.65, z, 10, .09, .77, gain: 2);
        }
      }
    }
    for (var i = 0; i < 2; i++) {
      final boat = models.boat();
      _boats.add(boat);
      _root.add(boat);
    }
  }

  void _shops() {
    for (final x in [-53.0, 53.0]) {
      for (final (z, d) in [(50.0, 78.0), (-20.5, 19.0), (-76.5, 25.0)]) {
        // The spring arm probes above 3 m. Include the upper storefront.
        _wall(x, 3, z, 84, 7, d);
        _stone.piece(0xa78578, x, .03, z, 86, .37, d + 1);
        for (final s in [-1, 1]) {
          _lit.piece(0x958687, x + s * 42.96, .13, z, .1, .11, d + .92);
          for (var k = 0; k < 21; k++) {
            _stone.piece(
              k.isEven ? 0xffc247 : 0x272136,
              x - 40 + k * 4,
              .16,
              z + s * (d / 2 + .5),
              4,
              .2,
              .35,
            );
          }
        }
        final rows = z == 50 ? 4 : 1;
        for (var ix = 0; ix < 5; ix++) {
          for (var iz = 0; iz < rows; iz++) {
            if (ix > 0 && ix < 4 && iz > 0 && iz < rows - 1) continue;
            final cx = x + (ix - 2) * 16.4,
                cz = z + (iz - (rows - 1) * .5) * d / rows;
            final levels = 1 + _rng.nextInt(z == 50 ? 4 : 3);
            final h = 3.45 + levels * 3.1;
            final depth = d / rows - 1.2;
            final shade = [
              0x905364,
              0x4d668a,
              0xca815c,
              0x635072,
              0x37717d,
            ][_rng.nextInt(5)];
            final sign = [_teal, _amber, 0xf3583f, 0xffcd91][_rng.nextInt(4)];
            _stone.piece(shade, cx, h / 2, cz, 16, h, depth);
            _stone.piece(0x36344e, cx, h + .22, cz, 16.35, .44, depth + .36);
            _stone.piece(shade, cx, h + .95, cz, 7, 1.5, 6);
            for (final s in [-1, 1]) {
              void facade(double yaw, double ox, double oz, double width) {
                void tile(
                  double u,
                  double y,
                  double w,
                  double ht,
                  int color, {
                  double out = .1,
                  bool glow = false,
                }) {
                  (glow ? _lit : _stone).piece(
                    color,
                    ox + u * math.cos(yaw) + out * math.sin(yaw),
                    y,
                    oz - u * math.sin(yaw) + out * math.cos(yaw),
                    w,
                    ht,
                    .23,
                    yaw: yaw,
                    gain: glow ? 1.48 : 1,
                  );
                }

                tile(0, 1.58, width - .9, 2.75, 0x202438);
                tile(0, 3.04, width - .55, .57, sign, out: .42, glow: true);
                tile(0, 3.45, width, .21, 0xd49e6c, out: .36);
                for (var k = -2; k <= 2; k++) {
                  final u = k * width / 5.2;
                  tile(
                    u,
                    1.45,
                    1.96,
                    1.69,
                    k.isEven ? 0xf5a464 : 0x5389ac,
                    out: .23,
                    glow: true,
                  );
                  tile(u, 1.42, .105, 1.79, 0x35243c, out: .36);
                  for (var floor = 0; floor < levels; floor++) {
                    final on = _rng.nextDouble() < .58;
                    tile(
                      u,
                      5 + floor * 3.1,
                      1.33,
                      1.47,
                      on ? 0xffbc73 : 0x1a2541,
                      glow: on,
                    );
                    tile(u, 4.14 + floor * 3.1, 1.87, .18, 0xf5b684, out: .24);
                  }
                }
              }

              if (ix == 0 && s < 0 || ix == 4 && s > 0) {
                facade(s * math.pi / 2, cx + 8 * s, cz, depth);
              }
              if (iz == 0 && s < 0 || iz == rows - 1 && s > 0) {
                facade(s < 0 ? math.pi : 0, cx, cz + s * depth / 2, 16);
              }
            }
          }
        }
      }
    }
  }

  void _customers() {
    for (final (i, goal) in customers.indexed) {
      final x = goal.x + 2.95, z = goal.z;
      final shirt = [0x20c6c6, 0xeb6256, 0xffdd67][i % 3];
      _stone.piece(shirt, x, 1.04, z, .56, .86, .37);
      for (final side in [-1, 1]) {
        _stone.piece(0x25203b, x + side * .15, .34, z, .23, .68, .29);
        _stone.piece(
          0xce774a,
          x + side * .37,
          1.21 + side * .21,
          z,
          .18,
          .65,
          .21,
          roll: -.21,
        );
      }
      _stone.piece(0xd49060, x, 1.68, z, .47, .49, .43);
      _stone.piece(0x292338, x, 1.91, z, .52, .18, .49);
      _lit.piece(shirt, x, 1.98, z, .55, .09, .55);
    }
  }

  void _stall() {
    const x = 10.5, z = 86.0;
    _wall(x, 1.6, z, 2.4, 3.2, 5.25);
    _stone.piece(0x098981, x, .72, z, 2.5, 1.44, 5.4);
    _stone.piece(0xff9d44, x, 1.49, z, 2.85, .14, 5.6);
    for (final s in [-1, 1]) {
      _stone.piece(_pole, x - 1, 2.33, z + s * 2.51, .16, 2, .16);
    }
    for (var i = -4; i <= 4; i++) {
      _lit.piece(
        i.isEven ? 0xe15f20 : 0xffdf93,
        x - .44,
        3.34,
        z + i * .63,
        3.38,
        .39,
        .63,
      );
    }
    _lit.piece(0xffdb65, x - 1.16, 2.92, z, .2, .12, 4.92, gain: 4);
    for (var i = -2; i <= 2; i++) {
      _lit.piece(0xffac55, x - 1, 1.77, z + i * .58, .33, .44, .33);
    }
  }

  void _skyline() {
    _stone.piece(0x1e2c47, 0, -5.4, 0, 760, 1, 760);
    for (var i = 0; i < 120; i++) {
      final a = math.pi * i / 60;
      // The farthest barrier corner is 161.3 m from the center. Leave
      // room for each block’s half-depth and the extended chase arm.
      final r = 183 + 7 * math.sin(i * 27.0);
      final x = math.sin(a) * r, z = math.cos(a) * r;
      final h = 6 + (i * 7 % 13).toDouble();
      _stone.piece(0x263857, x, h / 2 - 5, z, 7.3, h, 10, yaw: a);
      _lit.piece(
        i.isEven ? _amber : _teal,
        x,
        h - 5,
        z,
        7.5,
        .16,
        10.2,
        yaw: a,
      );
    }
    for (var i = 0; i < 66; i++) {
      final a = i * 2 * math.pi / 66;
      final r = 205 + _rng.nextDouble() * 32,
          x = r * math.sin(a),
          z = r * math.cos(a);
      final h = 18 + _rng.nextDouble() * 44;
      final w = 10 + _rng.nextDouble() * 6;
      _stone.piece(
        i.isEven ? 0x353554 : 0x304569,
        x,
        h / 2 - 3,
        z,
        w,
        h + 4,
        w,
        yaw: a,
      );
      _lit.piece(
        i.isEven ? _teal : 0xfb9966,
        x,
        h - 1,
        z,
        w + .1,
        .23,
        w + .1,
        yaw: a,
      );
      for (var row = 0; row < h / 2.6; row++) {
        for (var col = -2; col <= 2; col++) {
          if (_rng.nextDouble() > .44) continue;
          final side = col * w * .18;
          _lit.piece(
            _rng.nextBool() ? 0xffb670 : 0x81ddf5,
            x + side * math.cos(a) - (w / 2 + .12) * math.sin(a),
            h - row * 2.6 - 2.25,
            z - side * math.sin(a) - (w / 2 + .12) * math.cos(a),
            1.16,
            .74,
            .24,
            yaw: a,
          );
        }
      }
    }
    // Setbacks wrap around the tapering spire, visible from all approaches.
    for (var i = 0; i < 13; i++) {
      final w = 22 - i * 1.61, y = i * 9.0, x = -46 + i * .45;
      _stone.piece(0x47789d, x, y + 4.5, -291, w, 9, w * .85);
      for (var k = 0; k < 4; k++) {
        _lit.piece(
          k == 0 ? 0xffb959 : 0x86bedb,
          x,
          y + 1 + k * 2,
          -291,
          w + .19,
          .29,
          w * .85 + .19,
          gain: 1.5,
        );
      }
      _lit.piece(
        0xffedb6,
        x + w * .5,
        y + 4.5,
        -291 + w * .42,
        .37,
        9,
        .36,
        gain: 2,
      );
    }
    _lit.piece(0xffd496, -40.6, 128, -291, .65, 22, .65, gain: 3);
    _lit.piece(0xff3311, -40.6, 139, -291, 1.12, 1.12, 1.12, gain: 6);
    for (var i = 0; i < 320; i++) {
      final a = _rng.nextDouble() * 2 * math.pi;
      _lit.piece(
        0xffeddb,
        math.cos(a) * 330,
        25 + _rng.nextDouble() * 172,
        math.sin(a) * 330,
        .43,
        .43,
        .43,
        gain: 2,
      );
    }
  }

  void _jumps() {
    for (final (x, z, a) in [
      (-106.0, 49.0, .32),
      (106.0, 31.0, -.24),
      (0.0, 37.0, .18),
    ]) {
      final y = rampHeight(a);
      _wall(x, y, z, 6, .54, 9, pitch: a);
      _stone.piece(0xb95834, x, y, z, 6, .54, 9, pitch: a);
      for (var k = -3; k <= 3; k += 2) {
        _lit.piece(
          _amber,
          x,
          y + .28 * math.cos(a) - k * math.sin(a),
          z + k * math.cos(a) + .28 * math.sin(a),
          5.8,
          .032,
          .42,
          pitch: a,
        );
      }
    }
    for (final x in [-106.0, 106.0]) {
      for (final z in [66.0, 71.0, -17.0]) {
        for (final s in [-1, 1]) {
          final pitch = -s * .145;
          _wall(x, -.027, z + s * .56, 17, .21, 1.16, pitch: pitch);
          _stone.piece(
            s < 0 ? _amber : 0x242539,
            x,
            -.027,
            z + s * .56,
            17,
            .21,
            1.16,
            pitch: pitch,
          );
        }
      }
    }
  }
}

/// A rounded block route. Kinematic targets are advanced
/// before the body's fixedUpdate so Rapier sees the actual lane velocity.
class Taxi extends Component {
  Taxi(this.index) : _distance = [270.0, 245.0, 53.0, 285.0][index];
  final int index;
  double _distance;
  double _sinceHit = 3;

  void yieldLane() {
    if (_sinceHit >= 2.5) _sinceHit = 0;
  }

  Node spawn() {
    final n = Node()
      ..addComponent(this)
      ..addComponent(RigidBody(type: BodyType.kinematic))
      ..addComponent(box(1.98, 1.39, 4, y: .76));
    _place(n);
    return n;
  }

  @override
  void fixedUpdate(double fixedDt) {
    _sinceHit += fixedDt;
    _distance +=
        (10 + index) * fixedDt * ((_sinceHit - .35) / .8).clamp(0.0, 1.0);
    _place(node);
  }

  void _place(Node n) {
    // Three clockwise local routes plus an outer loop. Keep clear of
    // the stall, the island and the jumps in the middle of the streets.
    final outer = index == 2;
    final cx = outer
        ? 0.0
        : index < 2
        ? -53.0
        : 53.0;
    final cz = outer
        ? 0.0
        : index == 0
        ? 50.0
        : -50.0;
    const radius = 12.0;
    final w = (outer ? 106 : 53) - 5.8 - radius,
        h = (outer ? 100 : 50) - 5.8 - radius;
    final edges = [(w, h), (-w, h), (-w, -h), (w, -h)];
    const quarter = radius * math.pi / 2;
    var t = _distance % (4 * (quarter + w + h));
    for (var i = 0; i < 4; i++) {
      final (x, z) = edges[i];
      final a = i * math.pi / 2;
      final side = 2 * (i.isEven ? w : h);
      if (t < quarter + side) {
        final angle = a + math.min(quarter, t) / radius;
        final along = math.max(0.0, t - quarter);
        // A prescribed kinematic target would otherwise push a stopped
        // van all the way down the road. Pull right, then ease back in.
        final yieldTime = math.min(_sinceHit, 2.5 - _sinceHit).clamp(0.0, .72);
        final offset = 1.37 * (1 - math.cos(math.pi * yieldTime / .72));
        final px =
            cx +
            x +
            math.cos(angle) * (radius - offset) -
            math.sin(angle) * along;
        final pz =
            cz +
            z +
            math.sin(angle) * (radius - offset) +
            math.cos(angle) * along;
        double rise = 0;
        if (px.abs() > 97) {
          for (final bump in [-17, 66, 71]) {
            rise = math.max(rise, .16 - .08 * (pz - bump).abs());
          }
        }
        n
          ..position = Vector3(px, rise, pz)
          ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), math.pi - angle);
        return;
      }
      t -= quarter + side;
    }
  }
}
