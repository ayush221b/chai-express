# Field notes from Chai Tower and Chai Express

All entries use Flutter 3.47.6, Dart 3.13.5, flutter_scene 0.25.1,
scene3d 0.25.0 and flutter_scene_rapier 0.5.3. Native tests ran on Apple
Silicon. The coverage notes refer to the seven skills installed from that
flutter_scene release.

## 1. Cylinders launched off a centered stack

The second glass ended at y = 406.78, moving at 430.57 units/s, in two
runs of the headless drop test. It should have stopped at 1.5. I traced
individual 1/120 s steps. Just before first contact the second cylinder had
zero lateral and angular velocity. One step later it had both (0.123 and
−0.242) despite the centered drop. The large launch came later.

I isolated the instability to cylinder contacts in this configuration
(radius 0.46, half-height 0.5, depth locked, only rotation about Z free,
gravity −16). I didn't isolate a specific solver defect. I changed the
collider alone to a box with half-extents (0.42, 0.5, 0.31). In this plane
it follows the glass profile and gives the solver flat stacking faces. No
skill covered the issue.

## 2. A resting top didn't guarantee a settled tower

With boxes, a two-second test window per drop still produced a stack
count of one on drop three, even with the top at y = 2.495 and a final
speed of 0.003. The test was looking at the last pose alone. All supporting
bodies must stay quiet for 380 ms, and the next impact depends on the
residual motion when it arrives. Logging every body's speed and spin at
intervals showed the third drop rocking the layers at different speeds.
Spacing drops 300 fixed steps apart instead of 240 gave nine successive
settled levels in the diagnostic run. The regression test uses that spacing.
No skill covered this interaction with settlement rules.

## 3. Mounting components in a headless test

The usual Scene constructor starts GPU initialization, and the RenderScene
type required by Node.debugMountInto isn't in flutter_scene's public exports.
I found the test seam in the Node source and checked the export lists. The
test pins scene3d as a dev dependency and imports that one internal type.
It mounts real nodes, runs sceneFixedPass, steps the simulation and writes
the interpolated poses back. It yields to the event loop for component
loading and asynchronous collisions. This is a package upgrade risk.
The idioms and verification skills cover GPU startup, neither describes
the headless mount seam.

## 4. The installed hook imported an undeclared package

After `dart run flutter_scene:init`, the first `flutter analyze` flagged
`depend_on_referenced_packages` in hook/build.dart. The generated hook
imports package:hooks directly, but hooks was only transitive in this
app. I checked the import and lockfile, added hooks 2.2.0 to pubspec.yaml
and reran analysis successfully. The idioms skill recommends init but
didn't mention this lint.

## 5. Space dropped glasses silently in Chrome

Chrome 159.0.8154.113 warned that the AudioContext could not start on page
load. With flutter_scene_soloud 0.3.0 and flutter_soloud 5.6.1, the context
stayed suspended through seven keyboard drops. In a scratch browser driver
I tapped the output with a Web Audio AnalyserNode. It read zero until a
mouse click, then the context ran and produced nonzero samples. Mounting
the engine at startup left keyboard-only play dependent on the backend's
unlock handler. I moved the mount and PCM preload to the first drop or
sound gesture, still ahead of impact. The audio skill warns that a user
gesture is required, but doesn't distinguish these two input paths.
A new keyboard-only profile run measured nonzero samples after Space.
The release check measured zero while muted and nonzero again after unmuting.
The underlying player also warns about ScriptProcessorNode deprecation.

## 6. A native prebuilt still led to a Cargo build on Apple Silicon

The profile build failed in Rapier's hook with a missing executable for
`cargo build --release --target x86_64-apple-darwin`. The native tests had
already worked. Xcode was building a universal app. I compared the target
in the failure with native_binaries.json and the source fallback in
hook/build.dart. Only aarch64-apple-darwin has a Mac prebuilt.
`ONLY_ACTIVE_ARCH = YES` alone still requested Intel in the CLI build.
The adapter README covers Intel source builds. None of the skills warns
about the universal target.

## 7. The host CPU name didn't match the Flutter framework slice

Trying `ARCHS = $(NATIVE_ARCH_ACTUAL)` next selected arm64e on the M4.
Flutter's profile unpack step failed. Its lipo diagnostic listed arm64
and x86_64 only. The Release.xcconfig used by both Profile and Release now
maps arm64e to arm64 and preserves arm64 and x86_64. The resulting app
targets the build host's architecture. None of the skills covers this.

## 8. Pipeline compilation on the first visible native frame

On the first Mac profile launch the console logged eight mid-frame
pipeline builds, including 212 ms for PhysicallyBasedMaterial on
CylinderGeometry. The first ScenePass maximum was 315,022 µs, far above
subsequent windows. I enabled SceneView's warmUp so the actual geometry
can compile offscreen. The performance skill explicitly covers this and
warns about driver caches. Later launches can't prove the cold cost went
away. The work still has to happen at startup.

## 9. The generated hook failed the formatter gate

The first project-wide `dart format --set-exit-if-changed .` returned 1.
The diff showed that init placed its two marker comments at column zero
inside the callback. Running the formatter indented them. The next check
reported zero changes. No official skill mentioned the formatting issue.

## 10. An absent assets folder pulled build products into hook discovery

Several builds printed “File modified during build. Build must be rerun.”
A repeat `flutter build macos` then crashed with UnimplementedError from
TracingDirectory.wrapLink. I traced the stack to hooks_runner 1.5.0 and
checked the app hook's dependency output. It contained 1,158 entries
under build alone, including Xcode framework directories with symlinks.

The procedural app had no assets directory. In scene3d's importer,
discoveryDependencyDirectory falls back to the nearest existing ancestor
and discoveryDependencyDirectories recurses from there. The scene and
material builders both registered the entire project directory tree.
The hooks runner has no implementation for wrapping a symlink. Watching
changing build products also makes the earlier invalidation message
plausible, though it didn't name the modified file.

I added a tracked assets/README.md to keep the default discovery root
present even in a fresh checkout. No skill mentioned this fallback.

The next macOS release build succeeded with just two project entries in
the hook output, both for assets/. The invalidation warning also cleared.

## 11. A spring at rest still reported velocity

The four ray springs held the loaded van at y = 0.684001, but a check
for speed below 0.04 m/s failed at 0.05003. Each fixed tick applies
suspension impulses before Rapier integrates gravity. The sampled velocity
at that point in the cycle was a poor proxy for drift. I compared poses
a second apart after the first two seconds. Height stayed the same and
total displacement was about 0.11 mm. The test checks travel at every hub
and displacement over that extra second. The controller reads the current
simulation pose inside each substep, since the rendered node is interpolated
after stepping. No official skill covers wheel suspension.

## 12. A false positive in the wall test

Launching just the chassis at 540 m/s left the glass bodies at rest. The
test for stopping before a thin wall at z = −5 passed, but printing the
final position showed the van still at z = −0.60 with nearly all its
speed. The moving chassis was sweeping against its own stationary cargo.
I removed the cargo for this test and required forward progress on the
first step. The empty van reached z = −3.089, the wall face minus the
half-length of the chassis, then rebounded. The test now checks both
arrival and containment. No official skill covers CCD or this test trap.

## 13. A full-throttle reset threw out the back row

In Chrome I pressed R at 17 m/s with W held. The new load pitched
backwards and the count went from six to three on a straight road. I
reproduced it in a headless test that drives, replaces the cargo during
recovery and keeps accelerating for two seconds. The same slots (3, 4,
5) still failed after I moved the chassis from 0.78 to its loaded ride
height of 0.684 m.

The collider bottoms started 4 cm above the deck. While they fell, the
van accelerated out from under them. Placing the centers at 0.571 m in
the van frame (0.26 deck + 0.31 half-height + 1 mm clearance) passed
at both chassis heights. They still come loose on a handbrake turn.
No official skill covered moving-platform cargo.

## 14. A taxi drove through a ramp

Reviewing successive Chrome captures of a skid showed a taxi roof
sticking through the jump. The route moved a kinematic target through
a fixed collider. The solver can't steer a prescribed path around a
fixed ramp. I moved the jumps to the center, separated traffic into lanes
5.8 m from the center line and included the speed bumps in the height
of the routes. Cars briefly brake on van contact. The kit skill describes
steering and character controllers, but doesn't cover kinematic traffic.

## 15. The oncoming car kept shoving the van

After a delivery, R aimed back toward the stall but put the southbound
van into the northbound lane. In a macOS drive the van reached z = −54
then went back to −83 despite holding the accelerator. The kinematic
taxi braked on impact but resumed its prescribed course, repeatedly
hitting the van. I traced positions and signed speeds every half second.
Recovery now chooses the right side for the intended direction, and a
hit taxi pauses, pulls over and merges back. The kit skill covers
autonomous steering in open space, not how to yield after a contact
with a dynamic vehicle.

## 16. Storefronts obscured the camera during a slide

The native render capture during a left skid was half covered by a tan
surface. Checking the geometry against the camera ray showed that the
block colliders stopped at 2.5 m. The arm starts above the van and rises
to about 3.6 m, so a long ray could pass over the collider and end inside
the shop's projecting trim. I extended the block colliders to 6.5 m,
the first storey's roof line, and left clearance for the trim at the
socket. The kit skill covers spring arm occlusion. It casts against
scene meshes, while this camera probes fixed physics geometry to ignore
the van, effects and the instance batches.

## 17. First throttle press coincided with a 50 ms interval

In a macOS profile drive the long interval came at 4.518 s, just after
the driver pressed W at 4.5 s. Adjacent Flutter build and raster times
were below budget. The first input path mounted the audio backend and
synthesized the clips. I moved PCM generation to startup on both platforms
and mounted native audio there too. Chrome still mounts inside the first
gesture (entry 5). In the repeat native run the first input gap was gone.
This isolates the timing, not the exact cost of each part of startup.
The audio skill recommends preloading and mentions browser gestures. The
performance skill covers separating stalls from pass means.

## 18. A background block cut across the northwest intersection

In the last seconds of the first Chrome recording the van disappeared
inside a dark building. The skyline used a circular scatter with centers
as close as 139 m, outside both street extents but inside the diagonal
of the rectangular district. The corner at (117, 111) is 161.3 m from
the origin. The inner ring now starts at 176 m, leaving space for the
5.1 m half-depth and the chase camera. I also moved the outer ring back
to avoid overlap. The procedural skill covers spacing and the verification
skill calls for inspecting motion. Neither gives this layout calculation.

## 19. The van kept rolling behind a frozen results screen

At the end of a three-minute Chrome release drive the score and camera
stopped, but the van was halfway down the street and its shadow was still
in the foreground. Returning from the game tick without calling
`scene.update` leaves Scene._tickFrame free to advance the components and
physics using wall time when it renders. The results screen now calls
`scene.update(0)` explicitly. I repeated the full drive and compared two
Chrome PNG captures taken 3.15 seconds apart after the finish. They were
byte-identical and the van sat over the shadow. The idioms skill recommends
SceneView, but doesn't explain this pause behavior.
