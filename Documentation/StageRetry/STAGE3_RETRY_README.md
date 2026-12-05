# Fallen Kingdom — Map 1 Stage 3 retry patch

Base: `Fallen-Kingdom(6).rar`. Extract at project root (the folder containing `project.godot`) after stopping Godot. Overwrite the four modified scripts; retain all other project files.

## Behavior
- Room3 is the existing General/Kharon encounter (`general.tscn`). Rooms 1 and 2 are not reset.
- One player dying retains the original death animation and 3-second respawn delay (or the configured delay). A wipe means both active player nodes have `dead == true` while the Stage 3 boss is still alive. Ability cooldowns do not constitute defeat.
- Once a wipe is latched, both automatic respawns are held; the old encounter cannot clear or trigger Map 2 even if a lingering attack kills the boss. Existing boss targeting/action state is stopped, and outstanding Knight/Archer attack projectiles are removed.
- Existing `stage_3_lose` dialogue plays, including its standard lowerbox and skip behavior. Both endings open the centered retry modal; clicking outside does not dismiss it.
- Restart rebuilds Room3's encounter, uses the original player respawn methods, preserves max HP and existing character instances, positions both players inside the arena, and restores the existing HUD transition before starting the original boss wave. Kharon is newly instantiated at full HP. Original boss warning dialogue is not replayed on retries.
- If Kharon dies before the second knockout, the original victory flow wins. If the wipe is already latched, defeat wins. No scene reload or new global manager.

## Files
Modified:
- `Scripts/Levels/Map_1/dialogue_stage.gd`
- `Scripts/Levels/Map_1/dialogue_boss_room.gd`
- `Scripts/Players/knight.gd`
- `Scripts/Players/archer.gd`

Added:
- `Scenes/UI/StageRetryPopup.tscn`
- `Scripts/UI/stage_retry_popup.gd`
- `Assets/UI/StageRetry/popup_panel_blank.png` (reused approved blank team-name popup texture)

The popup scene is instantiated by the Map 1 stage controller. The button is a native Godot Button with a matching gold/purple theme, not baked text. No changes to map scene files, camera, dialogue data, HUD, shared BattleRoom or RoomEncounter, boss scripts, or project.godot.

## Validation status
Static inspection: checked original Map 1 room wiring and boss scene, both death/respawn implementations, dialogue cutscene data, HUD transition methods, explicit scene/script/texture resource paths, PNG integrity, and flow guards. Patch ZIP integrity checked. No Godot executable was available; GDScript compilation and gameplay runtime behavior have NOT been verified.

## Runtime checklist
1. Enter Map 1, clear stages 1 and 2, and enter Stage 3 normally.
2. Let only one player die: verify their normal respawn while the other continues.
3. Let both die before the first respawns: verify no automatic respawn, boss stops attacking, HUD exits, Kharon lose dialogue plays exactly once.
4. Complete dialogue normally. Verify modal appears, and waiting longer than 3 seconds does not revive anyone. Repeat with SKIP.
5. Click Restart Stage 3: verify both players return with full current max HP, Archer cooldowns reset as in its original respawn, one fresh Kharon appears at full HP, HUD returns, stage indicator remains 3/3, gates 1/2 remain cleared.
6. Repeat defeat/retry multiple times, including rapid restart clicks. Verify no duplicate enemies, stale timers, accidental Map 2 progression, or duplicate modal.
7. Kill Kharon after a retry: verify win dialogue and normal Map 2 progression.
8. Check a near-simultaneous wipe and boss death, and confirm the latched result policy described above.
9. Confirm normal respawn outside the Map 1 boss encounter remains unchanged.
