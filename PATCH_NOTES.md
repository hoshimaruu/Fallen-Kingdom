# Fallen Kingdom — Map 2 Character Spacing Patch

## Installation

This is an incremental patch for the project with both previous Map 2 opening dialogue and cutscene correction patches applied. Close Godot, back up the project, and extract this ZIP into the directory containing `project.godot`, replacing the two files. Reopen Godot. No unchanged project files or assets are included.

## Implementation

- `Scenes/Map_2/map_2.tscn`: updated the four staging markers, group position, and cutscene camera anchor only.
- `Scripts/Levels/Map_2/recruitment_stage.gd`: added four Inspector properties and a one-time staging layout adjustment before creating the existing visual-only actors.

Horizontal marker separation is exactly 112 world units (200% of the former 56); vertical separation remains 90 units. The formation centroid moves 52 units right, from (-2254, 405) to (-2202, 405). The cutscene camera moves 42 units right from (-2244, 505) to (-2202, 505), centered horizontally on the formation. Zoom remains 1.5 at the reference viewport, with the original viewport scaling logic. The actor transforms, idle animations, inward-facing flags, and speaker indicator behavior are unchanged.

| Actor | Previous world marker | Updated world marker | Facing |
|---|---|---|---|
| Aurelian | (-2282, 360) | (-2258, 360) | Right |
| Vaelis | (-2226, 360) | (-2146, 360) | Left |
| Elarith | (-2282, 450) | (-2258, 450) | Right |
| Sera | (-2226, 450) | (-2146, 450) | Left |

The left column is now nearly aligned with the initial P1 spawn at x=-2260. The right column extends 74 units past Room1's nominal west edge (x=-2220). The 112-unit formation cannot fit entirely inside the original 84-unit strip between the west wall's inner edge and that nominal room edge. This small extension is intentional: it retains the spawn-adjacent location rather than moving the group toward the combat arena center at x=-1560. The room remains inactive during the conversation.

## Inspector

Open `Scenes/Map_2/map_2.tscn`, select `Functions`, and expand the Map 2 opening group:

| Property | Default | Effect |
|---|---|---|
| `horizontal_character_spacing` | 112.0 | Nominal distance between left/right columns |
| `vertical_character_spacing` | 90.0 | Nominal distance between upper/lower rows |
| `formation_position_offset` | (0, 0) | Additional world-local offset applied to the whole staging root |
| `cutscene_camera_offset` | (0, 0) | Additional offset relative to the authored camera anchor |
| `cutscene_camera_zoom` | 1.5 | Existing cutscene-only zoom |

The authored root is `Functions/OpeningStaging` at (-2202, 405). Its four editable Marker2D children are centered at local x=±56, y=±45; `CameraAnchor` is at local (0,100). Inspector spacing changes are applied symmetrically at cutscene setup, relative to these authored defaults, so individual marker edits remain effective. The extra offsets are applied at runtime; directly editing the root and markers changes their editor preview. Normal gameplay spawn and camera nodes are untouched.

## Executed static validation

- Verified the exact doubling of horizontal spacing, unchanged vertical spacing, unchanged facing flags, and original idle-sprite construction.
- Compared the full scene with the correction baseline: every byte outside the staging node block is identical. Original gameplay spawn points, environmental nodes, normal gameplay cameras, dialogue instance and Skip settings are unchanged.
- Compared the full controller with the correction baseline: only the new exports, layout function and its single setup call differ. The recruitment, gameplay lock, speaker indicator, skip/completion and loading paths remain unchanged.
- Checked the prior opening patch's existing dialogue UI: `_on_skip()` calls `_finish("skipped")` during its reading phase, and the controller still accepts both `skipped` and `completed` through the same guarded `_finish_opening()` path. This is a source inspection, not an executed interaction.
- Verified existing resource references are identical in both modified files; no new `res://` references or external dependencies were introduced. All four marker paths and the camera anchor path exist in the scene.
- Decoded actual `Forest_land` TileMapLayer data. At 1152×648 and zoom 1.5 the updated camera covers x=-2586..-1818, y=289..721. All 627 intersected 24×24 world ground cells are present. The four marker origins project to (492,106.5), (660,106.5), (492,241.5), (660,241.5), above the original dialogue panel starting at y=312. Ground coverage and marker-origin checks do not prove actual visual bounds or occlusion.
- Verified both modified files and this note are the only ZIP members; archive integrity checked.

## Limitations / runtime tests not executed

No Godot executable or independent GDScript parser is available in this environment. The available original RAR listing ends before the playable character scenes and project configuration, so complete resource resolution, exact sprite/weapon alpha bounds for every idle frame, and engine parsing cannot be independently verified. The 112-unit spacing reduces overlap risk, but no claim of full animation-cycle clearance is made. The previous correction ZIP is intact and was used as the authoritative baseline. No runtime tests were executed.

In Godot, on a fresh Map 2 entry with recruitment still locked:
- Observe every actor over a full idle animation cycle and verify weapons and sprites do not overlap, including vertical/diagonal pairs.
- Confirm the new formation is in the intended spawn-adjacent area and has no wall/prop occlusion or dialogue-panel overlap. Test camera framing at the intended display resolution and any supported alternate aspect ratios.
- Finish normally, then test skipping while typing and on each dialogue line; ensure exactly one loading screen and restored normal gameplay controls, camera, HUD and recruitment state.
- Confirm successful GDScript parsing and all dependency loads in the complete project.
- Adjust the four Inspector properties or authored markers if the actual sprites need more clearance; no global gameplay camera edits are needed.
