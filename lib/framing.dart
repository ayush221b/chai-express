import 'dart:math' as math;

/// Unit-height orthographic frame shared by the camera and rooftop backdrop.
class Framing {
  Framing(double lift, double aspect) {
    final zoom = math.min(6.5, lift * .84);
    height = math.max(8.65 + zoom, 7.65 / aspect);
    aim = 2.28 + lift - zoom * .45;
  }

  static const distance = 19.0;
  static const elevation = 3.4;
  late final double height, aim;

  double project(double y, double z) {
    const x = distance, e = elevation;
    return .5 + ((aim - y) * x + z * e) / math.sqrt(x * x + e * e) / height;
  }
}
