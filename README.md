# Chai Tower

Time the swing of a brass tray and build a tower of chai above the Dubai skyline. The higher you stack, the harder the wind blows. By the seventh glass, the city lights are outshining the sunset.

![The tray swinging over the rooftop table at dusk](docs/screenshots/web-start.png)

## Play

Click, tap or press **Space** when the glass is above your target. Wait for another glass to appear on the tray before dropping again. Watch the streaks in the sky for wind direction.

An upright glass counts after it and the glasses supporting it have settled. Two glasses side by side still count as one level. Your score keeps the tallest stack you built that round, even if it tumbles. Each glass that falls off the table costs one of your three lives.

Press **M** to toggle sound or **R** to restart. After game over, press **Space** or choose **Play again**. The best score is saved on the device, per browser origin on the web.

## Run on macOS

Use Flutter 3.47.6 with Dart 3.13.5, Xcode and Chrome. The first build needs network access to resolve dependencies and fetch native libraries. The Rapier package provides a prebuilt library for Apple Silicon. Release and profile builds target the architecture of the build host. Intel Macs need a Rust toolchain and have not been tested.

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu
```

For a release app, run `flutter build macos`. Open `build/macos/Build/Products/Release/Chai Tower.app`. The runner enables Flutter GPU in its Info.plist.

## Run in Chrome

For development, run `flutter run -d chrome`. To serve the release files from the site root, run these commands in the project directory.

```sh
flutter build web --release
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

Open [Chai Tower on localhost](http://127.0.0.1:8080/). Use the same address and port on later visits to keep the same best score. Chrome needs WebGL2. To host under a subdirectory, add a base path such as `--base-href /chai-tower/` when building and serve the entire output at that path.

The app awaits `RapierWorld.ensureInitialized()` before creating the physics world. Version 0.5.3 of the adapter points at the [0.5.2 WASM release](https://flutter-scene-wasm.x-eaa.workers.dev/flutter_scene_rapier-0.5.2/flutter_scene_rapier_native.wasm). It fetches the file over HTTPS, checks its SHA-256 against the package constant and instantiates it in the browser. The standard build needs access to that host and Flutter's CanvasKit CDN. SoLoud's WASM ships under `assets/packages/flutter_soloud/web/`.

To serve Rapier from the same origin, place a verified copy of that release in `web/flutter_scene_rapier_native.wasm` before building. Use the following command and serve WASM as `application/wasm`. An explicit URL bypasses the adapter's checksum check, so verify the download first against `wasmSha256` in the package's `lib/src/ffi/wasm_release.dart`.

```sh
flutter build web --release --dart-define=FLUTTER_SCENE_RAPIER_WASM_URL=flutter_scene_rapier_native.wasm
```

## Screenshots

| Platform | Dusk | Night | Game over |
| --- | --- | --- | --- |
| Chrome | [Start](docs/screenshots/web-start.png) | [Seven glasses](docs/screenshots/web-night.png) | [Final score](docs/screenshots/web-over.png) |
| macOS | [Start](docs/screenshots/mac-start.png) | [Seven glasses](docs/screenshots/mac-night.png) | [Final score](docs/screenshots/mac-over.png) |

## Development

Run `flutter test` for rules and headless Rapier drops, `flutter analyze` for static checks and `dart format --set-exit-if-changed .` for formatting. Run `dart run flutter_scene:skills` to install the engine guides.

[flutter_scene](https://pub.dev/packages/flutter_scene) renders the rooftop objects and drives [Rapier](https://rapier.rs/) through [flutter_scene_rapier](https://pub.dev/packages/flutter_scene_rapier). All models, scenery and sound effects are generated in code.

[Credits](docs/CREDITS.md) · [Physics and engine notes](docs/PITFALLS.md) · [Performance](docs/PERFORMANCE.md) · [MIT license](LICENSE)
