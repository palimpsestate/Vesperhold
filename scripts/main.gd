extends Node2D
## Vesperhold M2: founding vampire gameplay layered onto the M0/M1 estate prototype.

const TILE_SIZE := Vector2i(32, 32)
const MAP_SIZE := Vector2i(40, 30)
const ATLAS_PATH := "res://assets/vesperhold_tiles.png"
const SUNRISE_HOUR := 6.0
const SUNSET_HOUR := 18.0
const MINUTES_PER_DAY := 24 * 60
const BLOOD_CACHE_CELL := Vector2i(16, 14)
const CRYPT_CELL := Vector2i(14, 13)
const VAMPIRE_SCENE: PackedScene = preload("res://scenes/vampire_pawn.tscn")
const SunlightModel = preload("res://scripts/sunlight_model.gd")
const CameraController = preload("res://scripts/camera_controller.gd")
const SettlementManagerScript = preload("res://scripts/settlement_manager.gd")
const SettlementModel = preload("res://scripts/settlement_model.gd")
const VampireCodex = preload("res://scripts/vampire_codex.gd")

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
var show_roofs: bool = false
var show_grid: bool = true
var camera_controller = CameraController.new()
var settlement: Node2D
var selected_villager: Node2D
var estate_silver: int = 80
var codex_overlay: Control

var exposed_cells: Array[Vector2i] = []
var sun_direction: Vector2 = Vector2.RIGHT
var daylight_strength: float = 0.0
var last_sun_refresh_bucket: int = -1
var player: Variant
var collision_root: Node2D
var ui_refresh_accumulator: float = 0.0

var time_label: Label
var date_label: Label
var tool_label: Label
var selected_label: Label
var status_label: Label
var vampire_label: Label
var message_label: Label
var health_bar: ProgressBar
var hunger_bar: ProgressBar
var blood_label: Label
var power_label: Label
var lifestyle_label: Label
var attributes_label: Label
var chronicle_label: Label
var info_title_label: Label
var bribe_button: Button
var intimidate_button: Button
var enthrall_button: Button
var servant_duty_row: HBoxContainer
var servant_duty_option: OptionButton
var silver_label: Label
var codex_button: Button
var interface_layer: CanvasLayer
var pause_button: Button
var speed_button: Button
var sun_button: Button
var roof_button: Button
var grid_button: Button
var camera_button: Button
var tool_buttons: Dictionary = {}

func _ready() -> void:
	_ensure_movement_actions()
	_build_runtime_tileset()
	_generate_demo_map()
	_rebuild_wall_collisions()
	_spawn_founding_vampire()
	_spawn_settlement()
	_build_interface()
	camera.global_position = player.global_position
	camera_controller.set_follow_enabled(camera, player.global_position, true)
	_update_environment(true)
	player.set_world_time_is_night(_is_night())
	_update_selection_details()
	_update_vampire_ui()
	_set_tool("select")

func _process(delta: float) -> void:
	if player != null:
		camera_controller.update(camera, player.global_position)
	ui_refresh_accumulator += delta
	if not is_paused:
		var time_rate := 15.0 if player != null and player.is_resting else game_minutes_per_real_second
		minute_accumulator += delta * time_rate * speed_options[speed_index]
		var minutes_to_advance := int(minute_accumulator)
		if minutes_to_advance > 0:
			minute_accumulator -= float(minutes_to_advance)
			var previous_sun_bucket := floori(float(game_minute) / 5.0)
			var total_minutes := game_minute + minutes_to_advance
			game_day += floori(float(total_minutes) / float(MINUTES_PER_DAY))
			game_minute = total_minutes % MINUTES_PER_DAY
			_update_clock_labels()
			if player != null:
				var player_cell := _world_to_cell(player.global_position)
				var exposed := exposed_cells.has(player_cell)
				player.advance_simulation(minutes_to_advance, exposed, daylight_strength, daylight_strength >= 0.06)
				if settlement != null:
					settlement.call(
						"advance_simulation",
						minutes_to_advance,
						game_minute,
						player.global_position,
						player.get_effective_stealth(),
						daylight_strength >= 0.06
					)
				if player.is_resting and _is_night():
					player.end_rest()
			if floori(float(game_minute) / 5.0) != previous_sun_bucket:
				_update_environment(false)
	if ui_refresh_accumulator >= 0.15:
		ui_refresh_accumulator = 0.0
		_update_vampire_ui()
		if selected_villager != null:
			_update_selection_details()

func _ensure_movement_actions() -> void:
	_add_key_action("move_up", KEY_W)
	_add_key_action("move_down", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("move_up", KEY_UP)
	_add_key_action("move_down", KEY_DOWN)
	_add_key_action("move_left", KEY_LEFT)
	_add_key_action("move_right", KEY_RIGHT)

func _add_key_action(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	if not InputMap.action_has_event(action_name, event):
		InputMap.action_add_event(action_name, event)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_camera(1.12)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_camera(1.0 / 1.12)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_MIDDLE or event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				camera_controller.begin_pan()
			else:
				camera_controller.end_pan()
			_update_camera_button()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_handle_map_click(get_global_mouse_position())
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and camera_controller.is_panning:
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
			KEY_E: _interact_feed()
			KEY_T: _toggle_rest()
			KEY_Q: _use_bloodline_power()
			KEY_C: _cycle_bloodline_power()
			KEY_F: _toggle_camera_follow()
			KEY_I: _toggle_codex()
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
	for layer in [ground_layer, floors_layer, structures_layer, roofs_layer]:
		layer.tile_set = tile_set
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _generate_demo_map() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 483920
	for y in range(MAP_SIZE.y):
		for x in range(MAP_SIZE.x):
			var grass_tile := 7 if rng.randf() < 0.16 else 0
			ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(grass_tile, 0))
	for y in range(20, MAP_SIZE.y):
		for x in range(18, 21):
			ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))
	for x in range(18, 21):
		for y in range(18, 21):
			ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))
	for y in range(2, 12):
		ground_layer.set_cell(Vector2i(36, y), 0, Vector2i(6, 0))
		ground_layer.set_cell(Vector2i(37, y), 0, Vector2i(6, 0))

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
	structures_layer.set_cell(Vector2i(19, bottom), 0, Vector2i(4, 0))
	for y in range(top + 1, bottom):
		if y != 14:
			structures_layer.set_cell(Vector2i(18, y), 0, Vector2i(3, 0))
	structures_layer.set_cell(Vector2i(18, 14), 0, Vector2i(4, 0))
	for y in range(top + 1, bottom):
		for x in range(left + 1, 18):
			roofs_layer.set_cell(Vector2i(x, y), 0, Vector2i(5, 0))

func _spawn_founding_vampire() -> void:
	player = VAMPIRE_SCENE.instantiate()
	player.name = "FoundingVampire"
	var game_state := get_node_or_null("/root/GameState")
	var founding_profile: Dictionary
	if game_state != null:
		founding_profile = game_state.call("get_founding_vampire")
	else:
		founding_profile = {
			"name": "Aldric Vesper", "presentation": "Father", "bloodline": "Sovereign",
			"attributes": {"might": 4, "agility": 4, "endurance": 4, "presence": 6, "will": 5, "stealth": 4},
			"max_health": 130, "health": 130, "hunger": 30.0, "blood_stock": 60,
			"hunger_multiplier": 1.0, "sunlight_damage_multiplier": 1.0, "requires_sleep": true,
			"power_key": "sovereign_presence", "is_legendary": false, "safe_house_count": 1, "starting_alertness": 0
		}
	player.configure(founding_profile)
	player.global_position = _cell_center(CRYPT_CELL)
	player.z_index = 12
	add_child(player)
	roofs_layer.visible = show_roofs

 
func _spawn_settlement() -> void:
	settlement = Node2D.new()
	settlement.name = "Settlement"
	settlement.set_script(SettlementManagerScript)
	add_child(settlement)
	settlement.call("initialize_population", floori(float(game_minute) / 60.0))


func _rebuild_wall_collisions() -> void:
	if collision_root != null and is_instance_valid(collision_root):
		collision_root.queue_free()
	collision_root = Node2D.new()
	collision_root.name = "WallCollisions"
	add_child(collision_root)
	for cell in structures_layer.get_used_cells():
		if structures_layer.get_cell_atlas_coords(cell).x != 3:
			continue
		var body := StaticBody2D.new()
		body.position = _cell_center(cell)
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = Vector2(TILE_SIZE)
		shape.shape = rectangle
		body.add_child(shape)
		collision_root.add_child(body)

func _build_interface() -> void:
	var ui := CanvasLayer.new()
	ui.name = "PrototypeUI"
	interface_layer = ui
	add_child(ui)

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
	title.text = "VESPERHOLD  //  THE FOUNDING BLOOD"
	title.add_theme_color_override("font_color", Color(0.88, 0.82, 0.73))
	title.add_theme_font_size_override("font_size", 15)
	top_row.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	time_label = Label.new()
	time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.68))
	top_row.add_child(time_label)
	date_label = Label.new()
	date_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(date_label)
	pause_button = _make_button(top_row, "Pause", _toggle_pause)
	speed_button = _make_button(top_row, "Speed: 1x", _cycle_speed)
	sun_button = _make_button(top_row, "Sun: ON", _toggle_sun_overlay)
	sun_button.toggle_mode = true
	sun_button.button_pressed = true
	roof_button = _make_button(top_row, "Roofs: CUTAWAY", _toggle_roofs)
	roof_button.toggle_mode = true
	roof_button.button_pressed = false
	camera_button = _make_button(top_row, "Camera: Follow", _toggle_camera_follow)
	camera_button.custom_minimum_size.x = 118
	codex_button = _make_button(top_row, "Codex · I", _toggle_codex)
	codex_button.custom_minimum_size.x = 82
	silver_label = Label.new()
	silver_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	silver_label.add_theme_color_override("font_color", Color(0.80, 0.72, 0.55))
	top_row.add_child(silver_label)

	var left_panel := _make_panel()
	left_panel.anchor_left = 0.0
	left_panel.anchor_right = 0.0
	left_panel.anchor_top = 0.0
	left_panel.anchor_bottom = 0.0
	left_panel.offset_left = 12
	left_panel.offset_right = 265
	left_panel.offset_top = 74
	left_panel.offset_bottom = 355
	ui.add_child(left_panel)
	var left_column := VBoxContainer.new()
	left_column.add_theme_constant_override("separation", 5)
	left_panel.add_child(left_column)
	var sire_title := Label.new()
	sire_title.text = "THE FOUNDING VAMPIRE"
	sire_title.add_theme_color_override("font_color", Color(0.88, 0.73, 0.58))
	left_column.add_child(sire_title)
	vampire_label = Label.new()
	vampire_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vampire_label.add_theme_color_override("font_color", Color(0.80, 0.82, 0.86))
	left_column.add_child(vampire_label)
	health_bar = _make_bar(left_column, "Health")
	hunger_bar = _make_bar(left_column, "Hunger")
	blood_label = Label.new()
	blood_label.add_theme_color_override("font_color", Color(0.77, 0.34, 0.39))
	left_column.add_child(blood_label)
	power_label = Label.new()
	power_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	power_label.add_theme_color_override("font_color", Color(0.77, 0.72, 0.89))
	left_column.add_child(power_label)
	message_label = Label.new()
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_color_override("font_color", Color(0.91, 0.76, 0.53))
	left_column.add_child(message_label)

	# A compact chronicle shows broad tendencies and actual transformations,
	# but never exposes exact affinity scores or the next scheduled gain.
	var legacy_panel := _make_panel()
	legacy_panel.anchor_left = 0.0
	legacy_panel.anchor_right = 0.0
	legacy_panel.anchor_top = 0.0
	legacy_panel.anchor_bottom = 0.0
	legacy_panel.offset_left = 12
	legacy_panel.offset_right = 265
	legacy_panel.offset_top = 366
	legacy_panel.offset_bottom = 540
	ui.add_child(legacy_panel)
	var legacy_column := VBoxContainer.new()
	legacy_column.add_theme_constant_override("separation", 4)
	legacy_panel.add_child(legacy_column)
	var legacy_title := Label.new()
	legacy_title.text = "THE SHAPING OF BLOOD"
	legacy_title.add_theme_color_override("font_color", Color(0.88, 0.73, 0.58))
	legacy_title.add_theme_font_size_override("font_size", 13)
	legacy_column.add_child(legacy_title)
	lifestyle_label = Label.new()
	lifestyle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lifestyle_label.add_theme_color_override("font_color", Color(0.78, 0.79, 0.85))
	legacy_column.add_child(lifestyle_label)
	attributes_label = Label.new()
	attributes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	attributes_label.add_theme_font_size_override("font_size", 11)
	attributes_label.add_theme_color_override("font_color", Color(0.65, 0.70, 0.78))
	legacy_column.add_child(attributes_label)
	chronicle_label = Label.new()
	chronicle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chronicle_label.add_theme_color_override("font_color", Color(0.91, 0.76, 0.53))
	legacy_column.add_child(chronicle_label)

	var info_panel := _make_panel()
	info_panel.anchor_left = 1.0
	info_panel.anchor_right = 1.0
	info_panel.anchor_top = 0.0
	info_panel.anchor_bottom = 0.0
	info_panel.offset_left = -245
	info_panel.offset_right = -12
	info_panel.offset_top = 74
	info_panel.offset_bottom = 408
	ui.add_child(info_panel)
	var info_column := VBoxContainer.new()
	info_column.add_theme_constant_override("separation", 5)
	info_panel.add_child(info_column)
	info_title_label = Label.new()
	info_title_label.text = "SELECTED TILE"
	info_title_label.add_theme_color_override("font_color", Color(0.88, 0.82, 0.73))
	info_title_label.add_theme_font_size_override("font_size", 13)
	info_column.add_child(info_title_label)
	selected_label = Label.new()
	selected_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selected_label.add_theme_color_override("font_color", Color(0.80, 0.82, 0.86))
	info_column.add_child(selected_label)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color(0.92, 0.72, 0.50))
	status_label.custom_minimum_size.y = 72
	info_column.add_child(status_label)

	var social_actions := HBoxContainer.new()
	social_actions.add_theme_constant_override("separation", 4)
	info_column.add_child(social_actions)
	bribe_button = _make_button(social_actions, "Bribe · 10s", _social_bribe)
	bribe_button.custom_minimum_size.x = 68
	bribe_button.tooltip_text = "Spend 10 silver: increase trust and loyalty, slightly reduce suspicion."
	intimidate_button = _make_button(social_actions, "Intimidate", _social_intimidate)
	intimidate_button.custom_minimum_size.x = 72
	intimidate_button.tooltip_text = "Use Might and Presence to increase fear. This also damages trust and increases suspicion."
	enthrall_button = _make_button(social_actions, "Enthrall", _social_enthrall)
	enthrall_button.custom_minimum_size.x = 68
	enthrall_button.tooltip_text = "Attempt to bind this villager. High Presence, trust and low suspicion improve the chance."

	servant_duty_row = HBoxContainer.new()
	servant_duty_row.add_theme_constant_override("separation", 6)
	servant_duty_row.visible = false
	info_column.add_child(servant_duty_row)
	var duty_caption := Label.new()
	duty_caption.text = "Broad duty:"
	duty_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	servant_duty_row.add_child(duty_caption)
	servant_duty_option = OptionButton.new()
	servant_duty_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for duty_name in SettlementModel.DUTIES:
		servant_duty_option.add_item(str(SettlementModel.DUTY_NAMES[duty_name]))
	servant_duty_option.item_selected.connect(_on_servant_duty_selected)
	servant_duty_row.add_child(servant_duty_option)

	var bottom_panel := _make_panel()
	bottom_panel.anchor_left = 0.0
	bottom_panel.anchor_right = 1.0
	bottom_panel.anchor_top = 1.0
	bottom_panel.anchor_bottom = 1.0
	bottom_panel.offset_left = 12
	bottom_panel.offset_right = -12
	bottom_panel.offset_top = -82
	bottom_panel.offset_bottom = -12
	ui.add_child(bottom_panel)
	var build_column := VBoxContainer.new()
	build_column.add_theme_constant_override("separation", 3)
	bottom_panel.add_child(build_column)
	var build_row := HBoxContainer.new()
	build_row.add_theme_constant_override("separation", 7)
	build_column.add_child(build_row)
	tool_label = Label.new()
	tool_label.text = "BUILD"
	tool_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tool_label.add_theme_color_override("font_color", Color(0.86, 0.79, 0.68))
	build_row.add_child(tool_label)
	_add_tool_button(build_row, "select", "1 Select")
	_add_tool_button(build_row, "floor", "2 Floor")
	_add_tool_button(build_row, "wall", "3 Wall")
	_add_tool_button(build_row, "door", "4 Door")
	_add_tool_button(build_row, "roof", "5 Roof")
	_add_tool_button(build_row, "erase", "6 Erase")
	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_row.add_child(bottom_spacer)
	grid_button = _make_button(build_row, "Grid: ON", _toggle_grid)
	grid_button.toggle_mode = true
	grid_button.button_pressed = true
	var help := Label.new()
	help.text = "WASD: move   ·   Click villager: inspect   ·   Bribe / Intimidate / Enthrall: social actions   ·   C: cycle gift   ·   Q: use gift   ·   I: codex"
	help.add_theme_font_size_override("font_size", 11)
	help.add_theme_color_override("font_color", Color(0.64, 0.67, 0.73))
	build_column.add_child(help)

	_update_clock_labels()

func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.065, 0.09, 0.95)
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
	button.custom_minimum_size = Vector2(72, 30)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _make_bar(parent: Node, bar_name: String) -> ProgressBar:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	parent.add_child(column)
	var label := Label.new()
	label.text = bar_name
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.67, 0.70, 0.76))
	column.add_child(label)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 12
	bar.show_percentage = false
	column.add_child(bar)
	return bar

func _add_tool_button(parent: Node, tool_id: String, button_text: String) -> void:
	var button := Button.new()
	button.text = button_text
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(82, 30)
	button.pressed.connect(_set_tool.bind(tool_id))
	parent.add_child(button)
	tool_buttons[tool_id] = button

func _set_tool(tool_id: String) -> void:
	current_tool = tool_id
	for key in tool_buttons.keys():
		var button: Button = tool_buttons[key]
		button.button_pressed = str(key) == tool_id
	if tool_label != null:
		tool_label.text = "TOOL: %s" % tool_id.to_upper()

func _handle_map_click(world_position: Vector2) -> void:
	var cell := _world_to_cell(world_position)
	if not _is_in_bounds(cell):
		return
	selected_cell = cell
	if current_tool == "select":
		var clicked_villager: Node2D
		if settlement != null:
			clicked_villager = settlement.call("find_person_at", world_position)
		_set_selected_villager(clicked_villager)
		_update_selection_details()
		_refresh_overlay()
		return
	_set_selected_villager(null)
	match current_tool:
		"floor": floors_layer.set_cell(cell, 0, Vector2i(2, 0))
		"wall": structures_layer.set_cell(cell, 0, Vector2i(3, 0))
		"door": structures_layer.set_cell(cell, 0, Vector2i(4, 0))
		"roof": roofs_layer.set_cell(cell, 0, Vector2i(5, 0))
		"erase":
			floors_layer.erase_cell(cell)
			structures_layer.erase_cell(cell)
			roofs_layer.erase_cell(cell)
	_rebuild_wall_collisions()
	_update_environment(true)
	_update_selection_details()


func _set_selected_villager(villager: Node2D) -> void:
	selected_villager = villager
	if settlement != null:
		settlement.call("set_selected_actor", selected_villager)

func _update_villager_details() -> void:
	var person: Dictionary = settlement.call("get_person_data", selected_villager)
	if person.is_empty():
		_set_selected_villager(null)
		return
	info_title_label.text = "VILLAGER · %s" % str(person.get("occupation", "Peasant")).to_upper()
	var household := str(person.get("household", "Unknown"))
	var duty_text := ""
	if bool(person.get("enthralled", false)):
		duty_text = "\nCoven duty: %s" % str(SettlementModel.DUTY_NAMES.get(str(person.get("duty", "household")), "Household"))
	var bond_mean := SettlementModel.get_household_bond_mean(person)
	selected_label.text = "%s\nHousehold: %s\nRoutine: %s\nHousehold bonds: %d/100" % [
		str(person.get("name", "Unknown")),
		household,
		str(person.get("routine_state", "home")).capitalize(),
		roundi(bond_mean)
	] + duty_text
	status_label.text = "To the sire — %s\nTrust %d · Fear %d · Suspicion %d · Loyalty %d\nNeeds — Hunger %d · Fatigue %d · Safety %d · Morale %d\n%s" % [
		SettlementModel.get_relationship_description(person),
		roundi(float(person.get("trust", 0.0))),
		roundi(float(person.get("fear", 0.0))),
		roundi(float(person.get("suspicion", 0.0))),
		roundi(float(person.get("loyalty", 0.0))),
		roundi(float(person.get("hunger", 0.0))),
		roundi(float(person.get("fatigue", 0.0))),
		roundi(float(person.get("safety", 0.0))),
		roundi(float(person.get("morale", 0.0))),
		str(person.get("memory", ""))
	]
	var in_range: bool = player.global_position.distance_to(selected_villager.global_position) <= 112.0
	var enthralled: bool = bool(person.get("enthralled", false))
	bribe_button.visible = not enthralled
	intimidate_button.visible = not enthralled
	enthrall_button.visible = not enthralled
	bribe_button.disabled = not in_range or estate_silver < SettlementModel.BRIBE_COST
	intimidate_button.disabled = not in_range
	enthrall_button.disabled = not in_range
	bribe_button.tooltip_text = "Requires proximity and 10 silver. Current treasury: %d." % estate_silver
	if not in_range:
		intimidate_button.tooltip_text = "Move within 112 pixels to intimidate this villager."
		enthrall_button.tooltip_text = "Move within 112 pixels to attempt enthrallment."
	servant_duty_row.visible = enthralled
	if enthralled:
		var selected_duty := SettlementModel.DUTIES.find(str(person.get("duty", "household")))
		servant_duty_option.select(maxi(0, selected_duty))

func _social_bribe() -> void:
	_perform_villager_action("bribe")

func _social_intimidate() -> void:
	_perform_villager_action("intimidate")

func _social_enthrall() -> void:
	_perform_villager_action("enthrall")

func _perform_villager_action(action: String) -> void:
	if selected_villager == null or not is_instance_valid(selected_villager):
		return
	if player.global_position.distance_to(selected_villager.global_position) > 112.0:
		player.last_message = "You must stand closer to the villager."
		_update_vampire_ui()
		return
	var current_attributes: Dictionary = player.attributes.duplicate(true)
	current_attributes["presence"] = player.get_effective_presence()
	current_attributes["stealth"] = player.get_effective_stealth()
	var result: Dictionary = settlement.call("perform_social_action", selected_villager, action, current_attributes, estate_silver)
	if bool(result.get("success", false)):
		estate_silver -= int(result.get("cost", 0))
		var practice_action := action
		player.record_lifestyle_event(practice_action)
	player.last_message = str(result.get("message", "The villager does not respond."))
	_update_vampire_ui()
	_update_selection_details()

func _on_servant_duty_selected(index: int) -> void:
	if selected_villager == null or settlement == null:
		return
	if index < 0 or index >= SettlementModel.DUTIES.size():
		return
	var duty := SettlementModel.DUTIES[index]
	settlement.call("assign_servant_duty", selected_villager, duty)
	_update_selection_details()

func _get_power_description(power_key: String) -> String:
	for entry in VampireCodex.get_power_entries():
		if str(entry.get("key", "")) == power_key:
			return "%s — %s" % [str(entry.get("name", power_key)), str(entry.get("description", ""))]
	return "The effect of this gift is not recorded in the current codex."

func _toggle_codex() -> void:
	if codex_overlay != null and is_instance_valid(codex_overlay):
		codex_overlay.queue_free()
		codex_overlay = null
		return
	_build_codex_overlay()

func _build_codex_overlay() -> void:
	codex_overlay = Control.new()
	codex_overlay.name = "VampireCodexOverlay"
	codex_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	interface_layer.add_child(codex_overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.018, 0.028, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	codex_overlay.add_child(shade)

	var panel := _make_panel()
	panel.anchor_left = 0.08
	panel.anchor_right = 0.92
	panel.anchor_top = 0.07
	panel.anchor_bottom = 0.93
	codex_overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)

	var header := HBoxContainer.new()
	content.add_child(header)
	var title := Label.new()
	title.text = "THE VAMPIRE'S CODEX  //  ATTRIBUTES & BLOODLINE GIFTS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.90, 0.78, 0.63))
	header.add_child(title)
	var close := Button.new()
	close.text = "Close  [I]"
	close.pressed.connect(_toggle_codex)
	header.add_child(close)
	var intro := Label.new()
	intro.text = "Full mechanical descriptions. Durations and costs are in in-game minutes and stored human-blood units unless otherwise stated."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	content.add_child(intro)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("separation", 8)
	scroll.add_child(entries)

	_add_codex_section(entries, "ATTRIBUTES", "Base attributes describe the vampire's capabilities. The numbers shown on the estate HUD are current values.")
	for stat in VampireCodex.get_attribute_entries():
		_add_codex_entry(entries, str(stat["name"]), str(stat["description"]))
	_add_codex_section(entries, "BLOODLINE GIFTS", "Only gifts already unlocked can be cycled with C. Q activates the currently selected gift. All listed cooldowns are 90 in-game minutes.")
	for gift in VampireCodex.get_power_entries():
		_add_codex_entry(entries, "%s · %s" % [str(gift["bloodline"]), str(gift["name"])], str(gift["description"]))
	_add_codex_section(entries, "HUMAN RELATIONS", "Villagers keep separate measures of trust, fear, suspicion and loyalty. High Presence, trust and fear help enthrallment; high human Will and suspicion resist it. Stealth reduces how quickly an observed vampire attracts suspicion.")
	_add_codex_entry(entries, "Bribery", "Costs 10 silver. Increases trust and loyalty, slightly reduces suspicion. Can only be used nearby.")
	_add_codex_entry(entries, "Intimidation", "Uses the sire's Presence and Might against the villager's Will. It increases fear and a little loyalty, but also damages trust and raises suspicion.")
	_add_codex_entry(entries, "Enthrallment", "A social influence check, not a guaranteed action. Presence is the strongest contributor. Trust and fear help; suspicion and human Will resist. Failure raises suspicion.")
	_add_codex_section(entries, "SIMULATION LIMITS", "M4 includes daily schedules, basic needs, household bonds, and local rumor spread. Villagers currently use simple waypoint movement, not full obstacle-aware pathfinding. Their jobs do not yet produce a complete economy.")

func _add_codex_section(parent: VBoxContainer, heading: String, description: String) -> void:
	var title := Label.new()
	title.text = heading
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.88, 0.72, 0.53))
	parent.add_child(title)
	var body := Label.new()
	body.text = description
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(body)

func _add_codex_entry(parent: VBoxContainer, heading: String, description: String) -> void:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.12, 0.95)
	style.border_color = Color(0.24, 0.22, 0.22, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	card.add_child(column)
	var title := Label.new()
	title.text = heading
	title.add_theme_color_override("font_color", Color(0.89, 0.83, 0.73))
	column.add_child(title)
	var body := Label.new()
	body.text = description
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_color_override("font_color", Color(0.75, 0.77, 0.82))
	column.add_child(body)


func _interact_feed() -> void:
	if player == null or player.is_dead or player.is_resting:
		return
	var distance: float = player.global_position.distance_to(_cell_center(BLOOD_CACHE_CELL))
	if distance > 84.0:
		player.last_message = "The sealed blood vault is in the western crypt wing."
		return
	player.feed_from_stored_blood()
	_update_vampire_ui()

func _toggle_rest() -> void:
	if player == null or player.is_dead:
		return
	if player.is_resting:
		player.end_rest()
		_update_vampire_ui()
		return
	var distance: float = player.global_position.distance_to(_cell_center(CRYPT_CELL))
	if distance > 54.0:
		player.last_message = "You must return to your founding crypt before resting."
		_update_vampire_ui()
		return
	player.begin_rest()
	if not player.requires_sleep:
		player.last_message = "The Eclipsed do not need sleep, but may enter voluntary crypt-rest to recover."
	_update_vampire_ui()


func _cycle_bloodline_power() -> void:
	if player == null:
		return
	player.cycle_bloodline_power()
	_update_vampire_ui()


func _use_bloodline_power() -> void:
	if player != null:
		player.activate_power()
		_update_vampire_ui()

func _update_vampire_ui() -> void:
	if player == null or vampire_label == null:
		return
	vampire_label.text = "%s\n%s · %s" % [
		player.sire_name,
		player.profile.get("presentation", "Sire"),
		player.bloodline
	]
	health_bar.max_value = player.max_health
	health_bar.value = maxf(0.0, player.health)
	hunger_bar.max_value = 100.0
	hunger_bar.value = player.hunger
	blood_label.text = "Stored human blood: %d" % player.blood_stock
	var power_name := _power_display_name(str(player.power_key))
	var cooldown_text := "Ready" if player.power_cooldown_minutes <= 0.0 else "%d min" % ceili(player.power_cooldown_minutes)
	power_label.text = "Q · %s\nGift: %s  ·  C: cycle" % [power_name, cooldown_text]
	power_label.tooltip_text = _get_power_description(str(player.power_key))
	var settlement_summary: Dictionary = settlement.call("get_population_summary") if settlement != null else {}
	silver_label.text = "Silver: %d · Residents: %d · Bound: %d" % [
		estate_silver,
		int(settlement_summary.get("population", 0)),
		int(settlement_summary.get("enthralled", 0))
	]
	silver_label.tooltip_text = "Village: %d residents · %d enthralled · %d fearful · %d suspicious" % [
		int(settlement_summary.get("population", 0)),
		int(settlement_summary.get("enthralled", 0)),
		int(settlement_summary.get("fearful", 0)),
		int(settlement_summary.get("suspicious", 0))
	]
	var hunger_state: String = player.get_current_hunger_label()
	var status: String = hunger_state
	if player.is_resting:
		status = "RESTING"
	elif player.is_dead:
		status = "DESTROYED"
	message_label.text = "%s\n%s" % [status, player.last_message]
	if player.is_legendary:
		message_label.text += "\nAUTHORITY ALERT: HIGH · Safe houses: %d" % int(player.profile.get("safe_house_count", 3))

	var progression: Dictionary = player.get_lifestyle_summary()
	lifestyle_label.text = "%s\n%s" % [
		str(progression.get("awakening", "Unawakened")),
		str(progression.get("forecast", "Your nature is still taking shape."))
	]
	var stats: Dictionary = player.attributes
	attributes_label.text = "MIG %d · AGI %d · END %d\nPRE %d · WILL %d · STL %d" % [
		int(stats.get("might", 4)),
		int(stats.get("agility", 4)),
		int(stats.get("endurance", 4)),
		int(stats.get("presence", 4)),
		int(stats.get("will", 4)),
		int(stats.get("stealth", 4))
	]
	chronicle_label.text = str(progression.get("latest_transformation", "Your bloodline has not yet changed."))
	var latest_unlock := str(progression.get("latest_unlock", ""))
	if not latest_unlock.is_empty():
		chronicle_label.text += "\nNew gift: %s" % latest_unlock

func _power_display_name(power_key: String) -> String:
	var names := {
		"ferox_surge": "Predator's Surge", "ferox_apex": "Apex Hunt", "ferox_ironhide": "Ironhide",
		"sovereign_presence": "Imperious Bearing", "sovereign_crown": "Crown of Command", "sovereign_writ": "Voice of the Throne",
		"sanguine_mend": "Blood Mend", "sanguine_renewal": "Crimson Renewal", "sanguine_tide": "Blood Tide",
		"veil_step": "Umbral Step", "veil_mist": "Mist Passage", "veil_wraith": "Wraith Form",
		"eclipsed_vigil": "Long Vigil", "eclipsed_dawn": "Dawn-Treader", "eclipsed_stillness": "Stillness Beyond Sleep"
	}
	return str(names.get(power_key, "Unknown gift"))


func _toggle_camera_follow() -> void:
	if player == null:
		return
	camera_controller.toggle_follow(camera, player.global_position)
	_update_camera_button()

func _update_camera_button() -> void:
	if camera_button == null:
		return
	camera_button.text = "Camera: Follow" if camera_controller.follow_enabled else "Camera: Free"
	camera_button.tooltip_text = "Following the sire. Middle/right-drag to look around." if camera_controller.follow_enabled else "Free camera. Press F or click to recenter on the sire."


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
		roof_button.text = "Roofs: ON" if show_roofs else "Roofs: CUTAWAY"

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

func _is_night() -> bool:
	var hour := float(game_minute) / 60.0
	return hour >= SUNSET_HOUR or hour < SUNRISE_HOUR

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
	canvas_modulate.color = night_tint.lerp(day_tint, clampf(daylight_strength * 0.92 + 0.08, 0.0, 1.0))
	if player != null:
		player.set_world_time_is_night(_is_night())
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
		MAP_SIZE, roof_cells, structure_cells, sun_direction, daylight_strength
	)

func _refresh_overlay() -> void:
	if sun_overlay != null:
		sun_overlay.configure(MAP_SIZE, exposed_cells, selected_cell, show_sun_overlay, show_grid)

func _update_selection_details() -> void:
	if selected_label == null or status_label == null:
		return
	if selected_villager != null and is_instance_valid(selected_villager) and settlement != null:
		_update_villager_details()
		return
	info_title_label.text = "SELECTED TILE"
	if bribe_button != null:
		bribe_button.visible = false
		intimidate_button.visible = false
		enthrall_button.visible = false
		servant_duty_row.visible = false
	if selected_cell.x < 0:
		selected_label.text = "No tile selected."
		status_label.text = ""
		return
	var parts: Array[String] = []
	parts.append("Grid: %d, %d" % [selected_cell.x, selected_cell.y])
	parts.append("Ground: %s" % _ground_name(selected_cell))
	parts.append("Floor: %s" % ("Stone" if floors_layer.get_cell_source_id(selected_cell) != -1 else "None"))
	parts.append("Structure: %s" % _structure_name(selected_cell))
	parts.append("Roof: %s" % ("Yes" if roofs_layer.get_cell_source_id(selected_cell) != -1 else "No"))
	if selected_cell == CRYPT_CELL:
		parts.append("Zone: Founding Crypt")
	if selected_cell == BLOOD_CACHE_CELL:
		parts.append("Object: Sealed Blood Vault")
	selected_label.text = "\n".join(parts)
	if daylight_strength < 0.06:
		status_label.text = "Sunlight: none (night)"
	elif roofs_layer.get_cell_source_id(selected_cell) != -1:
		status_label.text = "Sunlight: protected by roof"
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

func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(float(cell.x * TILE_SIZE.x) + 16.0, float(cell.y * TILE_SIZE.y) + 16.0)

func _world_to_cell(world_position: Vector2) -> Vector2i:
	return Vector2i(floori(world_position.x / TILE_SIZE.x), floori(world_position.y / TILE_SIZE.y))

func _is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < MAP_SIZE.x and cell.y < MAP_SIZE.y
