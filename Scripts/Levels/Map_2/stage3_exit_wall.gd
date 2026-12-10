@tool
extends Node2D
## Draw the original Map 1 masonry as a continuous, unscaled local strip.
## Node2D scale sets the uniform world scale; the permanent WalkableBounds
## collider remains the authoritative physical eastern edge.

const ROW_A: Texture2D = preload("res://Assets/Environments/Map_2/Architecture/Stage3Exit/wall_row_a.png")
const ROW_B: Texture2D = preload("res://Assets/Environments/Map_2/Architecture/Stage3Exit/wall_row_b.png")
const DOOR: Texture2D = preload("res://Assets/Environments/Map_2/Architecture/Stage3Exit/wall_door_closed.png")
const ROW_HEIGHT: int = 16
const DOOR_ROWS: int = 5

## Wall segment count per activation.
@export_range(5, 128, 1) var wall_segment_count: int = 25:
	set(value):
		wall_segment_count = maxi(DOOR_ROWS, value)
		queue_redraw()

# The module starts on an A row. Odd inputs are rounded down so the
# masonry continues with a B row immediately after the five-row door.
@export_range(0, 123, 1) var door_start_row: int = 12:
	set(value):
		door_start_row = maxi(0, value)
		queue_redraw()

## Exit trigger height in pixels.
@export_range(64.0, 256.0, 8.0) var exit_trigger_height: float = 144.0

func _ready() -> void:
	queue_redraw()

func _door_row() -> int:
	var start := clampi(door_start_row, 0, wall_segment_count - DOOR_ROWS)
	return start - start % 2

func _draw() -> void:
	var start := _door_row()
	var row := 0
	while row < wall_segment_count:
		var at := Vector2(0, row * ROW_HEIGHT)
		if row == start:
			draw_texture(DOOR, at)
			row += DOOR_ROWS
		else:
			draw_texture(ROW_A if row % 2 == 0 else ROW_B, at)
			row += 1

# The door and its approach are derived from the same row and transform.
# The interaction remains on the western (arena) side of the solid wall.
func get_approach_rect(distance: float) -> Rect2:
	var local_center := Vector2(0, (_door_row() + DOOR_ROWS * 0.5) * ROW_HEIGHT)
	var inner_edge := to_global(local_center)
	var width := maxf(distance, 1.0)
	var height := maxf(exit_trigger_height, 1.0)
	return Rect2(inner_edge - Vector2(width, height * 0.5), Vector2(width, height))
