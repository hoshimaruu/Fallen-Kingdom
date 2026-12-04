extends RefCounted
## Session-level recruitment. The SceneTree root is also used by the existing
## team-name helper. No autoload, save file, or leaderboard changes are needed.
const RECRUITED_KEY := &"fallen_kingdom_map_2_recruited"

static func begin_new_game(session_root: Window) -> void:
	session_root.set_meta(RECRUITED_KEY, false)

static func switching_unlocked(session_root: Window) -> bool:
	return bool(session_root.get_meta(RECRUITED_KEY, false))

static func is_character_unlocked(session_root: Window, character_id: String) -> bool:
	match character_id:
		"knight", "archer":
			return true
		"mage", "healer":
			return switching_unlocked(session_root)
		_:
			return false

static func unlock_map_2_characters(session_root: Window) -> void:
	# Idempotent: both characters and the switch permission unlock together.
	session_root.set_meta(RECRUITED_KEY, true)
