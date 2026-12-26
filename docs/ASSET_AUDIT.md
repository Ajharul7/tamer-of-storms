# Asset audit — Sprint 0 (27 Dec 2026)

Status: **licences not yet verified.** Do not release commercially, and think
twice about keeping raw third-party packs in a public repo, until every row
below has a source + licence. Fill in Source/Licence as you check each one.

## Actually used by the current build
| Asset | Used for | Source | Licence |
|---|---|---|---|
| models/Dragon2.glb (+ Ashwing textures) | Veyra | ? | ? |
| models/Rider.glb | Skykeeper | ? | ? |
| models/Saddle.glb | saddle | ? | ? |
| models/R_fantasy-dragon-egg.glb (+ textures) | eggs | ? | ? |
| models/R_cumulus-cloud.glb (+ textures) | clouds | ? | ? |
| models/R_mountain.glb, R_mountain-peak.glb (+ textures) | distant mountains | ? | ? |
| models/R_oak-tree.glb, R_tall-green-pine-tree.glb (+ textures) | trees | ? | ? |
| models/R_bush.glb, R_shrub.glb, R_grey-rock.glb (+ textures) | scatter | ? | ? |
| models/R_green-grass-clump.glb, R_tall-wild-grass-clump.glb (+ textures) | grass clumps | ? | ? |
| models/R_sheep/deer/wild-boar/pig/goat/rabbit.glb (+ textures) | animals | ? | ? |
| textures/grass_color.jpg, grass2_color.jpg, rock.png | terrain | ? | ? |
| assets/flipbooks/fb_fire_plume_8x8.png | breath particles | ? | ? |
| grass/ (toon grass shader) | grass blades | fcidade (itch.io) | CC0 per grass/LICENSE.txt — verify |

## Orphaned — delete after Masum confirms (textures with no model in repo)
Building texture sets in `models/` whose GLBs were removed in the
"Remove unused assets" commit: R_barn_*, R_blacksmith_*, R_cherry-blossom-tree_*,
R_cottage_*, R_english-stone-cottage_*, R_farmhouse_*, R_german-half-timbered-house_*,
R_grass_*, R_lighthouse_*, R_medieval-castle_*, R_medieval-stone-well_*,
R_medieval-timber-frame-house_*, R_mossy-boulder_*, R_pine-tree_*,
R_stone-round-tower_*, R_tavern_*, R_thatched-cottage_*, R_tudor-style-house_*,
R_waterfall_*, R_windmill_*, R_wizard-tower_*, R_wooden-cabin_*,
Knight_knight_texture.png.
These are dead weight (~half the repo). Removing them from HEAD does not
shrink git history; a history rewrite is a separate, deliberate decision.

## Rules going forward
1. No new asset pack enters the repo without source + licence recorded here.
2. Prefer CC0 / clearly commercial-use assets; keep the licence file beside it.
3. Models from 3dassets.dev use KHR_mesh_quantization, which Godot 4.8 does
   not import (invisible models). Dequantize first (e.g. `@gltf-transform`).
