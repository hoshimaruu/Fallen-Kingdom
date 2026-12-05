# Fallen Kingdom — Home to Map 1 loading extension

Requires the earlier Fallen_Kingdom_Map_Loading_Implementation_Patch.zip and Map 1 Gate No Text patch (plus the Stage 3 retry assets/scripts). Extract this add-on after those patches into the project root. Back up any newer local edits in the two scripts before replacing them.

Changes:
- Scenes/UI/fade.gd: the existing team-name confirmation call to change_scene_with_fade routes Main_menu -> Map_1 to the existing threaded loader. Keeps the previous Map_1 -> Map_2 and Map_2 -> Map_3 paths. Rejects duplicate starts while loading.
- Scripts/Levels/Map_1/dialogue_stage.gd: the opening waits for the persistent Fade loading completion signal before beginning. Based on the latest no-text gate patch; all remaining functions unchanged, including defeat/retry and two-player gate.

No additional assets, menu changes, project.godot changes, or artificial delays. The team-name popup remains unchanged; loading starts only after the existing valid name submission. The existing Fade loader handles retries and returns to menu on user request if loading fails.

Static validation: compared both scripts against the earlier patch sources, verified the intended call path from UI/main_menu.gd and scene paths in the uploaded project, checked loading completion ordering and unchanged Map 1 combat/gate logic. No Godot executable available; compilation and runtime not verified.

Runtime checklist: open menu (no loading), click Play (popup only), submit invalid name (no loading), submit valid name (loading overlay, original idle), confirm opening dialogue starts after overlay exits, complete/skip dialogue and verify HUD/controls; verify map-to-map transitions, retry and return to menu remain unchanged.
