extends Node2D
## Lightweight villager pawn. The settlement model owns social and need values;
## this node presents its location, daily routine and selection state.

const SettlementModel = preload("res://scripts/settlement_model.gd")
const TILE_SIZE: float = 32.0
const WALK_SPEED: float = 31.0

var data: Dictionary = {}
var destination: Vector2 = Vector2.ZERO
var selected: bool = false
var name_tag: Label

func configure(person_data: Dictionary, spawn_offset: Vector2 = Vector2.ZERO) -> void:
	data = person_data
	global_position = _cell_center(data.get("home_cell", Vector2i.ZERO)) + spawn_offset
	destination = global_position
	z_index = 8
	name_tag = Label.new()
	name_tag.text = str(data.get("name", "Villager"))
	name_tag.position = Vector2(-42, -32)
	name_tag.size = Vector2(84, 18)
	name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_tag.add_theme_font_size_override("font_size", 8)
	name_tag.add_theme_color_override("font_color", Color(0.91, 0.88, 0.78))
	name_tag.add_theme_color_override("font_shadow_color", Color(0.04, 0.035, 0.04, 0.95))
	name_tag.add_theme_constant_override("shadow_offset_x", 1)
	name_tag.add_theme_constant_override("shadow_offset_y", 1)
	add_child(name_tag)
	_refresh_appearance()

func set_selected(value: bool) -> void:
	selected = value
	queue_redraw()

func refresh_routine(hour: int) -> void:
	var routine: String = SettlementModel.get_routine_state(data, hour)
	data["routine_state"] = routine
	var cell: Vector2i = SettlementModel.get_destination_cell(data, routine)
	data["destination_cell"] = cell
	destination = _cell_center(cell)
	_refresh_appearance()

func advance_motion(delta: float) -> void:
	if global_position.distance_to(destination) > 1.5:
		global_position = global_position.move_toward(destination, WALK_SPEED * delta)
		queue_redraw()

func _refresh_appearance() -> void:
	if name_tag == null:
		return
	var prefix := "✦ " if bool(data.get("enthralled", false)) else ""
	name_tag.text = prefix + str(data.get("name", "Villager"))
	name_tag.modulate = Color(0.78, 0.88, 0.80) if bool(data.get("enthralled", false)) else Color.WHITE
	queue_redraw()

func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(float(cell.x) * TILE_SIZE + 16.0, float(cell.y) * TILE_SIZE + 16.0)

func _draw() -> void:
	draw_ellipse_shadow()
	var coat := Color(0.36, 0.30, 0.25)
	match str(data.get("occupation", "")):
		"Miller": coat = Color(0.48, 0.38, 0.26)
		"Weaver": coat = Color(0.38, 0.31, 0.46)
		"Woodcutter": coat = Color(0.34, 0.39, 0.29)
		"Herbalist": coat = Color(0.29, 0.43, 0.34)
		"Reeve": coat = Color(0.46, 0.39, 0.28)
		"Guard": coat = Color(0.28, 0.34, 0.43)
		"Farmer": coat = Color(0.49, 0.37, 0.27)
	if bool(data.get("enthralled", false)):
		coat = coat.lerp(Color(0.47, 0.20, 0.27), 0.55)
	if selected:
		draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 32, Color(0.91, 0.75, 0.45), 1.5)
	draw_rect(Rect2(-5.5, -2.0, 11.0, 12.0), coat)
	draw_rect(Rect2(-4.0, -10.0, 8.0, 8.0), Color(0.73, 0.64, 0.53))
	draw_rect(Rect2(-4.5, -11.5, 9.0, 4.0), Color(0.22, 0.19, 0.18))
	draw_rect(Rect2(-5.0, 9.0, 4.0, 3.0), Color(0.18, 0.16, 0.15))
	draw_rect(Rect2(1.0, 9.0, 4.0, 3.0), Color(0.18, 0.16, 0.15))
	if bool(data.get("enthralled", false)):
		draw_rect(Rect2(-2.0, -6.0, 4.0, 2.0), Color(0.72, 0.16, 0.28))

func draw_ellipse_shadow() -> void:
	draw_circle(Vector2(0, 10), 7.0, Color(0.04, 0.04, 0.05, 0.35))
