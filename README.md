# Vesperhold — Godot 4.8 Prototype

A gothic feudal vampire-colony simulation prototype. M0/M1 establishes the tile-based estate, construction tools, day/night clock, and sunlight model. M2 introduces founding-sire creation and the first playable vampire survival loop.

## Requirements and launch

- Godot **4.8 stable**, standard GDScript build (no .NET build required).
- Windows, Linux, or macOS desktop.

1. Extract the repository ZIP or clone the repository.
2. Open Godot 4.8 and choose **Import**.
3. Select `project.godot` from the extracted project folder.
4. Open the project and press **F5**.
5. Create the founding vampire and choose **Awaken the Founding Vampire** to enter the manor.

Official Godot 4.8 archive: https://godotengine.org/download/archive/4.8-stable/

## M2 — founding sire creation

The opening screen keeps the **Awaken the Founding Vampire** action in a fixed bottom bar while the identity, attributes, and traits columns scroll independently above it. The action remains visible at compact window sizes.

The opening screen lets the player set:
- Sire name and Father/Mother presentation.
- One of five bloodlines.
- Six starting attributes: Might, Agility, Endurance, Presence, Will, and Stealth.
- Boons and drawbacks using a finite creation-credit budget.

### Creation credits

- Standard start: **10 credits**.
- Ordinary drawbacks can grant up to **8 additional credits**.
- Standard creation ceiling: **18 credits**.
- **Legendary Vampire** is the only drawback that can break the standard ceiling; it grants a separate **6-credit** bonus, allowing up to **24 credits**.
- Boons spend credits. Attribute increases above the base value of 4 cost **1 credit per attribute point**. The +1 attribute boons (Iron Will, Graceful Predator, Commanding Presence) also cost **1 credit each**. Predator's Constitution (+20 health) costs 2; Deep Blood Reserve (+30 stored blood units) costs 1.
- Purchased attribute values are capped at 8 before bloodline and trait modifiers.

### Bloodlines

| Bloodline | Strength and identity | Starting gift |
|---|---|---|
| **Ferox** | Bestial, mighty and conspicuous; stronger physical profile and higher blood demand. | Predator's Surge |
| **Sovereign** | Strong Presence and Will; suited to command and future enthrallment systems. | Imperious Bearing |
| **Sanguine** | Blood manipulation and healing; can convert stored blood into recovery. | Blood Mend |
| **Veilborn** | Stealth, agility and transformation; weaker in direct confrontation. | Umbral Step |
| **Eclipsed** | Needs less blood, never requires sleep, and suffers substantially less sunlight damage; weaker gifts. | Long Vigil |

Legendary starts choose one high-level unique gift from the selected bloodline.

### Character traits

Implemented boons: Iron Will, Graceful Predator, Commanding Presence, Predator's Constitution, and Deep Blood Reserve.

Implemented drawbacks: Restless Hunger, Sun-Frail, Sacred Aversion, Riverbound, Narrow Appetite, Dark Father/Mother, and Legendary Vampire.

Some drawbacks are recorded on the sire profile now, but their full world consequences depend on systems that arrive later. In particular, Dark Father/Mother restricts future siring to child vampires; child-vampire creation, adult-donor eligibility rules, sacred-object interactions, river traversal, authority investigations, and safe-house travel are not yet playable.

## M4 — human settlement and social web

M4 introduces a starter population around the manor and the first working social-control loop.

### The village

- Eight named villagers across four households: Alder, Reed, Mill, and Thorn.
- Occupations include Miller, Weaver, Woodcutter, Herbalist, Reeve, Guard, and Farmer.
- Daily routine: work during the day, shared midday meal, evening leisure on the village green, and home at night. Guards patrol late at night.
- Villagers move between home, work, gathering, and assigned-service waypoints.
- Needs include hunger, fatigue, safety, and morale. Work raises fatigue; meals and rest reduce needs; fear and insecurity can erode morale.
- Household members maintain changing relationship bonds. Suspicion and rumor can spread between household members over time.
- Villagers who observe the vampire may become suspicious. Higher vampire Stealth reduces how quickly that suspicion grows.

### Relationships with the sire

Select a villager by clicking their sprite while the Select tool is active. Social actions require the vampire to be within **112 pixels**.

| Action | Effect |
|---|---|
| **Bribe** | Costs 10 silver. Increases trust and loyalty, slightly reduces suspicion. The estate begins with 80 silver. |
| **Intimidate** | Uses vampire Presence and Might against human Will. Increases fear and a little loyalty, but reduces trust and increases suspicion. |
| **Enthrall** | Attempts to bind the villager. High Presence is the strongest influence; trust, fear, and Stealth help, while human Will and suspicion resist. Failure increases suspicion. |

Villager details show occupation, household, current routine, household bond strength, trust, fear, suspicion, loyalty, hunger, fatigue, safety, morale, and the latest memory.

Enthralled residents accept broad duties rather than individual task micromanagement:
- **Household** — resume their ordinary routine.
- **Estate Steward** — serve around the manor during the day.
- **Blood Courier** — report to the blood-vault waypoint during the day.
- **Night Watch** — patrol the manor approach after dusk.

### Vampire mechanics Codex

Press **I** or click **Codex** to open a scrollable reference covering all six attributes and all fifteen starting/advanced bloodline gifts. It includes numerical power effects, durations, travel distances, blood costs, and cooldowns. The active gift's tooltip repeats its full description.

Current attribute effects:
- **Might** contributes to intimidation pressure.
- **Agility** increases movement speed by 5.5% per point above 4.
- **Endurance** contributes 10 maximum health per point. Ironhide temporarily adds Endurance and health.
- **Presence** strongly improves intimidation and enthrallment.
- **Will** improves the sire's influence and will be expanded into broader supernatural resistance later.
- **Stealth** reduces suspicion growth and improves enthrallment influence. Wraith Form temporarily raises effective Stealth.

The Codex distinguishes implemented effects from future uses. Combat, labor efficiency, and several broader attribute checks are not yet implemented.

## M3 — lifestyle-driven evolution

The founding vampire's development is determined by the life they lead. The player cannot assign level-up points or select newly learned gifts. Actions build hidden lifestyle affinities; at each automatic awakening the strongest established tendency determines which attribute improves.

Currently tracked behavior includes:
- Feeding from stored blood, building predatory instinct.
- Activating a bloodline gift, practicing that gift's discipline.
- Resting in the founding crypt, deepening adaptation.
- Surviving prolonged direct sunlight exposure, building fortitude.
- Traveling a meaningful distance during nighttime, deepening shadowcraft.

Awakenings automatically increase a related base attribute, with a growth cap of 15. Endurance growth also increases maximum health. Repeated use of bloodline gifts can automatically unlock additional powers. The player may cycle among gifts already earned with **C**, but cannot choose what is learned.

The **The Shaping of Blood** panel shows the awakening stage, broad lifestyle tendencies, current six base attributes, and the latest transformation or newly awakened gift. It deliberately does not show affinity scores, exact unlock thresholds, or a prediction of the precise next stat or ability.

Progression currently exists for the active campaign session only. Save/load and inheritance of accumulated lifestyle history across succession are reserved for later milestones.

## M2 — playing the founding vampire

After character creation, the sire begins in the manor crypt. The estate HUD displays health, hunger, stored blood, bloodline and active gift. The camera follows the sire by default with smooth tracking. Middle- or right-mouse dragging enters free-look mode for scouting the estate; press `F` or use the Camera button to snap back to the sire and resume following.

| Input | Action |
|---|---|
| `WASD` or arrow keys | Move the vampire; the camera follows the sire by default |
| `E` | Feed from the sealed blood vault when nearby |
| `T` | Rest in the founding crypt; ordinary vampires wake automatically at dusk |
| `Q` | Activate the active bloodline gift |
| `C` | Cycle through gifts already learned through lifestyle progression |
| `Space` | Pause/resume the simulation clock |
| `1`–`6` | Select, floor, wall, door, roof, erase tools |
| Left click | Select a tile or use the active construction tool |
| Middle or right mouse drag | Temporarily pan the free camera; following switches off while scouting |
| `F` or click Camera button | Toggle camera follow; enabling it recenters on the sire |
| Mouse wheel | Zoom |
| `V` | Toggle sunlight overlay |
| `R` | Toggle roof cutaway; hidden roofs still protect against sunlight |
| `G` | Toggle the grid |
| `Esc` | Return to the Select tool |

### Survival rules in this milestone

- Hunger rises over game time and is modified by the vampire's bloodline and traits.
- Feeding from the sealed blood vault consumes 25 stored blood units and reduces hunger.
- Direct sunlight damages exposed vampires. The Eclipsed bloodline takes less damage.
- Resting in the crypt accelerates the clock and restores health. Non-Eclipsed vampires automatically wake at dusk.
- Bloodline powers have a cooldown. Sanguine abilities consume stored blood; Veilborn movement powers perform a collision-aware shadow-step.

The vampire sprite is currently a procedural placeholder rendered in bloodline-specific colors; final animated pixel-art characters are not included yet.

## M0/M1 — estate foundation

- 40 × 30 tile-based map using `TileMapLayer`.
- Separate ground, floor, structure and roof layers.
- Bundled pixel-art tileset and sample manor with roofed and open wings.
- Floor, wall, door, roof and erase construction tools.
- Selectable-tile inspector.
- Pausable, accelerated day/night clock and ambient tint.
- Finite directional sunlight shadows: roofs and structures protect their own tiles and cast bounded down-sun shadows. Shadows lengthen at low sun and shorten around midday.
- Camera zoom, middle-mouse panning and sunlight overlay.

The sunlight system is a top-down grid approximation, not physically accurate volumetric lighting. Running water in the sample map is decorative only in this milestone.

## Automated validation

Run the complete local Godot test suite:

- Windows: `tools/run_tests.bat`
- PowerShell: `tools/run_tests.ps1`
- Linux/macOS: `tools/run_tests.sh`

The Godot executable must be available on PATH as `godot`. The PowerShell runner also accepts `-Godot "C:\path\to\Godot_v4.8-stable_win64.exe"`; the batch runner accepts the `GODOT_EXE` environment variable; the shell runner accepts `GODOT_BIN`.

The GitHub Actions workflow downloads Godot 4.8 stable and runs:
1. Project import/resource parsing.
2. Sunlight model unit tests.
3. Vampire creation and bloodline rule tests.
4. Human settlement model and social-action tests.
5. Vampire Codex completeness tests.
6. Scrollable Codex UI smoke test.
7. Lifestyle progression tests.
8. Vampire pawn behavior tests.
9. Camera follow/free-pan tests.
10. Character creation UI smoke test.
11. Estate scene resource test.
12. A short headless launch of the configured game entry scene.

**Verified M4 branch head:** the Godot 4.8 headless workflow completed successfully on commit `5889851e849e7f3a114c04c239281f81f0727d05`. It passed **210 assertions with zero failures**: 14 sunlight, 28 vampire creation, 24 lifestyle progression, 43 settlement/social simulation, 43 Codex content, 8 scrollable Codex UI, 28 vampire behavior, 8 camera, 7 creator UI, and 7 estate-scene checks. Project import and the short game-entry launch also passed. [View the successful run](https://github.com/palimpsestate/Vesperhold/actions/runs/50444288960).

This is automated headless/runtime validation. It does not replace a visual review of the interactive manor in a desktop Godot window.

## Not yet implemented

M4 adds a small human settlement, household relationships, needs, rumors, bribery, intimidation, enthrallment, and broad servant duties. Not yet implemented: larger autonomous populations, obstacle-aware pathfinding, a complete production/trade economy, living-donor feeding, vampire siring and child-vampire gameplay, dynasty succession and inherited lifestyle histories, saving/loading progression, combat and weapons, room recognition, construction resource costs, full river/sacred-object effects, regional politics, the Legendary Vampire investigation, and safe-house travel. Some related drawbacks are currently data-only flags so their future costs and restrictions can be connected without changing character creation data.

## Source layout

```text
Vesperhold/
├── project.godot
├── README.md
├── assets/
│   └── vesperhold_tiles.png
├── scenes/
│   ├── character_creation.tscn
│   ├── main.tscn
│   └── vampire_pawn.tscn
├── scripts/
│   ├── character_creation.gd
│   ├── game_state.gd
│   ├── settlement_manager.gd
│   ├── settlement_model.gd
│   ├── settlement_villager.gd
│   ├── vampire_codex.gd
│   ├── lifestyle_progression.gd
│   ├── main.gd
│   ├── sun_overlay.gd
│   ├── sunlight_model.gd
│   ├── vampire_pawn.gd
│   └── vampire_rules.gd
├── tests/
│   ├── test_character_creation_smoke.gd
│   ├── test_lifestyle_progression.gd
│   ├── test_settlement_model.gd
│   ├── test_vampire_codex.gd
│   ├── test_codex_ui_smoke.gd
│   ├── test_scene_smoke.gd
│   ├── test_sunlight_model.gd
│   ├── test_vampire_pawn.gd
│   └── test_vampire_rules.gd
├── .github/workflows/godot-ci.yml
└── tools/
    ├── run_tests.bat
    ├── run_tests.ps1
    └── run_tests.sh
```
