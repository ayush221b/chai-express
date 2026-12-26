import 'package:chai_tower/framing.dart';
import 'package:chai_tower/physics.dart';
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

  test(
    'night and the record survive a collapse, but wind follows live height',
    () {
      final game = Round();
      final samples = <int, Reading>{};
      for (var i = 0; i < 8; i++) {
        samples[game.drop()!] = Reading(0, i + .5, 1, 0, 0);
        game.update(2, samples);
        expect(game.score, i + 1);
        expect(game.night, inInclusiveRange(0, 1));
      }
      expect(game.night, 1);
      expect(
        game.update(.02, {for (final i in samples.keys) i: spill}),
        hasLength(8),
      );
      expect(game.lives, 0);
      expect(game.wind, (x: 0.0, z: 0.0));
      expect(game.night, 1);
      expect(game.score, 8);
      expect(game.stack, 0);
    },
  );

  test('a rocking support delays the whole column', () {
    final game = Round();
    game.drop();
    game.update(2, {0: base});
    game.drop();
    game.update(.5, {0: const Reading(0, .5, 1, 0, .3), 1: top});
    expect(game.score, 1);
    game.update(.1, {0: base, 1: top});
    expect(game.score, 1);
    game.update(.3, {0: base, 1: top});
    expect(game.score, 2);
  });

  test('the loaded tray and stack top fit the rising camera', () {
    for (final aspect in [.42, 1.0, 1.6, 2.2]) {
      for (final lift in [0.0, 3.0, 7.0, 12.0, 35.0]) {
        final f = Framing(lift, aspect);
        expect(f.project(lift + 4.95, 0), greaterThan(.14));
        for (final side in [-1, 1]) {
          expect(
            f.project(lift + 5.85, 0, x: side * Pendulum.reach),
            greaterThan(0),
          );
        }
        expect(f.project(lift, 0), lessThan(1));
        expect(aspect * f.height, greaterThan(2 * (Pendulum.reach + .8)));
      }
    }
  });

  test('wind grows with height, reverses and is bounded', () {
    expect(Round.windAt(0, 1), (x: 0.0, z: 0.0));
    expect(Round.windAt(6, 1).x, greaterThan(Round.windAt(2, 1).x));
    expect(Round.windAt(6, 3).x, isNegative);
    expect(Round.windAt(6, 1).z, isPositive);
    expect(Round.windAt(6, 3).z, isNegative);
    final gust = Round.windAt(100, 1);
    expect(gust.x * gust.x + gust.z * gust.z, lessThanOrEqualTo(2.4 * 2.4));
  });

  test('a support must be nearby in depth as well as across the table', () {
    final game = Round();
    game.drop();
    game.update(2, {0: base});
    game.drop();
    game.update(2, {0: base, 1: const Reading(.5, 1.5, 1, 0, 0, z: .8)});
    expect(game.stack, 1);
    game.update(2, {0: base, 1: const Reading(.5, 1.5, 1, 0, 0, z: .2)});
    expect(game.stack, 2);
    game.update(2, {0: const Reading(0, .5, 1, 0, 0, z: 2)});
    expect(game.stack, 0);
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
