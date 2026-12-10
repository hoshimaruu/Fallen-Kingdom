# Map 3 modular rebuild — direct replacement patch

Baseline: `Fallen-Kingdom(20261210-134026).rar`. Extract into the project root and replace matching files.

## Changes
- Replaced all five stretched section sprites in `Scenes/Map_3/Map3RoyalRedesign.tscn` with five editable TileMapLayer floors (3,639 cells total, 24 x 24 world units, scale 1) and grouped modular architecture. Original floor uses 16px source tiles at scale 1.5. The original atlas was adapted with a slight purple tint and nearest resampling to 24px. No oversized full-arena textures are used.
- Repeated rail modules, foundations, side rails, wall modules, gold-trimmed carpet segments, pillars, gate, arch, throne, torches, and sparse decorations. All hallway openings remain visually unobstructed. Modular assets mix native project artwork and approved extracted concept detail crops; not an exact reproduction of the concept.
- `Map_3.tscn`: only the background sprite texture and four additional background child sprites were changed. Existing parallax, overscan, scene instance, gameplay nodes, collision geometry, camera settings, and all other existing node blocks retained. Background recomposition matches the approved combined image pixel-for-pixel.
- No changes to scripts, CursedEnvironment scene, HUD, scoring, encounters, or progression. The existing CursedEnvironment instance remains after the standard redesign instance in render order; the existing reveal/restore code is untouched.

## Validation
- All scene/resource paths exist in the baseline archive or patch.
- Checked new node hierarchy, unique paths, packed tile cell coordinates and atlas indices, total tile count, and exact background recomposition. Tile serialization follows the original Godot scene's 2-byte header and 12-byte cell records.
- Verified all original Map_3 node blocks other than the background texture change are preserved.
- Rendered an approximate world-space overview from actual patch assets and placements, not an engine screenshot. It approximates background framing.
- Godot executable is unavailable in this environment. Engine import/parsing, actual camera views, collision behavior in play, and curse reveal/restoration require in-game validation. No runtime test claimed.

## Recommended quick test
Open `Scenes/Map_3/Map3RoyalRedesign.tscn` in the 2D editor, then open Map_3.tscn and run it with F6. Verify tile proportions, both hallways, Avarion encounter and Tomyris reveal/restore before a full campaign test.
