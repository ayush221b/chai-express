import 'dart:math' as math;

typedef Stop = ({String name, double x, double z});

const stall = (name: 'Chai stall', x: 6.0, z: 86.0);
const customers = <Stop>[
  (name: 'Creek Café', x: 6, z: -84),
  (name: 'Palm Court', x: 83, z: 5),
  (name: 'Old Souk', x: -106, z: 26),
  (name: 'East Quay', x: 106, z: -75),
  (name: 'Clock Square', x: -65, z: -101),
  (name: 'Marina', x: -106, z: -18),
];

/// Center of the glass in the van's frame. Allow a tipped glass to stick
/// out a little, but never count it again after it clears the tray.
bool offTray(double x, double y, double z) =>
    x.abs() > 1.14 || z > 1.98 || z < -.48 || y < .16 || y > 1.95;

enum Event { loaded, delivered, cold, spilled, finished }

class Run {
  static const duration = 180.0;
  static const capacity = 6;
  double remaining = duration;
  double hot = 0;
  int score = 0, delivered = 0, bonus = 0, points = 0;
  int _next = 0;
  bool started = false;
  final aboard = <int>{};

  bool get over => remaining <= 0;
  bool get loaded => aboard.isNotEmpty;
  Stop get target => loaded ? customers[_next % customers.length] : stall;

  double distance(double x, double z) =>
      math.sqrt(math.pow(x - target.x, 2) + math.pow(z - target.z, 2));

  Event? update(
    double dt,
    double x,
    double z, {
    Iterable<int> lost = const [],
  }) {
    if (over) return null;
    if (started) remaining = math.max(0, remaining - dt);
    if (over) return Event.finished;

    if (loaded) {
      aboard.removeAll(lost);
      if (started) hot = math.max(0, hot - dt);
      if (!loaded) {
        hot = 0;
        return Event.spilled;
      }
      if (hot == 0) {
        aboard.clear();
        return Event.cold;
      }
      if (distance(x, z) <= 8) {
        delivered += aboard.length;
        bonus = (hot * 5).ceil();
        points = 100 * aboard.length + bonus;
        score += points;
        _next++;
        aboard.clear();
        hot = 0;
        return Event.delivered;
      }
    } else if (distance(x, z) <= 9) {
      aboard.addAll(Iterable.generate(capacity));
      hot = _next == 0 ? 35 : 48;
      return Event.loaded;
    }
    return null;
  }
}
