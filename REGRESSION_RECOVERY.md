# Critical regression recovery — manifest and validation

## Base and scope
- Source archive: Fallen-Kingdom(4).rar (pre-keyboard-patch snapshot), overlaid with the previously delivered Fallen_Kingdom_Keybind_HUD_Patch.zip.
- Read-only Git inspection used the archive's embedded repository: HEAD `2709ab5` (Fix: Bishop bugs), with `96de9a0` (UPDATE: Home UI) as the preceding home UI commit. No reset, checkout, or remote changes performed. The local working tree after the keyboard patch is not supplied; the overlay reconstructs that patch, not any later local edits. Extraction for inspection omitted unrelated files, so global `git status` is not a reliable report of local deletions; comparisons were scoped to the relevant files.

## Modified-file manifest
| File | Change |
|---|---|
| `Scripts/UI/Dialogue/dialogue_pixel_font.gd` | Restore missing closing quote in the colon dictionary key (line 41). Preserve slash, comma, period and all earlier glyphs. |
| `project.godot` | Change only `run/main_scene` relative to the latest keyboard patch, from `res://Scenes/Map_1/Map_1.tscn` to `res://Scenes/UI/Main_menu.tscn`, so F5 launches the menu rather than bypassing it. All approved input events remain identical to the keyboard patch. |
| `REGRESSION_RECOVERY.md` | This report; not a runtime resource. |

## Root causes and findings
### Font — confirmed
The preceding slash insertion produced `": [0,4,0,0,4,0,0]` instead of `":": [0,4,0,0,4,0,0]`. This malformed string/dictionary key breaks parsing and causes preload failures in `skill_key_hint.gd`, `story_switch_hint.gd`, and other font consumers. The repaired file is identical to the pre-keyboard font except for the valid slash glyph. No font-rendering code was replaced.

### Menu — startup misconfiguration confirmed; editor overlay not reproduced
- Both the archive's HEAD and its working copy set the project main scene to Map 1; the keyboard patch left that setting untouched. This predates the latest keyboard change. F5 bypasses the menu, which is not the same as an editor-only overlay. The startup correction is intentional.
- `Main_menu.tscn` has no PackedScene dependencies, no Map 1 instance, no players, no health bar and no skill/switch HUD. `Scenes/main.tscn` is an independent combat test containing Knight and Bishop; it does not instantiate the menu or Map 1.
- The keyboard patch modifies three map scenes to add HUD references but contains neither the menu scene nor its script. Existing menu scene differences against HEAD include editor serialization, texture UIDs and viewport layout transforms; these were not introduced by the keyboard patch. The main menu script matches HEAD.
- All 21 explicit menu resource UID/path pairs match archive metadata. All 20 referenced menu PNGs match HEAD byte-for-byte. No duplicate top-level scene/resource UID was found among extracted `.tscn` and `.tres` files.
- `UI/main_menu.gd` is `@tool`, but its editor branch only performs layout and fog opacity changes. Runtime initialization, navigation, popup and animation playback occur outside that branch. The gameplay tool scripts checked have editor guards around gameplay initialization. The HUD scripts are not `@tool` and are only instantiated in production map scenes or the switcher. Fade, BetterTerrain and Discord RPC autoload declarations were inspected; no main menu or Map 1 autoload is declared.
- The archive editor layout has several scenes open, with Healthbar selected at capture. This is not proof of the cause of the new overlay. No evidence supports changing menu art, hierarchy, animations or parallax. The exact editor overlay cannot be diagnosed without reproducing it on the current working copy. No speculative scene rollback or UI cover-up is included.

## Static validation performed
- Python literal parse of corrected glyph dictionary: 74 unique glyphs, all seven rows each, valid 5-bit masks, capacity 80 glyphs. All 73 pre-keyboard glyph definitions unchanged; slash alone added. This validates the dictionary structure, not GDScript compilation.
- Read-only comparison of the dependent HUD scripts: shared font preload resolves, key label mapping includes comma/period/slash, CharacterSwitcher class/signal/method declarations resolve by inspection. No dependent scripts altered; compilation still pending.
- 16 approved input actions and physical keycodes verified exactly. No J/K/L gameplay bindings. Map 1 switching guard remains untouched; recruitment, cooldown reads and map scene HUD references unchanged.
- 253 distinct explicit resource paths checked across the selected menu, map, dialogue, HUD, health bar, switcher, fade and project files. Missing paths: none. This is file presence checking, not resource loading. Dynamic paths, imports and autoload UID resolution still require engine checks.

## Runtime results
**NOT RUN.** No Godot executable was present in this environment; a download connectivity check failed DNS resolution. Cannot claim GDScript compilation, actual scene loading, editor preview, Play/popup, dialogue, HUD, simultaneous keyboard controls, switching or transitions passed. The editor overlay remains unverified. This is a partial targeted recovery, not a validated release.

## Install and test (Windows)
1. Close Godot and back up/commit your current files. This patch assumes the keyboard patch is already applied. Extract into the directory containing `project.godot`. If you changed project settings after that patch, merge just the `run/main_scene` line instead of replacing your config. Do not overwrite locally edited scenes.
2. Open the project. Open `Scenes/UI/Main_menu.tscn` directly and close other scene tabs before inspecting its editor canvas. F6 tests the current scene; F5 tests the corrected startup. If the editor-only overlay persists, close Godot, back up/rename `.godot` to `.godot_backup` (generated cache, not source files), reopen and let it reimport. Do not delete assets or `.git`. If still present, capture the scene tree, selected tab and Output log; a fresh archive of the affected working tree is needed for further diagnosis.
3. Optional PowerShell headless checks (set `$godot` to your actual Godot 4.7.2 executable):
   ```powershell
   & $godot --headless --path . --editor --import
   & $godot --headless --path . --script res://Scripts/UI/Dialogue/dialogue_pixel_font.gd --check-only
   & $godot --headless --path . --script res://Scripts/UI/skill_key_hint.gd --check-only
   & $godot --headless --path . --script res://Scripts/UI/story_switch_hint.gd --check-only
   & $godot --headless --path . --quit-after 180
   ```
   Inspect terminal output for parse/resource errors, not exit code alone. Headless mode does not validate the visual composition or real keyboard rollover.
4. In the editor, F5 should launch the menu with its original forest and no gameplay overlays. Test intro/skip, Play, valid team name, Escape/outside click, then confirm to Map 1. Complete/skip opening dialogue; check HUD, both players' movement and skills, no J/K/L, R/M locked. Test damage/healing and boss progression, Map 2 recruitment and switch unlock, Map 3 transition. Compare with the approved menu and previous gameplay. All manual checks remain pending.
