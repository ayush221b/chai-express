import 'package:flutter/material.dart';

import 'game.dart';
import 'rules.dart';

const gold = Color(0xffffd17e);
const ink = Color(0xff14182e);
const _milk = Color(0xfffff6e4);
const _heart = Color(0xffff7167);

class Hud extends StatelessWidget {
  const Hud(this.game, {super.key});
  final Game game;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final small = width < 660;
    final round = game.round;
    final over = round.phase == Phase.over;
    final muted = game.sound.muted;
    return Stack(
      children: [
        Positioned(
          top: small ? 12 : 22,
          left: small ? 14 : 30,
          right: small ? 8 : 24,
          child: Row(
            children: [
              if (!small)
                const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Chai ',
                        style: TextStyle(color: gold),
                      ),
                      TextSpan(text: 'Tower'),
                    ],
                  ),
                  style: TextStyle(
                    color: _milk,
                    fontWeight: FontWeight.w900,
                    fontSize: 29,
                  ),
                ),
              if (!small) const Spacer(),
              Semantics(
                label: '${round.lives} lives left',
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Icon(
                          i < round.lives
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: small ? 22 : 27,
                          color: i < round.lives
                              ? _heart
                              : const Color(0x99fff6e4),
                        ),
                      ),
                  ],
                ),
              ),
              if (small) const Spacer() else const SizedBox(width: 22),
              IconButton(
                onPressed: game.toggleSound,
                tooltip: muted ? 'Unmute (M)' : 'Mute (M)',
                icon: Icon(
                  muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  color: _milk,
                  size: 27,
                ),
              ),
              IconButton(
                onPressed: game.restart,
                tooltip: 'Restart (R)',
                icon: const Icon(Icons.refresh_rounded, color: _milk, size: 27),
              ),
            ],
          ),
        ),
        if (!over)
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.only(top: small ? 12 : 17),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${round.score}',
                    semanticsLabel: 'Score ${round.score}',
                    style: TextStyle(
                      fontSize: small ? 42 : 58,
                      height: 1.08,
                      color: _milk,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        size: 18,
                        color: gold,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Best ${game.best}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: gold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (round.phase == Phase.ready)
          Align(
            alignment: const Alignment(0, .86),
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xef14182e),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.touch_app_rounded,
                        color: gold,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        small
                            ? 'Tap to drop a glass'
                            : 'Click or press Space to drop a glass',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: _milk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (over)
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0xbd0d1024),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Game over',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: _milk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Score ${round.score}     Best ${game.best}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: gold,
                      ),
                    ),
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      onPressed: game.restart,
                      style: FilledButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: ink,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 27,
                          vertical: 18,
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text(
                        'Play again',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
