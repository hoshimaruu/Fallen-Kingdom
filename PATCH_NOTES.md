# Fallen Kingdom — Release Debug Fix Patch

Baseline: Fallen-Kingdom(20261210-142640).rar
Install: close Godot; extract into the existing project root; replace matching files. Reopen and re-export Windows. Only changed project files are included.

## Window resizing
The archive had no [display] section. Added 1152 x 648 logical viewport, viewport stretch, and keep aspect. The whole game scales uniformly, including world, HUD, royal border and dialogue. Existing UI anchors/camera logic are unchanged. Non-16:9 windows use black letterbox/pillarbox areas deliberately, instead of extending the world camera or distorting sprites. No changes to authored maps or camera zoom. Existing debug room outlines are not modified.

## Boss entrances
Map 1 wave spawning already uses RoomEncounter.SpawnWarning. The Sanctis and Avarion custom encounter controllers bypassed it. Exposed a reusable play_boss_spawn_warning() on RoomEncounter, using the same shrinking warning ring and the room's configured telegraph_time/color. Map 2 and Map 3 Room3 both specify 1.0 seconds. The ring is drawn above the floor, then the boss fades in over 0.3 seconds. Intro camera is locked before the warning so it is visible. Initial intros and retries keep players locked and boss AI/collision inactive until the original activation path. Tomyris's first transformation and curse release are untouched; Queen retries reveal after the loading screen, using the same warning and fade. No combat balance changes.

## Leaderboard persistence
The previous reader returned an empty dictionary and save_report aborted on blank/malformed JSON. Missing or blank files now initialize as an empty valid schema. Malformed data is backed up to a unique leaderboard-specific .corrupt-*.bak before recovery on next save. Valid rows in a partially malformed entries array are salvaged. Unsupported newer schema is preserved and automatic writes refuse it. Explicit confirmed clear replaces the database with {"schema_version":1,"entries":[]} even if the old file is malformed. Existing valid runs remain on normal saves; run IDs and sorting are unchanged.
Writes use a flushed temporary file, then rename; fallback protects an old file in .previous and rolls back if replacement fails. An interrupted replacement can be read from .previous when the primary is missing. File I/O errors are logged. A failed final save is retried when the actual FinalResults screen opens. Preview and debug saves remain enabled. Manual debug shortcut is limited to map scenes so it cannot repopulate a cleared board from the menu. Current export preset already includes *.json; unchanged.

## Clear All Records
New button on the lower-left of existing Leaderboard.tscn; themed confirmation overlay using existing pixel font and frame. Cancel/ESC dismisses; confirm clears all sources regardless of selected filter and refreshes immediately. Disabled if no records exist. Error leaves confirmation visible and does not claim success. Only the leaderboard database is reset, not settings or other saves. Historical malformed-file recovery backups are not erased by clear. No button audio assets were assigned in the existing main menu scene; this patch does not introduce new sounds.

## Verification
Static: inspected the exact archive; verified all changed resource paths against archive listing, all leaderboard script node references against the edited scene, required spawn call sites, display configuration and ZIP integrity. No Godot executable is available in this environment: script parsing, actual resizing, in-game animation, Windows file replacement and exported runtime saving are not executed or confirmed.
Test: resize/maximize in Map 1/2/3, enter both Stage 3 bosses and retry, Queen retry, complete a game in a release EXE, check user://leaderboards.json, clear via UI, confirm zero rows, run a new debug or campaign and verify new entry. Also test missing/empty/malformed files using a disposable copy.
