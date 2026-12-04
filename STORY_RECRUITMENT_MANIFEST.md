# Fallen Kingdom — Story Recruitment Patch

## Install

1. Back up or commit your current Godot project.
2. Install the previous `Fallen_Kingdom_Map1_Dialogue_Patch.zip` first (required: this patch reuses its DialogueUI, lowerbox textures, and Map 1 cutscene scripts). Keep your main menu patches installed.
3. Extract this ZIP directly into the folder containing `project.godot`, replacing the listed files.
4. Run the normal game from Map 1 via the main menu; do not use F6 on Map 3 as a substitute for progression testing. Direct Map 3 execution in a fresh process has no completed recruitment and remains locked by design.
5. For exported builds, include `Data/*.json` in the export non-resource file filter, as in the previous dialogue patch.

Base: `Fallen-Kingdom(1).rar` plus the previously delivered Map 1 dialogue patch. Map 2 and Map 3 are from that archive, not a later locally modified copy. Use the project's existing Godot version (archive declares 4.7 / format 4 scenes).

## File manifest

| File | Action | Purpose |
|---|---|---|
| `Scenes/Map_1/Map_1.tscn` | Replace | `story_map = 1` on existing CharacterSwitcher only; previous dialogue patch retained. |
| `Scenes/Map_2/map_2.tscn` | Replace | Recruitment stage subclass, DialogueUI instance, switcher map role, switch hint. |
| `Scenes/Map_3/Map_3.tscn` | Replace | Switcher map role and switch hint only; no map design or encounter changes. |
| `Scripts/VFX/character_switcher.gd` | Replace | Story availability guard, candidate filtering, dead/uncontrolled player guard, held-key release guard; existing swap implementation retained. |
| `Scripts/Systems/story_recruitment.gd` | New | Session-level availability helper using SceneTree root metadata, following existing team-session storage pattern. |
| `Scripts/Levels/Map_2/recruitment_stage.gd` | New | Map 2 opening control lock, completion/skip handler, recruitment unlock, restore saved processing states. |
| `Data/map_2_dialogue.json` | New | Four supplied dialogue entries verbatim, with existing lowerbox identifiers. |
| `Scenes/UI/StorySwitchHint.tscn` | New | Small non-interactive R/M prompt, hidden while locked. |
| `Scripts/UI/story_switch_hint.gd` | New | Shows hint only when switcher permits recruitment-based switching. |
| `Scripts/UI/Dialogue/dialogue_pixel_font.gd` | Replace | Adds em-dash glyph needed by Elarith's exact dialogue. All other glyphs unchanged. |
| `STORY_RECRUITMENT_MANIFEST.md` | New | Installation and merge instructions. |
| `STORY_RECRUITMENT_VALIDATION.md` | New | Static checks and runtime test plan. |

## Merge into newer local scenes

If your local maps differ, do not overwrite their geometry with the archived copies. Apply these exact changes instead (use the included scenes as references):

- Map 1: set `story_map = 1` on `Functions/CharacterSwitcher`, preserving the prior dialogue controller and boss room integration.
- Map 2: point `Functions`' stage script at `res://Scripts/Levels/Map_2/recruitment_stage.gd`. Keep the existing CharacterSwitcher and final-room NodePaths and all properties. Add the existing `DialogueUI.tscn` as a root-level sibling *before* `Functions` in the scene tree, named `DialogueUI`, with `dialogue_data_path = "res://Data/map_2_dialogue.json"`. Set `story_map = 2` on `Functions/CharacterSwitcher`. Instance `StorySwitchHint.tscn` as its child named `StorySwitchHint`.
- Map 3: set `story_map = 3` on `Functions/CharacterSwitcher`; instance `StorySwitchHint.tscn` as its child named `StorySwitchHint`.
- Merge the new story gates into your local `character_switcher.gd` if you have since changed the swap implementation. If you already added a custom HUD, connect `story_availability_changed` and use `can_story_switch()` rather than adding a duplicate prompt.

## Session lifecycle

The normal game starts at Map 1; its switcher initializes recruitment to false. Map 1 always prohibits switching even if session metadata is erroneously set true. In the supplied project, retries are in-place character respawns, so they do not reinitialize the switcher. Map 2 locks switching before its opening and unlocks both classes only after a valid `completed` or `skipped` signal. A later Map 2 reload sees the existing recruitment flag and does not replay the dialogue. Map 3 reads the same flag. A new Map 1 entry resets recruitment; the main menu and team name metadata are not modified. If a future retry system returns to Map 1 from a later map, distinguish that route from a new game before reusing this reset hook.

The existing switcher still cycles the next free class, transfers health percentage, retains ownership and position, and removes the previous instance before adding the next. Unrecruited classes are only PackedScene references, not live instances. No change is made to input bindings, character stats, skills, enemies, combat, boss code, level geometry, shared stage progression, Fade, or leaderboard. The original switcher had no death guard; the new story-map guard rejects swaps while dead or uncontrolled. Unrelated test scenes default to unrestricted switching (`story_map = 0`).

For future cutscenes, call `character_switcher.set_story_cutscene_locked(true)` before the cutscene and `false` after it. This controls both input and the hint. Existing Map 1 cutscenes remain permanently switching-locked by the map role itself.
