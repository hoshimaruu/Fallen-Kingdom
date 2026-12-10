# Fallen Kingdom — Scoring Backend (Phases 1–3)

Baseline: Fallen-Kingdom(20261210-110942).rar. Extract this patch at the project root and replace matching files. Close Godot before replacing project.godot. No scenes, art, UI, or installers are included.

## Debugging
Run from main menu for a complete session. Press Ctrl+Shift+P in the running game to print the current snapshot to Godot Output. Reports also appear at room clears, boss victories, team wipes and final completion. Direct scene tests start an incomplete test run; they do not simulate earlier maps. Scores before completion are provisional. The ending card stays unchanged.

## Backend
- `GameStats` Autoload stores the current session in memory; new game resets it. Human player ID owns all metrics even when a class switches. Player-spawned attack sources retain their owner ID and run ID. 
- Tracks actual enemy HP lost, player HP lost, effective healing, damage blocked/dodged, accepted skill starts, successful damage hits, enemy eliminations, player deaths, room clears, final boss defeats, wipes, boss retries and active gameplay time.
- Unique map/room and boss keys prevent repeated progression awards. The final Map 3 room is awarded at the existing epilogue completion hook. Last Stand does not award a boss defeat early.
- Timing uses the current gameplay HUD/control state; the clock stops at final Tomyris victory. It excludes normal HUD-locked cutscenes/loading/paused time and both-players-dead periods. Actual timing must be checked in-game.
- `GameStats.snapshot()` supplies a dictionary for a future result screen.
- No persistence to disk or leaderboard.

## Provisional formula
Stage completion 2500 (9 unique rooms), bosses 2000 (500 each), survival 2000, efficiency 1500, support/teamwork 1000, active time 1000. Non-boss categories are scaled by room progress. Survival loses 3.5 percentage points per death and 12 per wipe; efficiency is 1 - received HP / dealt HP, clamped to 0–1. Teamwork blends survival and the greater of efficiency or normalized effective healing plus damage blocked (450 HP target). Time awards full credit at <=30 active minutes and falls linearly to zero at 90 minutes. These thresholds are initial balance choices, not playtested. Damage and support metrics accumulate across retries, so farming resistance beyond unique progression awards is not yet verified. Skills count accepted starts, including casts interrupted later.
Ranks: S >=9500, A >=8500, B >=7000, C >=5500, otherwise D. Titles awarded for category leaders (ties allowed; zero contribution excluded), zero deaths with at least one accepted skill, and complete no-wipe team run.

## Verify in Godot
1. Start a new named run; Ctrl+Shift+P should show zero progression.
2. Damage enemies, take damage, heal damaged allies, use shield and dodge; inspect P1/P2 stats. Switch classes and verify attribution survives. Check delayed projectiles, burn, and summoned Paladin.
3. Clear rooms across all maps and defeat each boss. Confirm unique IDs and no stage credit on retries.
4. Die together, retry, and confirm one wipe and one retry. Confirm deaths and previous contribution persist.
5. Pause and play dialogues; check elapsed time does not accumulate during blocked gameplay.
6. Defeat Tomyris and finish epilogue. Verify 9 rooms, 4 bosses, FINAL report; ending remains unchanged.
7. Return to menu and start another run; stats reset.

## Validation
Source archive read, hook names and new resource paths checked, Python equivalents of scoring arithmetic tested, ZIP CRC checked. Godot executable/GDScript parser unavailable in this runtime: engine parsing, integration behavior, and balance are unverified.
