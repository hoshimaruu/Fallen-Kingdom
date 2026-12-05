# Fallen Kingdom — Health Bar Visibility Hotfix

## Install

Apply after `Fallen_Kingdom_Healthbar_Assets_And_Hotfix.zip`. Close Godot, extract into the directory containing `project.godot`, overwrite the two matching files, then reopen the editor. No assets need to be imported again if the previous hotfix is installed. Back up any locally edited copies first.

## Modified-file manifest

| File | Change |
|---|---|
| `Scenes/UI/Healthbar.tscn` | Serialized root starts hidden; placeholder Aurelian name, portrait and full HP values removed. No layout or animation changes. |
| `Scripts/UI/healthbar.gd` | Removed unbound runtime preview; requires a valid entity, its own Marker2D anchor, numeric health and max_health, membership in the active gameplay scene and the existing entity groups. Restores real health and positions before showing. Suppresses visibility during the existing Fade and dialogue. |

No main menu, test scene, map, entity, switching, recruitment, Fade or asset files are replaced. All existing overhead instances remain in place.

## Source findings

Inspected `Fallen-Kingdom(2).rar` and the latest assets/script hotfix as the baseline. `Scenes/main.tscn` contains an instantiated Knight and Bishop and an empty CanvasLayer named UI; neither it nor `Scenes/UI/Main_menu.tscn` contains a direct Healthbar instance or references the Healthbar resource directly. The Knight and Bishop health bars are valid inherited entity instances in the overhead patch. No redundant fixed-screen instance was found in the supplied scene files, so none was removed.

The shared Healthbar scene had a visible root, a default Aurelian name and portrait, and full HP values. Its old `_ready()` explicitly configured and displayed the preview when the parent was not a Node2D. These are verified unsafe defaults that could cause an unbound bar to appear at its original coordinates. The exact local instance that appeared in the user's editor was not observed; the latest locally edited project was not supplied. The new gate also hides inherited bars in the separate combat sandbox `Scenes/main.tscn` and in any nonproduction scene. Only the three actual map paths are permitted. If a local combat test scene needs bars, explicitly add its verified gameplay scene path to `GAMEPLAY_SCENES`; do not add menu/loading scenes.

## Static validation

- Verified no direct Healthbar instance in the archived main or menu scenes.
- Verified all 10 patched entity scenes have their own `HealthBarAnchor`, a single shared health bar reference, explicit identity configuration, and no explicit visible override.
- Verified 32 distinct resource paths in the two modified files against the previous hotfix and project archive.
- Verified initial `visible = false`, blank default name, no default portrait, zero placeholder HP and no unbound preview path.
- Verified position update occurs before show, and every show requires the gameplay, binding, active entity, valid HP and cutscene checks.
- Verified original frame and fill configuration, team detection, damage/healing tween functions, critical warning, animation resources and layout coordinates are unchanged.
- The Bishop temporarily leaves the enemies group during teleport in the original script; its bar will be hidden during that interval and restored when the group is restored.

## Runtime/editor verification — not executed here

Godot 4 is unavailable in the current environment. Static checks are not engine compilation or visual verification. On your Godot installation, use this acceptance checklist:

1. Open `Scenes/UI/Healthbar.tscn`: no default portrait/name/HP or origin bar should be visible. Its nodes and critical animation remain editable. The root is intentionally hidden by default; temporarily toggle visibility in the editor only if inspecting layout, then restore it before saving.
2. Run the standalone Healthbar scene with F6: no bar should appear.
3. Open and run `Scenes/UI/Main_menu.tscn`: no bar in the menu, team-name popup or leaderboard fallback. Return to the menu if possible and check again.
4. Open `Scenes/main.tscn`: no overhead bar previews should appear in the editor or runtime sandbox under the production-map-only policy.
5. Launch Map 1 from the menu. Bars stay hidden while fading or during the opening dialogue, then appear above Knight and Archer (green). Check position while moving, damage, healing, critical health and death/respawn.
6. Enter a mob encounter: hostile bars are red. Check Stage 3 boss portrait, dialogue hide/restore and victory/defeat continuations.
7. Progress to Map 2: check recruitment dialogue, SKIP, R/M switching, allied Paladin green and Bishop red. Verify bars remain above actual active entities. Repeat in Map 3.
8. Inspect the debugger for parser errors or invalid bindings. If a production entity has no bar, verify its direct `HealthBarAnchor`, direct Healthbar child, existing group, health/max_health and scene path. Do not force the bar visible.

