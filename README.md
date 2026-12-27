# RIFTWINGS

A single-player, third-person dragon-rider action-adventure built in
**Godot 4.8** for **Windows PC + Mac**. You are a Skykeeper, keeper of the
ancient Sky Anchors; your dragon Veyra is your partner, not your mount.
Repair the anchors, free captive dragons from the Covenant, and restore the
sky routes — neither of you can do it alone.

> Status: vertical slice playable end to end. Episode 1, "The Broken
> Anchor", runs on one island: repair the Anchor, hatch Veyra, fly the sky
> route, destroy the Covenant turrets, disable the restraint machine and
> escape against the clock. See `docs/GDD_LITE.md` for the design and
> `docs/RIFTWINGS_FIX_PLAN.md` for the roadmap.

## Getting started

### 1. Install Godot
Download **Godot 4.8 (stable, standard / GDScript build — not the .NET one)**
from https://godotengine.org/download. No installer needed: unzip and run.
Use exactly 4.8 if possible; other 4.x versions may re-import assets
differently.

### 2. Clone the repo
```bash
git clone https://github.com/Ajharul7/tamer-of-storms.git
cd tamer-of-storms
git checkout develop
```

### 3. Open the project
Launch Godot → **Import** → select `project.godot` in this folder →
**Import & Edit**. The first open imports all models/textures and can take a
minute or two; let it finish before running.

### 4. Run the game
Press **F5** (or ▶ Play). **F8** stops it. After pulling new changes,
**F8 → F5** restarts with the latest code.

## Controls
| Input | On foot | Riding / flying |
|---|---|---|
| Mouse | Look around (captured; **Esc** pauses) | Look around / aim breath |
| **W / S** or ↑ / ↓ | Walk forward / back | Fly forward / back |
| **A / D** or ← / → | Turn | Turn |
| **Shift** | Run | Descend |
| **Space** | Jump | Ascend |
| **E** | Hatch egg / mount (near dragon) | Land, then dismount |
| **F** | — | Boost |
| **R** | — | Barrel roll (speed burst) |
| **Hold Left Mouse** | — | Elemental breath (watch the heat bar) |
| **1 / 2 / 3** | Veyra: Follow / Stay / Call | — |
| **F2 / F3** | Cycle quality Low/Medium/High · toggle FPS overlay | same |

All gameplay keys are InputMap actions in `project.godot`.

## How to play (vertical slice: The Broken Anchor)
Title screen → **New Game** or **Continue** (progress auto-saves to
`user://save.json` at each objective; Esc → Save also works). Follow the
gold marker and the objective text at the top — it also shows a compass
arrow and distance to your target, and story subtitles play at the bottom:
1. **Repair the Sky Anchor** — hold **E** beside it.
2. **Hatch your dragon** from an egg (**E**), mount (**E**), take off (**Space**).
3. **Fly the sky route** — through the 3 glowing rings in order (the next
   one pulses gold).
4. **Destroy the 3 Covenant turrets** with breath (hold **LMB**, mind the
   heat bar; their cores flare red just before they fire — keep moving).
5. **Land and disable the restraint machine** — hold **E** beside it.
   Use **1/2/3** to command Veyra: Follow / Stay / Call.
6. **Escape!** You have **90 seconds** to mount and fly through the escape
   ring. Running out of time sends you back to the checkpoint with the
   timer reset — it is not a hard fail.

Finishing shows the slice-complete screen (session time, Veyra's level)
with Free Roam / Save & Quit. Sound is fully procedural — synthesized
chimes, turret zaps, hits and a soft ambient pad, no audio files.
If you or Veyra run out of HP you respawn at the last objective checkpoint.
Animals can still be hunted for XP (+10 each, level every 50). Breath
damages animals and turrets, not trees or scenery.

## Project structure
```
project.godot   Godot 4.8, Forward+, 1920x1080, InputMap actions
main.tscn       Root scene: one Node3D with main.gd attached
main.gd         Bootstrap + all shared state; behaviour lives in scripts/
scripts/        world.gd (sky/terrain/island/grass), player.gd (knight/input/camera),
                dragon.gd (eggs/flight/breath/companion), wildlife.gd (animals/XP),
                ui.gd (HUD/dialogue/menus/settings), game.gd (objectives/rings/
                turrets/timer/save), audio.gd (procedural synthesized sound)
grass/          Toon grass shader + MultiMesh grass (CC0, see grass/LICENSE.txt)
models/         GLB models + textures (dragon, rider, eggs, animals, scatter)
textures/       Terrain textures
assets/         Breath flipbook texture
docs/           GDD_LITE.md, RIFTWINGS_FIX_PLAN.md, ASSET_AUDIT.md,
                archive_dormant_code.md (removed village/second-island code)
```

Key things before editing the code:
- All shared state lives in `main.gd`; each `scripts/*.gd` module is a
  RefCounted with a `g` back-reference to main, so state is `g.knight`,
  cross-module calls are `g.world._terrain_h(...)` etc.
- Terrain height `_terrain_h(x, z)` is duplicated analytically in
  `grass/toon_grass.gdshader` so grass sits on the hills. **Change both.**
- World placement is seeded (`seed(20261227)` in `_ready`): same island
  every run, so bugs are reproducible.
- Quality (F2) is saved to `user://settings.cfg`; grass density applies
  on restart, fog/shadows/SSAO apply immediately.
- Models from 3dassets.dev use `KHR_mesh_quantization`, which Godot 4.8
  does not import (invisible). Dequantize first (e.g. `@gltf-transform`).

## Contributing
1. Work on `develop` (or a branch off it: `your-name/short-feature-name`).
2. One feature/fix per branch; code is split by system under `scripts/`,
   so small branches merge cleanly.
3. Test with **F5** before pushing. Note FPS (F3) in the PR if you touched
   grass, shadows, fog or scatter counts.
4. Never commit `.godot/`. Do commit `export_presets.cfg` once created.
5. No new assets without source + licence in `docs/ASSET_AUDIT.md`.

## Asset credits & licences
Models, textures and shaders come from several third-party sources.
**Not all licences have been verified yet** — see `docs/ASSET_AUDIT.md`.
Before any commercial release, verify each asset and complete the credits.
Do not redistribute the raw asset packs on their own.
