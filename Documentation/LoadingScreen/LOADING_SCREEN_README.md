# Fallen Kingdom — Map-to-map loading screen patch

## Install

Close Godot or stop the running game. Back up/commit your current project, then extract this ZIP into the directory containing `project.godot`. This replaces three existing scripts and adds the loading scene, script, and supplied textures. Do not replace the whole project. The baseline is `Fallen-Kingdom(6).rar`. If these three files were edited since that upload, merge the changes rather than blindly overwriting them.

Prerequisite: keep the latest Map 1 Gate No Text Patch (and earlier Stage 3 retry/dialogue fixes) installed. The loading patch intentionally does not replace any Map 1 script, map scene, or `project.godot`.

## Behavior

- Map 1 -> Map 2: shared stage progression is called only when the existing two-player gate code commits the exit. No counter text is added.
- Map 2 -> Map 3: the existing final-room cleared event remains the trigger. No new gate rule is imposed on Map 2.
- The shared stage controller pauses gameplay, awaits HUD OUT, and calls the existing persistent Fade autoload. LoadingScreen uses CanvasLayer 100, process mode Always, the supplied cobblestone and original Knight idle SpriteFrames (6 frames, 10 FPS). Diamonds reflect reported resource progress or cycle when the progress array is unavailable / looping mode is selected. The overlay fades out after scene_changed and three initialization process frames (the original PlayerSpawn waits two). The old fixed 1.5s progression delay is not used for these two map pairs; legacy transitions retain it.
- Map 2 recruitment opening waits until loading completes. Existing recruitment state determines whether the opening replays. Map 3 has no opening-dialogue controller in the supplied build; no new story content is added. Its HUD resumes after loading and the existing player/room physics processing is restored after HUD entrance.
- Failed scene requests offer Retry and an emergency Main Menu escape. The ordinary Main Menu -> Map 1 transition and the existing Fade.change_scene_with_fade function are unchanged. No new autoload is required.
- No custom health/skill reset or session persistence rules are added. The original scene initialization rules still apply. Existing root metadata is retained on normal map transitions. The source project does not establish persistence for every possible character upgrade/HP value, so this patch does not claim new persistence across scenes.

## Inspector

Open `Scenes/UI/LoadingScreen.tscn`. All visual nodes are authored in the scene. Exported values on the root configure sprite scale/speed, label size and position, diamond size and spacing, progress mode, and fade durations. The existing bitmap font helper is applied at runtime; the editor may show the default font. The source atlas remains unchanged. The script reuses the approved visual center and applies nearest filtering. For a direct scene preview run F6: the screen is hidden by default at runtime; for testing it in isolation call `enter()` (or test through the actual map transition). The production loader instantiates it only when needed.

## Static checks performed

- All supplied asset bytes preserved; PNGs decoded/verified, frame sizes and atlas coordinates checked.
- All res:// paths in patch scripts/scenes/resources resolve against the baseline or patch.
- Scene node hierarchy and five diamond nodes checked.
- Original Fade implementation retained unchanged; no project.godot or Map 1 scripts included.
- Latest no-text gate patch inspected: the two-player check calls shared progression only after exit commitment.
- ZIP integrity and manifest hashes checked.

## Runtime validation — NOT RUN

Godot executable is unavailable in this environment. GDScript parsing, visual runtime screenshots, pause/scene-change sequencing, resource loading performance and real combat transitions must be tested in Godot 4.7. No runtime screenshot is supplied or simulated as evidence.

Test in order:
1. Open Godot and allow imports. Confirm no parse errors or missing dependencies.
2. Main Menu -> Map 1: ordinary fade only.
3. Kharon victory: one player in gate must not trigger loading; both must trigger exactly one loading overlay.
4. Check Knight idle, diamonds, text, and fullscreen background. Confirm Map 2 opening does not type until the overlay has left.
5. Complete/skip the Map 2 opening and verify HUD and controls resume, including character switching.
6. Clear Map 2 final room and verify Map 3 loading and arrival HUD/controls.
7. Check stage changes, boss retries, player respawns and pause/resume do not show loading.
8. In a disposable test copy, simulate a broken destination scene and verify Retry / Main Menu recovery. Restore the destination afterward.
9. Compare session values against the unpatched build to ensure existing transition behavior is preserved.
