extends RefCounted
## One shared local-coop team name for the lifetime of the running SceneTree.
## No autoload registration, disk writes, scores, or duplicate leaderboard.
const TEAM_NAME_KEY := &"fallen_kingdom_team_name"

static func get_team_name(session_root: Window) -> String:
	return str(session_root.get_meta(TEAM_NAME_KEY, ""))

static func set_team_name(session_root: Window, value: String) -> void:
	if value.is_empty():
		if session_root.has_meta(TEAM_NAME_KEY):
			session_root.remove_meta(TEAM_NAME_KEY)
	else:
		session_root.set_meta(TEAM_NAME_KEY, value)
