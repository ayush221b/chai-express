import 'dart:ui' show PointerDeviceKind;
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game.dart';
import 'orders.dart';
import 'vehicle.dart';

const gold = Color(0xffffc052);
const ink = Color(0xff0d172b);
const _panel = Color(0xe6101c31);
const _mint = Color(0xff5ef3d3);
const _white = Color(0xfffff9ee);
const _digits = TextStyle(
  color: _white,
  fontSize: 21,
  fontWeight: FontWeight.w800,
  fontFeatures: [FontFeature.tabularFigures()],
);

String clock(double seconds) {
  final t = seconds.ceil();
  return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
}

class Hud extends StatefulWidget {
  const Hud(this.game, {super.key});
  final Game game;
  @override
  State<Hud> createState() => _HudState();
}

class _HudState extends State<Hud> {
  bool touch = false;

  @override
  Widget build(BuildContext context) {
    final g = widget.game, r = g.run;
    final size = MediaQuery.sizeOf(context);
    final narrow = size.width < 730;
    final compact = size.height < 520;
    final pad = narrow ? 8.0 : 22.0;
    final controls =
        touch ||
        (Theme.of(context).platform == TargetPlatform.android ||
            Theme.of(context).platform == TargetPlatform.iOS);
    final alert = r.hot < 10 && r.loaded;
    final accent = r.loaded ? _mint : gold;
    final message = switch (g.message) {
      Event.delivered => '+${r.points}    Delivered  ·  ${r.bonus} speed bonus',
      Event.spilled => 'Tray empty   ·   Back to the stall',
      Event.cold => 'Chai went cold   ·   Back to the stall',
      Event.loaded => 'Six fresh glasses',
      _ => '',
    };
    final guide = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: g.direction,
          child: Icon(Icons.navigation_rounded, color: accent, size: 32),
        ),
        const SizedBox(width: 9),
        Text(r.target.name, style: _digits.copyWith(fontSize: 18)),
        const SizedBox(width: 12),
        Text(
          '${g.distance} m',
          style: _digits.copyWith(color: accent, fontSize: 17),
        ),
      ],
    );
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) {
        if (!touch && e.kind == PointerDeviceKind.touch) {
          setState(() => touch = true);
        }
      },
      child: Stack(
        children: [
          Positioned(
            top: 0,
            right: 0,
            left: 0,
            child: ColoredBox(
              color: _panel,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: pad, vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              if (!narrow) ...[
                                Text(
                                  'Chai Express',
                                  style: _digits.copyWith(
                                    fontSize: 23,
                                    color: gold,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 28),
                              ],
                              const Icon(
                                Icons.timer_outlined,
                                color: gold,
                                size: 23,
                              ),
                              const SizedBox(width: 6),
                              Text(clock(r.remaining), style: _digits),
                              const SizedBox(width: 25),
                              Text('${r.score} pts', style: _digits),
                              const SizedBox(width: 17),
                              Text(
                                'Best ${g.best}',
                                style: _digits.copyWith(
                                  fontSize: 16,
                                  color: const Color(0xffbecce0),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: g.sound.muted ? 'Unmute' : 'Mute',
                      onPressed: g.toggleSound,
                      icon: Icon(
                        g.sound.muted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Reset van',
                      onPressed: r.over ? null : g.reset,
                      icon: const Icon(Icons.car_repair),
                    ),
                    IconButton(
                      tooltip: 'Restart run',
                      onPressed: g.restart,
                      icon: const Icon(Icons.restart_alt_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!r.over) ...[
            Positioned(
              top: compact ? 64 : 74,
              left: pad,
              right: pad,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: _plate(guide)),
                  const SizedBox(width: 6),
                  _plate(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_cafe_rounded,
                          color: gold,
                          size: 22,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${r.aboard.length}/6',
                          style: _digits.copyWith(fontSize: 18),
                        ),
                        if (r.loaded) ...[
                          const SizedBox(width: 11),
                          Icon(
                            Icons.local_fire_department_rounded,
                            color: alert ? Colors.redAccent : gold,
                            size: 23,
                          ),
                          Text(
                            '${r.hot.ceil()}s',
                            style: _digits.copyWith(
                              color: alert ? Colors.redAccent : _white,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!compact && !narrow && !controls)
              Positioned(
                left: pad,
                bottom: pad,
                child: CustomPaint(
                  size: const Size.square(142),
                  painter: _Map(g),
                ),
              ),
            if (!controls)
              Positioned(
                right: pad,
                bottom: pad,
                child: _plate(
                  Text(
                    '${(g.van.speed.abs() * 3.6).round()} km/h',
                    style: _digits.copyWith(fontStyle: FontStyle.italic),
                  ),
                ),
              ),
            if (!r.started && !controls)
              Positioned(
                left: pad,
                right: pad,
                bottom: compact || narrow ? 58 : pad,
                child: Center(
                  child: _plate(
                    Text(
                      narrow ? 'W or ↑ to drive' : 'WASD or arrows to drive    ·    Space to slide    ·    H to honk',
                      style: _digits.copyWith(fontSize: 15),
                    ),
                  ),
                ),
              ),
            if (g.flash > 0)
              Positioned(
                left: pad,
                right: pad,
                top: compact ? 118 : 145,
                child: Center(
                  child: Transform.scale(
                    scale:
                        1 +
                        .11 *
                            math.sin(
                              math.min(1.0, (2 - g.flash) * 4) * math.pi,
                            ),
                    child: _plate(
                      Text(message, style: _digits.copyWith(color: gold)),
                    ),
                  ),
                ),
              ),
            if (controls && !compact)
              Positioned(
                right: pad,
                bottom: pad + 78,
                child: IconButton.filled(
                  tooltip: 'Honk',
                  onPressed: g.horn,
                  style: IconButton.styleFrom(
                    backgroundColor: _panel,
                    foregroundColor: _white,
                  ),
                  icon: const Icon(Icons.campaign_rounded),
                ),
              ),
            if (controls)
              Positioned(
                bottom: pad,
                left: pad,
                right: pad,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _pedal(
                      Control.left,
                      Icons.arrow_back_rounded,
                      'Steer left',
                    ),
                    _pedal(
                      Control.right,
                      Icons.arrow_forward_rounded,
                      'Steer right',
                    ),
                    _pedal(Control.brake, Icons.tire_repair, 'Handbrake'),
                    _pedal(
                      Control.reverse,
                      Icons.arrow_downward_rounded,
                      'Reverse',
                    ),
                    _pedal(
                      Control.gas,
                      Icons.arrow_upward_rounded,
                      'Accelerate',
                    ),
                  ],
                ),
              ),
          ] else
            Positioned.fill(
              top: 50,
              child: ColoredBox(
                color: const Color(0x99071323),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Shift over',
                          style: _digits.copyWith(fontSize: 30),
                        ),
                        Text(
                          '${r.score} pts',
                          style: _digits.copyWith(fontSize: 59, color: gold),
                        ),
                        Text(
                          '${r.delivered} ${r.delivered == 1 ? 'glass' : 'glasses'} delivered   ·   Best ${g.best}',
                          style: _digits.copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: gold,
                            foregroundColor: ink,
                          ),
                          onPressed: g.restart,
                          icon: const Icon(Icons.restart_alt_rounded),
                          label: const Text('Play again'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _plate(Widget child) => DecoratedBox(
    decoration: BoxDecoration(
      color: _panel,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      child: FittedBox(fit: BoxFit.scaleDown, child: child),
    ),
  );

  Widget _pedal(Control control, IconData icon, String name) {
    final g = widget.game;
    final size = math.min(69.0, MediaQuery.sizeOf(context).width * .17);
    final pressed = g.van.buttons.contains(control);
    return Semantics(
      label: name,
      button: true,
      child: Listener(
        onPointerDown: (_) => g.press(control, true),
        onPointerUp: (_) => g.press(control, false),
        onPointerCancel: (_) => g.press(control, false),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: pressed ? gold : _panel,
          ),
          child: Icon(icon, size: 32, color: pressed ? ink : _white),
        ),
      ),
    );
  }
}

class _Map extends CustomPainter {
  _Map(Game g)
    : x = g.position.x,
      z = g.position.z,
      angle = g.chase.yaw,
      target = g.run.target;
  final double x, z, angle;
  final Stop target;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 266);
    final paint = Paint()..color = _panel;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-133, -133, 133, 133),
        const Radius.circular(16),
      ),
      paint,
    );
    paint.color = const Color(0xff186283);
    canvas.drawRect(const Rect.fromLTRB(-133, -64, 133, -30), paint);
    paint
      ..color = const Color(0xff8396ab)
      ..strokeWidth = 16;
    for (final side in [-1, 0, 1]) {
      canvas.drawLine(
        Offset(-113, side * 100.0),
        Offset(113, side * 100.0),
        paint,
      );
      canvas.drawLine(
        Offset(side * 106.0, -108),
        Offset(side * 106.0, 108),
        paint,
      );
    }
    canvas.drawCircle(Offset.zero, 6, paint..color = ink);
    canvas.drawCircle(Offset(stall.x, stall.z), 9, paint..color = gold);
    canvas.drawCircle(
      Offset(target.x, target.z),
      13,
      paint..color = target == stall ? gold : _mint,
    );
    canvas.translate(x, z);
    canvas.rotate(-angle);
    final arrow = Path()
      ..moveTo(0, -17)
      ..lineTo(13, 13)
      ..lineTo(0, 8)
      ..lineTo(-13, 13)
      ..close();
    canvas.drawPath(
      arrow,
      paint
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    canvas.drawPath(
      arrow,
      paint
        ..color = _white
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_Map old) =>
      old.x != x || old.z != z || old.angle != angle || old.target != target;
}
