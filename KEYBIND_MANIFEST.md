# Fallen Kingdom — Keyboard Input and HUD Keybind Revision

Base: `Fallen-Kingdom(4).rar` (latest supplied archive). Extract this patch into the directory containing `project.godot`. Back up or commit your local work first.

## Modified files

| File | Change |
|---|---|
| `project.godot` | Replace physical keys J/K/L (and matching Unicode values) for `p1_attack1/2/3` with F/G/H. All other settings and actions unchanged. |
| `Scenes/Map_1/Map_1.tscn` | Add one external resource and one root-level SkillKeyHint instance. |
| `Scenes/Map_2/map_2.tscn` | Same two additions. |
| `Scenes/Map_3/Map_3.tscn` | Same two additions. |
| `Scenes/UI/StorySwitchHint.tscn` | Remove static R/M text; the script populates it from Input Map. |
| `Scripts/UI/story_switch_hint.gd` | Read switch labels from Input Map; preserve the existing availability gate. |
| `Scripts/UI/Dialogue/dialogue_pixel_font.gd` | Add slash glyph to existing pixel font. All original glyphs and font logic unchanged. |

## New files

| File | Purpose |
|---|---|
| `Scenes/UI/SkillKeyHint.tscn` | Reusable, non-interactive gameplay key guide. |
| `Scripts/UI/skill_key_hint.gd` | Three native key labels per player, active character identity/skill names, optional texture slots, read-only cooldown feedback and movement guide. |
| `Scripts/UI/input_key_label.gd` | Shared key label reader using existing Input Map events. |
| `KEYBIND_MANIFEST.md` | This document. |
| `KEYBIND_VALIDATION.md` | Static checks, limitations, in-engine test checklist. |

## Missing source assets / fallback

The archive contains no skill-icon HUD scene, skill icon pack, blank keycap textures, pause/settings control guide or movement/attack tutorial text nodes. No separate keycap or skill asset pack accompanied this request. The existing switch hint and original pixel-grid font are available. Rather than regenerate icons or claim to have revised an unavailable design, the patch adds a minimal text-first guide. It uses native Panel/Label keycaps when no PNG is assigned. No artwork is generated or modified.

If you have the actual approved HUD in a newer local version, do not overwrite it with this fallback. Use the input changes and `input_key_label.gd` in the existing HUD. For the included fallback, open `SkillKeyHint.tscn` and assign `keycap_texture` and `skill_icons` in the root Inspector (keys `knight_1` through `knight_3`, likewise `archer`, `mage`, `healer`). Text labels remain below the icons. Assign an existing font via `hud_font` if desired. No fourth Mage slot is created.

## Merge rather than overwrite if local maps changed

Each map receives just these two entries (resource declaration before subresources; node declaration before connections or at the end):

```ini
[ext_resource type="PackedScene" path="res://Scenes/UI/SkillKeyHint.tscn" id="fk_skill_keys"]
[node name="SkillKeyHint" parent="." instance=ExtResource("fk_skill_keys")]
```

If your local project.godot has unrelated changes, merge only the three p1_attack keyboard events. The archive launches Map 1 by default; the patch deliberately preserves the existing startup setting.
