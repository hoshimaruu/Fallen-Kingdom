# Fallen Kingdom — Compact HUD visual correction

Base: Fallen-Kingdom(4).rar plus previously delivered Keyboard/HUD and Critical Regression Repair patches. Apply the critical repair first if not already installed. This patch does not replace project.godot or the shared pixel font. Keep the approved F/G/H and comma/period/slash Input Map.

## Replaced project files
- Scenes/Map_1/Map_1.tscn — replaces the SkillKeyHint PackedScene reference and instance with GameplayHUD.
- Scenes/Map_2/map_2.tscn — same change; removes redundant top StorySwitchHint instance and resource reference.
- Scenes/Map_3/Map_3.tscn — same change.
- Scripts/UI/input_key_label.gd — unchanged copy of prior Input Map helper (included as a required dependency).

## New project files
- Scenes/UI/GameplayHUD.tscn — one map-local CanvasLayer; scene-authored bottom row, plaque, and gear.
- Scenes/UI/HUD/PlayerHUD.tscn — editable player panel and skill instances.
- Scenes/UI/HUD/PlayerHUD_P2.tscn — inherited P2 visual defaults; shared player script.
- Scenes/UI/HUD/SkillSlot.tscn — editable icon, radial TextureProgressBar, count, keycap and number chip.
- Scripts/UI/HUD/gameplay_hud.gd — visibility, layout, active players, stage reading, pause toggle.
- Scripts/UI/HUD/player_hud.gd — profiles, health, actual cooldown fields, story-switch hint.
- Scripts/UI/HUD/skill_slot.gd — presentation only.
- Assets/UI/GameplayHUD/ — all 41 supplied PNGs and layout.json, unchanged, including unused alternative skill art.

The old SkillKeyHint and StorySwitchHint scenes/scripts remain on disk; no deletion or rollback. The switching hint is now within the panel and only appears when the original CharacterSwitcher permits story switching. The existing overhead healthbars, dialogue, menu, combat, movement, camera, recruitment, and project settings are untouched.

## Installation
1. Back up/commit the project. Close Godot.
2. Confirm the previous Critical Regression Repair patch is installed (corrected shared pixel font and approved input actions).
3. Extract this ZIP into the directory containing project.godot. Allow replacements.
4. Open Godot and let the 41 PNGs import. Open Scenes/UI/GameplayHUD.tscn to inspect its authored layout.
5. Run Map 1, complete or skip its opening dialogue, and follow HUD_VALIDATION.md.

If you have changed map scenes locally since the last keyboard patch, do not overwrite those changes: copy only the new HUD assets/scripts/scenes, replace the SkillKeyHint PackedScene path with res://Scenes/UI/GameplayHUD.tscn, rename its root instance GameplayHUD, and remove the StorySwitchHint instance and its unused ext_resource in Map 2/3. Do not remove the CharacterSwitcher node or change its script. The map geometry and gameplay properties in the supplied patch match the previous keyboard patch exactly.

## Missing matching artwork / existing systems
- Knight slot 3 is Block, not Heavy Attack. The supplied knight_heavy.png depicts a heavy strike and is not assigned. Slot 3 intentionally displays the supplied empty ring and H (or the active player's key), not a fabricated ability icon.
- Mage slot 3 is Familiar Summon. None of the four provided Mage skill icons depicts a verified Familiar Summon; an empty supplied ring is used for that slot. Fireball and Ice use the corresponding supplied icons. No fourth shortcut or ability is invented.
- Healer slot 1 uses the provided staff_bonk artwork (the actual ability is an area attack rather than a literal bonk). The assigned icon is the pack's first Healer slot; no gameplay behavior is changed.
- The project contains no existing pause/settings controller. The gear is a minimal pause/resume toggle using SceneTree.paused, not a new settings menu. Existing asynchronous combat timers may use process_always; full pause semantics must be tested in Godot before treating it as a complete pause system.
- The original pixel-grid font is reused via the corrected shared font script. No proprietary font is included. All four actual classes use three manual skill slots; four-slot panel artwork and configurable capacity are included for future legitimate slots, but the fourth slot stays hidden.
