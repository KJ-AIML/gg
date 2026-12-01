# Gallery Haul

Alderwick Museum is moving. Break down its ten-piece dinosaur skeleton, clear the earth, art, and space galleries, and pack all 30 exhibits into the orange truck. Carry them up the loading ramp or throw them over the tailgate. Your fastest completed shift is saved on this computer.

## Play

On Windows, open **build/windows/GalleryHaul-1.1.exe**. The portable ZIP also contains the game as **GalleryHaul.exe**. Choose **Start shift** or press **Enter**.

| Action | Keyboard and mouse | Gamepad |
| --- | --- | --- |
| Move relative to the screen | WASD or arrow keys | Left stick |
| Sprint | Hold Shift | Hold left shoulder |
| Pick up the marked exhibit or set it down | E | South face button |
| Throw in the direction you face | Hold Space and release | Hold west face button and release |
| Aim independently while carrying | Hold left mouse, point, then release to throw | Aim with right stick, hold and release west face button |
| Find the nearest remaining exhibit | Tab | Right shoulder |
| Pause or resume | Esc | Menu / Start |

The dots predict the throw from your hands. A longer hold increases its range. Moving into a throw lends it momentum, and heavier pieces take more effort to carry. Walking onto the truck bed with an exhibit packs it automatically. The locator points to the truck while you carry something. Use the speaker button to toggle sound.

## Develop

Open **Open in Godot.cmd** in this workspace, or import **project.godot** in Godot 4.6.3 and press **F5**. The shift scene previews the assembled exhibits and porter in the 3D editor. Editing an exhibit position in the manifest also moves its pedestal. The game uses GDScript and the Compatibility renderer.

| Directory | Contents |
| --- | --- |
| `game/` | Shift scene, game state, follow camera, targeting and throw feedback |
| `actors/` | Player movement, pickup, loose-body physics and truck packing |
| `levels/alderwick/` | Museum, loading bay and the 30-entry exhibit manifest |
| `art/` | Original 3D character, exhibits and geometry construction |
| `ui/`, `audio/` | Dispatch screens, status display and synthesized sounds |
| `assets/` | Game icon, Barlow fonts and font licenses |
| `tests/` | Playthrough verification using the actual shift scene |

Run the movement checks and campaign playthrough, or rebuild the Windows executable from the project directory with the matching editor and Windows export template installed.

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --script res://tests/porter_motion.gd
godot --headless --fixed-fps 60 --script res://tests/loading_truck_motion.gd
godot --headless --fixed-fps 60 --script res://tests/shift_integration.gd
mkdir -p build/windows
godot --headless --export-release "Windows Desktop" build/windows/GalleryHaul-1.1.exe
```

The project uses the Godot Engine and Barlow typefaces. The Windows build includes their notices. [Godot Engine](https://godotengine.org/license/) · [Barlow](https://github.com/jpt/barlow)
