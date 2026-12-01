# Gallery Haul

Gallery Haul is a single-player, orthographic 3D moving game for desktop. A porter has been hired to clear Alderwick Museum into a waiting orange truck. The job is complete when all 30 removable exhibits are in the truck. The clock counts up, and the fastest completed shift is saved locally.

## Playable slice

The supplied clip shows a sunny cutaway museum, a central fossil that comes apart, a walk-in truck, and timed scoring. This project uses original geometry, exhibition pieces, signage, audio, and interface art. The player can take a piece, carry it up the ramp, or throw it. An empty-handed grab selects the nearest reachable piece. The same button sets a held object down. A held throw button increases range, and releasing it launches in the direction the porter faces. A locator points to an outstanding exhibit or the loading bay. Pause freezes the clock and physics. The receipt shows elapsed time and the best shift, with one-action replay.

## World layout

Godot 4.6, GDScript, Compatibility renderer, one world unit per meter. Positive Y is up, positive X is east, and negative Z points toward the truck. The orthographic camera watches from positive X and positive Z. Movement is screen-relative.

| Area | Footprint in X and Z |
| --- | --- |
| Fossil hall | X −8 to 8, Z −4 to 8. The teal octagonal display centers on (0, 2), with a walkable top at Y 0.12. The 10-piece dinosaur extends along X, head to the east. |
| Earth gallery | X −16 to −8, Z −4 to 8. Plinth centers at (−13.8,−2), (−10.4,−2), (−14.5,2), (−10.3,2.2), (−14.2,5.8), (−10.5,5.9). |
| Art gallery | X 8 to 16, Z −4 to 8. Plinths at (10.3,−2), (14,−2), (10.4,2.2), (14.1,2.2), (10.3,5.8), (14.1,5.8). |
| Space gallery | X −8 to 8, Z 8 to 16. Plinths at (−5.8,10.4), (−0.5,10.5), (5.4,10.5), (−5.6,14), (0.2,14), (5.4,14). |
| Foyer displays | Two plinths at (−5.8,−2), (5.8,−2). All 20 display plinths have tops at Y 0.78. |
| Loading bay | North entrance at Z −4, X ±2.8. Ramp runs from Z −6.35 at Y 0 to Z −9.15 at Y 0.95, X ±2.05. Truck bed spans Z −9.15 to −15.2, X ±2.05. Cab faces north. |

The side galleries have wide openings at X ±8 and Z 0 to 5.4. The space gallery opens at Z 8 and X ±2.8. The porter can step on the fossil display and walk the full length of the loading ramp. Decorative ropes, exhibit stands and front cutaway trim should allow easy approaches to every exhibit. The outdoor apron connects the entrance and truck. Camera, lighting, and moving cargo belong to the game controller. World colliders belong to physics layer 1.

## Module contracts

- `art/geometry.gd` provides static `box(parent, center, size, color)`, `cylinder(parent, center, bottom_radius, top_radius, height, color, sides=12)`, `ellipsoid(parent, center, radii, color, segments=12, rings=6)`, and `beam(parent, start, end, radius, color, sides=8)`. Each returns a `MeshInstance3D`. `surface(color)` returns a cached `StandardMaterial3D`. Geometry arguments use Vector3, Color, and meters. Modules preload scripts by path.
- `levels/alderwick/museum.tscn` has a Node3D root. Its scene script builds the static galleries, streetscape, walkable floor and truck, with collision. The truck bed's interior stays clear for delivered cargo. Signs face the camera where practical.
- `levels/alderwick/manifest.gd` exposes `static func entries() -> Array[Dictionary]`. Each entry has `kind: String`, `label: String`, `position: Vector3`, `radius: float`, and optional `yaw: float` in radians. Position is the exhibit's visual and physics center. The ten pieces assemble at their authored positions and remain suspended until removed. Eighteen gallery pieces and two foyer pieces sit on the plinths.
- `art/exhibit_art.gd` exposes `static func build(kind: String, parent: Node3D) -> void` and places the matching mesh assembly around the parent's origin. Every manifest kind has a distinct visual. `art/mover_visual.gd` is a Node3D with feet at the origin, facing local +Z. `set_pose(speed_fraction: float, carrying: bool, charge: float, delta: float)` drives its walk and carry animation. Its hand anchor is approximately (0, 1.18, 0.55).
- `ui/hud.tscn` is a CanvasLayer. Its script declares `start_requested`, `pause_requested`, `resume_requested`, `retry_requested`, `mute_requested`, and `guide_requested`. Its public methods are `show_title(total: int, best: float)`, `show_play()`, `show_pause(muted: bool)`, `show_results(seconds: float, best: float, record: bool, total: int)`, `set_status(loaded: int, total: int, elapsed: float, nearby: String, held: String, charge: float, guide: bool, muted: bool)`, `announce_load(item_name: String)`, and `set_waypoint(screen_pos: Vector2, caption: String, active: bool)`. Charge is −1 outside an active charge and 0–1 while charging. Waypoints use viewport coordinates. Title and result buttons work with a mouse or Enter. The HUD uses `assets/fonts/BarlowCondensed-Bold.ttf` and `assets/fonts/Barlow-SemiBold.ttf` when available.
- `audio/shift_audio.gd` is a Node exposing `set_muted(value: bool)` and `play_cue(id: String)` for `start`, `pickup`, `throw`, `drop`, `load`, `complete`, `pause`, and `guide`.
- `game/shift.tscn` owns the job state, level, player, cargo instances, camera, scoring, and UI wiring. `actors/porter` owns screen-relative movement. `actors/cargo` owns physics, state transitions and recovery. Delivered pieces remain visible in the truck. Desktop controls are WASD or arrows, Shift to sprint, E to grab or set down, Space to charge and throw, Tab for the locator, Esc to pause and Enter to begin or replay.

## Acceptance

Open the project in Godot or start the Windows build. Start a timed shift, take apart the fossil, visit each adjoining gallery, deliver both a thrown piece and a carried piece, and complete all 30 entries. Pause, resume, retry, and save a new best time. Replaying restores every exhibit and clears the truck. Verify the project imports, the standalone executable boots, the level is navigable, and the interface remains readable at the minimum window size.

## Movement and art direction, version 1.1

The porter should feel quick on the controls and visibly carry the weight of a museum object. Build the gait from distance actually traveled, so pushing into a wall leaves both boots on the floor. Show a weight shift when starting, leaning into a turn, braking, drawing back to throw, and recovering from release. Use a single smoothly turning heading for the hands, model and launch direction. The camera follows the interpolated body, gives a little space ahead of a sprint, and comes closer for the character work. The 30-piece job, existing control layout, save file and all gallery routes are compatibility checks.

The visual direction is a hand-painted museum playset. Give the porter a strong cap-and-gloves silhouette, shaped workwear, a readable face and articulated boots. Sculpt the fossil as the centerpiece of an actual mounted display. Give the truck and display furniture shaped edges and materials that read from the gameplay camera. Coordinate the cream, warm bone, rust-orange and petrol-teal palette across the models.

### Animation and physics interfaces

- The porter model faces local +Z. It exposes `advance_pose(local_velocity: Vector3, local_acceleration: Vector3, turn_rate: float, carrying: bool, charge: float, cargo_radius: float, ground_normal: Vector3, delta: float)`, `reset_pose()`, `gesture(action: StringName, strength: float = 1.0)`, and `grip_center(radius: float) -> Vector3`. Local velocity and acceleration are in meters per second and meters per second squared, turn rate is signed radians per second, and the ground normal is model-local. Charge is −1 outside a throw charge. The grip center is a world-space cargo center calculated from the animated grip. Actions are `lift`, `throw`, `place`, `stow` and `finish`. The `footfall(point: Vector3, strength: float)` signal marks a boot landing at a world-space point. Preserve the original `set_pose` entry point for editor tools.
- Cargo keeps the original state enum and pickup, follow, release, and replay entry points. `heft: float` is a normalized weight for locomotion. `launch_origin(safe_hand: Vector3) -> Vector3` starts the release from the visible object during a pickup blend. `packed_height(index: int) -> float` reports the height of the stowed mesh. The first argument to `pack(slot_floor: Vector3, index: int)` is the supporting surface. The shift stores the accumulated height of each truck slot. `landed(point: Vector3, strength: float)` fires for meaningful loose-body impacts at the world contact position.
- The controller owns steering, camera, action events, impact effects and footfall audio. Scenery owns the visual truck reaction through `loading_truck.react_to_load(strength: float)` and `reset_load_motion()`. The latter clears secondary motion on replay. The physical truck floor and ramp stay aligned with the job's coordinates.
- A left click in the game world starts a cursor-aimed throw. Releasing the button launches it. A gamepad's right stick steers the throw independently of travel. The original Space and west-face-button throws still use the porter's heading. The cargo's `underside_y()` gives the current support height, and its `stowed(point, strength)` signal synchronizes the load sound and truck suspension with the moment the piece settles.

Give one hand-picked exhibit in each side gallery distinctive close-up geometry that also reads at the play camera's scale. Keep their manifest positions, materials and physics envelopes. Fade the entrance lintel while it passes between the camera and the porter so the lift and carry remain visible on the route to the truck.

When a click finishes before the body turn, remember the clicked heading and release at the original charge as the hands swing into alignment. Clear a pending throw on focus loss. During a short fall from the ramp, tuck the feet and absorb the landing. The final optional `grounded` argument to `advance_pose` defaults to true for standalone model previews. The controller calls `reach_for(world_center, radius, strength)` so the legs, head and gloves respond to the actual height of a pickup.

Keep the geometry practical at 720p on integrated graphics. Combine flat, opaque scenery paint into vertex-colored static meshes within each culling cell. Preserve the silhouettes, normal directions, and custom materials.

Record the same playable route before and after the revision. Inspect startup, turning, a pickup, a carried run, charge, throw, contact, and loading. Verify bounded stop distance, heading continuity, a settled pose at a wall, the arm-to-cargo transition, fast actions, pause and replay, a complete job, and the updated standalone build. The preceding Git revision preserves the original tuning and models.

## Courier selection

The dispatch sheet offers the original porter and Bramble. Selecting the pony previews its model in Alderwick Museum. Starting a shift activates the usual camera and controls. Both couriers run the same 30-piece manifest and truck-loading rules. A replay keeps the selected courier.

Bramble carries each exhibit on the saddle rack. Use the bottom of the exhibit's collision hull in its authored carry rotation to place it on the rack. The pony's actual displacement drives its hoof cycle, while its animated body drives the rack. This keeps cargo seated during turns and allows the existing handoff, aim, delivery and receipt systems to work for both couriers.
