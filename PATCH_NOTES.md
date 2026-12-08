# Fallen Kingdom — Map 2 Sanctis Cutscene Movement Patch

## Scope and baseline

This incremental patch modifies only `Scripts/Levels/Map_2/sanctis_encounter.gd`.
It is based on the exact previously delivered
`Fallen_Kingdom_Map2_Sanctis_Boss_Encounter_Patch.zip`, reopened and inspected.
Install that encounter patch and its earlier recruitment/selection dependencies first.
No dialogue JSON, player scripts, shared UI, artwork, map scenes, combat scripts,
character ownership, switching, cooldown systems or gate implementation is replaced.

## Implementation

- Introduction: the original Bishop scene is instantiated once at the authored
  Sanctis dialogue position and stays inactive (no enemy-group targeting,
  physics processing or active collision). Both actual controlled living
  characters walk to their configured dialogue markers, using existing
  CharacterBody2D collision handling and sprite animations. Both finish or
  stop safely before the existing introduction UI appears. The very same boss
  instance becomes active after dialogue/Skip; there is no sprite swap or
  second boss placement. Normal input and HUD restoration follow the existing
  sequence.
- Victory: Sanctis stays at the actual defeat location. The controller samples
  potential standing positions in rings around that location, rejects blocked
  or out-of-bounds destinations and reserves separate space for the heroes.
  A suitable nearby living hero simply faces Sanctis. A dead hero is not
  assigned a movement target. Both heroes retain their last physical position
  when the dialogue ends. The existing clear and two-player gate logic is unchanged.
- Defeat: no player or boss staging moves are performed. For classes with the
  existing retry-hold API, the original death animation continues in place.
  For the existing Mage/Healer fallback, the visual-only corpse preserves the
  actual world position, sprite transform, orientation and current death
  animation frame/progress; the unfinished death animation continues rather
  than immediately snapping to the final frame. The existing retry replacement
  and ownership logic remains intact. Explicit retry is the only remaining
  direct assignment to a gameplay player's global_position.
- Shared movement helper: movement is stepped on physics frames, while normal
  player physics/input stays locked. Uses test_move and move_and_collide;
  no gameplay character position tween. Both players are advanced on the
  same physics tick, with bounded step lengths, separation from the boss and
  other player (including dead players), collision-aware local steering,
  existing walk/idle animations and inward facing. If blocked, stop at the
  last safe position after 1 second without movement, 1.5 seconds without
  meaningful progress or an 8-second overall movement budget. Paused time
  does not consume the budget. Scene teardown disposes of the encounter's
  pending movement coroutine and node-bound camera tween.
- Camera: retains the Stage 3 fixed-room camera framing and the existing
  configured offset. The existing camera glides into and out of dialogue
  framing; no instantaneous camera position/zoom restoration and no player
  position restoration. No gameplay camera settings or map boundaries changed.

## Configuration decisions

Existing Functions Inspector settings for P1/P2 dialogue offsets,
Sanctis dialogue position, retry spawn offset and camera offset remain usable.
The first live boss appears at the dialogue offset; the original spawn
marker plus spawn offset still applies on explicit retry. They matched by
default in the previous patch. If customized separately, this intentionally
avoids a post-intro jump to the other spawn point.

The local script constants are WALK_SPEED (125 world units/s),
ARRIVAL_TOLERANCE (5), WALK_TIMEOUT (8 seconds), HERO_SPACING (58),
BOSS_SPACING (76), ARENA_MARGIN (28), VICTORY_NEAR (164) and
VICTORY_RADIUS (118). Adjust only if necessary after visual testing.
Movement is local obstacle steering, not full navigation/pathfinding.
If a target cannot be reached without collision, the cutscene proceeds
without teleporting. The original fixed camera is prioritized over
repositioning dead actors or the boss simply to match the camera.

## Installation

1. Back up the project or create a Git branch. Close the running game.
2. Extract the archive into the directory containing `project.godot`.
3. Overwrite the existing `Scripts/Levels/Map_2/sanctis_encounter.gd`.
   If you made local edits after the previous Sanctis patch, review the
   diff before overwriting; the latest live local source was not supplied.
4. Open Godot and run Map 2 through the normal character selection flow.
   Confirm the movement, animations, dialogue/Skip and retry scenarios below.

## Executed static validation

- Opened the exact previous encounter ZIP and compared the modified controller.
- Checked introduction, victory and defeat function bodies: no direct
  gameplay actor position/transform assignments remain in those sequences.
  Verified one initial boss spawn, the same boss activation path, no defeat
  walking, actual victory anchor, and retained explicit retry placement.
- Confirmed shared dialogue, wipe detection, hostile cleanup, gate routing,
  boss stop/activation and player lock/unlock function bodies are unchanged.
- Verified no new preload paths, no removed dialogue assets, unique function
  names and balanced lexical delimiters (not equivalent to engine parsing).
- Recovered original authored Room3 geometry from the previous scene patch:
  center (2184, 408), size (1360, 336). Ran a Python mirror of destination
  geometry (without physics) for a center kill with players far apart, east
  and west boundary kills, nearby players, and one dead player. All sampled
  living destinations passed arena inset and separation checks; suitable
  nearby players retained their original positions and dead actors were
  excluded. This does not test Godot collision shapes or visual overlap.
- Confirmed archive file list and CRC integrity.

## Runtime validation NOT performed / known limitations

Godot is unavailable in this environment. No engine-level GDScript parser,
actual physics test, scene import, animation playback, visual test or complete
gameplay test was executed. The previous patch's source/resource compatibility
limitations remain; no newly supplied complete project archive was available
in this turn. Resource references are unchanged, but actual resolution in
the latest local tree could not be verified.

Acceptance tests to execute in Godot:
- Both active heroes enter from different positions, walk simultaneously
  toward their markers, stop without overshoot or overlap, and face Sanctis.
- Intro completion and Skip start the original boss in place; no duplicate
  boss, teleport or lost controls.
- Victory with Sanctis at center or arena boundaries; heroes far apart,
  nearby, blocked by props, or one hero dead/respawning. No boss movement,
  no forced revival, no end-of-dialogue position reset.
- Team wipe with every class combination preserves both death positions
  and plays original death animations. Retry popup and explicit Stage 3
  retry still work.
- Pause/resume and leave/restart during movement, dialogue, or camera tween.
- Check the fixed camera against the dialogue panel for all defeat locations.
  Actual visibility, sprite/weapon overlap and obstacle clearance depend on
  live geometry, viewport and animation frames; these cannot be guaranteed
  by static coordinate checks. A blocked or unreachable walk stops safely
  rather than snapping a hero into frame.
- Confirm both-player gate approach and Map 3 transition; both ownership
  configurations and original switching/combat/respawn behavior.
- Run Godot's parser and resolve any local resource/API differences before export.
