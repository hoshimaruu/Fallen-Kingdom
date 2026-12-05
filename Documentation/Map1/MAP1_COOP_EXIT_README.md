# Map 1 Stage 3 cooperative exit

Apply AFTER the previously delivered Map1 Stage3 Retry Patch. Extract into the project root and replace the single GDScript file. Do not overwrite your current Map_1.tscn or dialogue JSON.

The actual Map_1.tscn in Fallen-Kingdom(6).rar contains the wooden gate in Assets/Node2D/Forest_Decors, atlas source 6 (Gate.png), cells (89..91,12..16). Its gate is opened at runtime after victory dialogue. The exit rectangle is derived from those cells; the small floor pocket is extended with existing floor tiles and enclosed with invisible side/back collision. The prompt shows the number of currently living controlled players inside. Both must be inside simultaneously; stepping back out removes readiness. No automatic scene change at victory. Existing retry code and destination are preserved. No changes to Map 2 or dialogue data.

Validation: inspected actual Map 1 scene and prior retry patch; confirmed gate tile IDs, transforms, and destination path; checked ZIP integrity and preservation of retry method. Godot executable unavailable: compile and runtime behavior not tested. The latest local scene may have diverged since the supplied RAR; if gate art cannot be resolved a warning and arena-side fallback are used.

Test: before boss clear the gate stays closed; win and finish or skip all three dialogue pages; gate opens and controls/HUD return. Walk one hero into gate, expect 1/2 and no transition. Leave, expect 0/2. Both living heroes enter, expect exactly one transition to Map 2. If one is dead wait for normal respawn. Lose and retry Stage 3, then win and test exit again. Check floor coverage and collision at gate.
