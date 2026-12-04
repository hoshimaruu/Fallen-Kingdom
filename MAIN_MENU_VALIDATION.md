# Fallen Kingdom — Main menu patch validation

## Source inspected
- `Fallen-Kingdom(1).rar`: original `project.godot`, `Scenes/UI/Main_menu.tscn`, `UI/main_menu.gd`, `Scenes/main.tscn`, `Scenes/UI/Fade.tscn`, `Scenes/UI/fade.gd`, Map 1 scene and project scripts/scenes for menu/score/navigation references.
- `Fallen_Kingdom_Menu_Assets (1).zip`: supplied PNGs, layout.json and asset README.
- Original project advertises Godot 4.7 with GL Compatibility; no engine executable is installed in the validation environment.

## Static checks — passed
- Existing menu scene and script paths and resource UIDs retained; 2 replacement files and 14 new PNG files; no other project paths overwritten (including case-insensitive collision check).
- All 15 external resource file paths exist in the patch; resource IDs and subresource IDs resolve.
- All 24 script node lookups resolve to scene nodes. All 5 serialized signal connections resolve to existing nodes and script callbacks.
- All 11 decorative TextureRects ignore mouse input. Both primary buttons are independent TextureButtons and have keyboard focus navigation.
- Every PNG passed a Pillow decode/integrity check. A static external composite was inspected against the supplied layout; the visual arrangement matches the prototype.
- The background and edge-touching assets have 48 native pixels of overscan; script caps movement at 42 px, with UI scaling separate from environment scaling. This is a geometric/static check, not a runtime screenshot test.
- The actual configured gameplay entry is `res://Scenes/Map_1/Map_1.tscn`; its scene has PlayerSpawn, both players, CharacterSwitcher and stage progression references. The old menu pointed instead to `res://Scenes/main.tscn`, which contains a Bishop and character-switching test arrangement. Play defaults to the configured Map 1 entry; `Scenes/main.tscn` is untouched.
- Fade autoload name, method signature and original implementation confirmed. The old redundant hidden local Fade instance is removed from the menu; navigation calls the existing `/root/Fade.change_scene_with_fade()` and never overwrites Fade files.
- No leaderboard scene or score system was found in the supplied archive. Leaderboard opens an honest in-menu unavailable panel if its destination is unset; assign a real scene in Inspector later.
- No audio files were present in the supplied menu asset pack. Three optional stream slots are exposed; no sound is fabricated or borrowed from gameplay.
- The original Options panel only had a Back button. Its callback names and open/close flow are retained in a redesigned modal; Escape opens/closes it. Enable `Show Options Button` in Inspector if a visible third, secondary button is desired.

## Installation
1. Back up or commit the working tree. Extract the patch into the folder that contains `project.godot`. Overwrite the two listed files.
2. Open Godot, let it import the PNG files, open `Scenes/UI/Main_menu.tscn`, then press F6 to run the menu scene.
3. The patch deliberately does not change `project.godot`, so F5 still starts Map 1. To make the menu the launch scene, manually set `res://Scenes/UI/Main_menu.tscn` as Main Scene (FileSystem right-click > Set As Main Scene, or Project Settings > Application > Run > Main Scene). That is an optional change outside the strict patch scope.
4. Select the Main_menu root and adjust Inspector groups Navigation, Parallax, Ambient Animation, Button Animation, Menu Audio. The leaderboard destination and audio are optional.

## Runtime QA — pending (Godot not available here)
- Import and confirm no parser/resource errors in Godot 4.7.
- Run menu via F6 and verify full scene at 1152x648, 1920x1080 and a different aspect ratio; UI remains stationary while mouse moves. Check all corners at maximum parallax and inspect reconstructed skyline/moon fringes.
- Verify normal/hover/pressed/keyboard focus behavior, click Play once or repeatedly, confirm existing fade and Map 1 two-player initialization.
- Verify Leaderboard fallback, Back, Escape, and optional real leaderboard destination. Confirm optional Options toggle and audio streams, if supplied.
- Check ambient CPU particles in GL Compatibility and GPU particles if switching renderers. Verify editor preview and adjust effects in Inspector. The patch does not claim in-engine playback, transition or performance tests were executed.
