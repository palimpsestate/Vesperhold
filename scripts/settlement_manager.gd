extends Node2D
## Owns the starter village population, schedules, social simulation and visible cottages.

const SettlementModel = preload("res://scripts/settlement_model.gd")
const VillagerScript = preload("res://scripts/settlement_villager.gd")
const TILE_SIZE: float = 32.0
const VILLAGER_SELECT_RADIUS: float = 18.0

var people: Array[Dictionary] = []
var actors: Array[Node2D] = []
var social_minute_accumulator: int = 0
var last_hour: int = -1

func _ready() -> void:
	z_index = 2

func initialize_population(start_hour: int) -> void:
	people = SettlementModel.create_demo_population()
	for index in range(people.size()):
		var actor := Node2D.new()
		actor.set_script(VillagerScript)
		add_child(actor)
		var offset := Vector2(-8.0 if index % 2 == 0 else 8.0, 4.0 if index % 2 == 0 else -4.0)
		actor.call("configure", people[index], offset)
		actors.append(actor)
		actor.call("refresh_routine", start_hour)
	last_hour = start_hour
	queue_redraw()

func advance_simulation(minutes: int, game_minute: int, vampire_position: Vector2, vampire_stealth: int, daylight: bool) -> void:
	if minutes <= 0:
		return
	var hour := floori(float(game_minute) / 60.0)
	for index in range(people.size()):
		var person: Dictionary = people[index]
		var previous_routine := str(person.get("routine_state", ""))
		SettlementModel.advance_person(person, minutes, hour)
		var current_routine := str(person.get("routine_state", ""))
		if previous_routine != current_routine or hour != last_hour:
			actors[index].call("refresh_routine", hour)
		var actor_position: Vector2 = actors[index].global_position
		if actor_position.distance_to(vampire_position) <= 160.0:
			SettlementModel.observe_vampire(person, daylight, vampire_stealth, minutes)
		social_minute_accumulator += 0 # single shared accumulator advanced below
	social_minute_accumulator += minutes
	while social_minute_accumulator >= 60:
		social_minute_accumulator -= 60
		SettlementModel.simulate_social_hour(people)
	last_hour = hour

func find_person_at(world_position: Vector2) -> Node2D:
	var closest: Node2D
	var closest_distance := VILLAGER_SELECT_RADIUS
	for actor in actors:
		var distance := actor.global_position.distance_to(world_position)
		if distance <= closest_distance:
			closest = actor
			closest_distance = distance
	return closest

func set_selected_actor(selected_actor: Node2D) -> void:
	for actor in actors:
		actor.call("set_selected", actor == selected_actor)

func get_person_data(actor: Node2D) -> Dictionary:
	if actor == null:
		return {}
	var index := actors.find(actor)
	if index < 0 or index >= people.size():
		return {}
	return people[index]

func perform_social_action(actor: Node2D, action: String, vampire_attributes: Dictionary, silver: int) -> Dictionary:
	var person := get_person_data(actor)
	if person.is_empty():
		return {"success": false, "message": "No villager is selected.", "cost": 0}
	match action:
		"bribe":
			return SettlementModel.apply_bribe(person, silver)
		"intimidate":
			var result := SettlementModel.apply_intimidation(
				person,
				int(vampire_attributes.get("presence", 4)),
				int(vampire_attributes.get("might", 4))
			)
			result["cost"] = 0
			return result
		"enthrall":
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			var roll := rng.randf_range(-8.0, 8.0)
			var result := SettlementModel.apply_enthrall(
				person,
				int(vampire_attributes.get("presence", 4)),
				int(vampire_attributes.get("will", 4)),
				int(vampire_attributes.get("stealth", 4)),
				roll
			)
			result["cost"] = 0
			return result
	return {"success": false, "message": "Unknown social action.", "cost": 0}

func assign_servant_duty(actor: Node2D, duty: String) -> bool:
	var person := get_person_data(actor)
	if person.is_empty():
		return false
	var success := SettlementModel.assign_duty(person, duty)
	if success:
		var hour := last_hour
		var index := actors.find(actor)
		actor.call("refresh_routine", hour)
	return success

func get_population_summary() -> Dictionary:
	var enthralled_count := 0
	var fearful_count := 0
	var suspicious_count := 0
	for person in people:
		if bool(person.get("enthralled", false)):
			enthralled_count += 1
		if float(person.get("fear", 0.0)) >= 50.0:
			fearful_count += 1
		if float(person.get("suspicion", 0.0)) >= 55.0:
			suspicious_count += 1
	return {
		"population": people.size(),
		"enthralled": enthralled_count,
		"fearful": fearful_count,
		"suspicious": suspicious_count
	}

func _process(delta: float) -> void:
	for actor in actors:
		actor.call("advance_motion", delta)

func _draw() -> void:
	_draw_cottage(Vector2i(7, 24), Color(0.34, 0.28, 0.23))
	_draw_cottage(Vector2i(32, 24), Color(0.29, 0.32, 0.28))
	_draw_cottage(Vector2i(7, 27), Color(0.35, 0.30, 0.25))
	_draw_cottage(Vector2i(32, 27), Color(0.32, 0.27, 0.27))
	draw_string(ThemeDB.fallback_font, Vector2(20 * TILE_SIZE - 42, 22 * TILE_SIZE - 15), "VILLAGE GREEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.83, 0.78, 0.66))

func _draw_cottage(cell: Vector2i, wall_color: Color) -> void:
	var center := Vector2(float(cell.x) * TILE_SIZE + 16.0, float(cell.y) * TILE_SIZE + 16.0)
	draw_rect(Rect2(center + Vector2(-15, -10), Vector2(30, 22)), wall_color)
	draw_colored_polygon(
		PackedVector2Array([
			center + Vector2(-19, -9),
			center + Vector2(0, -24),
			center + Vector2(19, -9)
		]),
		Color(0.22, 0.17, 0.17)
	)
	draw_rect(Rect2(center + Vector2(-3, 1), Vector2(7, 11)), Color(0.14, 0.12, 0.12))
	draw_rect(Rect2(center + Vector2(-12, -5), Vector2(5, 5)), Color(0.72, 0.58, 0.39))
