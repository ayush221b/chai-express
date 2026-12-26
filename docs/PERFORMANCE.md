# Frame measurements

Measured on 26 December 2026 on an Apple M4 Mac mini. Both targets ran on the same host. I had no MacBook measurement. These numbers describe the tested windows and sizes, with no claim about higher resolutions or other machines.

| Profile run | Intervals | Mean | Median | p95 | Slowest | Mean rate |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| macOS, seven levels | 852 | 16.686 ms | 16.667 ms | 16.667 ms | 33.333 ms | 59.93 fps |
| Chrome, eight levels | 960 | 16.666 ms | 16.700 ms | 16.700 ms | 16.801 ms | 60.00 fps |

The native window content was 1152 × 712 logical pixels. The renderer caps its pixel ratio at 1.5. Chrome 159.0.8154.113 ran headless at 1200 × 800, device scale 1, using ANGLE Metal on the M4 with WebGL2. Both used Flutter 3.47.6 and flutter_scene 0.25.1.

## Method

I followed the flutter_scene-performance skill. I built profile variants of the game with `--dart-define=FLUTTER_SCENE_PROFILE=true`. Local measurement drivers ran the same widgets and simulation, timed Space presses, and collected frame data. No captures were taken in the measured windows. To inspect engine timings interactively, use the following commands.

```sh
flutter run -d macos --profile --enable-flutter-gpu --dart-define=FLUTTER_SCENE_PROFILE=true
flutter run -d chrome --profile --dart-define=FLUTTER_SCENE_PROFILE=true
```

- On macOS, I used Flutter's timings callback after the startup wait and sampled through the seventh settled glass. I subtracted successive vsync start timestamps. Across 853 FrameTiming records, UI build averaged 1.550 ms (p95 2.882 ms), raster averaged 7.778 ms (p95 9.277 ms). One interval exceeded 20 ms.
- In Chrome, I collected successive Flutter persistent frame callback timestamps in blocks of 120. The table uses the last eight full blocks of the eight-glass run. This is scheduling cadence. It cannot measure GPU completion or guarantee every frame reached a physical display. Including startup, 1,320 intervals averaged 16.855 ms, with four above 20 ms and a maximum of 99.9 ms. A separate first-input run that only reached one level averaged 16.683 ms over its last 960 intervals with one 33.3 ms interval.
- Rates are 1,000 divided by the mean interval in milliseconds. Percentiles use nearest rank. The two targets have different timestamp precision.

## Engine CPU time

These are averages of printed 120-frame pass means, in microseconds. The seven native windows were emitted during the climb. Chrome uses the last eight windows. The engine and Flutter callback windows start independently.

| Pass | macOS | Chrome |
| --- | ---: | ---: |
| ScenePass | 457 | 415 |
| ShadowPass | 174 | 266 |
| BloomPass | 220 | 68 |
| ResolvePass | 26 | 14 |
| FxaaPass | 21 | 7 |

The first native profile launch before warm-up logged a 212 ms pipeline build. The shipped view warms the scene before play. Cached pipelines can make subsequent launches much faster, so these steady-state results exclude startup. See [the field notes](PITFALLS.md) for the diagnosis.
