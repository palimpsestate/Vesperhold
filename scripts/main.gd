extends Node2D
## Vesperhold M0/M1 prototype.
## Implements a tile-based estate map, construction tools, clock, and directional sunlight.

const TILE_SIZE := Vector2i(32, 32)
const MAP_SIZE := Vector2i(40, 30)
const ATLAS_PATH := "res://assets/vesperhold_tiles.png"
const SUNRISE_HOUR := 6.0
const SUNSET_HOUR := 18.0
const MINUTES_PER_DAY := 24 * 60
const SunlightModel = preload("res://scripts/sunlight_model.gd")

@onready var ground_layer: TileMapLayer = $Ground
@onready var floors_layer: TileMapLayer = $Floors
@onready var structures_layer: TileMapLayer = $Structures
@onready var roofs_layer: TileMapLayer = $Roofs
@onready var sun_overlay: Node2D = $SunOverlay
@onready var camera: Camera2D = $Camera2D
@onready var canvas_modulate: CanvasModulate = $CanvasModulate

var game_minute: int = 10 * 60 + 30
var game_day: int = 1
var minute_accumulator: float = 0.0
var game_minutes_per_real_second: float = 3.0
var speed_options: Array[float] = [1.0, 2.0, 4.0]
var speed_index: int = 0
var is_paused: bool = false

var current_tool: String = "select"
var selected_cell: Vector2i = Vector2i(-1, -1)
var show_sun_overlay: bool = true
var show_roofs: bool = true
var show_grid: bool = true
var is_panning: bool = false

var exposed_cells: Array[Vector2i] = []
var sun_direction: Vector2 = Vector2.RIGHT
var daylight_strength: float = 0.0
var last_sun_refresh_bucket: int = -1

var time_label: Label
var date_label: Label
var tool_label: Label
var selected_label: Label
var status_label: Label
var pause_button: Button
var speed_button: Button
var sun_button: Button
var roof_button: Button
var grid_button: Button
var tool_buttons: Dictionary = {}

func _ready() -> void:
	_build_runtime_tileset()
	_generate_demo_map()
	_build_interface()
	camera.position = Vector2(MAP_SIZE.x * TILE_SIZE.x * 0.5, MAP_SIZE.y * TILE_SIZE.y * 0.5)
	_update_environment(true)
	_update_selection_details()
	_set_tool("select")

func _process(delta: float) -> void:
	if is_paused:
		return

	minute_accumulator += delta * game_minutes_per_real_second * speed_options[speed_index]
	var minutes_to_advance := int(minute_accumulator)
	if minutes_to_advance <= 0:
		return

	minute_accumulator -= float(minutes_to_advance)
	var previous_hour := floori(float(game_minute) / 60.0)
	var previous_sun_bucket := floori(float(game_minute) / 5.0)
	var total_minutes := game_minute + minutes_to_advance
	game_day += floori(float(total_minutes) / float(MINUTES_PER_DAY))
	game_minute = total_minutes % MINUTES_PER_DAY
	var current_hour := floori(float(game_minute) / 60.0)
	var current_sun_bucket := floori(float(game_minute) / 5.0)
	_update_clock_labels()

	# Rebuild the sun overlay when the five-minute bucket changes, even if
	# accelerated time jumps over the exact bucket boundary.
	if current_sun_bucket != previous_sun_bucket or previous_hour != current_hour:
		_update_environment(false)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_camera(1.12)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_camera(1.0 / 1.12)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			is_panning = event.pressed
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_handle_map_click(get_global_mouse_position())
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and is_panning:
		camera.position -= event.relative / camera.zoom.x
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _set_tool("select")
			KEY_2: _set_tool("floor")
			KEY_3: _set_tool("wall")
			KEY_4: _set_tool("door")
			KEY_5: _set_tool("roof")
			KEY_6: _set_tool("erase")
			KEY_SPACE: _toggle_pause()
			KEY_V: _toggle_sun_overlay()
			KEY_R: _toggle_roofs()
			KEY_G: _toggle_grid()
			KEY_ESCAPE: _set_tool("select")

func _build_runtime_tileset() -> void:
	var atlas_texture: Texture2D = load(ATLAS_PATH)
	if atlas_texture == null:
		push_error("Could not load tile atlas: %s" % ATLAS_PATH)
		return

	var atlas_source := TileSetAtlasSource.new()
	atlas_source.texture = atlas_texture
	atlas_source.texture_region_size = TILE_SIZE
	for tile_x in range(8):
		atlas_source.create_tile(Vector2i(tile_x, 0))

	var tile_set := TileSet.new()
	tile_set.tile_size = TILE_SIZE
	tile_set.add_source(atlas_source, 0)

	ground_layer.tile_set = tile_set
	floors_layer.tile_set = tile_set
	structures_layer.tile_set = tile_set
	roofs_layer.tile_set = tile_set
	ground_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floors_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	structures_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	roofs_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _generate_demo_map() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 483920

	# Meadow base with subtle alternate grass tiles.
	for y in range(MAP_SIZE.y):
		for x in range(MAP_SIZE.x):
			var grass_tile := 0
			if rng.randf() < 0.16:
				grass_tile = 7
			ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(grass_tile, 0))

	# A worn approach road leading toward the estate entrance.
	for y in range(20, MAP_SIZE.y):
		for x in range(18, 21):
			ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))
	for x in range(18, 21):
		for y in range(18, 21):
			ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))

	# Small stream at the edge of the map: currently decorative, reserved for later
	# running-water traversal rules.
	for y in range(2, 12):
		ground_layer.set_cell(Vector2i(36, y), 0, Vector2i(6, 0))
		ground_layer.set_cell(Vector2i(37, y), 0, Vector2i(6, 0))

	# A partially intact manor footprint. The west wing has a roof; the east
	# wing is open so the sunlight overlay can be inspected immediately.
	var left := 10
	var right := 27
	var top := 6
	var bottom := 20

	for y in range(top + 1, bottom):
		for x in range(left + 1, right):
			floors_layer.set_cell(Vector2i(x, y), 0, Vector2i(2, 0))

	for x in range(left, right + 1):
		structures_layer.set_cell(Vector2i(x, top), 0, Vector2i(3, 0))
		structures_layer.set_cell(Vector2i(x, bottom), 0, Vector2i(3, 0))
	for y in range(top, bottom + 1):
		structures_layer.set_cell(Vector2i(left, y), 0, Vector2i(3, 0))
		structures_layer.set_cell(Vector2i(right, y), 0, Vector2i(3, 0))

	# Main gate and a partition between two wings.
	structures_layer.erase_cell(Vector2i(19, bottom))
	structures_layer.set_cell(Vector2i(19, bottom), 0, Vector2i(4, 0))
	for y in range(top + 1, bottom):
		if y != 14:
			structures_layer.set_cell(Vector2i(18, y), 0, Vector2i(3, 0))
	structures_layer.set_cell(Vector2i(18, 14), 0, Vector2i(4, 0))

	# Roof the west wing and leave the east wing open to direct sunlight.
	for y in range(top + 1, bottom):
		for x in range(left + 1, 18):
			roofs_layer.set_cell(Vector2i(x, y), 0, Vector2i(5, 0))

func _build_interface() -> void:
	var ui := CanvasLayer.new()
	ui.name = "PrototypeUI"
	add_child(ui)

	# Top information bar.
	var top_panel := _make_panel()
	top_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_left = 12
	top_panel.offset_right = -12
	top_panel.offset_top = 12
	top_panel.offset_bottom = 62
	ui.add_child(top_panel)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top_panel.add_child(top_row)

	var title := Label.new()
	title.text = "VESPERHOLD  //  ESTATE PROTOTYPE"
	title.add_theme_color_override("font_color", Color(0.88, 0.82, 0.73))
	title.add_theme_font_size_override("font_size", 16)
	top_row.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	time_label = Label.new()
	time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.68))
	time_label.add_theme_font_size_override("font_size", 16)
	top_row.add_child(time_label)

	date_label = Label.new()
	date_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	date_label.add_theme_color_override("font_color", Color(0.72, 0.74, 0.79))
	top_row.add_child(date_label)

	pause_button = _make_button(top_row, "Pause", _toggle_pause)
	speed_button = _make_button(top_row, "Speed: 1x", _cycle_speed)
	sun_button = _make_button(top_row, "Sun: ON", _toggle_sun_overlay)
	sun_button.toggle_mode = true
	sun_button.button_pressed = true
	roof_button = _make_button(top_row, "Roofs: ON", _toggle_roofs)
	roof_button.toggle_mode = true
	roof_button.button_pressed = true

	# Build palette along the bottom edge.
	var bottom_panel := _make_panel()
	bottom_panel.anchor_left = 0.0
	bottom_panel.anchor_right = 1.0
	bottom_panel.anchor_top = 1.0
	bottom_panel.anchor_bottom = 1.0
	bottom_panel.offset_left = 12
	bottom_panel.offset_right = -12
	bottom_panel.offset_top = -76
	bottom_panel.offset_bottom = -12
	ui.add_child(bottom_panel)

	var build_row := HBoxContainer.new()
	build_row.add_theme_constant_override("separation", 8)
	bottom_panel.add_child(build_row)

	tool_label = Label.new()
	tool_label.text = "BUILD"
	tool_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tool_label.add_theme_color_override("font_color", Color(0.86, 0.79, 0.68))
	build_row.add_child(tool_label)

	_add_tool_button(build_row, "select", "1  Select")
	_add_tool_button(build_row, "floor", "2  Floor")
	_add_tool_button(build_row, "wall", "3  Wall")
	_add_tool_button(build_row, "door", "4  Door")
	_add_tool_button(build_row, "roof", "5  Roof")
	_add_tool_button(build_row, "erase", "6  Erase")

	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_row.add_child(bottom_spacer)

	grid_button = _make_button(build_row, "Grid: ON", _toggle_grid)
	grid_button.toggle_mode = true
	grid_button.button_pressed = true

	# Selected-cell inspector.
	var info_panel := _make_panel()
	info_panel.anchor_left = 1.0
	info_panel.anchor_right = 1.0
	info_panel.anchor_top = 0.0
	info_panel.anchor_bottom = 0.0
	info_panel.offset_left = -248
	info_panel.offset_right = -12
	info_panel.offset_top = 74
	info_panel.offset_bottom = 228
	ui.add_child(info_panel)

	var info_column := VBoxContainer.new()
	info_column.add_theme_constant_override("separation", 5)
	info_panel.add_child(info_column)
	var info_title := Label.new()
	info_title.text = "SELECTED TILE"
	info_title.add_theme_color_override("font_color", Color(0.88, 0.82, 0.73))
	info_title.add_theme_font_size_override("font_size", 13)
	info_column.add_child(info_title)

	selected_label = Label.new()
	selected_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selected_label.add_theme_color_override("font_color", Color(0.80, 0.82, 0.86))
	info_column.add_child(selected_label)

	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color(0.92, 0.72, 0.50))
	info_column.add_child(status_label)

	_update_clock_labels()

func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.065, 0.09, 0.94)
	style.border_color = Color(0.30, 0.27, 0.25, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _make_button(parent: Node, button_text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = button_text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(72, 32)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _add_tool_button(parent: Node, tool_id: String, button_text: String) -> void:
	var button := Button.new()
	button.text = button_text
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(92, 34)
	button.pressed.connect(_set_tool.bind(tool_id))
	parent.add_child(button)
	tool_buttons[tool_id] = button

func _set_tool(tool_id: String) -> void:
	current_tool = tool_id
	for key in tool_buttons.keys():
		var button: Button = tool_buttons[key]
		button.button_pressed = (str(key) == tool_id)
	if tool_label != null:
		tool_label.text = "TOOL: %s" % tool_id.to_upper()

func _handle_map_click(world_position: Vector2) -> void:
	var cell := Vector2i(floori(world_position.x / TILE_SIZE.x), floori(world_position.y / TILE_SIZE.y))
	if not _is_in_bounds(cell):
		return

	selected_cell = cell
	if current_tool == "select":
		_update_selection_details()
		_refresh_overlay()
		return

	match current_tool:
		"floor": floors_layer.set_cell(cell, 0, Vector2i(2, 0))
		"wall": structures_layer.set_cell(cell, 0, Vector2i(3, 0))
		"door": structures_layer.set_cell(cell, 0, Vector2i(4, 0))
		"roof": roofs_layer.set_cell(cell, 0, Vector2i(5, 0))
		"erase":
			floors_layer.erase_cell(cell)
			structures_layer.erase_cell(cell)
			roofs_layer.erase_cell(cell)
	_update_environment(true)
	_update_selection_details()

func _zoom_camera(factor: float) -> void:
	var new_zoom := clampf(camera.zoom.x * factor, 0.55, 2.4)
	camera.zoom = Vector2(new_zoom, new_zoom)

func _toggle_pause() -> void:
	is_paused = not is_paused
	if pause_button != null:
		pause_button.text = "Resume" if is_paused else "Pause"

func _cycle_speed() -> void:
	speed_index = (speed_index + 1) % speed_options.size()
	if speed_button != null:
		speed_button.text = "Speed: %sx" % str(int(speed_options[speed_index]))

func _toggle_sun_overlay() -> void:
	show_sun_overlay = not show_sun_overlay
	if sun_button != null:
		sun_button.button_pressed = show_sun_overlay
		sun_button.text = "Sun: ON" if show_sun_overlay else "Sun: OFF"
	_refresh_overlay()

func _toggle_roofs() -> void:
	show_roofs = not show_roofs
	roofs_layer.visible = show_roofs
	if roof_button != null:
		roof_button.button_pressed = show_roofs
		roof_button.text = "Roofs: ON" if show_roofs else "Roofs: OFF"

func _toggle_grid() -> void:
	show_grid = not show_grid
	if grid_button != null:
		grid_button.button_pressed = show_grid
		grid_button.text = "Grid: ON" if show_grid else "Grid: OFF"
	_refresh_overlay()

func _update_clock_labels() -> void:
	if time_label == null or date_label == null:
		return
	var hour := floori(float(game_minute) / 60.0)
	var minute := game_minute % 60
	time_label.text = "%02d:%02d" % [hour, minute]
	date_label.text = "  Day %d  |  %s" % [game_day, _period_name(hour)]

func _period_name(hour: int) -> String:
	if hour >= 6 and hour < 9:
		return "DAWN"
	if hour >= 9 and hour < 16:
		return "DAY"
	if hour >= 16 and hour < 19:
		return "DUSK"
	return "NIGHT"

func _update_environment(force_sun_refresh: bool) -> void:
	var hour_float := float(game_minute) / 60.0
	daylight_strength = 0.0
	if hour_float >= SUNRISE_HOUR and hour_float < SUNSET_HOUR:
		var phase := (hour_float - SUNRISE_HOUR) / (SUNSET_HOUR - SUNRISE_HOUR)
		daylight_strength = sin(phase * PI)
		var sun_angle := phase * PI
		sun_direction = Vector2(cos(sun_angle), sin(sun_angle)).normalized()
	else:
		sun_direction = Vector2.RIGHT

	var night_tint := Color(0.20, 0.23, 0.34, 1.0)
	var day_tint := Color(0.98, 0.91, 0.77, 1.0)
	var lighting_factor := clampf(daylight_strength * 0.92 + 0.08, 0.0, 1.0)
	canvas_modulate.color = night_tint.lerp(day_tint, lighting_factor)

	if force_sun_refresh or floori(float(game_minute) / 5.0) != last_sun_refresh_bucket:
		_recalculate_exposed_cells()
		last_sun_refresh_bucket = floori(float(game_minute) / 5.0)
	_refresh_overlay()
	_update_selection_details()

func _recalculate_exposed_cells() -> void:
	var roof_cells: Dictionary = {}
	for cell in roofs_layer.get_used_cells():
		roof_cells[cell] = true

	var structure_cells: Dictionary = {}
	for cell in structures_layer.get_used_cells():
		structure_cells[cell] = true

	exposed_cells = SunlightModel.calculate_exposed_cells(
		MAP_SIZE,
		roof_cells,
		structure_cells,
		sun_direction,
		daylight_strength
	)

func _refresh_overlay() -> void:
	if sun_overlay == null:
		return
	sun_overlay.configure(MAP_SIZE, exposed_cells, selected_cell, show_sun_overlay, show_grid)

func _update_selection_details() -> void:
	if selected_label == null or status_label == null:
		return
	if selected_cell.x < 0:
		selected_label.text = "No tile selected.\nChoose Select and click the map."
		status_label.text = ""
		return

	var parts: Array[String] = []
	parts.append("Grid: %d, %d" % [selected_cell.x, selected_cell.y])
	parts.append("Ground: %s" % _ground_name(selected_cell))
	parts.append("Floor: %s" % ("Stone" if floors_layer.get_cell_source_id(selected_cell) != -1 else "None"))
	parts.append("Structure: %s" % _structure_name(selected_cell))
	parts.append("Roof: %s" % ("Yes" if roofs_layer.get_cell_source_id(selected_cell) != -1 else "No"))
	selected_label.text = "\n".join(parts)

	var time_is_day := daylight_strength >= 0.06
	if not time_is_day:
		status_label.text = "Sunlight: none (night)"
	elif roofs_layer.get_cell_source_id(selected_cell) != -1:
		status_label.text = "Sunlight: protected by roof"
	elif structures_layer.get_cell_source_id(selected_cell) != -1:
		status_label.text = "Sunlight: structure occupies this tile"
	elif exposed_cells.has(selected_cell):
		status_label.text = "SUN EXPOSED  //  vampire danger"
	else:
		status_label.text = "Sunlight: shaded by a nearby wall or roof"

func _ground_name(cell: Vector2i) -> String:
	var atlas := ground_layer.get_cell_atlas_coords(cell)
	if atlas.x == 1:
		return "Dirt road"
	if atlas.x == 6:
		return "Water (visual only)"
	return "Grass"

func _structure_name(cell: Vector2i) -> String:
	var atlas := structures_layer.get_cell_atlas_coords(cell)
	if atlas.x == 3:
		return "Wall"
	if atlas.x == 4:
		return "Door"
	return "None"

func _is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < MAP_SIZE.x and cell.y < MAP_SIZE.y
