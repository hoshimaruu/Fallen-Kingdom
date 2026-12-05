# Map 1 — delayed gate opening

Apply after Home to Map 1 Loading Patch. Back up or merge any newer local changes to dialogue_stage.gd.

Root cause: victory callback called _open_stage_exit(), erasing the original wooden door tiles immediately. Now victory only enables interaction. Both living controlled players must enter a 128-world-unit approach zone in front of the gate; the original door opens instantly, once. Both must then enter the existing exit pocket simultaneously before the normal Map 2 loading transition. No text, animation, or new texture. Approach distance is exported for tuning.

Preserves opening loading wait, retry flow, dialogue, gate detection, floor extension, collision boundaries, and transition failure rearm. No map or camera edits.

Validation: source comparison and ZIP integrity verified. Godot runtime/compiler not available. Test gate visibility after victory, one player approaching, both approaching, both entering, and loading transition. Camera framing may require a separate adjustment if the gate is outside the viewport.
