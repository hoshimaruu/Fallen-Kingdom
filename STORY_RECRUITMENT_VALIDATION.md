# Validation — Story Recruitment

## Verified through static inspection and Python checks

- Exact Map 1 comparison: removing the single story_map assignment restores the previously delivered dialogue-patched scene byte-for-byte.
- Exact Map 2 and Map 3 comparisons: removing only the documented story nodes/properties/resource paths restores both archived scenes byte-for-byte. No tile data, spawn, camera, collision, room or progression properties changed.
- All 182 distinct literal `res://` references in changed scripts/scenes exist in the supplied archive, prerequisite patch, or this patch.
- Each map contains exactly two initial character instances: Knight under Player1 and Archer under Player2. Mage and Healer are PackedScene resources, not instantiated characters.
- Switch function guard precedes instantiate; candidate filter rejects unavailable classes and retains existing occupied-class exclusion. The actual instance replacement, ownership, health transfer and cleanup blocks are byte-identical to original.
- 288 Python policy-model cases cover three maps, recruited/not recruited, cutscene active/inactive, every distinct pair of four classes, and both input owners. This is a logic model, not GDScript execution.
- Map 2 controller locks player and room physics before first tick; all three Map 2 rooms have `start_on_ready = false`. Camera, environment and dialogue continue processing. Both completed and skipped results use the same unlock and restoration path. Invalid dialogue data logs an error and restores movement but leaves recruitment locked.
- Map 2 JSON has four supplied speakers and their matching lowerboxes; exact dialogue punctuation retained. Added em-dash glyph only; previous Map 1 dialogue data and UI animation resources not replaced.
- Root metadata persists across ordinary scene changes; map role 1 resets on new Map 1 entry. Existing project has no dedicated stage-reload retry system.
- Existing R/M actions confirmed in archived project.godot; no InputMap edits.

## Runtime verification: NOT PERFORMED

Godot is unavailable in the execution environment. GDScript compilation, actual input, UI rendering, and gameplay timing have not been engine-tested. The following tests must be completed in the editor before merging to production:

| Scenario | Expected result |
|---|---|
| Start via team-name popup | Map 1 opens with Knight and Archer; opening dialogue still plays. |
| R/M throughout Map 1, including during Kharon fight and after respawn | No switch; no locked characters in players group; no switching hint. |
| Complete Kharon victory dialogue | Map 2 starts; recruitment still false. |
| Map 2 opening | Aurelian, Elarith, Vaelis, Sera in order; movement/attacks/skills and R/M blocked; no room starts. |
| Advance and finish opening | Both classes unlock, controls restored, R/M hint appears. |
| Start fresh run and skip Map 2 opening | Identical unlock and control restoration; no duplicated character nodes. |
| Hold R/M through completion | No switch until the key is released and pressed again. |
| Press R and M repeatedly after recruitment | Original next-free-class cycling, same ownership, two live character instances, health percentage and cooldown preserved. |
| Try switching while a player is dead | No switch until original respawn; recruitment stays unlocked. |
| Clear Map 2 and enter Map 3 | R/M work without another recruitment cutscene; hint visible. |
| Restart a new game from menu | Map 1 locks again. |
| Direct F6 on Map 3 in a fresh game process | Locked: no recruitment yet; test unlocked behavior via Map 2 progression. |
| Reload Map 2 after recruitment in same SceneTree | No duplicate recruitment; remains unlocked. |

No fabricated runtime passes. Static checks use the archived project and previous patch, not the user's unuploaded local changes.
