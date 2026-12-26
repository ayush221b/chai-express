import 'package:chai_express/orders.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Run run;
  setUp(() {
    run = Run();
    expect(run.update(0, stall.x, stall.z), Event.loaded);
    expect(run.aboard, hasLength(6));
    run.update(8, stall.x, stall.z);
    expect(run.remaining, 180);
    expect(run.hot, 35);
    run.started = true;
  });
  test('six spots, irreversible spills and speed bonus on arrival', () {
    final goal = run.target;
    run.update(2, 0, 0, lost: [1, 1]);
    expect(run.update(8, goal.x, goal.z, lost: [1, 3]), Event.delivered);
    expect(run.score, 525);
    expect(run.delivered, 4);
    expect(run.target, stall);
    expect(run.update(1, goal.x, goal.z), isNull);
    expect(run.update(1, stall.x, stall.z), Event.loaded);
    expect(run.target, isNot(goal));
    expect(run.remaining, 168);
  });
  test('empty or cold orders route back to the stall for another try', () {
    final goal = run.target;
    expect(run.update(1, 0, 0, lost: [0, 1, 2, 3, 4, 5]), Event.spilled);
    expect(run.target, stall);
    run.update(1, stall.x, stall.z);
    expect(run.update(35, goal.x, goal.z), Event.cold);
    expect(run.target, stall);
    expect(run.score, 0);
  });
  test('the shift ends before scoring an overtime delivery', () {
    final goal = run.target;
    expect(run.update(180, goal.x, goal.z), Event.finished);
    expect(run.remaining, 0);
    expect(run.update(.1, goal.x, goal.z), isNull);
    expect(run.score, 0);
  });
  test('tray check uses all three local coordinates', () {
    expect(offTray(.96, .55, 1.7), isFalse);
    expect(offTray(-1.15, .55, 1.7), isTrue);
    expect(offTray(0, 0, 1), isTrue);
    expect(offTray(0, 2, 1), isTrue);
    expect(offTray(0, .8, 2), isTrue);
  });
}
