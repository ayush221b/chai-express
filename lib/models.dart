import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import 'physics.dart';

// Stylized preset from flutter_scene-looks. A warm key picks out the brass.
void lightRooftop(Scene scene) {
  scene.environmentSettings = EnvironmentSettings(
    toneMapping: ToneMappingMode.aces,
    colorGradingEnabled: true,
    saturation: 1.25,
    contrast: 1.1,
    brightness: 1.05,
    temperature: .1,
    bloomEnabled: true,
    bloomThreshold: .9,
    bloomIntensity: .28,
    bloomScatter: .8,
    vignetteEnabled: true,
    vignetteIntensity: .2,
  );
  scene.directionalLight = DirectionalLight(
    direction: Vector3(.65, -1, -.58),
    color: Vector3(1, .8, .64),
    intensity: 3.2,
    castsShadow: true,
    shadowCascadeCount: 1,
    shadowMaxDistance: 32,
    shadowStrength: .58,
  );
  scene.antiAliasingMode = AntiAliasingMode.fxaa;
}

PhysicallyBasedMaterial _finish(
  int color, {
  double metal = 0,
  double rough = .55,
  double light = 0,
}) {
  final rgb = Color(0xff000000 | color);
  return PhysicallyBasedMaterial()
    ..baseColorFactor = rgb.toLinearRgba()
    ..emissiveFactor = rgb.toLinearRgba() * light
    ..roughnessFactor = rough
    ..metallicFactor = metal;
}

Node _piece(
  Node group,
  Geometry geometry,
  PhysicallyBasedMaterial material, {
  double x = 0,
  double y = 0,
  double z = 0,
  double tilt = 0,
}) {
  final n = Node(mesh: Mesh(geometry, material))
    ..position = Vector3(x, y, z)
    ..rotation = Quaternion.axisAngle(Vector3(0, 0, 1), tilt);
  group.add(n);
  return n;
}

CylinderGeometry _circle(double r, double h, {double? base, int sides = 32}) =>
    CylinderGeometry(
      topRadius: r,
      bottomRadius: base ?? r,
      height: h,
      radialSegments: sides,
    );
TorusGeometry _ring(double r, double thickness) =>
    TorusGeometry(radius: r, tubeRadius: thickness, tubularSegments: 8);

/// Rotate a sequence of (radius, height) pairs around the vertical axis.
LatheGeometry _turn(List<double> profile) => LatheGeometry(
  [
    for (var i = 0; i < profile.length; i += 2)
      Vector2(profile[i], profile[i + 1]),
  ],
  segments: 32,
  capStart: true,
  capEnd: true,
);

class Models {
  final brass = _finish(0xe6a449, metal: .55, rough: .28);
  final darkBrass = _finish(0x885331, metal: .4);
  final cream = _finish(0xffe2a3, light: .18);
  final cord = _finish(0x63382e);
  final enamel = _finish(0x147471, rough: .31);
  late final Node _tea = _glass();

  Node glass() => _tea.clone();

  Node _glass() {
    final n = Node();
    final rim = _finish(0xbde7ed, metal: .34, rough: .14, light: .16);
    final tea = _finish(0xdb7028, rough: .29, light: .09);
    _piece(n, _turn([.34, -.5, .38, -.47, .39, -.4, .365, -.37]), rim);
    _piece(n, _turn([.36, -.4, .38, -.35, .445, .32, .45, .398]), tea);
    _piece(n, _circle(.45, .068, base: .443), cream, y: .392);
    _piece(n, _ring(.438, .032), rim, y: .462);
    _piece(n, _circle(.403, .018), _finish(0xb7541e), y: .442);
    _piece(n, _ring(.366, .013), cream, y: .454);
    _piece(n, _circle(.419, .17, base: .404), enamel, y: -.035);
    _piece(n, _ring(.417, .014), brass, y: .054);
    _piece(n, _ring(.404, .014), brass, y: -.127);
    // Small brass rosettes, with a bright bevel on the side of the tumbler.
    for (final x in [-.258, 0.0, .258]) {
      _piece(
        n,
        CuboidGeometry(Vector3.all(.085)),
        cream,
        x: x,
        y: -.035,
        z: x == 0 ? .415 : .326,
        tilt: math.pi / 4,
      );
    }
    _piece(
      n,
      SphereGeometry(segments: 10, rings: 6),
      cream,
      x: -.287,
      y: .211,
      z: .326,
      tilt: .093,
    ).scale = Vector3(
      .045,
      .205,
      .027,
    );
    return n;
  }

  Node table() {
    final n = Node();
    final wood = _finish(0x88402b);
    final honey = _finish(0xbc6a37);
    final board = RoundedBoxGeometry(
      Vector3(4.1, .235, .414),
      radius: .033,
      segments: 2,
    );
    for (var i = 0; i < 6; i++) {
      _piece(
        n,
        board,
        i.isEven ? honey : _finish(0xa95b35),
        y: -.118,
        z: (i - 2.5) * .417,
      );
    }
    _piece(
      n,
      RoundedBoxGeometry(Vector3(3.9, .27, 2.31), radius: .05, segments: 2),
      wood,
      y: -.37,
    );
    _piece(
      n,
      RoundedBoxGeometry(Vector3(3.93, .056, 2.33), radius: .02, segments: 2),
      brass,
      y: -.31,
    );
    _piece(n, _circle(.65, .018), darkBrass, y: .009);
    _piece(n, _circle(.6, .014), enamel, y: .023);
    _piece(n, _ring(.54, .018), brass, y: .031);
    final leg = _turn([
      .125,
      -2.4,
      .175,
      -1.96,
      .12,
      -1.64,
      .18,
      -.96,
      .22,
      -.83,
      .15,
      -.73,
      .21,
      -.67,
      .21,
      -.49,
    ]);
    for (final x in [-1.59, 1.59]) {
      for (final z in [-.84, .84]) {
        _piece(n, leg, wood, x: x, z: z);
        _piece(n, _circle(.195, .08), brass, x: x, z: z, y: -.92);
      }
    }
    final studs = InstancedMesh(
      geometry: CuboidGeometry(Vector3.all(.082)),
      material: brass,
    );
    for (var i = -6; i <= 6; i++) {
      studs.addInstance(
        Matrix4.translation(Vector3(.27 * i, -.415, 1.151))
          ..rotateZ(math.pi / 4),
      );
    }
    n.addComponent(InstancedMeshComponent(studs));
    return n;
  }

  Node planter(int side, double x) {
    final n = Node()..position = Vector3(side * x, -1.95, -1.5);
    _piece(
      n,
      _turn([.35, 0, .4, .1, .55, .78, .59, .81, .59, .93, .54, .95]),
      _finish(0xa34535),
    );
    _piece(n, _ring(.57, .035), brass, y: .78);
    _piece(n, _circle(.49, .02), cord, y: .957);
    final leaves = InstancedMesh(
      geometry: SphereGeometry(radius: 1, segments: 10, rings: 6),
      material: _finish(0xffffff),
    );
    final rng = math.Random(side + 7);
    for (var i = 0; i < 26; i++) {
      final theta = 2.4 * i;
      final spread = .25 + .68 * rng.nextDouble();
      final h = .56 + .66 * rng.nextDouble();
      final matrix = Matrix4.translation(Vector3(0, .93, 0))
        ..rotateY(theta)
        ..rotateZ(spread)
        ..translateByDouble(0, h * .77, 0, 1)
        ..scaleByDouble(.18, h, .073, 1);
      leaves.addInstance(
        matrix,
        color: Color(i.isEven ? 0xff3a9576 : 0xff205653).toLinearRgba(),
      );
    }
    n.addComponent(InstancedMeshComponent(leaves));
    return n;
  }
}

class Sling {
  Sling(Models m) {
    _piece(
      tray,
      _turn([
        .33,
        -.185,
        .4,
        -.14,
        .72,
        -.08,
        .785,
        .006,
        .785,
        .065,
        .72,
        .078,
      ]),
      m.brass,
    );
    _piece(tray, _ring(.75, .034), m.cream, y: .068);
    _piece(tray, _circle(.65, .024), m.enamel, y: .077);
    _piece(tray, _ring(.58, .026), m.darkBrass, y: -.103);
    cargo = m.glass()..position = Vector3(0, .09 + .5, 0);
    tray.add(cargo);
    for (final side in [-1, 1]) {
      _piece(
        tray,
        _circle(.019, 1.64, sides: 8),
        m.cord,
        x: side * .38,
        y: .786,
        z: -.27,
        tilt: side * .43,
      );
      _piece(
        tray,
        _circle(.017, 1.64, sides: 8),
        m.brass,
        x: side * .38,
        y: .786,
        z: -.24,
        tilt: side * .43,
      );
    }
    _piece(tray, _circle(.086, .19), m.brass, y: 1.55, z: -.25);
    _piece(
      rope,
      _circle(.039, Pendulum.length, sides: 10),
      m.cord,
      y: Pendulum.length / 2,
    );
    tray.add(rope);
    swivel.add(tray);
    pendulum.bob.add(swivel);
  }

  final pendulum = Pendulum();
  final swivel = Node();
  final tray = Node();
  final rope = Node()..position = Vector3(0, 1.57, -.25);
  late final Node cargo;

  // The tray hangs level below a swivel at the end of the swinging rope.
  void sync(double lift, bool loaded) {
    final swing = pendulum.bob.rotation;
    swivel.rotation = swing.inverted();
    tray.position = Vector3(0, lift - 1.57, .25);
    rope.rotation = swing;
    cargo.visible = loaded;
  }
}
