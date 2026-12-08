# Character switching effect

Successful character swaps play one 0.8-second gold/violet pixel burst. The visual follows the replacement character, inherits scene pause, and cleans itself up on completion, death, scene exit, or another swap by the same player. Each player has an independent effect. Failed or story-locked switches do not play it. Switching remains immediate; no control lock, invulnerability, health, cooldown, or recruitment changes.

CharacterSwitcher exposes enable, duration, width, and feet offset under Switch visuals. Defaults: 0.8 seconds, 100 world units wide, feet offset (0, 8). Nearest filtering is used.

The provided PNG could not be downloaded because of DNS failure. Until it is installed, the effect draws a transparent, eight-pose pixel burst using native Godot rectangles. To use the supplied art, save the transparent 4-column, 2-row sheet at `Assets/VFX/CharacterSwitch/character_switch.png`. After Godot imports it, the effect automatically selects that texture. It plays all eight frames once, row-major, at 10 FPS with the default duration. This is a visual overlay; the actual swap is immediate, not delayed until frame 5.

Validation: source integration inspected; engine compilation and visual playback remain unverified. In Godot, test Map 1 R/M locked, Map 2 recruitment complete/skip, both players switching simultaneously, rapid repeats, pause, death, and Map 3 progression. Confirm HP/class cooldown snapshots remain unchanged. Tune width/feet offset against each character and verify the supplied PNG's alpha and grid alignment when available.
