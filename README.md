# Vesperhold — Godot 4.8 Prototype

A first runnable M0/M1 foundation for the Vesperhold gothic vampire colony simulation.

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
| `Esc` | Return to Select tool |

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

## Current prototype boundaries

This milestone is deliberately limited to the map/building/sunlight foundation. It does **not** yet implement vampire movement, vampire damage, human jobs, resource costs, wall construction time, room recognition, pathfinding, save/load, combat, running-water rules, or autonomous characters. Water in the demonstration map is visual only.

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
- `main.gd` currently owns the prototype clock and map interaction. As systems grow, split the clock, world map, construction, lighting, and UI into dedicated managers/resources.
