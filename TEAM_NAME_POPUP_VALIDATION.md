# Team Name Popup — validation report

## Source basis and limits

- Base: previous Main Menu Animation Patch. Original project RAR inspected for startup, Fade, session/leaderboard and font resources; no dedicated session/leaderboard or bundled font was identified. The original project starts at Map 1. Existing project configuration and Fade are not changed.
- Popup design: supplied 1672×941 prototype, layout.json and six referenced RGBA PNGs. Panel is centered rather than retaining the prototype's slight vertical offset; width is 1046/1672 = 62.56% at reference aspect. Combined heading/divider avoids double layering.
- No Godot binary is installed in the execution environment. GDScript compilation, real rendering, GUI event dispatch, font creation and live scene changes were not tested. The checks below are static, not engine test results.
- Font: no existing Minecraft-style font was found. Original 5×7 bitmap glyphs are constructed in GDScript at runtime, with the engine fallback if basic glyph initialization fails. Assign a licensed project font to `team_name_font` to override. No external font file is included. Confirm the actual glyph appearance on your Godot build.
- Optional outside-click dismiss was not implemented; outside clicks are blocked. Escape closes after the opening animation. The accepted name alphabet is ASCII letters/digits, spaces, `_` and `-`.
- Existing audio streams are reused when assigned; no new audio was supplied.

## Static checks — passed

- All 69 original TSCN sections (including original nodes, resources, visibility, animations, and signal connections) match the previous animation patch exactly. CastleLayer and OptionsButton remain hidden.
- All 24 `res://` references in the updated scene/main script resolve against the patch, previous menu assets, or extracted original project paths. All main-script `$` node references, existing connection endpoints/methods and added animation targets resolve in the authored hierarchy.
- Six included PNGs match source bytes and reference dimensions; PNG decoding/integrity checks passed. Decorative textures use Mouse Filter Ignore.
- Centering and fit bounds passed for seven viewport sizes: 1672×941, 1920×1080, 1280×720, 1366×768, 1024×768, 2560×1080, 800×600. At 16:9 the modal is about 62.5% of viewport width; at unusual aspect ratios fit scaling prioritizes no clipping.
- Ten Python-equivalent regex/length cases passed (not actual GDScript execution): single letter, trimmed name, underscore/hyphen, empty, spaces only, punctuation, 20/21 characters, newline and accented letter.
- Source inspection confirms native LineEdit and TextureButton, stable button art wrapper, separate 0.35s open and 0.20s close animations, 0.25s shade fade, default 55% shade, centered pivot, click/Enter/escape handlers, submission state guard and root metadata persistence before existing Fade navigation.
- Modification scope: two replaced menu files, two new menu-only GDScript files, six PNGs, and two Markdown files. No gameplay, maps, characters, bosses, project settings, old assets or Fade files included.

## Runtime test checklist — pending in Godot

1. Open Main_menu.tscn with F6 and watch the existing cinematic. Verify hidden nodes remain hidden and intro skip still works.
2. Press Play after intro. Confirm shade and centered zoom run, input focuses once open, background buttons cannot be activated, ambient fog/particles/audio continue.
3. Type, select, paste, delete and use arrow keys. Check font/caret visibility and that long text scrolls inside the field. Empty, spaces-only and `Team!` must not enable Play. `Team_1-Blue` must enable it. Verify 20-character cap.
4. Verify hover/press textures and art scaling; mouse hit area remains fixed. Press Escape; confirm the close animation and restored Play focus. Test repeated opens and Escape without accidentally starting gameplay.
5. Submit a valid trimmed name via Enter and via mouse in separate runs. Confirm exactly one transition using existing Fade and Map 1 destination (or your configured destination). Print `TeamSession.get_team_name(get_tree().root)` in a temporary debugger/watch or test script after scene change and verify the trimmed result. No persistent leaderboard record should appear.
6. Test window resize, keyboard Tab navigation, and a failed/missing destination, then restore original setting. Confirm the popup remains usable after failure. Check menu re-entry and original leaderboard fallback or configured destination.
