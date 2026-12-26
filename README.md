# Tamer of Storms

A single-player 3D dragon-taming game built in **Godot 4.8**. You start on a
bright, Zelda-style open grassland with three starter eggs. Hatch one, mount
your dragon, fly, breathe elemental fire, hunt animals to level up — your
dragon grows bigger and stronger with every level.

> Status: early prototype, actively developed. Expect rough edges.

## Getting started

### 1. Install Godot

Download **Godot 4.8 (stable, standard / GDScript build — not the .NET one)**
from <https://godotengine.org/download>. No installer needed: unzip it and run
the executable. Use exactly 4.8 if possible; other 4.x versions may re-import
assets differently.

### 2. Clone the repo

```bash
git clone <repo-url>
cd tamer-of-storms-godot
```

### 3. Open the project

1. Launch Godot.
2. Click **Import**, browse to this folder, and select `project.godot`.
3. Click **Import & Edit**. The first open imports all models/textures —
   this can take a minute or two. Let it finish before running.

### 4. Run the game

Press **F5** (or the ▶ Play button, top-right). To stop, press **F8** or close
the game window. After pulling new changes, press **F8 → F5** to restart with
the latest code.

## Controls

| Input | On foot | Riding / flying |
|---|---|---|
| Mouse | Look around (mouse is captured; **Esc** releases it) | Look around |
| **W / S** | Walk forward / back | Fly forward / back |
| **A / D** | Turn | Turn |
| **Shift** | Run | Descend |
| **Space** | Jump | Ascend |
| **E** | Hatch egg / mount dragon (near it) | Descend, land, and dismount |
| **F** | — | Boost |
| **R** | — | Barrel roll (with a speed burst) |
| **Hold Left Mouse** | — | Elemental breath (fire / water / grass, by dragon type) |

## How to play

1. Walk to one of the three eggs on the podiums (grass, water, fire) and
   press **E** to hatch it. Your dragon's element matches the egg.
2. Press **E** near the dragon to mount. **Space** to take off and climb.
3. Hunt the animals roaming the field (sheep, deer, boar, pig, goat, rabbit).
   Hold **Left Mouse** to breathe on them. Each kill gives **+10 XP**.
4. Every **50 XP** your dragon levels up: it grows ~8% bigger and its breath
   hits harder. Level and XP are shown top-left.
5. Press **E** to land and dismount.

Breath is intentionally **non-destructive** right now — it only damages
animals, not trees or scenery.

## Project structure

Almost everything is code-built from one script — there is very little scene
setup to learn:

```
project.godot      Project settings (Godot 4.8, Forward+, 1920x1080)
main.tscn          Root scene: a single Node3D with main.gd attached
main.gd            THE game — terrain, grass, sky, player, dragon, eggs,
                   animals, XP/levelling, breath, HUD (~1,400 lines)
grass/             Toon grass shader + MultiMesh grass system
shaders/           Additional shaders
models/            GLB models (dragon, rider, eggs, animals, trees, rocks…)
textures/          Terrain/grass textures
assets/            Flipbook textures (breath fire) and other assets
effects/, scripts/ Effect scenes and helper scripts
STATE.md           Developer notes on current state
```

Key things to know before editing `main.gd`:

- The terrain height function `_terrain_h(x, z)` is duplicated analytically in
  `grass/toon_grass.gdshader` so grass blades sit on the hills. **If you change
  one, change the other.**
- Some features exist in code but are **dormant** (not built in the current
  map): the medieval village (`_build_village()`), castle/waterfall, and a
  second island with a wild dragon you can feed to tame / fight
  (`_build_second_island()`). They're kept for later — don't delete them.
- Models from 3dassets.dev use `KHR_mesh_quantization`, which Godot 4.8 does
  not import (they appear invisible). Dequantize them first (e.g. with
  `@gltf-transform` + `dequantize()`) before adding such models.

## Contributing

1. Pull the latest `main` before starting: `git pull`
2. Work on a branch: `git checkout -b your-name/short-feature-name`
3. Keep changes focused — one feature/fix per branch. Since most code lives in
   `main.gd`, small branches merge much more cleanly.
4. Test by running the game (**F5**) before pushing.
5. Push your branch and open a Pull Request into `main`:
   `git push -u origin your-name/short-feature-name`
6. Don't commit the `.godot/` folder (it's gitignored — Godot regenerates it).

## Asset credits & licences

Models, textures, and shaders come from several third-party sources (among
others: Mint, ambientCG, Polyfork, Literock Studios, Vefects, Flaresmith, and
the fcidade toon-grass shader). Many are CC0 or free for commercial use, but
**not all licences have been verified yet**. Before any commercial release,
check each asset's licence and complete the credits list. Do not redistribute
the raw asset packs on their own.
