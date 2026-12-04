# Validation — Compact HUD correction

## Status: partial delivery; engine validation outstanding
Godot is not installed in this environment. Attempt to access the engine release download failed at DNS resolution. No GDScript compilation, actual gameplay screenshots, real input test, or runtime cooldown checks were performed. Static preview is a PIL assembly of the supplied assets and authored positions, not a Godot render. This does not satisfy the mandatory runtime visual-validation requirement; the patch is a candidate for in-engine verification, not a certified finished implementation.

## Verified by static inspection
- Latest supplied archive had no GameplayHUD scene, no approved compact HUD textures, and no pause/settings controller. Previous keybind patch inserted SkillKeyHint into all three maps, producing the text-only presentation. New asset pack supplies the previously missing artwork.
- All 41 PNG assets are byte-identical to the uploaded Compact HUD pack and passed PNG integrity checks. The static preview uses these exact assets.
- 219 unique literal resource paths across new/changed scripts and scenes resolve against the patch plus previous keyboard/recovery patches and supplied project archive. All ExtResource IDs in those scene files have matching declarations. These checks are not equivalent to engine loading.
- Exactly one GameplayHUD instance per map; no remaining SkillKeyHint or StorySwitchHint instances in the three patched maps. Map 1 has 4 changed nonblank diff lines; Maps 2 and 3 have 6 each, all related to HUD references/instances. No map geometry, room, player, or boss settings changed.
- Approved keycodes in prior regression repair: F=70 G=71 H=72 comma=44 period=46 slash=47 R=82 M=77. Input Map unchanged by this correction. Labels read from InputMap.
- Actual health/max_health and player_id read from active players; cooldowns read from Archer cooldowns, Mage attack_cooldowns and Healer paladin_cooldown_remaining and corresponding configured duration. Knight has no numeric cooldown timer; no extra timers introduced.
- Stage is derived from existing Room1/2/3 has_started and is_cleared flags; the next stage appears after the previous room clears. No progression writes.
- Visibility checks current map scene path, dialogue root, Fade opacity and transition state; HUD script does not use @tool and is not an autoload. The HUD starts hidden on runtime ready, shows only in production maps, and does not modify the menu.
- Layout arithmetic checked for 640x360, 1152x648, 1280x720, 1920x1080, 2560x1440, 1024x768 and 2560x1080. At 1152x648 the bottom row is 769.6 x 71.5 pixels, 20px bottom margin, 15.6px gap.

## Required actual Godot tests (not performed)
Use the same Godot 4.7 build as the project if possible. From the project folder in PowerShell, with the Godot executable on PATH:

```powershell
godot --headless --editor --path . --import --quit
godot --headless --path . --quit-after 180 res://Scenes/Map_1/Map_1.tscn
```
If Godot is not on PATH, use its full executable path with `&`. Inspect import/parse errors before running the game. A headless run alone cannot establish visual correctness.

1. Open GameplayHUD.tscn in editor. Verify both player panels, stage plaque, gear, and native nodes. Verify P2 defaults and inherited slot overrides render correctly.
2. Run the main menu. Confirm no HUD visible, popup opens normally, and scene transition works. Test opening dialogue: HUD hidden until completion or SKIP.
3. Run Map 1 at 1152x648. Capture actual gameplay screenshot after dialogue. Compare to supplied preview and static layout. Confirm both bottom profiles, badges, frame, green fills, two verified Knight icons plus intentionally empty Block ring, three Archer icons, F/G/H and punctuation, plaque, gear, existing overhead bars, and no corner text guides.
4. Damage and heal each character; compare both health displays. Activate Archer heavy shot and dash; verify real radial countdown and restoration. Knight skills have no numeric cooldown. Confirm both players can move/attack together. Pause/resume with gear; verify project-specific timers behave as expected.
5. Complete rooms 1–3 and check stage values. Verify boss dialogue hides HUD and restores it afterward. Verify R/M locked throughout Map 1.
6. Enter Map 2, complete/skip recruitment, then use R/M. Confirm profiles/skill art and actual cooldown states update, and only permitted switching hint appears. Validate Mage Fireball/Ice cooldowns and Healer Paladin cooldown. Verify no fourth key.
7. Enter Map 3 and test switching, respawn, and HUD positioning. Check resizes and screen transitions. Record screenshots/logs for remaining visual or runtime corrections.

Known limitations: matching Block and Familiar Summon art missing; gear uses minimal pause toggle because no existing controller; actual runtime verification remains outstanding. No screenshot is represented as a runtime capture.
