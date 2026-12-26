import 'dart:math' as math;

enum Phase { ready, playing, over }

/// Heights are measured from the tabletop in units of one glass.
class Reading {
  const Reading(this.x, this.y, this.up, this.speed, this.spin, {this.z = 0});

  final double x, y, z, up, speed, spin;
  bool get still => speed < .105 && spin < .17;
  bool get upright => up > .97;
}

class _Track {
  double quiet = 0;
  int level = 0;
}

/// Only a continuous, settled chain back to the table can earn a point.
class Round {
  static const halfTable = 2.05;
  static const halfDepth = 1.25;
  static const radius = .46;
  static const settleSeconds = .38;
  Phase phase = Phase.ready;
  int score = 0;
  int lives = 3;
  int stack = 0;
  double pile = 0;
  double elapsed = 0;
  double _reload = 0;
  final _tracks = <int, _Track>{};
  int _nextId = 0;

  bool get loaded => phase != Phase.over && _reload <= 0;
  double get night => math.min(1, score / 7);

  // The prevailing direction veers while two gusts beat against each other.
  static ({double x, double z}) windAt(int levels, double time) {
    final strength =
        math.min(2.4, .105 * levels + .012 * levels * levels) *
        (.74 * math.sin(time * 1.53) + .26 * math.sin(time * 3.14));
    final bearing = .94 * math.sin(.63 * time);
    return (x: strength * math.cos(bearing), z: strength * math.sin(bearing));
  }

  ({double x, double z}) get wind => windAt(stack, elapsed);

  int? drop() {
    if (!loaded) return null;
    phase = Phase.playing;
    _reload = 1.16;
    final id = _nextId++;
    _tracks[id] = _Track();
    return id;
  }

  /// Returns the bodies to remove. A single spill may cost several lives.
  List<int> update(double dt, Map<int, Reading> bodies) {
    if (phase == Phase.over) return const [];
    elapsed += dt;
    _reload -= dt;
    final fallen = <int>[];
    final resting = <int>[];
    for (final id in _tracks.keys) {
      final sample = bodies[id];
      if (sample == null) continue;
      final track = _tracks[id]!;
      if (sample.y < -1.6) {
        fallen.add(id);
        lives = math.max(0, lives - 1);
        continue;
      }
      track.quiet = sample.still ? track.quiet + dt : 0;
      track.level = 0;
      if (track.quiet >= settleSeconds) resting.add(id);
    }
    for (final id in fallen) {
      _tracks.remove(id);
    }

    resting.sort((a, b) => bodies[a]!.y.compareTo(bodies[b]!.y));
    stack = 0;
    pile = 0;
    for (final id in resting) {
      final p = bodies[id]!;
      pile = math.max(pile, p.y + .5);
      if (!p.upright) continue;
      var level =
          (p.y - .5).abs() < .08 &&
              p.x.abs() <= halfTable + radius &&
              p.z.abs() <= halfDepth + radius
          ? 1
          : 0;
      for (final lower in resting) {
        final q = bodies[lower]!;
        if (q.y >= p.y) break;
        final base = _tracks[lower]!.level;
        final dx = p.x - q.x, dz = p.z - q.z;
        if (base > 0 &&
            (p.y - q.y - 1).abs() < .1 &&
            dx * dx + dz * dz < 4 * radius * radius) {
          level = math.max(level, base + 1);
        }
      }
      _tracks[id]!.level = level;
      stack = math.max(stack, level);
    }
    score = math.max(score, stack);
    if (lives == 0) phase = Phase.over;
    return fallen;
  }
}

/// Merge simultaneous manifold points and suppress contact chatter per pair.
class Impacts {
  final _last = <(int, int), double>{};

  double volume(int a, int b, double now, double impulse) {
    final pair = a < b ? (a, b) : (b, a);
    if (impulse < .065 || now - (_last[pair] ?? -1) < .15) return 0;
    _last.removeWhere((_, t) => now - t >= .15);
    _last[pair] = now;
    return math.min(.95, .1 + .23 * math.sqrt(impulse));
  }
}
