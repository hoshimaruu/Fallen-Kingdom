extends Control
## Read-only local leaderboard; includes test runs by default.
const Store = preload("res://Scripts/Systems/Scoring/leaderboard_store.gd")
const PixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
const MAIN_MENU := "res://Scenes/UI/Main_menu.tscn"
const DESIGN_SIZE := Vector2(1152.0, 648.0)
const GOLD := Color("#c6ab6e")
const CREAM := Color("#e6dac2")
const MUTED := Color("#a99a87")
const COLUMN_WIDTHS := [76, 284, 100, 160, 156, 112, 112]

@onready var design: Control = $Design
@onready var scroll: ScrollContainer = $Design/Scroll
@onready var rows: VBoxContainer = $Design/Scroll/Rows
@onready var empty: Label = $Design/Empty
@onready var count_label: Label = $Design/Count
@onready var filter_button: Button = $Design/Filter
@onready var back_button: Button = $Design/Back
var _leaving := false

func _ready() -> void:
	var ui_theme := Theme.new()
	ui_theme.default_font = PixelFont.create_font()
	ui_theme.default_font_size = 16
	design.theme = ui_theme
	for button: Button in [filter_button, back_button]:
		_style_button(button)
	_style_scrollbar()
	filter_button.toggled.connect(_refresh)
	back_button.pressed.connect(_return_to_menu)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_refresh(filter_button.button_pressed)
	back_button.grab_focus()

func _fit() -> void:
	var area := get_viewport_rect().size
	var factor := minf(area.x / DESIGN_SIZE.x, area.y / DESIGN_SIZE.y)
	if factor > 0.0:
		design.scale = Vector2.ONE * factor
		design.position = (area - DESIGN_SIZE * factor) * 0.5

func _box(fill: Color, edge: Color, width: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	return box

func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _box(Color("#19151d"), Color("#987b48")))
	button.add_theme_stylebox_override("hover", _box(Color("#2a2134"), GOLD))
	button.add_theme_stylebox_override("pressed", _box(Color("#302538"), GOLD))
	button.add_theme_stylebox_override("disabled", _box(Color("#111014"), Color("#51432d")))
	button.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, GOLD, 2))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, CREAM)
	button.add_theme_color_override("font_disabled_color", MUTED)

func _style_scrollbar() -> void:
	var bar := scroll.get_v_scroll_bar()
	var track := _box(Color("#100e13"), Color("#51432d"))
	track.content_margin_left = 4.0
	track.content_margin_right = 4.0
	bar.add_theme_stylebox_override("scroll", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, _box(Color("#987b48"), GOLD))
	bar.custom_minimum_size.x = 10.0

func _refresh(include_tests: bool) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var entries: Array = Store.get_entries(include_tests)
	print("[LEADERBOARD] Loaded ", entries.size(), " runs from ", ProjectSettings.globalize_path(Store.SAVE_PATH))
	filter_button.text = "SHOWING ALL RUNS" if include_tests else "CAMPAIGN ONLY"
	count_label.text = "%d saved runs" % entries.size()
	empty.visible = entries.is_empty()
	if entries.is_empty():
		if not FileAccess.file_exists(Store.SAVE_PATH):
			empty.text = "No saved runs yet."
		elif include_tests:
			empty.text = "No readable saved runs."
		else:
			empty.text = "No completed campaign runs."
	for i in range(entries.size()):
		var entry: Dictionary = entries[i]
		_add_row(entry, i + 1)
	scroll.scroll_vertical = 0

func _add_row(entry: Dictionary, place: int) -> void:
	var row := Panel.new()
	row.custom_minimum_size = Vector2(1000.0, 46.0)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var background := Color("#201a29") if place <= 3 else (Color("#19151d") if place % 2 == 1 else Color("#141118"))
	var edge := Color("#665233") if place <= 3 else Color("#302739")
	row.add_theme_stylebox_override("panel", _box(background, edge))
	rows.add_child(row)
	var team_name := Store.normalized_team_name(entry)
	var source := String(entry.get("source", "unknown"))
	var source_text := source.to_upper()
	var status := "FINAL" if bool(entry.get("complete", false)) else "PARTIAL"
	if source == "preview":
		status = "PREVIEW"
	var rank_text := String(entry.get("rank", "-"))
	var cells: Array[String] = [
		str(place), team_name, rank_text, _number(int(entry.get("total", 0))),
		_time(float(entry.get("active_seconds", 0.0))), source_text, status
	]
	var x := 0.0
	for i in range(cells.size()):
		var cell := Label.new()
		cell.text = cells[i]
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.clip_text = true
		cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_CHAR
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 1 else HORIZONTAL_ALIGNMENT_CENTER
		cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_theme_font_size_override("font_size", 16)
		var ink := CREAM
		if i == 0 or i == 2 or i == 3:
			ink = GOLD
		elif i >= 5:
			ink = GOLD if source == "campaign" else MUTED
		cell.add_theme_color_override("font_color", ink)
		row.add_child(cell)
		cell.position = Vector2(x + (4.0 if i == 1 else 0.0), 0.0)
		cell.size = Vector2(float(COLUMN_WIDTHS[i]) - (8.0 if i == 1 else 0.0), 46.0)
		x += float(COLUMN_WIDTHS[i])
	row.tooltip_text = "%s | %s\nStages: %d / 9 | Bosses: %d / 4" % [
		team_name, String(entry.get("title", "")), int(entry.get("stages", 0)), int(entry.get("bosses", 0))
	]

func _number(value: int) -> String:
	var output := str(value)
	for at in range(output.length() - 3, 0, -3):
		output = output.insert(at, ",")
	return output

func _time(seconds: float) -> String:
	var whole := maxi(0, floori(seconds))
	return "%02d:%02d:%02d" % [floori(whole / 3600.0), floori(whole / 60.0) % 60, whole % 60]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _leaving:
		get_viewport().set_input_as_handled()
		_return_to_menu()

func _return_to_menu() -> void:
	if _leaving:
		return
	_leaving = true
	back_button.disabled = true
	filter_button.disabled = true
	var fade_node := get_node_or_null("/root/Fade")
	var result: int
	if fade_node != null and fade_node.has_method("change_scene_with_fade"):
		result = await fade_node.call("change_scene_with_fade", MAIN_MENU)
	else:
		result = get_tree().change_scene_to_file(MAIN_MENU)
	if result != OK and is_inside_tree():
		_leaving = false
		back_button.disabled = false
		filter_button.disabled = false
		back_button.grab_focus()
		push_error("[LEADERBOARD] Return failed: %d" % result)
