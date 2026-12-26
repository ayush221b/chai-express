import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart' show CustomPainter;

import 'framing.dart';

/// The distant layers move much less than the rooftop as the camera climbs.
class Dubai extends CustomPainter {
  Dubai(this.night, this.climb);
  final double night, climb;

  @override
  bool shouldRepaint(Dubai old) => night != old.night || climb != old.climb;

  Color mix(int dusk, int dark) => Color.lerp(Color(dusk), Color(dark), night)!;

  @override
  void paint(Canvas c, Size size) {
    // Keep the skyline proportions in a common 800-unit-high coordinate space.
    c.scale(size.height / 800);
    final w = size.aspectRatio * 800;
    final sky = Rect.fromLTWH(0, 0, w, 800);
    c.drawRect(
      sky,
      Paint()
        ..shader = Gradient.linear(
          Offset.zero,
          const Offset(0, 650),
          [
            mix(0xff252941, 0xff050f25),
            mix(0xff775277, 0xff112954),
            mix(0xffed8477, 0xff274775),
            mix(0xffffbc7b, 0xff596a94),
            mix(0xffffd695, 0xffaf7e89),
          ],
          [0, .29, .59, .8, 1],
        ),
    );
    final rand = math.Random(91);
    for (var i = 0; i < w * .17; i++) {
      final p = Offset(rand.nextDouble() * w, rand.nextDouble() * 475);
      final r = .35 + rand.nextDouble() * 1.05;
      final paint = Paint()
        ..color = Color.fromRGBO(
          255,
          244,
          210,
          (.27 + .6 * night) * rand.nextDouble(),
        );
      c.drawCircle(p, r, paint);
      if (i % 11 == 0) {
        c.drawLine(p.translate(-3, 0), p.translate(3, 0), paint);
        c.drawLine(p.translate(0, -4), p.translate(0, 4), paint);
      }
    }
    final moon = Offset(w * .812, 255 - 28 * night + math.min(climb, 12.0) * 6);
    final radius = math.min(47.0, w * .071);
    _light(c, moon, radius * 3.7, const Color(0x4effd994));
    _light(c, moon, radius * 1.32, const Color(0x96fff2b0));
    c.drawCircle(moon, radius, Paint()..color = const Color(0xffffefbf));
    for (final (x, y, r) in [
      (-.45, -.35, .17),
      (-.32, -.07, .09),
      (.24, .44, .22),
      (.57, .18, .1),
      (-.15, .6, .08),
    ]) {
      c.drawCircle(
        moon.translate(x * radius, y * radius),
        r * radius,
        Paint()..color = const Color(0x16c78e71),
      );
    }
    for (var i = 0; i < 17; i++) {
      final pos = Offset(
        rand.nextDouble() * w,
        290 + rand.nextDouble() * 232 + climb * 3,
      );
      final len = 30 + rand.nextDouble() * 165;
      final cloud = Path()
        ..moveTo(pos.dx - len, pos.dy)
        ..quadraticBezierTo(pos.dx, pos.dy - 13, pos.dx + len, pos.dy)
        ..quadraticBezierTo(pos.dx, pos.dy + 5, pos.dx - len, pos.dy);
      c.drawPath(cloud, Paint()..color = mix(0x23ffdbc2, 0x1174bbde));
    }
    for (var layer = 0; layer < 3; layer++) {
      final distance = math.min(climb, 12.0) * (3 + layer * 2);
      final shade = [
        mix(0xffb76771, 0xff29426b),
        mix(0xff774765, 0xff1c3055),
        mix(0xff3c304f, 0xff0d213f),
      ][layer];
      var x = -40.0;
      while (x < w) {
        final b = 25 + rand.nextDouble() * (41 + layer * 14);
        final edge = ((x - w * .5).abs() / (w * .5)).clamp(0, 1);
        final y =
            493 + 52 * layer + distance - rand.nextDouble() * (83 + edge * 160);
        _building(c, math.Random(rand.nextInt(100000)), x, y, b, shade, layer);
        x += b + rand.nextDouble() * 10;
      }
      if (layer == 1) _spire(c, w * .198, math.min(climb, 12.0) * 4);
    }
    final frame = Framing(climb, size.aspectRatio);
    final unit = 800 / frame.height;
    final wall = 800 * frame.project(-1.95, -1.5) - unit * 1.82;

    if (wall < 800) {
      c.save();
      c.translate(0, wall);
      c.scale(1, unit / 92);
      _wall(c, w, 0);
      c.restore();
      _shadows(c, w, frame);
    }
    _festoon(c, w, math.min(climb * 4, 26.0));
  }

  void _light(Canvas c, Offset p, double radius, Color color) {
    c.drawCircle(
      p,
      radius,
      Paint()..shader = Gradient.radial(p, radius, [color, color.withAlpha(0)]),
    );
  }

  void _building(
    Canvas c,
    math.Random rng,
    double x,
    double y,
    double b,
    Color color,
    int layer,
  ) {
    final front = Paint()..color = color;
    final side = Paint()
      ..color = Color.alphaBlend(const Color(0x30101a38), color);
    final light = Paint();
    void block(double left, double top, double width, Paint p) =>
        c.drawRect(Rect.fromLTWH(left, top, width, 805 - top), p);
    final roof = rng.nextInt(4);
    if (roof == 1 || roof == 3) {
      block(x + b * .14, y - 14, b * .71, front);
      block(x + b * .38, y - 24, b * .35, front);
      block(x + b * .58, y - 44, 2, side);
    }
    if (roof == 2) {
      c.drawPath(
        Path()
          ..moveTo(x, y + 2)
          ..lineTo(x + b, y - 34)
          ..lineTo(x + b, y + 2)
          ..close(),
        front,
      );
    }
    block(x, y, b, front);
    block(x + b * .73, y, b * .27, side);
    if (layer == 0) return;
    final rows = <Rect>[];
    final spacing = layer == 1 ? 8.0 : 11.0;
    final columns = (b / spacing).floor();
    for (var j = y + 6; j < 800; j += spacing) {
      for (var i = 0; i < columns; i++) {
        if (rng.nextDouble() < .68) continue;
        rows.add(
          Rect.fromLTWH(
            x + 3 + i * b / columns,
            j,
            spacing * .49,
            layer == 1 ? 2 : 3.5,
          ),
        );
      }
    }
    for (var i = 0; i < rows.length; i++) {
      light.color =
          (i % 5 == 0 ? const Color(0xff8ed9dd) : const Color(0xffffcd79))
              .withValues(alpha: (layer == 1 ? .31 : .65) + .15 * night);
      c.drawRect(rows[i], light);
    }
  }

  void _spire(Canvas c, double x, double offset) {
    final shadow = Paint()..color = mix(0xff483153, 0xff122342);
    final face = Paint()..color = mix(0xff724362, 0xff253b62);
    final gold = Paint()..color = mix(0xfffaad70, 0xffffda90);
    c.save();
    c.translate(x, offset);
    c.drawRect(const Rect.fromLTWH(-1.2, 168, 2.4, 190), shadow);
    _light(c, const Offset(0, 168), 8, const Color(0x99ff6347));
    c.drawCircle(
      const Offset(0, 168),
      1.9,
      Paint()..color = const Color(0xffff785b),
    );
    for (var i = 0; i < 14; i++) {
      final y = 213.0 + i * 28;
      final b = 3.0 + i * 3.45;
      final dx = i.isEven ? 0.0 : 3.0;
      c.drawRect(Rect.fromLTWH(-b + dx, y, 2 * b, 625 - y), shadow);
      c.drawRect(Rect.fromLTWH(-b + dx, y, b * .74, 625 - y), face);
      c.drawRect(Rect.fromLTWH(-b + dx, y, b * .58, 1.55), gold);
      for (var k = 0; k < 4; k++) {
        c.drawRect(
          Rect.fromLTWH(
            -b + dx + 1,
            y + 5 + 6 * k,
            b * (k.isEven ? .56 : 1.25),
            1,
          ),
          gold..color = gold.color.withAlpha(128),
        );
      }
      gold.color = const Color(0xffffd399);
    }
    c.drawRect(const Rect.fromLTWH(-1, 248, 2, 350), gold);
    c.restore();
  }

  void _shadows(Canvas c, double w, Framing frame) {
    final scale = 800 / frame.height;
    void shade(double x, double y, double z, double spread) {
      c.save();
      c.translate(w * .5 + x * scale, 800 * frame.project(y, z));
      c.scale(scale * spread, scale * spread * .21);
      _light(c, Offset.zero, 1, const Color(0xc3111027));
      c.restore();
    }

    for (final s in [-1, 1]) {
      shade(4.76 * s, -1.95, -1.5, 1.02);
      shade(1.59 * s, -2.4, .84, .54);
      shade(1.59 * s, -2.4, -.84, .54);
    }
    shade(0, -2.4, 0, 2.54);
  }

  void _wall(Canvas c, double w, double y) {
    final paint = Paint();
    void strip(double dy, double h, int color) =>
        c.drawRect(Rect.fromLTWH(0, y + dy, w, h), paint..color = Color(color));
    strip(0, 215, 0xff36233d);
    strip(0, 7, 0xffef9563);
    strip(7, 11, 0xff9f5150);
    strip(18, 6, 0xff502a44);
    strip(24, 72, 0xff6a384b);
    for (double x = 0; x < w + 86; x += 86) {
      c.save();
      c.translate(x, 60 + y);
      c.rotate(math.pi / 4);
      c.drawRect(
        const Rect.fromLTWH(-18, -18, 36, 36),
        paint..color = const Color(0xff904854),
      );
      c.drawRect(
        const Rect.fromLTWH(-14, -14, 28, 28),
        paint..color = const Color(0xff4a2a41),
      );
      c.restore();
    }
    strip(96, 7, 0xff49293c);
    strip(103, 900, 0xff452b45);
    for (double x = -w; x < 2 * w; x += 140) {
      c.drawLine(
        Offset(x, y + 103),
        Offset((x - w * .5) * 1.8 + w * .5, y + 260),
        paint
          ..strokeWidth = 2
          ..color = const Color(0xff342139),
      );
    }
    strip(141, 2, 0xff342139);
    strip(203, 3, 0xff342139);
  }

  void _festoon(Canvas c, double w, double dy) {
    for (final left in [true, false]) {
      c.save();
      if (!left) {
        c.translate(w, 0);
        c.scale(-1, 1);
      }
      final length = math.min(w * .35, 550.0);
      final p = Paint()
        ..color = const Color(0xff2c2033)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      double sag(double t) => 82 + dy + 255 * t - 390 * t * t;
      final path = Path()..moveTo(0, sag(0));
      for (var i = 1; i <= 60; i++) {
        path.lineTo(i / 60 * length, sag(i / 60));
      }
      c.drawPath(path, p);
      final count = (length / 58).round();
      for (var i = 0; i < count; i++) {
        final t = (i + .4) / count;
        final pos = Offset(length * t, sag(t));
        final bulb = pos.translate(0, 15 + i % 3 * 4);
        c.drawLine(pos, bulb, p);
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: bulb.translate(0, -6), width: 8, height: 9),
            const Radius.circular(2),
          ),
          Paint()..color = const Color(0xff483040),
        );
        _light(c, bulb, 26, const Color(0x79ff9b38));
        _light(c, bulb, 12, const Color(0xd5ffbd4e));
        c.drawOval(
          Rect.fromCenter(center: bulb, width: 10, height: 13),
          Paint()..color = const Color(0xffffefaf),
        );
      }
      c.restore();
    }
  }
}

/// Trails point downwind and lengthen as the lateral force grows.
class Gust extends CustomPainter {
  Gust(this.wind) : super(repaint: wind);
  final ValueListenable<double> wind;
  @override
  bool shouldRepaint(Gust old) => old.wind != wind;
  @override
  void paint(Canvas c, Size size) {
    if (wind.value.abs() < .06) return;
    final unit = math.min(size.width / 760, size.height / 800);
    final strength = math.min(wind.value.abs(), 1.6);
    c.translate(size.width * .5, size.height * .4);
    c.scale(unit * wind.value.sign, unit);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    for (final (x, y, width) in [
      (-185.0, 6.0, 77.0),
      (169.0, 36.0, 66.0),
      (-217.0, -12.0, 54.0),
      (187.0, 22.0, 88.0),
    ]) {
      final end = Offset(x + strength * 36, y);
      final start = end.translate(-width * strength, 0);
      final color = const Color(0xffffefc3)
          .withValues(alpha: math.min(.72, strength));
      stroke.shader = Gradient.linear(start, end, [color.withAlpha(0), color]);
      c.drawPath(
        Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(x, y + 5, end.dx, end.dy),
        stroke,
      );
    }
  }
}
