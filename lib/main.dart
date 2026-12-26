import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show Scene, SceneView;
import 'package:flutter_scene_rapier/flutter_scene_rapier.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game.dart';
import 'hud.dart';
import 'vehicle.dart';

void main() => runApp(const ChaiExpress());

class ChaiExpress extends StatelessWidget {
  const ChaiExpress({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Chai Express',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: gold,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: ink,
    ),
    home: const Street(),
  );
}

class Street extends StatefulWidget {
  const Street({super.key});

  @override
  State<Street> createState() => _StreetState();
}

class _StreetState extends State<Street> {
  Game? game;
  bool failed = false;
  final _held = <LogicalKeyboardKey>{};
  final _keys = {
    LogicalKeyboardKey.keyW: Control.gas,
    LogicalKeyboardKey.arrowUp: Control.gas,
    LogicalKeyboardKey.keyS: Control.reverse,
    LogicalKeyboardKey.arrowDown: Control.reverse,
    LogicalKeyboardKey.keyA: Control.left,
    LogicalKeyboardKey.arrowLeft: Control.left,
    LogicalKeyboardKey.keyD: Control.right,
    LogicalKeyboardKey.arrowRight: Control.right,
    LogicalKeyboardKey.space: Control.brake,
    LogicalKeyboardKey.keyC: Control.look,
  };

  @override
  void initState() {
    super.initState();
    load();
    HardwareKeyboard.instance.addHandler(key);
  }

  Future<void> load() async {
    setState(() => failed = false);
    try {
      await Future.wait([
        Scene.initializeStaticResources(),
        RapierWorld.ensureInitialized(),
      ]);
      SharedPreferences? prefs;
      try {
        prefs = await SharedPreferences.getInstance();
      } catch (e) {
        debugPrint('Best score storage unavailable: $e');
      }
      if (mounted) setState(() => game = Game(prefs));
    } catch (e, stack) {
      debugPrint('Street startup failed: $e\n$stack');
      if (mounted) setState(() => failed = true);
    }
  }

  bool key(KeyEvent e) {
    final g = game;
    if (g == null) return false;
    final k = e.logicalKey;
    final action = _keys[k];
    if (action != null) {
      if (e is KeyDownEvent) {
        _held.add(k);
        g.press(action, true);
      } else if (e is KeyUpEvent) {
        _held.remove(k);
        if (!_held.any((other) => _keys[other] == action)) {
          g.press(action, false);
        }
      }
    } else if (e is KeyDownEvent) {
      if (k == LogicalKeyboardKey.keyM) {
        g.toggleSound();
      } else if (k == LogicalKeyboardKey.keyR) {
        g.reset();
      } else if (k == LogicalKeyboardKey.keyH) {
        g.horn();
      } else if (k == LogicalKeyboardKey.enter && g.run.over) {
        g.restart();
      } else {
        return false;
      }
    } else {
      return false;
    }
    return true;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(key);
    game?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = game;
    if (g == null) {
      return Scaffold(
        body: Center(
          child: failed
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Couldn’t load the city.'),
                    TextButton(onPressed: load, child: const Text('Try again')),
                  ],
                )
              : const _Notice('Loading Dubai…'),
        ),
      );
    }
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          return Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: SceneView(
                  g.scene,
                  warmUp: true,
                  // Keep the loading line up until the shaders are compiled
                  // and the city is actually drawn.
                  loadingBuilder: (_, _) => const _Notice('Loading Dubai…'),
                  errorBuilder: (_, _, _) => const _Notice(
                    'Couldn’t load the city. Check your connection, then '
                    'reload the page.',
                  ),
                  cameraBuilder: (_) => g.chase.camera(box.biggest.aspectRatio),
                  pixelRatio: math.min(
                    1.5,
                    MediaQuery.devicePixelRatioOf(context),
                  ),
                  onTick: g.tick,
                ),
              ),
              SafeArea(
                child: ListenableBuilder(
                  listenable: g,
                  builder: (_, _) => Hud(g),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A line of text in the middle of the screen while the city loads, matching
/// the loading line in `web/index.html`.
class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xfffff9ee),
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
