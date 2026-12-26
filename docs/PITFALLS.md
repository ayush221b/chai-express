# Field notes from Chai Tower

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
