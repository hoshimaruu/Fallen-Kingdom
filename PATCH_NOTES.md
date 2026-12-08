# Fallen Kingdom — Map 3 Tomyris encounter patch

## Installation
Back up your project (or commit the working state). Extract this archive into the
project root (the folder containing project.godot), allowing replacement.
No installer is included. Requires the already working Map 3 Avarion encounter
and character-switcher activation patch. Does not replace Map_3.tscn.

## Implemented flow
Avarion real death and existing victory dialogue -> four-character DA1 ->
dark transformation (12 frames at 10 FPS; reveal on zero-based frame 6) ->
cursed arena -> staggered confrontation -> DA2 -> existing loading screen ->
Tomyris Phase 1 -> existing false death -> Phase 2 -> existing Last Stand ->
actual death -> victory dialogue -> Stage 3 cleared.
On a team wipe, Tomyris defeat dialogue -> existing retry popup -> loading ->
fresh Queen Phase 1. No King replay or DA1/DA2 replay.
Final game ending is intentionally not added.

## Ownership and state
- Preserve confirmed Map 2 choice; Mage becomes unavailable after the reveal.
- Mage's former owner uses their original primary class and cannot switch.
- Healer's owner and normal R/M bindings remain intact.
- Remove Mage's cached state and HUD roster slot.
- Restore the remaining three classes' HP to full; preserve cached ability
  cooldowns where supported. Rebuild the active classes under the loading
  overlay, cancelling old actor death timers and summons.
- The transformation staging actors are non-colliding visual stand-ins. Active
  actors start at their real positions; visual movement uses existing walk/idle
  frames. New gameplay instances are placed under the loading overlay.
- A new game resets the betrayal flag; retry does not.

## Files
- Scripts/Levels/Map_3/avarion_encounter.gd: handoff after existing King victory;
  registers Tomyris lowerbox; no premature stage clear.
- Scripts/Levels/Map_3/tomyris_encounter.gd: dedicated continuation controller.
- Data/map_3_avarion_dialogue.json: preserves King entries; adds DA1, DA2, win,
  lose; uses ASCII apostrophes where needed by the pixel font.
- Scripts/Systems/story_recruitment.gd, Scripts/VFX/character_switcher.gd:
  betrayal flag and player-specific availability.
- Scripts/UI/HUD/gameplay_hud.gd, respawn_roster.gd: per-player switch hint and
  three-class roster after reveal.
- Scenes/Bosses/queen.tscn, Scenes/Enemies/queen_bat.tscn: fix broken PackedScene
  and script resource references so existing bat summons can load.
- Assets: original Queen sprite-derived headshot and lowerbox, approved
  transformation texture, modular cursed environment textures.

## Validation
Performed: input/output ZIP integrity, image decode checks, literal resource
path checks against recovered Git tree and patch files, balanced delimiter
checks, dialogue order and state handoff checks. Existing King and Queen
combat GDScript is not replaced. Scene geometry and collision are unchanged.

Not performed: Godot engine parsing/import, live gameplay, normal Map 2->3
transition, both recruitment choices, phase transition and Last Stand runtime,
retry, camera framing, animation alignment, pause/menu behavior and HUD visual
regression. Godot executable unavailable. These checks must be run locally.
The latest RAR is truncated; source files recovered from tracked Git objects
and the user's previously confirmed working patch are used as the baseline.
Uncommitted local modifications cannot be checked. Back up before replacing.
The cursed layers are raster-derived visual assets fitted to the existing
room dimensions; exact camera framing and texture seams require visual review.
Visual-only staging bypasses physical collision, but no gameplay actors are
moved visibly by direct position assignments. Temporary summons and buffs
are cleared as part of the encounter handoff.
