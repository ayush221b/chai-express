# Frame measurements

Measured on 26 December 2026 on an Apple M4 Mac mini. Both targets ran on the same host. I had no MacBook measurement. These numbers describe the tested windows and sizes, with no claim about higher resolutions or other machines.

| Profile run | Intervals | Mean | Median | p95 | Slowest | Mean rate |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Chai Express, macOS | 960 | 16.684 ms | 16.667 ms | 16.668 ms | 33.332 ms | 59.94 fps |
| Chai Express, Chrome | 960 | 16.666 ms | 16.700 ms | 16.799 ms | 16.800 ms | 60.00 fps |
| Chai Tower, macOS, seven levels | 852 | 16.686 ms | 16.667 ms | 16.667 ms | 33.333 ms | 59.93 fps |
| Chai Tower, Chrome, eight levels | 960 | 16.666 ms | 16.700 ms | 16.700 ms | 16.801 ms | 60.00 fps |

The native window content was 1152 × 712 logical pixels. The renderer caps its pixel ratio at 1.5. Chrome 159.0.8154.113 ran headless at 1200 × 800, device scale 1, using ANGLE Metal on the M4 with WebGL2. Both used Flutter 3.47.6 and flutter_scene 0.25.1.

## Chai Express driving run

I followed the flutter_scene-performance skill, building both targets in
profile mode with `--dart-define=FLUTTER_SCENE_PROFILE=true`. A local
driver mounted the game unchanged and collected intervals in blocks of
120. The route started with six glasses at the stall, crossed the bridge,
delivered to Creek Café, used R to face the return route, then crossed
back for a refill. A handbrake skid followed on the next order. The
drivers sent key events through Flutter's keyboard handler on macOS and
through Chrome on the web. No screen captures ran during measurement.

The table uses intervals 241 through 1,200 inclusive on each platform,
after the first two blocks. Browser input started around 3.3 seconds
and native input around 4.5 seconds. The window covers about 16 seconds
of driving. The two versions have different workloads. The older
stacking runs below provide context for the same hardware.

- **macOS** used successive vsync start timestamps from Flutter's
  FrameTiming records. UI build averaged 5.555 ms (p95 7.485 ms, max
  9.597 ms). Raster averaged 0.546 ms (p95 0.749 ms, max 4.008 ms).
  One interval missed a refresh at 15.27 seconds. The builds either side
  were 5.089 and 5.371 ms and raster times were 0.579 and 2.331 ms. These
  timings don't establish what delayed the refresh.
- **Chrome** used persistent frame callback timestamps. None of the 960
  measured intervals exceeded 20 ms. The first two blocks included two
  66.7 ms intervals and one 83.4 ms interval near first input. The Mac
  had 21.022 and 50.001 ms intervals during startup. Both measurements
  describe scheduling. Neither proves GPU completion or physical display
  of every frame.

### Where the CPU time went

Mean pass CPU times in microseconds, averaging the third through tenth
120-frame reports. Engine reports and Flutter timings start independently.

| Pass | macOS | Chrome |
| --- | ---: | ---: |
| ScenePass | 2,496 | 1,259 |
| ShadowPass | 673 | 379 |
| BloomPass | 533 | 90 |
| ResolvePass | 67 | 14 |
| FxaaPass | 50 | 9 |

Scene submission dominated. The encoder reported about 7,980 instances
and 120 draws per frame on each platform. Encoding averaged 1,731 µs on
macOS and 828 µs in Chrome. These figures overlap pass timings. The
streets, buildings, shop windows and palms share instance batches. Only
the three closest street lamps use point lights. The renderer warms
pipelines before play, uses one shadow cascade and reuses particle nodes.

An earlier Mac profile showed a 50 ms interval at the first accelerator
press. I prepared PCM at startup and mounted the audio backend early on
native. Chrome keeps the user gesture for audio initialization. The final
Mac drive had no comparable first-key gap. See [entry 17](PITFALLS.md#17-first-throttle-press-coincided-with-a-50-ms-interval).
The profile precedes two final fixes, moving the outer scenery rings back
without changing their instance counts and freezing the scene after time
runs out. The release recording is a separate Chrome run at 30 fps.

## Chai Tower method

I followed the flutter_scene-performance skill. I built profile variants of the game with `--dart-define=FLUTTER_SCENE_PROFILE=true`. Local measurement drivers ran the same widgets and simulation, timed Space presses, and collected frame data. No captures were taken in the measured windows. To inspect engine timings interactively, use the following commands.

```sh
flutter run -d macos --profile --enable-flutter-gpu --dart-define=FLUTTER_SCENE_PROFILE=true
flutter run -d chrome --profile --dart-define=FLUTTER_SCENE_PROFILE=true
```

- On macOS, I used Flutter's timings callback after the startup wait and sampled through the seventh settled glass. I subtracted successive vsync start timestamps. Across 853 FrameTiming records, UI build averaged 1.550 ms (p95 2.882 ms), raster averaged 7.778 ms (p95 9.277 ms). One interval exceeded 20 ms.
- In Chrome, I collected successive Flutter persistent frame callback timestamps in blocks of 120. The table uses the last eight full blocks of the eight-glass run. This is scheduling cadence. It cannot measure GPU completion or guarantee every frame reached a physical display. Including startup, 1,320 intervals averaged 16.855 ms, with four above 20 ms and a maximum of 99.9 ms. A separate first-input run that only reached one level averaged 16.683 ms over its last 960 intervals with one 33.3 ms interval.
- Rates are 1,000 divided by the mean interval in milliseconds. Percentiles use nearest rank. The two targets have different timestamp precision.

## Chai Tower engine CPU time

These are averages of printed 120-frame pass means, in microseconds. The seven native windows were emitted during the climb. Chrome uses the last eight windows. The engine and Flutter callback windows start independently.

| Pass | macOS | Chrome |
| --- | ---: | ---: |
| ScenePass | 457 | 415 |
| ShadowPass | 174 | 266 |
| BloomPass | 220 | 68 |
| ResolvePass | 26 | 14 |
| FxaaPass | 21 | 7 |

The first native profile launch before warm-up logged a 212 ms pipeline build. The shipped view warms the scene before play. Cached pipelines can make subsequent launches much faster, so these steady-state results exclude startup. See [the field notes](PITFALLS.md) for the diagnosis.
