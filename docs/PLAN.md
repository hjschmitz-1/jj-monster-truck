# JJ's Candy Monster Truck — Plan

## Context
JJ (age 4) and Hannah want a 3D monster truck game: drive around a candy land arena in third person, hit ramps and jumps, collect candy and do tricks for points, and build your own truck first. It runs in a web browser on this computer and is made with Godot 4.7.2 (`C:\Users\HannahSchmitz\Godot`). Later: race mode, demolition derby, local multiplayer. The repo is empty apart from a README.

### What JJ and Hannah chose
| Topic | Choice |
|---|---|
| Arena | Candy land: candy ramps, giant lollipops, colorful hills |
| Truck maker | Color, body shape (**Unicorn/Candy**, **Shark**), wheels, name + stickers |
| Tricks | Big air, spins, wheelies (flips were dropped: too easy to land on the roof) |
| Upside down | Press a button to flip back over |
| Controls | Gamepad **and** keyboard |
| Goal | Free play forever, no losing, score keeps going up |
| Look | Bright and cartoony, built from simple 3D shapes (no downloads) |
| Collectibles | Candy pieces (gumdrops, wrapped candies, lollipops) |
| Menus | Big picture buttons, almost no words |
| Hosting | This computer only for now |

## Technical approach
- **Godot 4.7.2 with GDScript and the Compatibility renderer.** The browser build needs this renderer (WebGL2).
- **Web export, single-threaded** (thread support off), so it runs from a plain local web server without special headers. One-time setup: download the Godot 4.7.2 export templates (Editor → Manage Export Templates). There are none in `%APPDATA%\Godot\export_templates` today.
- **Arcade truck physics, not realistic.** The truck is a `RigidBody3D` with 4 raycast "springs" for bouncy monster-truck suspension. It has high grip, a low center of mass so it doesn't tip over too easily, and kid-friendly air control: turning spins the truck in the air, and it always levels its nose and sides so every jump lands on the wheels. This is easier to tune for "fun" than `VehicleBody3D`.
- **Built for the later features from day one:**
  - A `TruckConfig` resource (color, body, wheels, stickers, name) that the truck maker produces and the truck reads.
  - Each player's input is read through a `player_index` / device ID, never through global actions directly. That keeps local split-screen multiplayer a small change.
  - A `GameMode` base scene/script. Free Play is the first mode; Race and Derby become sibling modes later.

## Project layout
```
project.godot
export_presets.cfg            # Web preset (single-threaded)
scenes/
  main_menu.tscn              # big picture buttons: Build Truck, Play
  truck_builder.tscn          # turntable preview + picture-button pickers
  arena_candy.tscn            # the candy land arena
  truck/truck.tscn            # RigidBody3D + raycast wheels + body slot
  truck/bodies/shark.tscn, unicorn.tscn
  truck/wheels/giant.tscn, spiky.tscn, glowing.tscn
  pickups/gumdrop.tscn, wrapped_candy.tscn, lollipop.tscn
  ui/hud.tscn                 # big score number + candy icon
scripts/
  truck_config.gd             # Resource
  truck_controller.gd         # driving, suspension, air control, flip-over
  trick_detector.gd           # air time / spins / wheelies -> points
  game_mode.gd, free_play.gd
  pickup.gd                   # spin, bob, collect, respawn
  follow_camera.gd            # smooth 3rd-person chase cam
  game_state.gd               # autoload: current TruckConfig, score
tools/serve.ps1               # export to build/web and serve on localhost
```

## Features (first version)

**1. Main menu.** Two huge picture buttons: a wrench (build a truck) and a play arrow (drive). Works with gamepad, keyboard and mouse.

**2. Truck builder.** The truck spins slowly on a turntable while JJ picks:
- **Color:** about 8 big color swatches
- **Body:** Shark (fin, teeth) or Unicorn/Candy (horn, sparkly stripes)
- **Wheels:** Giant, Spiky or Glowing
- **Stickers:** None, Flames, Stars or Hearts
- **Name:** an optional text box for a grown-up to type, shown above the truck

Every choice is a picture button. Picking something plays a fun "boing" sound and the truck updates right away. The trucks are not saved between sessions (a possible later feature).

**3. Candy land arena.** An enclosed, roughly circular area with soft walls (candy cane fence) so JJ can't drive off the edge. It includes chocolate-bar ramps, gumdrop hills, a big half-pipe, a jump over a "milk river", giant lollipops and cupcake towers. The pieces are built from Godot primitive meshes with bright materials.

**4. Driving and controls**
| Action | Gamepad | Keyboard |
|---|---|---|
| Gas / reverse | RT / LT (or left stick up and down) | W / S or ↑ / ↓ |
| Steer, and tilt or spin in the air | Left stick | A / D or ← / → |
| Hop (small jump) | A | Space |
| Flip back over | Y | R |
| Pause / menu | Start | Esc |
| Trick guide (pictures of each trick) | Back / Select | Tab |

There is also an automatic hint: if the truck stays upside down for 3 seconds, a big flashing "Y / R" icon appears.

**5. Points**
- Candy: gumdrop +10, wrapped candy +25, lollipop +50. Candy respawns after a short time so free play never runs out.
- Tricks are scored on landing upright:
  - Big air: +10 for every half second in the air
  - Flip: +100 each (counted from pitch rotation)
  - Spin: +75 for each full 360° (counted from yaw rotation)
  - Wheelie: +20 for every second on only the back wheels
- Feedback: a big "+100" number pops up with confetti and a cheerful sound. The score at the top is a big number next to a candy icon. Crashing never takes points away.

**6. Camera.** A smooth chase camera behind and above the truck. It pulls back a little at speed and in the air, and stays level so nobody gets motion sick.

**7. Sound.** Engine hum that rises with speed, boing on landing, chime for candy, fanfare for tricks. All sounds come from free CC0 sources or are generated, and are stored in `audio/`.

## Build order (milestones)
1. **Project skeleton:** project.godot, Compatibility renderer, input map, web export preset, `tools/serve.ps1`. Check that an empty scene runs in the browser.
2. **Drivable truck** on a flat floor: suspension, steering, chase camera, flip button.
3. **Candy arena** with ramps, walls and props.
4. **Tricks and candy pickups**, plus HUD and popups.
5. **Truck builder**, main menu and the `TruckConfig` flow.
6. **Sound and polish:** tune the physics with JJ ("is it fun?"), confetti, music.
7. Later: Race mode, Demolition Derby, split-screen multiplayer, saving trucks.

## Verification
- Run in the Godot editor (F5) after each milestone to test quickly.
- Export with Web → `build/web/`, serve it with `tools/serve.ps1` (Godot's built-in "Run in Browser" also works), and open `http://localhost:8060` in Chrome or Edge.
- Test checklist: driving works on both keyboard and gamepad; tipping over and pressing Y/R recovers; each trick gives the right points; candy respawns; the truck built in the builder appears in the arena; frame rate stays smooth in the browser.
- JJ playtest: can JJ use the menus without reading, and can JJ do a spin?
