import 'dart:math' as math;

/// Orthographic framing keeps a vertical drop aligned with its target.
class Framing {
  Framing(double lift, double aspect) {
    final zoom = math.min(6.8, lift * .88);
    height = math.max(10.38 + zoom, 7.7 / aspect);
    aim = 2.46 + lift - zoom * .43;
  }

  static const distance = 19.0;
  static const elevation = 6.5;
  static const yaw = .39;
  static final pitch = math.atan(elevation / distance);
  late final double height, aim;

  double project(double y, double z, {double x = 0}) {
    final depth = x * math.sin(yaw) + z * math.cos(yaw);
    return .5 +
        ((aim - y) * math.cos(pitch) + depth * math.sin(pitch)) / height;
  }
}
