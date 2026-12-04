# Map 1 Dialogue — Validation Report

**Runtime status: NOT TESTED.** No Godot executable is available in the execution environment. This report documents source inspection, static asset/resource checks and mathematical layout checks, not a successful editor import or playthrough.

## Verified original encounter

- `Scenes/Map_1/Map_1.tscn` has root `Stage_1`, with `Functions/Room1`, `Room2`, and `Room3`.
- `Room3.waves` uses `Resource_area3_boss`. That resource contains one instance of `res://Scenes/Bosses/general.tscn`, with `repeat = 1` and title `The General`.
- `General` is the actual internal boss; its sprites are Armored Orc assets. The dialogue name is Kharon. No boss scene or artwork was renamed/replaced to match the story or the older Skeleton Prince flowchart.
- The original BattleRoom `_physics_process` checks that every living player is in the room's inner rectangle. The new Map 1-only Room3 subclass defers its inherited `_begin()` until the dialogue finishes; spawning and locking remain the inherited behavior.
- The original stage controller connects to `Room3.cleared` and transitions to `res://Scenes/Map_2/map_2.tscn` after the original delay. The Map 1 subclass defers that inherited method until victory dialogue completes. Room1/2 and all collision/camera settings are unchanged.

## Defeat/retry limitation (source-derived)

The archive has **no team defeat, game-over, upgrade, or Stage 3 reset controller**. The four player scripts emit `died` and then play their death animation and automatically respawn after their existing 3-second timer. The patch listens for a simultaneous knockout of players 1 and 2 during an active Room3 encounter with a live boss. It stops player and switcher physics input, suppresses the boss's targeting and pauses its physics loop while the defeat dialogue is displayed, and then restores those states. Existing character death animation/respawn coroutines are left intact; they can finish during dialogue. The dialogue never directly revives anyone, resets boss HP, resets the arena, or creates a second boss. Recovery resumes the **same** encounter, which is the retry-like flow the original archive actually provides. A full restart at Stage 3 would require a separately approved gameplay change. If your local project has a newer team-defeat controller, integrate its signal/continuation instead of this fallback.

If the boss dies concurrently with a defeat sequence (e.g. a previously launched projectile), the existing clear is recorded and the victory continuation is queued after the defeat dialogue; no new boss is spawned. Existing in-flight combat coroutines/projectile lifetimes are not rewritten, and their exact interplay needs runtime testing. Player physics polling and switching are locked; the boss is not spawned at all during the pre-battle dialogue.

## Implemented UI

- CanvasLayer 9, independent of the gameplay camera and below existing Fade layer 10.
- Original approved 1820×560 lowerbox composites, nameplate Label, dialogue RichTextLabel, alpha-tested panel click area, independent four-state SKIP TextureButton. No separate Next button.
- Name label `(434,112,324,76)`, text `(438,214,1100,190)`, SKIP `(1350,24,380,160)` match supplied layout.json. Reference viewport 1920×1080, proportional bottom-center scaling and Inspector offset.
- 35 characters/sec using visible_characters; one press reveals the current page, a separate press advances. Transparent artwork margins and outside clicks do not advance. SKIP bypasses all remaining entries and uses the same guarded completion signal.
- `AnimationPlayer`: RESET, lowerbox_enter (0.35 s, +100 to 0 px with cubic ease-out), lowerbox_exit (0.25 s, 0 to +100 px with cubic ease-in). Opacity follows the same curves. Normal completion and SKIP both use the short exit. No repeated entrance on speaker change. Entrance distance and durations are configurable; duration overrides change playback speed of the authored clips.
- Font note: No Minecraft-style font file was located in the original archive. The dialogue uses the same original 5×7 pixel-grid lettering design as the previously delivered menu fallback, with comma/question mark punctuation added, generated at runtime in a dialogue-exclusive script. The Inspector `dialogue_font` accepts an existing licensed project font. If the bitmap FontFile cannot initialize, Godot's default fallback is used instead. The actual raster appearance still needs in-engine verification.
- Elarith and Sera lowerboxes/portraits are imported and configurable but not added to Map 1 dialogue.

## Static checks actually executed

| Check | Result |
|---|---|
| Original map restored byte-for-byte after reversing the three integration changes | PASS |
| Existing project files replaced | 1 (Map_1.tscn only) |
| Explicit res:// paths resolve against source archive + patch | 45 / 45 |
| Supplied asset/data files unchanged | 17 / 17 |
| PNGs verified as readable RGBA | 15 / 15 |
| Exact supplied text and speaker names preserved | PASS |
| Default pixel-grid character coverage (all letters, spaces and punctuation) | PASS |
| Name/text/SKIP rectangles match supplied layout.json | PASS |
| Mathematical bottom-center layout fits 6 viewport sizes | PASS |
| Simulated word pagination rejoins to exact original text | PASS |
| Actual Godot import, GDScript compilation, animation playback, encounter playthrough | NOT TESTED |

Pagination simulation used intended default pixel-grid width of 30 reference pixels per character (font size 40) and conservative 3-line page limit. Expected page counts per dialogue entry: opening 1+1, pre-battle 1, victory 2+1, defeat 2. Actual pagination uses the active font's metrics, so counts can differ after choosing a different font or font size. Inspect real wrapping and spacing in Godot.

## Runtime acceptance checklist (run before merging)

1. F6 Map_1.tscn; verify no parser/import errors. Check Aurelian then Vaelis, nameplate legibility, cream text and the slide/fade. Test both player movement, attack, skill and switch keys while locked. Verify outside clicks do nothing.
2. Click mid-typewriter: complete the page without advancing. Click again: next page or line. Verify transparent margins and SKIP hit mask. Verify one completion signal and correct restoration on both normal finish and skip.
3. Complete Stages 1 and 2 unchanged. Enter Room3 with one player, then both living players. Before Kharon's dialogue ends, verify no boss/warning ring. On normal finish/skip, verify the original room lock and only one General spawn after its original delay.
4. Win: verify both Kharon victory entries, long speech pagination and original Map 2 progression (normal and SKIP). Verify no new battle starts.
5. Lose both characters concurrently: verify one defeat cutscene, no boss attacks during it, existing death/respawn behavior, same boss encounter on continuation, no duplicate spawn. Verify another simultaneous knockout after recovery can produce a new defeat cutscene. Test loss and victory arriving close together.
6. Test original menu route, 1280×720, 1920×1080 and resized window. Verify names/text do not clip and the pixel font renders; check the Inspector override if your local font exists. Confirm Map 2/3 and menu patches were not overwritten.

## Documentation cross-check

Godot 4 FontFile and RichTextLabel API signatures were checked against the official documentation: https://docs.godotengine.org/en/4.6/classes/class_fontfile.html and https://docs.godotengine.org/en/stable/classes/class_richtextlabel.html . This does not substitute for runtime testing.
