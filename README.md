# Vesperhold — Godot 4.8 Prototype

A Godot 4.8 prototype for Vesperhold. M0/M1 provides the tile-based manor, construction, clock, and sunlight model; M2 adds sire creation and the first playable vampire survival loop.

## Requirements

- Godot **4.8 stable** (standard/GDScript build; no .NET build required).
- Windows, Linux, or macOS desktop.

Official download: https://godotengine.org/download/archive/4.8-stable/

## Run the project

1. Extract the `Vesperhold_Godot_Prototype` folder.
2. Open Godot 4.8.
3. Choose **Import** and select the `project.godot` file inside this folder.
4. Open the project and press **F6** to run the main scene or **F5** to run the project.

The project uses a runtime-created `TileSet` and the bundled `assets/vesperhold_tiles.png` atlas. No external add-ons are required.

## Controls

| Input | Action |
|---|---|
| Left click | Select a tile or use the active build tool |
| Middle mouse drag | Pan camera |
| Mouse wheel | Zoom in / out |
| `1` | Select tool |
| `2` | Place stone floor |
| `3` | Place wall |
| `4` | Place door |
| `5` | Place roof |
| `6` | Erase all placed layers on a tile |
| `Space` | Pause / resume simulation clock |
| `V` | Toggle sunlight overlay |
| `R` | Toggle roof visibility (roof still protects from sunlight) |
| `G` | Toggle grid |
| `Esc` | Return to Select tool |\n| `WASD` / Arrow keys | Move the founding vampire |\n| `E` | Feed from the sealed blood vault when nearby |\n| `T` | Rest in the founding crypt (auto-wakes at dusk) |\n| `Q` | Activate the current bloodline gift |

The top bar also contains pause, speed, sunlight-overlay, and roof-visibility controls. The bottom bar contains the build tools.

## What is implemented

- 40 x 30 tile-based outdoor map, rendered with `TileMapLayer`.
- Runtime-generated `TileSet` using a compact bundled pixel-art atlas.
- Separate ground, floor, structure, and roof layers.
- A sample manor footprint with a roofed west wing and open east wing.
- Floor, wall, door, roof, and erase tools.
- Tile selection inspector.
- Pausable accelerated in-game clock.
- Day/night ambient tint using `CanvasModulate`.
- Directional sunlight calculation with finite shadows. Roofs, walls, and doors protect their own tiles and cast bounded shadows down-sun; low-angle sun casts longer shadows than midday sun.
- Sun-exposure overlay and roof cutaway toggle. Hiding the roof is a visual cutaway only: roof tiles continue to block sunlight.
- Camera zoom and middle-mouse panning.

## Automated tests and validation status

Headless GDScript tests are included:

- `tests/test_sunlight_model.gd` checks empty-daylight exposure, night behavior, roof protection, finite wall shadows, direction reversal, and low-sun shadow length.
- `tests/test_scene_smoke.gd` instantiates the actual manor scene and verifies that the open east wing is sun-exposed at midday while the roofed west wing remains protected.

Run both with `tools/run_tests.bat` on Windows, `tools/run_tests.ps1` in PowerShell, or `tools/run_tests.sh` on Linux/macOS. The scripts expect the Godot 4.8 executable to be available as `godot` on PATH. The PowerShell runner also accepts `-Godot "C:\path\to\Godot_v4.8-stable_win64.exe"`; the batch runner accepts a `GODOT_EXE` environment variable; the shell runner accepts `GODOT_BIN`.

A GitHub Actions workflow is included at `.github/workflows/godot-ci.yml`. It downloads the official Godot 4.8 stable Linux build and automatically runs both test suites on pushes and pull requests.

The assistant's local workspace did not have a Godot executable installed, so engine-backed validation was run through GitHub Actions instead. The Godot 4.8 headless run on commit `26afcaddd775b9aad7de042751831d7516b63f72` completed successfully: project import/resource parsing passed, all 14 sunlight assertions passed, and all 7 main-scene smoke assertions passed (21 checks total, 0 failures). See the [successful CI run](https://github.com/palimpsestate/Vesperhold/actions/runs/50405676882).

## M2: Founding vampire\n\n- Character-creation entry screen with sire name and Father/Mother presentation. The Dark Father/Mother drawback label follows the chosen presentation.\n- Five starting bloodlines: Ferox (bestial physical power), Sovereign (Presence and command), Sanguine (blood healing/manipulation), Veilborn (stealth and shadow-step), and Eclipsed (reduced blood needs, no sleep requirement, improved sunlight tolerance, weaker gifts).\n- Point-buy starts with 10 credits. Regular drawbacks can contribute up to 8 additional credits, for a standard ceiling of 18. Legendary Vampire is the only option that breaks this ceiling, adding 6 credits for a possible 24-point start; it also records three safe houses, high authority alertness, and unlocks a bloodline-specific unique gift. Region-scale investigations and safe-house travel are not implemented yet.\n- Boons spend credits; drawbacks earn credits. Implemented traits include Iron Will, Graceful Predator, Commanding Presence, Predator’s Constitution, Deep Blood Reserve, Restless Hunger, Sun-Frail, Sacred Aversion, Riverbound, Narrow Appetite, Dark Father/Mother, and Legendary Vampire. Traits whose associated future systems do not yet exist are preserved as profile data and described in the UI.\n- The sire's lifestyle is not player-assigned. M2 tracks the starting vampire and exposes their current stats and gifts; automated trait/ability evolution is reserved for a later progression milestone.\n- Playable vampire movement, health, hunger, stored human-blood supply, feeding, sunlight damage, crypt rest, and one active gift per bloodline.\n- Sanguine gifts consume stored blood; Veilborn gifts perform a collision-aware shadow-step; Sovereign and Ferox gifts provide temporary stat/movement effects; Eclipsed gifts provide weaker hunger/sunlight adaptations.\n\n## Current prototype boundaries

M2 does **not** yet implement humans, enthrallment, combat, weapons/armor, feeding from living donors, vampire siring, child-vampire mechanics, dynasty succession, lifecycle-driven ability evolution, room recognition, construction resource costs, save/load, full running-water traversal rules, sacred-object effects, regional politics, the Legendary Vampire investigation, or safe-house travel. Some drawbacks preserve future-system flags but do not yet have an in-world effect. Water in the demonstration map is visual only. The vampire pawn currently uses a procedural placeholder sprite rather than final pixel-art character animation.

The sunlight system is a top-down grid approximation. Roofs and walls cast finite, directional shadows (2 tiles at high sun, up to 8 tiles at low sun). This prevents a perimeter wall from making the entire enclosed footprint permanently shaded. It is not a physically accurate 2D lighting/shadow solution. A later milestone can add tile-specific wall/roof heights, windows, open/closed doors, and richer shadow geometry.

## First-run smoke test

Run `tools/run_tests.bat` first (or the platform equivalent). Then open the project in Godot 4.8 and check that the main scene starts without parse errors, the manor and interface render, and the clock advances. At midday, the open east wing should be mostly sun-exposed except for short shadows near walls; the roofed west wing should remain protected. At dawn/dusk, wall shadows should extend farther. Press `R` to hide roofs and inspect the interior; hidden roofs must continue to protect their cells.

## Source layout

```text
Vesperhold_Godot_Prototype/
├── project.godot
├── README.md
├── assets/
│   └── vesperhold_tiles.png
├── scenes/
│   └── main.tscn
├── scripts/
│   ├── main.gd
│   ├── sun_overlay.gd
│   └── sunlight_model.gd
├── tests/
│   ├── test_sunlight_model.gd
│   └── test_scene_smoke.gd
├── .github/
│   └── workflows/
│       └── godot-ci.yml
└── tools/
    ├── run_tests.bat
    ├── run_tests.ps1
    └── run_tests.sh
```

## Development notes

- The project targets Godot 4.8 and uses `TileMapLayer` rather than the deprecated `TileMap` node.
- The four tilemap layers are intentionally separate so the later simulation can hide roofs, inspect room floors, and change structures independently.
- `main.gd` currently owns the prototype clock, map interaction, and estate HUD. `vampire_rules.gd` contains sire creation data; `character_creation.gd` creates the profile; `vampire_pawn.gd` contains movement and survival behavior; `game_state.gd` passes the created profile into the estate scene.
