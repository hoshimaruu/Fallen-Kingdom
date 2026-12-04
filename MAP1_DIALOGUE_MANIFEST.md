# Fallen Kingdom — Map 1 Dialogue Patch Manifest

## Installation

Back up the current project or commit your working branch first. Extract this ZIP into the directory containing `project.godot`. Allow replacement of `Scenes/Map_1/Map_1.tscn`. Do not replace any main menu or other map files. Let Godot import the PNGs, then open `Scenes/Map_1/Map_1.tscn` and press F6. Also test the normal main-menu Play route.

**Base:** `Fallen-Kingdom(1).rar` supplied earlier in this conversation. The project declares Godot 4.7 and uses a format-4 Map 1 scene. Use the version of Godot that already loads your project.

If your local Map 1 has changed since that archive, merge only the following changes into your local `Map_1.tscn` instead of overwriting it:

1. Change the external resource with id `fk_stage` from `res://Scripts/Levels/stage_functions.gd` to `res://Scripts/Levels/Map_1/dialogue_stage.gd`.
2. Add external Script resource `res://Scripts/Levels/Map_1/dialogue_boss_room.gd` with id `fk_dialogue_boss_room`; set only `Functions/Room3`'s script to that resource. Keep Room1 and Room2 on the original script.
3. Add external PackedScene `res://Scenes/UI/DialogueUI.tscn` with id `fk_dialogue_ui`; add `[node name="DialogueUI" parent="." instance=ExtResource("fk_dialogue_ui")]` before the Functions node. Keep all existing layout, wave settings and node paths. The new stage script expects `Functions/Room1`, `Room2`, `Room3`, and root-level `DialogueUI` as in the supplied archive.

For a packaged/exported game, include `Data/*.json` in Godot's non-resource export filter so the raw JSON remains available to FileAccess. Editor execution does not require this extra export setting.

## Scope

Only one existing project file is replaced; everything else is a new dialogue-specific resource. No global autoload, main menu, team-name popup, Map 2/3, player, boss, camera, shared encounter, or Fade script is replaced.

Original Map 1 SHA-256: `932fa4cbd857d9a05833eca861ff7490c84b20da26add9cc74feea0b20bd94af`

Patched Map 1 SHA-256: `cad7b4a56d23c9219f01c40b7ccf74ca5767daac37221457117592b45830ad13`

## Files

| Action | Relative path | Purpose |
|---|---|---|
| New | `Assets/UI/Dialogue/Lowerboxes/archer_lowerbox.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Lowerboxes/healer_lowerbox.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Lowerboxes/kharon_lowerbox.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Lowerboxes/knight_lowerbox.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Lowerboxes/mage_lowerbox.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Portraits/archer_portrait.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Portraits/healer_portrait.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Portraits/kharon_portrait.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Portraits/knight_portrait.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Portraits/mage_portrait.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Shared/dialogue_panel.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Shared/skip_disabled.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Shared/skip_hover.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Shared/skip_normal.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/Shared/skip_pressed.png` | Unchanged supplied portrait/lowerbox/SKIP/shared PNG |
| New | `Assets/UI/Dialogue/layout.json` | Unchanged reference layout |
| New | `Data/map_1_dialogue.json` | Unchanged official dialogue data |
| Modified | `Scenes/Map_1/Map_1.tscn` | Three minimal integration changes |
| New | `Scenes/UI/DialogueUI.tscn` | Native dialogue controls and editable RESET/entrance/exit tracks |
| New | `Scripts/Levels/Map_1/dialogue_boss_room.gd` | Map-local BattleRoom subclass; gates original boss start |
| New | `Scripts/Levels/Map_1/dialogue_stage.gd` | Map-local controller subclass; sequence selection and control locks |
| New | `Scripts/UI/Dialogue/dialogue_pixel_font.gd` | Original runtime pixel-grid fallback, derived from earlier menu fallback |
| New | `Scripts/UI/Dialogue/dialogue_ui.gd` | Reusable data-driven UI, pagination, reveal, skip, completion signal |
| New | `MAP1_DIALOGUE_MANIFEST.md` | Installation, scope and file list |
| New | `MAP1_DIALOGUE_VALIDATION.md` | Static evidence and runtime test checklist |
