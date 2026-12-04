# Fallen Kingdom — Team Name Popup patch

## Installation

Apply after the previously delivered Main Menu Patch and Main Menu Animation Patch. Extract into the folder that contains `project.godot`. Back up the two replaced files first. This patch is based on the last delivered animation patch, not any unprovided local edits. If you changed the menu locally, merge those changes before replacement.

Open `Scenes/UI/Main_menu.tscn` and run the scene with F6. This patch does not alter `project.godot`; if your startup scene is still Map 1, use F6 for the menu or set the menu as the startup scene yourself.

## Modified files

- `Scenes/UI/Main_menu.tscn` — appends a hidden TeamNameModal, native controls, supplied textures, and dedicated PopupAnimationPlayer with RESET, popup_open and popup_close. All original scene/resource/connection blocks remain unchanged.
- `UI/main_menu.gd` — changes the main Play callback to open the popup, adds state/validation/focus/navigation and modal-aware parallax. Existing cinematic functions remain intact (only a popup input guard is added to `_input`).

## New files

- `Scripts/UI/Main_Menu/team_session.gd` — session-only team name stored on persistent SceneTree root; no autoload configuration changes.
- `Scripts/UI/Main_Menu/team_pixel_font.gd` — original 5×7 pixel lettering built at runtime from code; no redistributed font file. Optional Inspector font override.
- `Assets/UI/Main_Menu/Team_Name/popup_panel_with_heading.png` — combined panel, heading and divider, as recommended by the supplied asset README.
- `Assets/UI/Main_Menu/Team_Name/textbox_skin.png`
- `Assets/UI/Main_Menu/Team_Name/play_button_normal.png`
- `Assets/UI/Main_Menu/Team_Name/play_button_hover.png`
- `Assets/UI/Main_Menu/Team_Name/play_button_pressed.png`
- `Assets/UI/Main_Menu/Team_Name/play_button_disabled.png`
- `TEAM_NAME_POPUP_MANIFEST.md` and `TEAM_NAME_POPUP_VALIDATION.md` — installation and QA documentation.

The alternative blank panel, separate heading/divider and flattened reference image are not shipped because they are not used by the scene. The six shipped PNG files are byte-identical to the supplied source PNGs.

## Editing

Root Inspector → Team Name Popup: font, font size, max length, initial zoom, opening/closing durations, shade opacity, and popup parallax multiplier.

In the scene tree select `TeamNameModal/PopupAnimationPlayer` to edit the `popup_open` and `popup_close` tracks. Temporarily toggle TeamNameModal visible to preview the animation in the editor; restore it hidden before saving. The existing root AnimationPlayer is untouched. At runtime the initial scale is taken from the root Inspector and the playback speed is adjusted for the Inspector durations.

The native confirm TextureButton keeps its hit rectangle fixed; its Mouse Filter Ignore child shows and scales the current texture state. The popup uses a separate fit-scaled wrapper so resizing does not change its animation pivot.

## Session API

From a gameplay or future leaderboard script:

```gdscript
const TeamSession = preload("res://Scripts/UI/Main_Menu/team_session.gd")

func get_current_team_name() -> String:
    return TeamSession.get_team_name(get_tree().root)
```

The name is shared by both local players, persists across scene changes in the current game process, and is replaced on each successful new submission. It is not stored on disk and no scores or leaderboard records are created. A failed scene transition restores the previous name. A future leaderboard can read this value when storing the team's result.
