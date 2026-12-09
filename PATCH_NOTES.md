# Fallen Kingdom — Tomyris Dirt and Vignette Background Patch

Baseline: Fallen-Kingdom(20261209-093521).rar, fully enumerated and source extracted directly from the archive. The source CRC matched the archive metadata. No older script version was substituted.

## Installation
Stop the running game. Extract into the existing Fallen-Kingdom project root (the directory containing project.godot) and replace the existing files. No installer or shell script is included.

## Changes
- Scripts/Levels/Map_3/tomyris_encounter.gd: replaces only the old solid sky backdrop with a native-size repeating dirt sprite covering the same 2800 x 1800 world rectangle, and 15 sparse non-colliding rock/grass decorations outside the combat rectangle.
- Adds the 8 required approved background PNGs under Assets/Environments/Map_3/QueenStage/Background/.
- Adds a background-only vignette sprite, drawn after dirt and props but before existing arena art. Its world transform is updated using the inverse viewport canvas transform to track the logical viewport during camera movement, zoom and resizing. Opacity is 0.9 (edit background_vignette.modulate.a in the background builder if needed).
- Existing cursed architecture, floor, cracks and sigil remain intact, including the simple sky baked into the existing upper architecture crop. The new art shares the original CursedEnvironment visibility lifecycle: hidden before the betrayal, shown on reveal, retained on Queen retry.

## Preservation
Existing CursedEnvironment insertion order before Functions and z_index remain unchanged. No changes to scene geometry, collision, navigation, cameras, skill indicator scripts, HUD, character switching, synchronized cutscene movement, dialogue, boss phases, Last Stand, loading or retry logic. No extra collision nodes or screen-wide post-processing.

## Validation
- Checked the latest archive's source CRC against its RAR metadata.
- Compared all original function bodies: only _reveal and _build_cursed_environment changed; three background helper/process functions added.
- Verified eight used texture files and PNG integrity, and that all 15 prop bounds are outside the 864 x 440 Stage 3 combat rectangle.
- ZIP integrity checked.
- Godot executable unavailable in this environment: engine parsing, texture repetition, live camera/vignette alignment, actual visual appearance and gameplay/retry tests not run. Visual placement and intensity are initial design values, not runtime-tuned.

## In-game checks
1. Before betrayal, verify normal Map 3 is unchanged.
2. Finish DA1 and watch Elarith transform. Verify dirt, rocks, grass and vignette appear with the cursed arena.
3. After DA2 and the loading screen, check that the sides are filled, existing skill warnings and outlines remain visible and the HUD is not darkened.
4. Check camera shifts during phase cinematics, resize the window and retry the Queen fight. Verify the background persists and has no exposed edges.
