extends CanvasLayer
## Results presentation; standalone previews save tagged mock data only.
const LeaderboardStore = preload("res://Scripts/Systems/Scoring/leaderboard_store.gd")
const ScoreCalculator = preload("res://Scripts/Systems/Scoring/score_calculator.gd")
const RankCalculator = preload("res://Scripts/Systems/Scoring/rank_calculator.gd")
const PixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
const Recruitment = preload("res://Scripts/Systems/story_recruitment.gd")
const ButtonFrame = preload("res://Assets/UI/Results/plaque_frame.png")
const MAIN_MENU := "res://Scenes/UI/Main_menu.tscn"
const DESIGN_SIZE := Vector2(1152.0, 648.0)
const NAMES := {"knight":"Aurelian", "archer":"Vaelis", "mage":"Elarith", "healer":"Sera"}
const PORTRAITS := {
	"knight": preload("res://Assets/UI/Dialogue/Portraits/knight_portrait.png"),
	"archer": preload("res://Assets/UI/Dialogue/Portraits/archer_portrait.png"),
	"mage": preload("res://Assets/UI/Dialogue/Portraits/mage_portrait.png"),
	"healer": preload("res://Assets/UI/Dialogue/Portraits/healer_portrait.png")
}
const STAT_NODES := {
	"DamageDealt":"damage_dealt", "DamageReceived":"damage_received",
	"Kills":"enemies_eliminated", "Healing":"effective_healing",
	"Blocks":"damage_blocked", "Skills":"skills_used", "Deaths":"deaths"
}

@export var animate_entrance: bool = true
@onready var screen: Control = $Screen
@onready var design: Control = $Screen/Design
@onready var center: Control = $Screen/Design/Center
@onready var rank_group: Control = $Screen/Design/Center/RankGroup
@onready var p1: Control = $Screen/Design/Player1
@onready var p2: Control = $Screen/Design/Player2
@onready var summary: Control = $Screen/Design/TeamStats
@onready var back_button: Button = $Screen/Design/ReturnButton
var report: Dictionary = {}
var _leaving: bool = false
var _preview: bool = false
var _max_score: int = 10000

func _ready() -> void:
	# The encounter finalizes the run before instancing this scene.
	# F6 preview is local mock data; it never calls finish_run or changes stats.
	report = GameStats.snapshot()
	_preview = get_parent() == get_tree().root
	if _preview:
		report = _preview_report()
		LeaderboardStore.save_report(report, LeaderboardStore.new_id(), "preview", LeaderboardStore.historical_parties(get_tree().root, true))
	elif GameStats.completed:
		GameStats.ensure_final_saved()
	var theme_resource := Theme.new()
	theme_resource.default_font = PixelFont.create_font()
	theme_resource.default_font_size = 16
	design.theme = theme_resource
	_setup_button()
	get_viewport().size_changed.connect(_fit)
	_fit()
	_fill()
	if _preview:
		_text(design, "Brand", "FALLEN KINGDOM - UI PREVIEW")
	if animate_entrance:
		await _reveal()
	else:
		_set_counter(float(report.get("total", 0)))
	back_button.disabled = false
	back_button.grab_focus()

func _fit() -> void:
	var area: Vector2 = screen.get_viewport_rect().size
	var scale_factor: float = minf(area.x / DESIGN_SIZE.x, area.y / DESIGN_SIZE.y)
	if scale_factor <= 0.0:
		return
	design.scale = Vector2.ONE * scale_factor
	design.position = (area - DESIGN_SIZE * scale_factor) * 0.5

func _text(parent: Node, path: String, value: String) -> void:
	var target := parent.get_node(path) as Label
	target.text = value

func _number(value: int) -> String:
	var text := str(value)
	for at in range(text.length() - 3, 0, -3):
		text = text.insert(at, ",")
	return text

func _time(seconds: float) -> String:
	var whole: int = maxi(0, floori(seconds))
	return "%02d:%02d:%02d" % [floori(whole / 3600.0), floori(whole / 60.0) % 60, whole % 60]

func _historical_party(id: int) -> Array[String]:
	var party: Array[String] = ["knight" if id == 1 else "archer"]
	# Recruitment.owner_of deliberately returns 0 for Mage after the reveal.
	# Read the saved original selection instead, without changing ownership.
	var choice: String = "mage" if _preview else String(get_tree().root.get_meta(Recruitment.P1_RECRUIT_KEY, ""))
	if choice in ["mage", "healer"]:
		var other: String = "healer" if choice == "mage" else "mage"
		party.append(choice if id == 1 else other)
	return party

func _fill() -> void:
	var name_value := String(report.get("team_name", ""))
	_text(center, "TeamName", name_value if not name_value.is_empty() else "Unnamed Team")
	_max_score = int(report.get("max_score", 10000))
	_text(rank_group, "Rank", String(report.get("rank", "D")))
	_text(rank_group, "RankTitle", String(report.get("title", "")))
	var team_title := String(report.get("team_title", ""))
	_text(center, "TeamTitle", team_title)
	_text(center, "Stages", "%d / 9" % int(report.get("stages", 0)))
	_text(center, "Bosses", "%d / 4" % int(report.get("bosses", 0)))
	_text(center, "Time", _time(float(report.get("active_seconds", 0.0))))
	var team: Dictionary = report.get("team", {})
	_text(summary, "Deaths", _number(int(team.get("deaths", 0))))
	_text(summary, "Wipes", _number(int(report.get("team_wipes", 0))))
	_text(summary, "Retries", _number(int(report.get("boss_retries", 0))))
	_fill_player(p1, 1)
	_fill_player(p2, 2)

func _fill_player(panel: Control, id: int) -> void:
	var party := _historical_party(id)
	for index in range(2):
		var portrait := panel.get_node("Portrait%d" % index) as TextureRect
		if index < party.size():
			var class_id: String = party[index]
			portrait.texture = PORTRAITS[class_id]
			_text(panel, "Class%d" % index, NAMES[class_id])
		else:
			portrait.texture = null
			_text(panel, "Class%d" % index, "No recruit")
	var players: Dictionary = report.get("players", {})
	var stats: Dictionary = players.get(id, {})
	for label_name in STAT_NODES:
		_text(panel, label_name, _number(int(stats.get(STAT_NODES[label_name], 0))))
	var titles_by_player: Dictionary = report.get("player_titles", {})
	var titles: Array = titles_by_player.get(id, [])
	var main_title: String = String(titles[0]) if not titles.is_empty() else "No title earned"
	# Favor the damage or support title when several were awarded. All titles
	# remain visible in the tooltip, not just the selected display title.
	for preferred in ["The Lifekeeper", "The Unbreakable", "The Destroyer", "The Executioner", "The Relentless", "The Untouched"]:
		if preferred in titles:
			main_title = preferred
			break
	_text(panel, "Title", main_title)
	_text(panel, "ExtraTitles", "%d more titles" % (titles.size() - 1) if titles.size() > 1 else "")
	var title_label := panel.get_node("Title") as Label
	var extra_label := panel.get_node("ExtraTitles") as Label
	var all_titles := PackedStringArray()
	for award in titles:
		all_titles.append(String(award))
	for target in [title_label, extra_label]:
		target.mouse_filter = Control.MOUSE_FILTER_STOP
		target.tooltip_text = "\n".join(all_titles)

func _set_counter(value: float) -> void:
	_text(center, "Score", "%s / %s" % [_number(roundi(value)), _number(_max_score)])

func _reveal() -> void:
	var hidden: Array[CanvasItem] = [
		design.get_node("RoyalFrame"), design.get_node("Brand"), design.get_node("Subtitle"),
		center, rank_group, p1, p2, summary, back_button
	]
	for item in hidden:
		item.modulate.a = 0.0
	var heading := design.get_node("Heading") as Label
	heading.modulate.a = 0.0
	_set_counter(0.0)
	var intro := create_tween()
	intro.tween_property(heading, "modulate:a", 1.0, 0.8)
	intro.tween_interval(1.0)
	intro.tween_property(design.get_node("RoyalFrame"), "modulate:a", 1.0, 0.45)
	for item in [design.get_node("Brand"), design.get_node("Subtitle"), center]:
		intro.parallel().tween_property(item, "modulate:a", 1.0, 0.45)
	# Rank stays hidden until the counter finishes.
	intro.tween_method(_set_counter, 0.0, float(report.get("total", 0)), 1.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	intro.tween_property(rank_group, "modulate:a", 1.0, 0.35)
	for panel in [p1, p2]:
		panel.position.y += 12.0
	intro.tween_property(p1, "modulate:a", 1.0, 0.4)
	intro.parallel().tween_property(p2, "modulate:a", 1.0, 0.4)
	intro.parallel().tween_property(p1, "position:y", p1.position.y - 12.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	intro.parallel().tween_property(p2, "position:y", p2.position.y - 12.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	intro.tween_property(summary, "modulate:a", 1.0, 0.3)
	intro.tween_property(back_button, "modulate:a", 1.0, 0.3)
	await intro.finished
	_set_counter(float(report.get("total", 0)))

func _button_style(tint: Color) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = ButtonFrame
	style.modulate_color = tint
	style.set_texture_margin(SIDE_LEFT, 15.0)
	style.set_texture_margin(SIDE_RIGHT, 15.0)
	style.set_texture_margin(SIDE_TOP, 12.0)
	style.set_texture_margin(SIDE_BOTTOM, 12.0)
	return style

func _setup_button() -> void:
	back_button.add_theme_stylebox_override("normal", _button_style(Color.WHITE))
	back_button.add_theme_stylebox_override("hover", _button_style(Color(1.25, 1.18, 1.06)))
	back_button.add_theme_stylebox_override("pressed", _button_style(Color(0.82, 0.78, 0.72)))
	back_button.add_theme_stylebox_override("disabled", _button_style(Color(0.65, 0.65, 0.65)))
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.set_border_width_all(1)
	focus.border_color = Color("#d9bd80")
	back_button.add_theme_stylebox_override("focus", focus)
	for property in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		back_button.add_theme_color_override(property, Color("#dcc18a"))
	back_button.add_theme_color_override("font_disabled_color", Color("#a29583"))
	back_button.disabled = true
	back_button.pressed.connect(_return_to_menu)

func _return_to_menu() -> void:
	if _leaving:
		return
	_leaving = true
	back_button.disabled = true
	await create_tween().tween_property(design, "modulate:a", 0.0, 0.55).finished
	if not is_inside_tree():
		return
	var result := get_tree().change_scene_to_file(MAIN_MENU)
	if result != OK:
		push_error("[RESULTS] Main menu could not load: %d" % result)
		design.modulate.a = 1.0
		back_button.disabled = false
		_leaving = false

func _preview_report() -> Dictionary:
	var sample: Dictionary = {
		"team_name": "The Ashen Guardians", "team_title": "",
		"complete": false, "direct_test_run": true,
		"stages": 9, "bosses": 4, "active_seconds": 2538.0, "team_wipes": 0,
		"boss_retries": 0, "cleared_stage_ids": ["map_1/room1", "map_1/room2", "map_1/room3", "map_2/room1", "map_2/room2", "map_2/room3", "map_3/room1", "map_3/room2", "map_3/room3"],
		"defeated_boss_ids": ["kharon", "sanctis", "avarion", "tomyris"],
		"players": {
			1: {"damage_dealt": 24580, "damage_received": 185, "enemies_eliminated": 82,
				"effective_healing": 0, "damage_blocked": 3450, "skills_used": 90, "deaths": 2, "damage_dodged": 420, "successful_hits": 220},
			2: {"damage_dealt": 18240, "damage_received": 224, "enemies_eliminated": 61,
				"effective_healing": 5620, "damage_blocked": 0, "skills_used": 104, "deaths": 1, "damage_dodged": 360, "successful_hits": 175}
		}
	}
	var totals: Dictionary = {}
	for key in GameStats.STAT_KEYS:
		totals[key] = int(sample["players"][1][key]) + int(sample["players"][2][key])
	sample["team"] = totals
	sample.merge(ScoreCalculator.calculate(sample), true)
	sample.merge(RankCalculator.grade(int(sample["total"])), true)
	sample["player_titles"] = RankCalculator.titles(sample["players"])
	return sample
