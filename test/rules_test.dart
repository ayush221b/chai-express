import 'package:chai_tower/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const base = Reading(0, .5, 1, 0, 0);
  const top = Reading(.1, 1.5, 1, 0, 0);
  const spill = Reading(3, -2, .1, 8, 7);

  test('a moving glass resets the settling interval', () {
    final game = Round();
    expect(game.drop(), 0);
    expect(game.drop(), isNull);
    game.update(.3, {0: base});
    game.update(.1, {0: const Reading(0, .5, 1, .2, 0)});
    game.update(.3, {0: base});
    expect(game.score, 0);
    game.update(.09, {0: base});
    expect(game.score, 1);
  });

  test(
    'parallel glasses, a tipped glass and an unsupported glass add no height',
    () {
      final game = Round();
      final samples = <int, Reading>{};
      for (final p in [
        base,
        const Reading(-1, .5, 1, 0, 0),
        const Reading(.1, 1.5, 0, 0, 0),
        const Reading(1.5, 1.5, 1, 0, 0),
      ]) {
        samples[game.drop()!] = p;
        game.update(2, samples);
      }
      expect(game.score, 1);
      samples[2] = top;
      game.update(.5, samples);
      expect(game.stack, 2);
      expect(game.update(.5, {0: base, 2: spill}), [2]);
      expect(game.stack, 1);
      expect(game.score, 2);
      expect(game.lives, 2);
      expect(game.update(.5, {0: base, 2: spill}), isEmpty);
      expect(game.lives, 2);
    },
  );

  test('three spills end play and a new round starts clean', () {
    final game = Round();
    for (var i = 0; i < 3; i++) {
      expect(game.drop(), i);
      game.update(2, {i: spill});
    }
    expect(game.lives, 0);
    expect(game.phase, Phase.over);
    expect(game.drop(), isNull);
    expect(Round().phase, Phase.ready);
    expect(Round().lives, 3);
  });

  test('wind grows with height, reverses and is bounded', () {
    expect(Round.windAt(0, 1), 0);
    expect(Round.windAt(6, 1), greaterThan(Round.windAt(2, 1)));
    expect(Round.windAt(6, 3), isNegative);
    expect(Round.windAt(100, 1).abs(), lessThanOrEqualTo(2.4));
  });

  test('one clink per impact, with independent contact pairs', () {
    final gate = Impacts();
    final soft = gate.volume(1, 2, 1, .3);
    expect(soft, isPositive);
    expect(gate.volume(2, 1, 1.04, 2), 0);
    expect(gate.volume(2, 3, 1.04, 2), greaterThan(soft));
    expect(gate.volume(1, 2, 2, .01), 0);
    expect(gate.volume(1, 2, 2, 4), greaterThan(soft));
  });
}
