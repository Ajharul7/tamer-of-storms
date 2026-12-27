# RIFTWINGS — Fix Plan (PC + Mac first)

Locked 27 Dec 2026: **RIFTWINGS story/bond adventure, Godot 4.8, Windows PC + Mac first.**
Android/touch, kingdom building, many dragon species, multiplayer: deferred.
Repo folder stays `tamer-of-storms` for now (renaming breaks paths/history for no gain);
the game title becomes RIFTWINGS in project settings and README during Sprint 0.

## What we keep from the prototype
- Island as the Shattered Cliffs test arena (retheme later, not rebuild)
- Flight model (boost, barrel roll), elemental breath VFX, mount/dismount with no loading
- Dragon model = Veyra; rider model = Skykeeper; animals = ambient wildlife/food, not the core loop
- Toon grass + bright sky, but with quality settings and a performance budget

## What we stop building until the vertical slice passes
Village, second island, wild-dragon taming, new eggs/species, new asset packs, XP grinding as progression.

## Target
- Runs at 60 FPS on Masum's MacBook Air at native-ish resolution on Medium quality
- Windows export tested before Episode 1 content starts
- Keyboard/mouse first; gamepad added in the slice; remappable InputMap actions

---

## Sprint 0 — Lock & clean (done 27 Dec 2026 on develop, except noted)
Goal: one game, one plan, honest repo.
- [x] Add `docs/GDD_LITE.md`: pillars, core loop, slice scope, deferred list
- [x] README: RIFTWINGS title, correct clone/run steps, correct project structure, PC/Mac controls
- [x] Archive dormant code (`_build_village`, `_build_second_island`, wild dragon) out of `main.gd`
      into `archive/` notes or a branch — delete from the active script
- [x] Asset audit list in docs/ASSET_AUDIT.md; orphan textures flagged,
      deletion still needs Masum's confirmation; licences still to verify
- [x] Remove dead helpers/vars (`_tree`, `_tint`, `_collect_particles`, `_saddle_part`, `_grey_rock`,
      `lightning_t`, duplicate egg colours, unused breath vars)
- [ ] Create `export_presets.cfg` in Godot (Project > Export, install templates,
      add macOS + Windows presets) and commit it; .gitignore no longer excludes it
Exit: fresh clone opens in Godot 4.8 with no missing-resource errors; README matches reality.

## Sprint 1 — Foundation fixes (done 27 Dec 2026 on develop, needs F5 test)
Goal: the prototype is correct and measurable before we build missions on it.
- [x] Esc no longer rebuilds UI (build HUD once, toggle mouse capture only); add pause menu stub
- [x] Saddle visible when mounted (or remove saddle until it looks right)
- [x] Terrain-aware landing + dismount (land on `_terrain_h`, not fixed y=0.2)
- [x] Flight boundary: soft storm-wall turn-back at island radius + margin; remove ISLE2 clamp refs
- [x] Camera collision via SpringArm3D; pitch limits and sensitivity as settings
- [x] InputMap actions in `project.godot`: move_forward/back, turn_left/right (later strafe),
      jump/ascend, descend/run, interact, breath, boost, roll, pause — replace all `KEY_*` polling
- [x] Seeded placement for trees/rocks/bushes/clouds (same island every run)
- [x] Breath aims with camera pitch; add heat resource (fire drains, regenerates, overheat lockout)
- [x] FPS + frame-time overlay (toggle), quality settings: grass density/radius, shadows,
      volumetric fog, SSAO/SSIL, glow — Low/Medium/High presets, saved to user://
Exit: 10-minute free-flight session with no HUD duplication, no landing inside hills,
no flying off the world, FPS visible and recorded on the MacBook Air.

## Sprint 2 — Split main.gd (done 27 Dec 2026, after Sprint 3; needs F5 test)
Goal: parallel work and mission systems become possible. No behaviour change.
Done as flat modules (not the nested layout originally sketched): all shared
state stays in main.gd (149 lines: bootstrap, _ready/_physics_process/
_unhandled_input orchestration); each module is a RefCounted with an untyped
`g` back-reference to main.
```
main.gd            bootstrap + shared state
scripts/world.gd   sky, terrain, island, grass, mountains, model placement
scripts/player.gd  knight, poses, input, on-foot movement, chase camera
scripts/dragon.gd  eggs/hatching, flight, breath, saddle, companion commands
scripts/wildlife.gd animals, XP/levelling
scripts/ui.gd      HUD, title/pause menus, settings/quality
scripts/game.gd    objectives, turrets, anchor/machine, health, save/load
```
- [x] Split with zero behaviour change (verified by de-prefix body equivalence)
- [ ] Typed arrays/classes instead of untyped dictionaries for animals/eggs/colliders
- [ ] One tint helper instead of ~8 copies; one dismount path; animation names as constants
Exit: `main.gd` under ~200 lines (149); game plays identically (F5 to confirm);
each system editable in isolation.

## Sprint 3 — Slice systems (done 27 Dec 2026 on develop, needs F5 test)
Goal: the mechanics RIFTWINGS needs, proven in the arena.
- [x] Objective system: current objective text + marker, complete/fail, next objective
- [x] Checkpoint + local save (user://save.json): position, dragon state, objective index, settings
- [x] Health/damage: Skykeeper HP, Veyra HP, death → respawn at checkpoint (Veyra never permadies)
- [x] Companion commands: Follow / Stay / Call to valid landing spot (ground follow first)
- [x] One enemy that fights back: Covenant turret (telegraphed shots, weak point, HP, death)
      and/or scout drone; breath damages enemies and machinery, still not scenery
- [x] Interact system: contextual prompt + hold-to-repair for the Sky Anchor (Gauntlet-lite)
- [x] Title screen → New Game / Continue; pause menu with settings + quit
Exit: in the arena you can take damage, die, respawn, save, quit, continue, command Veyra,
destroy a turret, and complete a 3-objective test chain.

## Sprint 4 — Vertical slice mission: "The Broken Anchor (lite)" (done 27 Dec 2026, needs F5 test)
As built in the arena (7 objectives): repair the Sky Anchor (hold E) →
hatch Veyra → mount + take off → fly 3 sky-route rings in order → destroy
3 Covenant turrets → land and disable the restraint machine (hold E) →
90-second escape through the ring (timeout = checkpoint respawn, timer
reset). Plus: story subtitle dialogue beats, compass arrow + distance in
the objective HUD, procedural audio module (synthesized SFX + ambient pad,
no assets), slice-complete end screen (session time, Veyra level, Free
Roam / Save & Quit), save v2 with v1 migration.
- [ ] New-player test: finishes without developer help (Sprint 5 playtest)
- [ ] Dedicated cliff-route terrain / Anchor-traps-Veyra set piece (arena
      layout is still the prototype island; rings mark the route)
Exit: a new player finishes without developer help; ground + dragon gameplay both required.

## Sprint 5 — Performance, exports, playtest
- [ ] Profile on MacBook Air; grass clumps/bushes to MultiMesh; LOD/visibility ranges;
      cap grass radius by quality; shadow distance by quality
- [ ] Export macOS + Windows builds; test on a clean machine/VM; fix export-only issues
- [ ] Playtest 5 people: time to mount/first turret kill, stuck points, landing/aim feel
- [ ] Fix feel first (camera, turn rate, landing assist, breath aim), then decide Episode 1 scope
Exit: downloadable Mac + Windows slice build; known FPS on target hardware; playtest notes filed.

## Only after the slice passes
Companion Assist, Wing Burst / Dive Strike / Storm Pulse, upgrade choices
(2 Skykeeper + 3 Veyra), Episode 1 missions 2–6, Hunter Airship boss, new regions,
Android/touch evaluation, monetisation decision.

## How we work together
- Source of truth: Masum's local repo
  `/Users/msmreja/Development/Game_Dev/tamer-of-storms` (VS Code workspace `Game_Dev`,
  Godot already open on `main.tscn`).
- Mouse edits files directly on the Mac; changes appear in VS Code. Mouse can also
  operate the VS Code/Godot windows and screenshot them to verify.
- Mouse cannot use the Mac terminal, so `git` branch/commit/push and Godot CLI exports
  are run by Masum (Mouse provides exact commands), or done in the Godot/VS Code UI.
- One sprint = one branch = small commits; run the game (F5) after each change;
  never commit `.godot/`; Masum confirms before any file deletions.
