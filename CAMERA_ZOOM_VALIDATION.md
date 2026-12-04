# Camera zoom refinement — validation and manifest

Base: Fallen-Kingdom(5).rar. Apply over the current project; the cinematic HUD patch modifies different files.

## Camera framing at 1152 × 648

Travel zones: 1.25 → 1.0625 (15% reduction). Fixed arenas use a per-zone zoom ceiling of 85% of the former effective fit zoom, further reduced if necessary to fit the padded arena. Safe area: x=36–1116, y=84–532. Padding: 24 world units per edge. Camera center moves down 16 screen pixels / zoom to reserve more bottom space.

| Map | Stage | Old effective zoom | Inspector cap | Effective zoom | Camera Y offset (world) | Arena screen bounds (L,T,R,B) |
|---|---|---:|---:|---:|---:|---|
| 1 | 1 | 1.0728 | 0.9119 | 0.7619 | 21.00 | 256.0, 102.3, 896.0, 513.7 |
| 1 | 2 | 1.2743 | 1.0832 | 1.0000 | 16.00 | 156.0, 108.0, 996.0, 508.0 |
| 1 | 3 | 1.0000 | 0.8500 | 0.8500 | 18.82 | 113.6, 129.5, 1038.4, 486.5 |
| 2 | 1 | 0.8324 | 0.7075 | 0.7075 | 22.61 | 109.0, 189.1, 1043.0, 426.9 |
| 2 | 2 | 0.9730 | 0.8270 | 0.8270 | 19.35 | 112.9, 169.1, 1039.1, 446.9 |
| 2 | 3 | 0.7742 | 0.6581 | 0.6581 | 24.31 | 128.5, 197.4, 1023.5, 418.6 |
| 3 | 1 | 1.2857 | 1.0929 | 0.9180 | 17.43 | 208.8, 106.0, 943.2, 510.0 |
| 3 | 2 | 1.2414 | 1.0552 | 0.9180 | 17.43 | 179.4, 106.0, 972.6, 510.0 |
| 3 | 3 | 0.8438 | 0.7172 | 0.7172 | 22.31 | 266.2, 150.2, 885.8, 465.8 |

All nine padded arena rectangles pass analytical safe-area checks. All 228 external resource references resolve against the supplied project and all scene subresource references resolve. Existing node comparison verified exactly six existing camera nodes changed per map; two sky overscan nodes and two AtlasTexture resources were added per map. The room positions/sizes, camera zone triggers, priorities, modes and transition durations are unchanged. Camera2D base zoom is 1.0625. Fixed zones now honor the exported Zoom as a ceiling; the HUD-safe fit can select a smaller value. Camera Position Offset is in world units and constrained to available framing slack for fixed arenas. Travel zones retain the original follow/clamp and tween behavior.

## Background coverage
The original parallax skies are only 720 source pixels tall. Two one-pixel edge strips per map extend the existing sky behind the zoomed-out view, using AtlasTexture regions of the original PNG. No original textures, tilemaps, world collision or artwork placement changed. This prevents clear-color exposure within the extended background rectangle; it does not invent terrain beyond existing platform edges. The visual appearance of those edges and transitions still requires in-engine inspection.

## Modified files
- `Scenes/Map_1/Map_1.tscn`
- `Scenes/Map_2/map_2.tscn`
- `Scenes/Map_3/Map_3.tscn`
- `Scripts/Systems/camera_zone.gd`
- This validation report.

## Runtime status
Godot is not installed in the current environment. No engine compilation or gameplay test was performed. Static checks are not a substitute for runtime verification. Test all nine arenas at 1152×648, including hallway transitions, camera zoom transitions, both players near each boundary, HUD visibility, sky strips and any remaining terrain-edge exposure. If a local map has been edited since the base archive, merge the six camera node changes and two sky strips rather than overwrite the scene.
