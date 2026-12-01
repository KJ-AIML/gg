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
