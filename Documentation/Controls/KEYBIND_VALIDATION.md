# Validation report

## Static verification (performed)

- All 16 existing player action names and physical keycodes checked against the approved scheme. All 16 keys are distinct; J/K/L are no longer bound to gameplay actions. Only the three P1 attack event blocks changed.
- Player 2 comma/period/slash are existing correct physical keycodes 44, 46, 47. Arrow and movement keys and R/M were already correct.
- All four character scripts build action names from their current `player_id`. No gameplay hardcoded keyboard checks found. Main menu Escape/Enter/Space and editor plugin shortcuts are intentionally unchanged.
- Actual skill calls: Knight sword/slash/block; Archer arrow/heavy arrow/dash; Mage fireball/ice/summon familiar; Healer targeted AoE/heal/summon Paladin. No fourth player Mage attack action exists in this archive. The guide does not invent one.
- New guide reads existing cooldowns: Archer `cooldowns` (`dash` for slot 3); Mage `attack_cooldowns`; Healer `paladin_cooldown_remaining` for slot 3. Knight has no numeric cooldown dictionary. No gameplay state written by guide.
- Key labels derived from InputMap, including punctuation; slash glyph added to existing pixel font and atlas capacity verified.
- Scene diffs checked: each production map only adds an external resource and a SkillKeyHint instance. No map geometry, collision, battle, player, switching or recruitment properties changed.
- Resource paths in patch verified against archive and new files. No original skill icons or images modified.
- Existing `story_map` gates remain unchanged: Map 1 cannot switch; Map 2 recruitment opens the gate; Map 3 reads persistent unlock state. The switch prompt retains its availability check. HUD fallback checks active, controlled, living players and hides during visible dialogue, pause and fade. It never accepts mouse or keyboard input.

## Runtime status

Godot executable is not available in the working environment. GDScript compilation, in-engine UI layout, and actual keyboard/combat behavior have not been verified. Static inspection is not equivalent to a runtime pass. No test of hardware keyboard rollover/ghosting was possible.

## In-engine acceptance checklist

1. Open project and check Output for parsing errors; inspect Project Settings > Input Map for all 16 actions.
2. Launch Map 1, finish or skip opening dialogue; verify P1 F/G/H, P2 comma/period/slash, both movement sets, and no J/K/L actions. Verify R/M do not switch and no switch hint is shown. Test simultaneous key combinations on the physical keyboard.
3. Check guide labels, punctuation, native keycaps, and read-only cooldown values. Check layout at the target game resolution and a smaller window.
4. Finish Map 1; enter Map 2 and test dialogue completion and skip on separate runs. Verify no switching during recruitment, and R/M plus hint after recruitment. Switch through the available classes and check slot names, keys, and cooldowns. Check Mage has exactly three slots.
5. Continue to Map 3 and verify recruitment state persists; do not use a fresh direct F6 Map 3 session as proof of normal progression.
6. Test dialogue, transition, death/respawn and team-name entry; existing input guards should remain in effect. The guide itself is display-only. No new pause or input-management system has been added.

## Limitations

The supplied archive lacks the approved skill-icon HUD, blank keycap textures, and pause/settings/tutorial UI described in the request. The fallback guide is intentionally not a reproduction of an unavailable design. Assign actual assets when available or merge the Input Map helper into your own approved HUD. The existing project pixel-grid font is used instead of an unavailable Minecraft font resource.
