import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import 'vehicle.dart';

// Stylized preset from flutter_scene-looks. A warm key picks out the brass.
void lightStreets(Scene scene) {
  scene.environmentSettings = EnvironmentSettings(
    toneMapping: ToneMappingMode.aces,
    colorGradingEnabled: true,
    saturation: 1.12,
    contrast: 1.02,
    exposure: .82,
    brightness: .96,
    temperature: 0,
    bloomEnabled: true,
    bloomThreshold: .9,
    bloomIntensity: .15,
    bloomScatter: .8,
    vignetteEnabled: true,
    vignetteIntensity: .2,
  );
  scene.directionalLight = DirectionalLight(
    direction: Vector3(.65, -1, -.58),
    color: Vector3(.57, .72, 1),
    intensity: 1.29,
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

CylinderGeometry _circle(double r, double h, {double? base, int sides = 16}) =>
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
  segments: 16,
  capStart: true,
  capEnd: true,
);

class Models {
  final brass = _finish(0xe6a449, metal: .55, rough: .28);
  final darkBrass = _finish(0x885331, metal: .4);
  final cream = _finish(0xffe2a3, light: .6);
  final cord = _finish(0x63382e);
  final enamel = _finish(0x028b96, rough: .31, light: .22);
  late final Node _tea = _glass();

  Node glass() => _tea.clone()..scale = Vector3(.52, .62, .52);

  Node _glass() {
    final n = Node();
    final rim = _finish(0xbde7ed, metal: .34, rough: .14, light: .16);
    final tea = _finish(0xff8527, rough: .29, light: .38);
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

  final paint = _finish(0xff7119, rough: .31, light: .32);
  final ivory = _finish(0xffeac0, light: .22);
  final black = _finish(0x171726);
  final window = _finish(0x193853, metal: .4, light: .15);
  final beam = _finish(0xffedac, light: 6);
  final rear = _finish(0xff2a14, light: 2);
  final brake = _finish(0xff1c0a, light: 2);
  final tail = PointLight(
    color: Vector3(1, .045, .012),
    range: 4,
    intensity: 3,
  );
  final wheels = <Node>[];
  double _roll = 0;

  Node block(
    Node group,
    PhysicallyBasedMaterial material,
    double x,
    double y,
    double z,
    double w,
    double h,
    double d, {
    double radius = 0,
  }) => _piece(
    group,
    radius == 0
        ? CuboidGeometry(Vector3(w, h, d))
        : RoundedBoxGeometry(Vector3(w, h, d), radius: radius, segments: 3),
    material,
    x: x,
    y: y,
    z: z,
  );

  Node van() {
    final n = Node();
    block(n, paint, 0, 0, 0, 2.14, .52, 3.74, radius: .09);
    block(n, enamel, 0, -.14, 0, 2.16, .17, 3.77, radius: .04);
    block(n, ivory, 0, -.22, 1.91, 2.16, .14, .14, radius: .04);
    block(n, black, 0, .008, 1.88, .62, .21, .06);
    block(n, cream, 0, .01, 1.92, .47, .13, .03);
    for (var i = -2; i <= 2; i++) {
      block(n, black, i * .07, .01, 1.938, .033, i.isEven ? .078 : .048, .01);
    }
    // Sun visor, two-tone cab and inset back window.
    block(n, paint, 0, .55, -1.04, 2.09, .79, 1.69, radius: .1);
    block(n, window, 0, 1.19, -.96, 1.96, .8, 1.4, radius: .15);
    block(n, ivory, 0, 1.62, -.98, 2.14, .22, 1.72, radius: .1);
    block(n, enamel, 0, 1.47, -1.72, 2.16, .083, .39, radius: .03);
    block(n, paint, 0, 1.14, -.265, 2.03, .8, .12, radius: .05);
    block(n, window, 0, 1.17, -.185, 1.5, .48, .07, radius: .03);
    block(n, black, 0, .37, -1.898, 1.02, .37, .045);
    for (final y in [.26, .37, .48]) {
      block(n, brass, 0, y, -1.931, .92, .036, .02);
    }
    // A lit enamel cup on the rear window.
    _piece(n, _circle(.144, .2, base: .103), cream, y: 1.15, z: -.13);
    _piece(n, _ring(.069, .02), cream, x: .14, y: 1.16, z: -.113).rotation =
        Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2);
    block(n, brass, 0, 1.024, -.115, .37, .036, .1);
    for (var i = 0; i < 7; i++) {
      block(
        n,
        i.isEven ? enamel : ivory,
        (i - 3) * .29,
        1.476,
        -.12,
        .29,
        .164,
        .15,
        radius: .028,
      );
    }
    // Flat brass tray, including the short physical rear lip.
    block(n, darkBrass, 0, .257, .85, 2.09, .028, 1.99);
    block(n, brass, 0, .305, 1.83, 2.14, .09, .08, radius: .02);
    for (final side in [-1.0, 1.0]) {
      for (final z in [-1.55, -.35]) {
        block(n, ivory, side * .964, 1.17, z, .085, .72, .108);
      }
      block(n, black, side * 1.14, 1, -1.51, .24, .09, .09);
      block(n, enamel, side * 1.24, 1.08, -1.51, .14, .28, .17, radius: .06);
      block(n, beam, side * .782, .405, -1.88, .38, .24, .1, radius: .043);
      block(n, black, side * .79, .006, 1.87, .41, .28, .062, radius: .03);
      block(n, brake, side * .79, .028, 1.918, .328, .147, .044, radius: .02);
      block(n, cream, side * .79, -.075, 1.918, .305, .037, .045);
      n.add(
        Node()
          ..position = Vector3(.78 * side, .41, -1.96)
          ..addComponent(
            SpotLightComponent(
              SpotLight(
                color: Vector3(1, .86, .53),
                intensity: 660,
                range: 25,
                falloffExponent: 1.48,
                direction: Vector3(side * .06, -.16, -1),
                innerConeAngle: .15,
                outerConeAngle: .43,
              ),
            ),
          ),
      );
    }
    n.add(
      Node()
        ..position = Vector3(0, -.32, 2.64)
        ..addComponent(PointLightComponent(tail)),
    );
    for (final _ in Van.hubs) {
      final wheel = Node();
      n.add(wheel);
      wheels.add(wheel);
      _piece(wheel, _circle(.37, .26), black, tilt: math.pi / 2);
      _piece(wheel, _circle(.235, .27), ivory, tilt: math.pi / 2);
      _piece(wheel, _circle(.145, .28), enamel, tilt: math.pi / 2);
      block(wheel, brass, 0, .085, 0, .29, .09, .07);
    }
    return n;
  }

  void drive(Van van, double dt) {
    _roll = (_roll - van.speed * dt / .37) % (2 * math.pi);
    for (final (i, wheel) in wheels.indexed) {
      wheel
        ..position =
            Van.hubs[i] + Vector3(i.isEven ? -.07 : .07, .37 - van.travel[i], 0)
        ..rotation = Quaternion.euler(i < 2 ? van.steer * .46 : 0, _roll, 0);
    }
    final braking =
        van.buttons.contains(Control.brake) ||
        van.buttons.contains(Control.reverse);
    tail.intensity = braking ? 9 : 1.4;
    brake.emissiveFactor = Vector4(braking ? 12 : 2, .025, .008, 1);
  }

  Node taxi(int color) {
    final n = Node(), coat = _finish(color, light: .28);
    block(n, coat, 0, .625, 0, 1.98, .73, 4, radius: .19);
    block(n, window, 0, 1.065, .1, 1.75, .78, 2.42, radius: .24);
    block(n, coat, 0, 1.41, .1, 1.73, .15, 2.22, radius: .065);
    block(n, cream, 0, 1.59, .1, .64, .23, .36, radius: .07);
    for (final side in [-1.0, 1.0]) {
      block(n, beam, .65 * side, .73, -1.974, .52, .19, .085);
      block(n, rear, .65 * side, .73, 1.976, .52, .19, .085);
      for (final z in [-1.22, 1.22]) {
        _piece(
          n,
          _circle(.36, .22),
          black,
          x: .94 * side,
          y: .36,
          z: z,
          tilt: math.pi / 2,
        );
        _piece(
          n,
          _circle(.21, .24),
          brass,
          x: .94 * side,
          y: .36,
          z: z,
          tilt: math.pi / 2,
        );
      }
    }
    return n;
  }

  Node boat() {
    final n = Node();
    block(n, enamel, 0, 0, 0, 7.5, 1.15, 2.95, radius: .47);
    block(n, ivory, 0, .57, 0, 7.3, .11, 2.85);
    for (final x in [-2.0, 2.0]) {
      for (final z in [-1.0, 1.0]) {
        block(n, cord, x, 1.49, z, .15, 1.95, .15);
        block(n, beam, x, 2.22, z, .3, .32, .3);
      }
    }
    block(n, paint, 0, 2.49, 0, 5.75, .22, 2.9);
    return n;
  }
}
