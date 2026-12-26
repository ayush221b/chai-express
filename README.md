# Chai Express

Drive a little open-backed van through Dubai after dark. You have three minutes to take hot chai across the Creek, dodge taxis and get back to the stall. The six glasses ride loose. A handbrake turn can save a few seconds and cost you the whole tray.

**[Play it in your browser](https://ayushshekhar.com/play/chai-express/)**, on a computer or a phone.

![Six glasses on the way to Creek Café](docs/screenshots/web-city.png)

[Watch 15 seconds of driving with sound](docs/screenshots/drive.mp4) · [Handbrake turn](docs/screenshots/mac-turn.png) · [Delivery](docs/screenshots/web-delivery.png) · [Final score](docs/screenshots/web-over.png)

## Your first delivery

Start at the striped stall with a full tray. The clock starts when you accelerate or reverse. Follow the mint arrow to Creek Café. Keep right of the ramp and the palm in the roundabout, then cross the bridge. Drive through the marker while the chai is hot.

Each glass still on board earns **100 points**. The speed bonus is five points per second left on the order, rounded up. The first stop gives you 35 seconds. Later stops give you 48. A glass that clears the tray stays on the road and no longer counts.

Follow the gold arrow [back to the stall](docs/screenshots/mac-return.png) to refill. A cold or empty order sends you back for a fresh tray and another try at the same stop. Slow down before turning. If the van rolls over, it rights itself after a few seconds.

The game saves your best score on the Mac or in the browser for the current site. Use the same host and port when returning to a local web game.

## Controls

| Action | Key |
| --- | --- |
| Accelerate | W or ↑ |
| Brake, then reverse | S or ↓ |
| Steer | A and D or ← and → |
| Handbrake | Space |
| Look back | Hold C |
| Horn | H |
| Reset the van on the road | R |
| Mute or unmute | M |
| Play again after time runs out | Enter |

Use the restart button in the upper right to start a new run at any time. On a [touchscreen](docs/screenshots/web-touch.png), hold the left and right arrows to steer, the tyre button to slide, and the down or up arrow to reverse or accelerate. Tap the screen to reveal the controls if needed.

## Run on macOS

Use Flutter 3.47.6 with Dart 3.13.5 and Xcode. The first build needs network access for packages and native libraries.

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu
```

For a release app, run `flutter build macos` and open `build/macos/Build/Products/Release/Chai Express.app`. The runner enables Flutter GPU in Info.plist. Profile and release builds target the host architecture. Rapier provides a prebuilt library for Apple Silicon. Intel Macs need a Rust toolchain and have not been tested.

## Run in Chrome

Use Chrome with WebGL2. For development, run `flutter pub get` and `flutter run -d chrome`. To try the release build, run the following commands from the project directory.

```sh
flutter build web --release
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

Open [Chai Express on localhost](http://127.0.0.1:8080/). For a subdirectory deployment, add a base path such as `--base-href /chai-express/` to the build and serve the entire output there.

### Rapier on the web

The app awaits `RapierWorld.ensureInitialized()` before creating the physics world. The 0.5.3 adapter fetches the [0.5.2 WASM module](https://flutter-scene-wasm.x-eaa.workers.dev/flutter_scene_rapier-0.5.2/flutter_scene_rapier_native.wasm) over HTTPS, checks its SHA-256 against the package constant, then instantiates it in the browser. The default build needs access to that host and Flutter's CanvasKit CDN. SoLoud's WASM ships in `assets/packages/flutter_soloud/web/`.

To serve Rapier from the same site, place a verified copy in `web/flutter_scene_rapier_native.wasm`, build with the command below and serve WASM as `application/wasm`. An explicit URL bypasses the adapter's checksum check. Verify the download against `wasmSha256` in the adapter's `lib/src/ffi/wasm_release.dart` before building.

```sh
flutter build web --release --dart-define=FLUTTER_SCENE_RAPIER_WASM_URL=flutter_scene_rapier_native.wasm
```

## Development and credits

Run `flutter test` for the delivery rules and headless Rapier tests. Run `flutter analyze` and `dart format --set-exit-if-changed .` for static checks and formatting. Install the engine guides with `dart run flutter_scene:skills`.

Chai Express is an original game by Ayush Shekhar. [flutter_scene](https://pub.dev/packages/flutter_scene) renders the city and drives [Rapier](https://rapier.rs/) through [flutter_scene_rapier](https://pub.dev/packages/flutter_scene_rapier). The chassis rides on four raycast springs. Each glass is an independent rigid body. All geometry, materials and sounds are made in code. [SoLoud](https://solhsa.com/soloud/) plays the synthesized audio.

[Credits](docs/CREDITS.md) · [Physics and engine notes](docs/PITFALLS.md) · [Performance](docs/PERFORMANCE.md) · [MIT license](LICENSE)
