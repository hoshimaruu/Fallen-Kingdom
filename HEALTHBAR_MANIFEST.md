# Fallen Kingdom — Overhead Health Bar Patch manifest

Base: `Fallen-Kingdom(2).rar` (latest supplied archive). Extract directly into the project directory containing `project.godot`. No map files or project settings need replacement.

## Modified project files

- `Scenes/Bosses/bishop.tscn`
- `Scenes/Bosses/general.tscn`
- `Scenes/Enemies/orc.tscn`
- `Scenes/Enemies/skeleton.tscn`
- `Scenes/Enemies/slime.tscn`
- `Scenes/Players/Archer/archer.tscn`
- `Scenes/Players/Healer/healer.tscn`
- `Scenes/Players/Healer/healer_paladin.tscn`
- `Scenes/Players/Knight/knight.tscn`
- `Scenes/Players/Mage/mage.tscn`
- `Scenes/UI/Healthbar.tscn`
- `Scripts/UI/healthbar.gd`
- `Scripts/VFX/character_switcher.gd`

## New project files

- `Assets/UI/Healthbar/Bars/boss/hp_ally_fill.png`
- `Assets/UI/Healthbar/Bars/boss/hp_background.png`
- `Assets/UI/Healthbar/Bars/boss/hp_damage_fill.png`
- `Assets/UI/Healthbar/Bars/boss/hp_enemy_fill.png`
- `Assets/UI/Healthbar/Bars/boss/hp_fill.png`
- `Assets/UI/Healthbar/Bars/boss/hp_heal_fill.png`
- `Assets/UI/Healthbar/Bars/mob/hp_ally_fill.png`
- `Assets/UI/Healthbar/Bars/mob/hp_background.png`
- `Assets/UI/Healthbar/Bars/mob/hp_damage_fill.png`
- `Assets/UI/Healthbar/Bars/mob/hp_enemy_fill.png`
- `Assets/UI/Healthbar/Bars/mob/hp_fill.png`
- `Assets/UI/Healthbar/Bars/mob/hp_heal_fill.png`
- `Assets/UI/Healthbar/Bars/player/hp_ally_fill.png`
- `Assets/UI/Healthbar/Bars/player/hp_background.png`
- `Assets/UI/Healthbar/Bars/player/hp_damage_fill.png`
- `Assets/UI/Healthbar/Bars/player/hp_enemy_fill.png`
- `Assets/UI/Healthbar/Bars/player/hp_fill.png`
- `Assets/UI/Healthbar/Bars/player/hp_heal_fill.png`
- `Assets/UI/Healthbar/Frames/Overlay/aurelian_frame.png`
- `Assets/UI/Healthbar/Frames/Overlay/boss_frame.png`
- `Assets/UI/Healthbar/Frames/Overlay/elarith_frame.png`
- `Assets/UI/Healthbar/Frames/Overlay/mob_frame.png`
- `Assets/UI/Healthbar/Frames/Overlay/sera_frame.png`
- `Assets/UI/Healthbar/Frames/Overlay/vaelis_frame.png`
- `Assets/UI/Healthbar/Frames/aurelian_frame.png`
- `Assets/UI/Healthbar/Frames/boss_frame.png`
- `Assets/UI/Healthbar/Frames/elarith_frame.png`
- `Assets/UI/Healthbar/Frames/mob_frame.png`
- `Assets/UI/Healthbar/Frames/sera_frame.png`
- `Assets/UI/Healthbar/Frames/vaelis_frame.png`
- `Assets/UI/Healthbar/Portraits/aurelian.png`
- `Assets/UI/Healthbar/Portraits/elarith.png`
- `Assets/UI/Healthbar/Portraits/kharon.png`
- `Assets/UI/Healthbar/Portraits/sanctis.png`
- `Assets/UI/Healthbar/Portraits/sera.png`
- `Assets/UI/Healthbar/Portraits/vaelis.png`
- `Assets/UI/Healthbar/layout.json`

## Integration notes

- Existing `Healthbar` instances remain direct children to preserve player `get_node_or_null("Healthbar")` and `init_health` calls. `HealthBarAnchor` is an editable sibling. The shared ProgressBar root is transparent; the visible fill and damage ranges are native TextureProgressBars.
- For a new HP-bearing entity, add a Marker2D named `HealthBarAnchor` and an instance of `Healthbar.tscn` named `Healthbar` directly under the entity. Set the variant, name, and scale. Auto team uses `players`, `summons`, and `enemies` groups. Override allegiance only if needed. The entity needs existing `health` and `max_health` properties.
- King and Queen can use variant BOSS with their names and a blank portrait slot until real encounter assets exist. Assign their portrait through the Inspector once verified.
- Use the generated `Frames/Overlay/` textures for custom frame overrides, or supply a texture with a transparent HP well. Originals are retained unchanged.
- Native asset coordinates are the supplied layout.json values. Player/world scale 0.75, mob 0.65, boss 1.0; adjust per scene as needed. Player 2 rises slightly when the two bars would overlap.
- The original dialogue pixel-font helper is reused. No font binaries are included.
- If local scenes have changed since the archive, merge only the new Healthbar and HealthBarAnchor sections (plus PackedScene resource) instead of replacing newer gameplay sections. Merge the small switcher snapshot changes if that script is newer.

Documentation files: `HEALTHBAR_MANIFEST.md`, `HEALTHBAR_VALIDATION.md`.
