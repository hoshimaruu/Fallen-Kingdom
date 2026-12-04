# Fallen Kingdom — Cinematic HUD transition patch

## Base and scope

Base: `Fallen-Kingdom(5).rar`, supplied with the request. No earlier patch needs to be reapplied if the working tree matches this archive. Only the files below are included. Install over that base with Godot closed; back up local edits first. The project declares Godot 4.7 / GL Compatibility.

| Path | Change |
|---|---|
| `Assets/UI/GameplayHUD/Frames/Fallen_Kingdom_Royal_Border_1152x648.png` | New, original RGBA PNG copied without edits. |
| `Scenes/UI/GameplayHUD.tscn` | One independent full-rect RoyalScreenBorder TextureRect, nearest filtering, mouse ignore, drawn behind other HUD children. Existing nodes and textures unchanged. |
| `Scripts/UI/HUD/gameplay_hud.gd` | Map-local HUD transition state machine, Inspector properties, parallel cancellable tweens, viewport-relative rest positions, completion signal and gear interaction gate. Existing font, HP/skill/stage refresh and layout calculations retained. |
| `Scripts/Levels/Map_1/dialogue_stage.gd` | Await HUD exit before dialogue and HUD entrance before releasing control; retain hidden HUD through victory transition; wait for original respawn after defeat. Keep original boss target suppression until resume. |
| `Scripts/Levels/Map_2/recruitment_stage.gd` | Hold HUD at opening; await HUD exit/entrance around existing recruitment completion. Unlock still uses original session method and both completion reasons. |
| `Scripts/UI/healthbar.gd` | Only `_cutscene_active()` extended to respect HUD visibility phase; HP, damage, healing, binding and placement unchanged. |

No map scene, project settings, character switcher, attack script, lowerbox scene, dialogue content, menu, gameplay cooldown, health calculation, original asset, or shared battle room script is replaced.

## Implementation details

- One HUD per map already existed. Map 1 and 2 have dialogue; Map 3 does not in this archive. Map 3 and already-recruited Map 2 enter the HUD automatically when the map is current and Fade is clear, without imposing a new cutscene or input lock.
- Opening: controller holds HUD before its own ready/first physics frame. Existing lowerbox `completed` emits after its exit for both normal completion and SKIP. The controller awaits HUD entrance, then restores controls.
- Pre-boss: lock existing player/room physics, exit HUD, begin lowerbox, await completion, enter HUD, unlock. The original `dialogue_boss_room.gd` still calls `super._begin()` once after this coroutine returns; the boss is not yet spawned during pre-boss dialogue or HUD entrance.
- Victory: HUD exits before dialogue and stays held during the existing map-transition delay. If the inherited map load fails and clears its guard, the HUD and controls recover. Map 2's non-dialogue map transition uses its existing transition guard to hide the HUD, rather than adding a cutscene.
- Defeat: original project uses simultaneous knockout plus individual death animation/respawn timers; no dedicated retry controller. HUD stays hidden until the same players respawn or victory supersedes recovery. Existing General targeting is suspended by clearing its target groups and disabling its physics; restoration is deferred until after HUD entrance. No new health values, direct revives, boss resets or spawns. Existing General damage routines use `_all_targets()`; no combat code edited. No claim about dynamic engine behavior before testing.
- Overhead health bars remain visible while a visible HUD exits, then hide before dialogue; they remain hidden during the entrance until its final state. The existing validity/fade/death checks still apply, including no display in main menu or sandbox.
- Settings gear is disabled at the start of an exit and during entry; restored only after entry and any explicit cinematic hold ends. Existing pause toggle retained.
- `hud_transition_finished(hud_visible: bool)` emits for completed HUD transitions. The awaitable `show_gameplay_hud()` and `hide_gameplay_hud()` functions synchronize stage continuations. No animation resources are required: the requested alternative of reusable Tween animation is used. Older tween callbacks are guarded by a generation ID; new hold requests cancel outstanding show requests. Position is recalculated from the most recent viewport rest position plus a non-accumulating offset.
- Original border aspect ratio is preserved: exact edge alignment at 16:9. At other aspect ratios the texture is centered and fitted, so some edges may not touch the viewport; intentionally no stretching or cropping. Border center is transparent and it cannot intercept input.

### Inspector: GameplayHUD > Cinematic transitions

| Property | Default |
|---|---:|
| Enable HUD animations | true |
| HUD entrance duration | 0.45 s |
| HUD exit duration | 0.30 s |
| Border entrance scale | 1.08 |
| Bottom slide distance | 80 px at 1152 x 648 |
| Stage slide distance | 60 px at 1152 x 648 |

Entry is parallel: border 0.45s, bottom 0.40s, stage 0.35s, gear 0.30s, cubic ease-out. Exit is parallel at 0.30s cubic ease-in. Changing the main entrance duration proportionally scales the shorter durations. Turning animation off snaps endpoints but retains the same control/visibility sequencing.

## Executed static validation

- PASS: 368 unique explicit `res://` resource paths in the affected dependency tree resolve in the archive plus patch (case-sensitive file check; this is not resource import/parse validation).
- PASS: all three production scenes have exactly one existing GameplayHUD scene reference and one root instance; none modified.
- PASS: actual border is 1152x648 RGBA, transparent center; output PNG byte-identical to supplied image (SHA-256 `0c47a35ee63a63a00d5e0e322de5d0aa0e2568ad45f7810147a3dc964725a6c6`).
- PASS: 1152x648, 1280x720, 1920x1080 mathematical fit and centered pivot; slide distances scale with the same viewport reference. Rest positions are independent of preceding transitions.
- PASS: static call ordering in Map 1 and Map 2; lowerbox completion follows hide; original boss begin follows the awaited stage cutscene; defeat awaits respawn before HUD entrance and boss target restoration.
- PASS: unchanged original font creation/application and `_refresh` functions; overhead health bar script outside `_cutscene_active()` byte-equivalent as text. No new duplicate HUD or gameplay scene.

## Runtime validation — NOT RUN

No Godot executable available in the environment. Attempt to obtain an engine build failed (`curl: (6) Could not resolve host: github.com`). GDScript parsing in Godot, resource importing, gameplay playback and runtime screenshots cannot be certified. This ZIP is an implementation candidate, not an engine-verified release. The checks above are static only.

On the user's matching Godot 4.7 installation, from the project directory, run (replace `godot` with the executable path if necessary):

```powershell
godot --headless --path . --editor --import --quit
godot --headless --path . --quit-after 120 res://Scenes/Map_1/Map_1.tscn
```

The headless smoke test does not exercise dialogue clicks or visuals. Use actual gameplay for the remaining checks:

1. F5 from main menu, submit valid team name, observe Map 1 opening: no border, stage, panels, gear or overhead bars until dialogue completes/skips. Verify both players cannot move/attack during the intro and until the HUD entrance ends.
2. Complete dialogue normally, then repeat on a fresh run with SKIP. Verify border settles, both panels rise together, stage drops and gear fades, overhead bars return at entrance completion. Check all approved keys and HP/cooldown behavior.
3. Reach Room3: move both living players inside. Verify existing room entry triggers once, players cannot act, HUD exit finishes before lowerbox appears, boss spawns once after dialogue and HUD entry. Observe for overlap and one-frame UI flashes.
4. Defeat the boss: verify HUD exits before victory, stays hidden during transition delay and until Map 2 opening/resume. Test normal/skip. If both players are knocked out, verify HUD remains hidden until both original respawns finish, boss deals no damage during lock, then resumes same encounter with exactly one boss instance.
5. Map 2 opening: verify complete and skip each unlock party once. Verify switching remains locked until HUD entrance completes; profile changes and cooldowns still follow existing systems. Map 3: verify automatic entrance, no dialogue introduced. Test settings pause/resume and transitions.
6. At 1152x648, 1280x720 and 1920x1080, capture actual screenshots after opening, boss cutscene and cooldown. Repeat cutscenes and resize during transition; verify no accumulated offset, border pivot stays centered, gear cannot be clicked while animating, and UI doesn't appear on main menu.

Remaining limitation: in-engine results and screenshots are pending. No fabricated runtime screenshots or results included.
