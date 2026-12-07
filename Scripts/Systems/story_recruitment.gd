extends RefCounted
## Session-level recruitment and exclusive ownership survive map changes.
const RECRUITED_KEY := &"fallen_kingdom_map_2_recruited"
const P1_RECRUIT_KEY := &"fallen_kingdom_map_2_p1_recruit"

static func begin_new_game(session_root: Window) -> void:
	session_root.set_meta(RECRUITED_KEY, false)
	if session_root.has_meta(P1_RECRUIT_KEY):
		session_root.remove_meta(P1_RECRUIT_KEY)

static func switching_unlocked(session_root: Window) -> bool:
	return bool(session_root.get_meta(RECRUITED_KEY, false)) and String(session_root.get_meta(P1_RECRUIT_KEY, "")) in ["mage", "healer"]

static func is_character_unlocked(session_root: Window, character_id: String) -> bool:
	match character_id:
		"knight", "archer":
			return true
		"mage", "healer":
			return switching_unlocked(session_root)
		_:
			return false

static func confirm_map_2_selection(session_root: Window, p1_recruit: String) -> bool:
	if p1_recruit not in ["mage", "healer"]:
		return false
	if switching_unlocked(session_root):
		return String(session_root.get_meta(P1_RECRUIT_KEY, "")) == p1_recruit
	session_root.set_meta(P1_RECRUIT_KEY, p1_recruit)
	session_root.set_meta(RECRUITED_KEY, true)
	return true

static func owner_of(session_root: Window, character_id: String) -> int:
	match character_id:
		"knight":
			return 1
		"archer":
			return 2
		"mage", "healer":
			if switching_unlocked(session_root):
				return 1 if character_id == String(session_root.get_meta(P1_RECRUIT_KEY)) else 2
	return 0
