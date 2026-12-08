extends RefCounted
## Session-level recruitment and exclusive ownership survive map changes.
const MAGE_REVEALED_KEY := &"fallen_kingdom_tomyris_revealed"
const RECRUITED_KEY := &"fallen_kingdom_map_2_recruited"
const P1_RECRUIT_KEY := &"fallen_kingdom_map_2_p1_recruit"

# Debug scene runs (F6) start a fresh SceneTree and cannot read the previous
# run's Window metadata. Cache only a real, confirmed Map 2 choice for tests.
# Normal story progression never reads this file.
const DEBUG_RECRUITMENT_PATH := "user://map3_recruitment_debug.cfg"

static func begin_new_game(session_root: Window) -> void:
	session_root.set_meta(RECRUITED_KEY, false)
	if session_root.has_meta(MAGE_REVEALED_KEY):
		session_root.remove_meta(MAGE_REVEALED_KEY)
	if session_root.has_meta(P1_RECRUIT_KEY):
		session_root.remove_meta(P1_RECRUIT_KEY)

static func switching_unlocked(session_root: Window) -> bool:
	return bool(session_root.get_meta(RECRUITED_KEY, false)) and String(session_root.get_meta(P1_RECRUIT_KEY, "")) in ["mage", "healer"]

static func is_character_unlocked(session_root: Window, character_id: String) -> bool:
	if character_id == "mage" and mage_revealed(session_root):
		return false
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
		var same_choice := String(session_root.get_meta(P1_RECRUIT_KEY, "")) == p1_recruit
		if same_choice:
			_save_debug_selection(p1_recruit)
		return same_choice
	session_root.set_meta(P1_RECRUIT_KEY, p1_recruit)
	session_root.set_meta(RECRUITED_KEY, true)
	_save_debug_selection(p1_recruit)
	return true

static func owner_of(session_root: Window, character_id: String) -> int:
	if character_id == "mage" and mage_revealed(session_root):
		return 0
	match character_id:
		"knight":
			return 1
		"archer":
			return 2
		"mage", "healer":
			if switching_unlocked(session_root):
				return 1 if character_id == String(session_root.get_meta(P1_RECRUIT_KEY)) else 2
	return 0


static func _save_debug_selection(p1_recruit: String) -> void:
	if not OS.is_debug_build():
		return
	var config := ConfigFile.new()
	config.set_value("recruitment", "p1_recruit", p1_recruit)
	var result := config.save(DEBUG_RECRUITMENT_PATH)
	if result != OK:
		push_warning("[RECRUITMENT] Could not cache debug selection: %d" % result)


# Called only by the Map 3 opening controller during a direct debug run.
# Never overwrite a valid confirmed choice. A manual test assignment is
# not saved as a confirmed Map 2 choice.
static func restore_direct_map3_test_selection(session_root: Window, test_choice: String = "") -> bool:
	if switching_unlocked(session_root):
		return true
	if not OS.is_debug_build():
		return false
	var p1_recruit := test_choice
	if p1_recruit.is_empty():
		var config := ConfigFile.new()
		if config.load(DEBUG_RECRUITMENT_PATH) != OK:
			return false
		p1_recruit = String(config.get_value("recruitment", "p1_recruit", ""))
	if p1_recruit not in ["mage", "healer"]:
		return false
	session_root.set_meta(P1_RECRUIT_KEY, p1_recruit)
	session_root.set_meta(RECRUITED_KEY, true)
	print("[MAP 3 SWITCH] Debug direct-run assignment: P1 Knight + %s" % p1_recruit)
	return true

static func mage_revealed(session_root: Window) -> bool:
	return bool(session_root.get_meta(MAGE_REVEALED_KEY, false))

static func reveal_mage(session_root: Window) -> void:
	session_root.set_meta(MAGE_REVEALED_KEY, true)
