import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show Scene, SceneView;
import 'package:flutter_scene_rapier/flutter_scene_rapier.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dubai.dart';
import 'game.dart';
import 'hud.dart';
import 'rules.dart';

void main() => runApp(const ChaiTower());

class ChaiTower extends StatelessWidget {
  const ChaiTower({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Chai Tower',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: gold,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: ink,
    ),
    home: const Rooftop(),
  );
}

class Rooftop extends StatefulWidget {
  const Rooftop({super.key});

  @override
  State<Rooftop> createState() => _RooftopState();
}

class _RooftopState extends State<Rooftop> {
  Game? game;
  bool failed = false;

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
      debugPrint('Rooftop startup failed: $e\n$stack');
      if (mounted) setState(() => failed = true);
    }
  }

  bool key(KeyEvent e) {
    final g = game;
    if (g == null || e is! KeyDownEvent) return false;
    if (e.logicalKey == LogicalKeyboardKey.space) {
      g.drop();
    } else if (e.logicalKey == LogicalKeyboardKey.keyM) {
      g.toggleSound();
    } else if (e.logicalKey == LogicalKeyboardKey.keyR) {
      g.restart();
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
                    const Text('Couldn’t load the rooftop.'),
                    TextButton(onPressed: load, child: const Text('Try again')),
                  ],
                )
              : const CircularProgressIndicator(color: gold),
        ),
      );
    }
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          return Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: ValueListenableBuilder(
                  valueListenable: g.sky,
                  builder: (_, s, _) =>
                      CustomPaint(painter: Dubai(s.night, s.climb)),
                ),
              ),
              RepaintBoundary(child: CustomPaint(painter: Gust(g.gust))),
              IgnorePointer(
                child: SceneView(
                  g.scene,
                  warmUp: true,
                  cameraBuilder: (_) => g.camera(box.biggest.aspectRatio),
                  pixelRatio: math.min(
                    1.5,
                    MediaQuery.devicePixelRatioOf(context),
                  ),
                  onTick: g.tick,
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) {
                  if (g.round.phase != Phase.over) g.drop();
                },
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
