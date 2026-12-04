extends RefCounted
## The Input Map is the source of truth; no keyboard labels are baked into art.
static func for_action(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "-"
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			if code == 0:
				code = event.key_label
			match code:
				KEY_COMMA: return ","
				KEY_PERIOD: return "."
				KEY_SLASH: return "/"
				KEY_UP: return "Up"
				KEY_DOWN: return "Down"
				KEY_LEFT: return "Left"
				KEY_RIGHT: return "Right"
				0: continue
				_: return OS.get_keycode_string(code)
	return "-"
