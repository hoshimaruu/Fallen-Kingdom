# Fallen Kingdom — Main menu animation patch

## Base and scope
Based on the preceding `Fallen_Kingdom_Main_Menu_Patch.zip` (scene and script). A newer locally edited scene was not supplied. The previously delivered scene had CastleLayer visible; this patch sets it to hidden, as explicitly requested. OptionsButton and Modal are already hidden and remain hidden. If your local scene has additional edits, merge those edits before overwriting these files. No assets are included or regenerated.

## Modified project files
| Path | Purpose |
|---|---|
| `Scenes/UI/Main_menu.tscn` | Adds EnvironmentLayout, TitleMotion, PlaySlot, LeaderboardSlot, IntroBlack; reparents existing nodes; updates focus and signal paths; expands RESET, adds menu_intro and menu_return, preserves original intro clip. |
| `UI/main_menu.gd` | Coordinates opening and return playback, input gating, skip press/release consumption, session replay state, parallax ramp and responsive layout. Existing navigation, sound, modal and particle routines remain in place. |

## Included documentation
- `MAIN_MENU_ANIMATION_MANIFEST.md` — this file.
- `MAIN_MENU_ANIMATION_VALIDATION.md` — static checks, timing and engine QA checklist.

## Installation
1. Back up or commit your current project. The original menu asset patch must already be installed.
2. Extract the two project file paths into the folder containing `project.godot`, replacing the corresponding files. The two Markdown files are optional documentation.
3. If you have edited the menu locally since the prior patch, compare and merge those changes instead of blindly replacing the scene/script. In particular check custom Inspector values, additional visibility changes and asset positions.
4. Open `res://Scenes/UI/Main_menu.tscn`. Select `AnimationPlayer` and open the Animation panel; select `menu_intro` to inspect/scrub the tracks, `RESET` for the resting pose, or `menu_return` for the repeat-visit fade.
5. Press F6 to test the scene. If the menu is already the main scene, F5 also tests the launch sequence. This patch intentionally does not change `project.godot` or the project-wide Fade autoload.

## Notes
- Full cinematic: 2.20 s at normal playback speed. On later instances in the same SceneTree session, the menu uses the 0.45 s return fade (adjustable via the existing intro duration Inspector field). Restarting the game resets the session flag.
- The legacy `show_options_button` exported field remains for saved-scene compatibility, but no longer writes node visibility every frame. Use the OptionsButton node's Visibility property to make deliberate visibility changes; Escape still opens the existing modal.
- The original leaderboard destination setting and fallback are unchanged. No real leaderboard is added by this animation patch.
- IntroBlack is local and does not modify or replace the navigation Fade scene/script.
