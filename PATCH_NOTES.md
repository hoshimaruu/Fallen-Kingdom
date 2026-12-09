# Fallen Kingdom — Cursed World Vignette and StatusEffects Fix

Baseline: Fallen-Kingdom(20261209-122533).rar (files read directly from archive).

Extract into the project root, overwriting the three files below. Close Godot first and reopen it after extraction. No installer scripts.

## Changes
- Scenes/Map_3/CursedEnvironment.tscn: re-enabled the one existing ExteriorVignette, set alpha modulation to 0.55, fitted its editor preview to the full 2848 x 1824 stone background. Runtime camera-fitting in tomyris_encounter.gd is unchanged. Original texture, tile layout, layering, node IDs and remaining decorations unchanged.
- Scripts/VFX/StatusEffect.gd: retains the existing global StatusEffects name and now contains the complete, previously supplied implementation from Scripts/Bosses/status_effects.gd, including apply_slow, the optional root ring color, burn and poison.
- Scripts/Bosses/status_effects.gd: compatibility script extends the canonical VFX script by explicit resource path, without declaring a second global class. The old path remains valid; do not delete it.
- No changes to Queen, King, bishop or bat combat scripts, ownership, HUD, collision, or map progression.

## Validation
- Checked all archived GDScript StatusEffects call sites and the four static method declarations.
- Confirmed one global StatusEffects declaration after applying replacements.
- Checked all CursedEnvironment texture paths against the archive and confirmed original full-floor dimensions.
- Verified the vignette has a transparent center and only one instance; editor preview aligned to the full-floor bounds.
- Godot executable unavailable: engine parsing and runtime behavior not tested. Restart the editor to refresh the global class cache. If stale class errors persist after restarting, close Godot, remove the generated .godot/global_script_class_cache.cfg file, then reopen.
- Separate duplicate texture UID and general.tscn invalid UID warnings are not addressed by this patch.
