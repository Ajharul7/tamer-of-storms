# RIFTWINGS — GDD Lite

Locked 27 Dec 2026. This is the one-page source of truth; if code and this
document disagree, fix one of them in the same commit.

## Identity
- **Title:** RIFTWINGS (repo folder remains `tamer-of-storms` for now)
- **Genre:** third-person dragon-rider action-adventure, story-led, single-player
- **Platforms:** Windows PC + Mac first (Godot 4.8). Android/touch deferred.
- **Fantasy:** you are a Skykeeper, a technician of the ancient Sky Anchors.
  Your dragon Veyra is a partner, not a mount or a collectible. Neither of
  you can finish the journey alone.

## Pillars
1. **Bond, not taming.** One named dragon, trust built through co-operation.
2. **Ground ↔ air.** Every mission needs both: fly in, land, solve on foot,
   signal Veyra, escape together. Roughly 65% dragon / 35% human gameplay.
3. **Readable, stylised, performant.** Semi-open regions, clear silhouettes,
   60 FPS on a MacBook Air-class machine at Medium quality.

## Core loop
Explore on foot → repair/disable machinery with the Resonance Gauntlet →
mount Veyra → fly and fight → land → rescue/free dragons → upgrade
Skykeeper, Veyra and bond → restore a Sky Anchor route → next region.

## Current build (Sprint 4 vertical slice in the prototype arena)
One grass island (future Shattered Cliffs), three elemental eggs as a
placeholder for meeting Veyra, mount/fly/boost/barrel-roll, elemental breath
with heat, ambient animals, XP/levelling placeholder — plus the Sprint 3
systems: objective chain with marker, checkpoint + local save/Continue,
Skykeeper/Veyra health and respawn, companion Follow/Stay/Call, Covenant
turrets that shoot back, hold-E anchor repair and machine disable, escape
ring, title and pause menus. Sprint 4 polished that chain into the
mission: story subtitle beats, a 3-ring sky-route objective after takeoff,
compass + distance in the objective HUD, a 90-second escape timer after
the machine is disabled, fully procedural audio (synthesized SFX + ambient
pad, no audio assets), and a slice-complete end screen with session time
and Free Roam. Save format is v2 (v1 saves migrate). Code is split into
scripts/ modules: world, player, dragon, wildlife, ui, game, audio.

## Vertical slice target: "The Broken Anchor (lite)", 15–20 min
Repair the anchor on foot → free Veyra → fly the cliff route → destroy
3 Covenant turrets → disable the restraint machine on foot while Veyra
waits → mount and escape. Objectives, checkpoints, local save, health,
breath heat, companion Follow/Stay/Call.

## Deferred (do not build until the slice passes)
Kingdom building, many dragon species/collection, full open world,
multiplayer/co-op, stealth, advanced melee, cloud saves, battle pass,
Android/touch, iOS/console.

## Controls (PC/Mac)
WASD/arrows move & turn · mouse camera · Shift run/descend · Space
jump/ascend · E interact/mount/land · hold LMB breath · F boost ·
R barrel roll · 1/2/3 Veyra Follow/Stay/Call · Esc pause · F2 quality · F3 FPS overlay.
All gameplay keys are InputMap actions in `project.godot` (remappable later).
