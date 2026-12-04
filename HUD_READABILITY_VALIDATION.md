# Fallen Kingdom — HUD readability patch

## Installation
Extract at the Godot project root after installing the Compact HUD Refinement Patch. Only the files listed below replace/add project resources. Close Godot before extracting. Do not overwrite other project files with older patches.

## Root causes and changes
- The previous HUD used a 0.61 parent scale at 1152 × 648 and local text sizes of 24 (names/keycaps) and 16 (cooldown). The fitting function could reduce these further. Names, keycaps and timers now use 32 authored pixels; badge and number labels use 24. The parent scale and overall exterior dimensions remain unchanged. The existing Inspector `font_size` multiplier still applies and is capped by the available cell dimensions; font fitting runs after icon sizing. The figures below are nominal font sizes, not measured glyph heights.
- Name cells now measure 198 × 36, the existing HP stack is centered under the name, badges have separate 48 × 38 cells, and skill cells are repositioned inside the same 580 × 130 panel. Keycaps are 40 × 36, with separate number chips. No changes to stage plaque or gear scene, portraits, health source, input map, or gameplay code.
- Cream text (#FFF2D8) and dark native outline (#17121B) are set on relevant labels; a small hard shadow is a fallback for bitmap fonts without outline caches. Slot numbers retain dark lettering on their light supplied chips. Timers are white above the radial overlay, shown only during actual cooldowns. Seconds round up to tenths below 10 and whole seconds above; no gameplay cooldown timing changes. The native bitmap outline and shadow appearance must still be confirmed in Godot.
- A HUD-only keycap font instance reuses the original 5×7 font and enlarges/centers comma and period glyphs. Slash retains its original glyph; shared dialogue font and normal decimal punctuation remain unchanged. A supplied Inspector font override is respected.
- Knight slot 3 was deliberately assigned null artwork; the supplied compact HUD pack contains `knight_heavy.png`, not a Block icon. `Scripts/Players/knight.gd` binds `act_attack3` to `start_block()` and plays `attack3`; `Scenes/Players/Knight/knight.tscn` references the 100×100 frames of `Knight_Block.png`, including AtlasTexture_llxrr at (200,0,100,100). New `knight_block.png` uses the held shield's original pixels from the third cell (5×5 crop/mask at source (252,49), enlarged 4× onto the original 32×32 uniform empty ring, then 2× nearest-neighbor to 64×64). Ring pixels and all existing artwork are unchanged. This is a source-derived new icon, not a previously supplied official icon. Mage Familiar Summon remains outside this requested fix and has no matching supplied icon.

## Modified-file manifest
- `Scenes/UI/HUD/PlayerHUD.tscn` — label/skill placement, Block texture assignment, badge and HP alignment.
- `Scenes/UI/HUD/SkillSlot.tscn` — text sizes, contrast, spacing and keycap geometry.
- `Scripts/UI/HUD/gameplay_hud.gd` — font fitting, HUD-local keycap punctuation and hard-shadow fallback.
- `Scripts/UI/HUD/player_hud.gd` — Knight slot 3 texture mapping only.
- `Scripts/UI/HUD/skill_slot.gd` — reserve keycap clearance; format real remaining cooldown for readability.
- `Assets/UI/GameplayHUD/Skills/Uniform/knight_block.png` — newly extracted shield icon.
- `HUD_READABILITY_VALIDATION.md` — this report.

## Static validation (not engine testing)
Compared against the previous Compact HUD Visual Fix + Refinement patches and the critical font repair. Inspected the original Knight scene/script in Fallen-Kingdom(4).rar. All 45 explicit resource-path references (36 unique) in the modified files resolve against the merged HUD resources. All 74 shared glyphs remain unchanged. Verified that the new shield icon preserves non-interior pixels of the existing ring, and is 64×64 RGBA. The 14 authored visual regions per panel are inside the panel and do not overlap; layered HP and skill cooldown artwork is intentionally coincident. Checked label widths against the original 6-pixel advance and 8-pixel line height. Authored-size raster assembly reviewed at three resolutions; this is not a screenshot of Godot.

| Reference viewport | Parent scale | Name/key/timer nominal px | Badge/number nominal px |
|---|---:|---:|---:|
| 1152×648 | 0.610 | 19.52 | 14.64 |
| 1280×720 | 0.678 | 21.69 | 16.27 |
| 1920×1080 | 1.017 | 32.53 | 24.40 |

The actual 5×7 glyph height is smaller than the nominal size (7/8). At the reference viewport the bottom HUD remains approximately 722×79 pixels, with 15px inter-panel gap and 20px bottom margin. Stage plaque and settings button positioning and all gameplay observation logic are retained.

## Remaining runtime checks
Godot is not installed in this environment. GDScript compilation, in-engine font-cache behavior, actual visual readability, and screenshot capture are NOT verified. No runtime screenshots are supplied. Test all three requested viewport resolutions in Godot after completing/skipping the Map 1 intro. Verify F/G/H, comma/period/slash, P1/P2 badges, all names, and Block art. Activate Archer heavy shot and dash to verify the actual countdown and radial overlay, then verify they clear at zero. Progress to recruitment and switch classes to verify name and portrait updates. Check the Output panel for errors. The previous patch's existing gameplay/HUD integration is assumed to be installed; this does not replace map scenes or other systems.
