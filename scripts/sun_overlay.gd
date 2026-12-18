extends Node2D
## Draws sunlight exposure, the selected tile, and an optional construction grid.

var tile_size: Vector2i = Vector2i(32, 32)
var map_size: Vector2i = Vector2i.ZERO
var exposed_cells: Array[Vector2i] = []
var selected_cell: Vector2i = Vector2i(-1, -1)
var show_sunlight: bool = true
var show_grid: bool = true

func configure(
	p_map_size: Vector2i,
	p_exposed_cells: Array[Vector2i],
	p_selected_cell: Vector2i,
	p_show_sunlight: bool,
	p_show_grid: bool
) -> void:
	map_size = p_map_size
	exposed_cells = p_exposed_cells
	selected_cell = p_selected_cell
	show_sunlight = p_show_sunlight
	show_grid = p_show_grid
	queue_redraw()

func _draw() -> void:
	if show_sunlight:
		var sun_tint := Color(0.96, 0.62, 0.24, 0.27)
		for cell in exposed_cells:
			var rect := Rect2(Vector2(cell.x * tile_size.x, cell.y * tile_size.y), Vector2(tile_size))
			draw_rect(rect, sun_tint, true)

	if show_grid and map_size.x > 0 and map_size.y > 0:
		var grid_tint := Color(0.07, 0.09, 0.12, 0.25)
		for x in range(map_size.x + 1):
			var px := float(x * tile_size.x)
			draw_line(Vector2(px, 0), Vector2(px, map_size.y * tile_size.y), grid_tint, 1.0)
		for y in range(map_size.y + 1):
			var py := float(y * tile_size.y)
			draw_line(Vector2(0, py), Vector2(map_size.x * tile_size.x, py), grid_tint, 1.0)

	if selected_cell.x >= 0 and selected_cell.y >= 0:
		var selected_rect := Rect2(
			Vector2(selected_cell.x * tile_size.x, selected_cell.y * tile_size.y),
			Vector2(tile_size)
		)
		draw_rect(selected_rect, Color(0.84, 0.91, 1.0, 0.92), false, 2.0)
