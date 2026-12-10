extends RefCounted
class_name PlayerSetupInput

const MAX_PLAYERS := 4

# The first two seats use the project's keyboard bindings. Extra seats use
# separate gamepads in encounters configured for three or four players.
const EXTRA_SEAT_BUTTONS := {
	"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN,
	"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
	"attack1": JOY_BUTTON_A, "attack2": JOY_BUTTON_X,
	"attack3": JOY_BUTTON_Y, "switch": JOY_BUTTON_RIGHT_SHOULDER,
}

const ACTIONS: Array[String] = [
	"up", "down", "left", "right",
	"attack1", "attack2", "attack3", "switch"
]


# Creates the pN_ actions if they do not exist yet (safe to call many times).
# Bind the keys for Player 1 and Player 2 in Project Settings > Input Map,
# including p1_switch and p2_switch.
static func setup_player(player_id: int) -> void:
	if player_id < 1 or player_id > MAX_PLAYERS:
		return

	var prefix := "p%d_" % player_id

	for action in ACTIONS:
		var action_name := prefix + action

		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if player_id >= 3 and InputMap.action_get_events(action_name).is_empty():
			var button := InputEventJoypadButton.new()
			button.device = player_id - 3
			button.button_index = EXTRA_SEAT_BUTTONS[action]
			InputMap.action_add_event(action_name, button)


static func setup_all() -> void:
	for player_id in range(1, MAX_PLAYERS + 1):
		setup_player(player_id)
