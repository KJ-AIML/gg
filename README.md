# Gallery Haul

Alderwick Museum is moving. Choose the museum porter or Bramble, a flaxen-maned chestnut courier pony. Break down the ten-piece dinosaur skeleton, clear the earth, art, and space galleries, and pack all 30 exhibits into the orange truck. Carry them up the loading ramp or throw them over the tailgate. Your fastest completed shift is saved on this computer.

![Bramble on Gallery Haul's dispatch sheet beside Alderwick Museum's dinosaur and truck.](docs/bramble-in-alderwick.png)

## Play

From a source checkout, import **project.godot** into Godot 4.6.3 and press **F5**. In the Windows distribution, extract the ZIP and launch **GalleryHaul.exe**. On the dispatch sheet, press **C** or click the courier selector to preview Bramble in the museum. Choose **Start shift** or press **Enter** to play.

| Action | Keyboard and mouse | Gamepad |
| --- | --- | --- |
| Switch courier on the dispatch sheet | C or click the selector | North face button |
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
| `art/pony/`, `art-source/bramble/` | Bramble's portable rigged model, gameplay animation and original editable art sources |
| `ui/`, `audio/` | Dispatch screens, status display and synthesized sounds |
| `assets/` | Game icon, Barlow fonts and font licenses |
| `tests/` | Playthrough verification using the actual shift scene |

Run the movement checks and campaign playthrough, or rebuild the Windows executable from the project directory with the matching editor and Windows export template installed.

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --script res://tests/porter_motion.gd
godot --headless --fixed-fps 60 --script res://tests/loading_truck_motion.gd
godot --headless --fixed-fps 60 --script res://tests/shift_integration.gd
godot --headless --fixed-fps 60 --script res://tests/bramble_shift.gd
mkdir -p build/windows
godot --headless --export-release "Windows Desktop" build/windows/GalleryHaul-1.2.exe
```

The [Bramble model](art/pony/bramble.glb) includes the skeleton, idle, walk and trot clips, coat and hair textures, fitted halter and embroidered saddlecloth. Open the GLB directly in a 3D editor to inspect or modify it. To rebuild it from the [original sculpt and saddlery source](art-source/bramble/export_pony.py), use Python 3.14 with the [art dependencies](art-source/bramble/requirements.txt) and run `python art-source/bramble/export_pony.py` from the project root. Pass a different GLB filename to write a separate version. Playing and exporting the game only require Godot and its matching export templates.

The project uses the Godot Engine and Barlow typefaces. The Windows distribution includes their notices. [Godot Engine](https://godotengine.org/license/) · [Barlow](https://github.com/jpt/barlow)
