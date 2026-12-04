# Compact HUD refinement — root causes and validation

## Base and scope
Apply over the previously delivered Compact HUD Visual Fix. No latest locally edited project archive was supplied. This patch changes only HUD scene/scripts and HUD textures; it does not change map scenes, Input Map, combat, recruitment, dialogue, main menu, health logic or overhead bars.

## Root causes and changes
- Archer uses a visually different thin gold ring baked into its source files. All ten supplied active ability arts were sampled on a 32px grid with nearest-neighbor, given an identical outer ring taken from the supplied Knight Normal icon, and integer-upscaled 2x. Inner art is kept from each respective skill. Original 512px PNGs are not overwritten. An empty common ring remains for the two previously missing actual ability artworks (Knight Block and Mage Familiar Summon); no mismatched artwork or invented ability is supplied.
- The former keycap/number region began at y=72 while the icons occupied y=0..76. The badge overlaid the portrait; the original panel was only 90px high and did not enclose its contents. The new nine-patch panel preserves the original corner/edge pixels and reserves distinct areas for every element. The profile and badge are separate, all chips are below icons, and adjustable icon/profile dimensions are clamped to their available cells. Player panels share the same scene and positions.
- The original pack already contains cooldown.png. Its exact bytes are restored in the patch; no missing file was found in the previous archive, so the precise cause of a missing texture on the local machine is unknown. The previous radial layer had no explicit draw order, and whole slot scaling could interfere with layout. Now the native 64x64 radial texture is explicitly bound, scaled to the same square as the icon, and rendered above it, with countdown text on top. Fractional progress is enabled. Cooldown reading logic is unchanged and no gameplay timers were added.
- Knight has no numeric timed cooldown fields. Archer heavy shot and dash have real configured timers, Mage ice/summon and Healer Paladin also have real timers. Ready skills show no countdown. The empty ability rings indicate missing matching source art, not a missing texture dependency.

## Static checks performed
- 218 distinct literal resource paths resolved against prior HUD patch and project sources.
- 11 uniform icon/ring PNGs validated: exact same outer pixels and alpha, 64x64, nearest-neighbor 2x from 32x32.
- Original cooldown PNG byte-identical to supplied pack.
- 1566 non-overlap combinations for three/four slots at all integer Inspector profile/icon sizes tested with rectangle arithmetic; seven viewport sizes, three panel capacities, three HUD scale values checked.
- Actual cooldown getter and gameplay HUD visibility, stage, and pause behavior byte-identical to the previous patch at function level.
- No map or combat files included. PNG integrity checks passed.

## Runtime blocker and remaining checks
Godot executable is unavailable. An attempt to fetch an engine build failed at DNS resolution. No compilation, actual gameplay, cooldown activation, or runtime screenshot was possible. The separately provided static preview is a PIL assembly, with illustrative cooldown values, not a Godot screenshot. This patch is not runtime-certified.

On the user's Godot installation, run from the project directory (replace godot with full executable path if needed):
```powershell
godot --headless --editor --path . --import --quit
godot --headless --path . --quit-after 180 res://Scenes/Map_1/Map_1.tscn
```
Then open Map 1, complete/skip the dialogue, take screenshot, press period for Archer Heavy Shot and slash for Dash separately, and check radial countdown and restoration. Check F/G/H, comma/period/slash, stage plaque, gear, overhead bars, and no overlap at 1152x648. Test recruitment/switching and different viewport sizes. Record any Godot errors and runtime screenshot before accepting.

## Modified-file manifest
- `Assets/UI/GameplayHUD/Overlays/cooldown.png` — updated
- `Assets/UI/GameplayHUD/Skills/Uniform/archer_dash.png` — new
- `Assets/UI/GameplayHUD/Skills/Uniform/archer_heavy.png` — new
- `Assets/UI/GameplayHUD/Skills/Uniform/archer_normal.png` — new
- `Assets/UI/GameplayHUD/Skills/Uniform/empty_ring.png` — new
- `Assets/UI/GameplayHUD/Skills/Uniform/healer_heal.png` — new
- `Assets/UI/GameplayHUD/Skills/Uniform/healer_paladin_summon.png` — new
- `Assets/UI/GameplayHUD/Skills/Uniform/healer_staff_bonk.png` — new
- `Assets/UI/GameplayHUD/Skills/Uniform/knight_normal.png` — new
- `Assets/UI/GameplayHUD/Skills/Uniform/knight_slash.png` — new
- `Assets/UI/GameplayHUD/Skills/Uniform/mage_fireball.png` — new
- `Assets/UI/GameplayHUD/Skills/Uniform/mage_ice_crystal.png` — new
- `Scenes/UI/GameplayHUD.tscn` — updated
- `Scenes/UI/HUD/PlayerHUD.tscn` — updated
- `Scenes/UI/HUD/PlayerHUD_P2.tscn` — updated
- `Scenes/UI/HUD/SkillSlot.tscn` — updated
- `Scripts/UI/HUD/gameplay_hud.gd` — updated
- `Scripts/UI/HUD/player_hud.gd` — updated
- `Scripts/UI/HUD/skill_slot.gd` — updated
