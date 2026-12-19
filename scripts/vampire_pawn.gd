extends CharacterBody2D
## Player-controlled founding vampire. Movement is direct and grid-aware via world collisions.

const MOVE_SPEED_BASE: float = 118.0
const HUNGER_PER_GAME_MINUTE: float = 0.012
const SUN_DAMAGE_PER_GAME_MINUTE: float = 0.72
const STARVATION_DAMAGE_PER_GAME_MINUTE: float = 0.18
const FEED_BLOOD_COST: int = 25
const FEED_HUNGER_REDUCTION: float = 48.0
const NIGHT_TRAVEL_DISTANCE_FOR_PRACTICE: float = 384.0
const LifestyleProgression = preload("res://scripts/lifestyle_progression.gd")

var profile: Dictionary = {}
var sire_name: String = "Aldric Vesper"
var bloodline: String = "Sovereign"
var attributes: Dictionary = {}
var health: float = 130.0
var max_health: float = 130.0
var hunger: float = 30.0
var blood_stock: int = 60
var hunger_multiplier: float = 1.0
var sunlight_multiplier: float = 1.0
var requires_sleep: bool = true
var power_key: String = "sovereign_presence"
var is_legendary: bool = false
var starting_alertness: int = 0

var is_resting: bool = false
var is_dead: bool = false
var last_message: String = "You awaken beneath the old stones."
var active_buff_minutes: float = 0.0
var active_buff_kind: String = ""
var active_buff_strength: float = 0.0
var power_cooldown_minutes: float = 0.0
var facing: Vector2 = Vector2.DOWN
var move_speed_multiplier: float = 1.0
var presence_bonus: int = 0
var endurance_bonus: int = 0
var stealth_bonus: int = 0
var solar_ward_multiplier: float = 1.0
var hunger_suppression: float = 1.0
var lifestyle = LifestyleProgression.new()
var is_night_time: bool = false
var nocturnal_distance: float = 0.0
var sunlight_training_minutes: float = 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	queue_redraw()

func configure(new_profile: Dictionary) -> void:
	profile = new_profile.duplicate(true)
	sire_name = str(profile.get("name", "Aldric Vesper"))
	bloodline = str(profile.get("bloodline", "Sovereign"))
	attributes = profile.get("attributes", {}).duplicate(true)
	max_health = float(profile.get("max_health", 120.0))
	health = float(profile.get("health", max_health))
	hunger = float(profile.get("hunger", 30.0))
	blood_stock = int(profile.get("blood_stock", 60))
	hunger_multiplier = float(profile.get("hunger_multiplier", 1.0))
	sunlight_multiplier = float(profile.get("sunlight_damage_multiplier", 1.0))
	requires_sleep = bool(profile.get("requires_sleep", true))
	power_key = str(profile.get("power_key", ""))
	is_legendary = bool(profile.get("is_legendary", false))
	starting_alertness = int(profile.get("starting_alertness", 0))
	lifestyle = LifestyleProgression.new()
	lifestyle.configure(
		bloodline,
		attributes,
		power_key,
		str(profile.get("normal_power_key", ""))
	)
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if is_dead or is_resting:
		velocity = Vector2.ZERO
		return

	var input_vector := Vector2.ZERO
	if InputMap.has_action("move_left") and InputMap.has_action("move_right") and InputMap.has_action("move_up") and InputMap.has_action("move_down"):
		input_vector = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_vector.length_squared() > 0.01:
		facing = input_vector.normalized()
	var agility := int(attributes.get("agility", 4))
	var hunger_penalty := 1.0
	if hunger >= 90.0:
		hunger_penalty = 0.62
	elif hunger >= 70.0:
		hunger_penalty = 0.82
	velocity = input_vector.normalized() * MOVE_SPEED_BASE * (1.0 + float(agility - 4) * 0.055) * hunger_penalty * move_speed_multiplier
	var position_before_move := global_position
	move_and_slide()
	if is_night_time and input_vector.length_squared() > 0.01:
		nocturnal_distance += position_before_move.distance_to(global_position)
		while nocturnal_distance >= NIGHT_TRAVEL_DISTANCE_FOR_PRACTICE:
			nocturnal_distance -= NIGHT_TRAVEL_DISTANCE_FOR_PRACTICE
			_record_lifestyle_action("night_travel")

func set_world_time_is_night(is_night: bool) -> void:
	is_night_time = is_night

func advance_simulation(game_minutes: int, is_sun_exposed: bool, daylight_strength: float, is_daylight: bool) -> void:
	if is_dead or game_minutes <= 0:
		return

	var minutes := float(game_minutes)
	var hunger_gain := HUNGER_PER_GAME_MINUTE * hunger_multiplier * hunger_suppression * minutes
	hunger = clampf(hunger + hunger_gain, 0.0, 100.0)

	if power_cooldown_minutes > 0.0:
		power_cooldown_minutes = maxf(0.0, power_cooldown_minutes - minutes)
	if active_buff_minutes > 0.0:
		active_buff_minutes = maxf(0.0, active_buff_minutes - minutes)
		if active_buff_minutes <= 0.0:
			_clear_buff()

	if is_resting:
		health = minf(max_health, health + minutes * 0.10)
	elif is_sun_exposed and is_daylight and daylight_strength >= 0.06:
		var solar_damage := minutes * SUN_DAMAGE_PER_GAME_MINUTE * sunlight_multiplier * solar_ward_multiplier
		health -= solar_damage
		last_message = "Sunlight burns you for %.1f health." % solar_damage
		sunlight_training_minutes += minutes
		while sunlight_training_minutes >= 60.0:
			sunlight_training_minutes -= 60.0
			_record_lifestyle_action("sunlight_survival")
		if health <= 0.0:
			_die("Consumed by sunlight")

	if hunger >= 100.0 and not is_dead:
		var starvation_damage := minutes * STARVATION_DAMAGE_PER_GAME_MINUTE
		health -= starvation_damage
		last_message = "Starvation gnaws at your body."
		if health <= 0.0:
			_die("Destroyed by starvation")

func feed_from_stored_blood() -> bool:
	if is_dead:
		last_message = "The dead cannot feed."
		return false
	if blood_stock < FEED_BLOOD_COST:
		last_message = "The blood vault is empty."
		return false
	if hunger <= 8.0:
		last_message = "You are not hungry enough to feed."
		return false
	blood_stock -= FEED_BLOOD_COST
	hunger = maxf(0.0, hunger - FEED_HUNGER_REDUCTION)
	last_message = "You drink from the sealed human-blood reserve. Hunger recedes."
	_record_lifestyle_action("feed")
	return true

func begin_rest() -> bool:
	if is_dead or is_resting:
		return false
	is_resting = true
	last_message = "You withdraw into the crypt. Time passes quickly as you rest."
	_record_lifestyle_action("crypt_rest")
	return true

func end_rest() -> void:
	is_resting = false
	last_message = "You rise from the crypt, restored by the dark."

func activate_power() -> bool:
	if is_dead or is_resting:
		last_message = "You cannot invoke a bloodline gift now."
		return false
	if power_cooldown_minutes > 0.0:
		last_message = "Your bloodline gift needs time to recover."
		return false

	match power_key:
		"ferox_surge", "ferox_apex":
			_start_buff("speed", 1.75 if power_key == "ferox_surge" else 2.25, 30.0 if power_key == "ferox_surge" else 75.0)
			last_message = "Your feral blood surges. You move with predatory speed."
		"ferox_ironhide":
			_start_buff("endurance", 3.0, 90.0)
			health = minf(max_health, health + 22.0)
			last_message = "Your hide hardens; wounds begin to close."
		"sovereign_presence":
			_start_buff("presence", 4.0, 90.0)
			last_message = "Your will fills the room. Presence is heightened."
		"sovereign_crown":
			_start_buff("presence", 8.0, 180.0)
			last_message = "The Crown of Command awakens. Your authority becomes overwhelming."
		"sovereign_writ":
			_start_buff("presence", 12.0, 60.0)
			last_message = "The Voice of the Throne gathers all attention to you."
		"sanguine_mend", "sanguine_renewal":
			var cost := 15
			if blood_stock < cost:
				last_message = "Insufficient stored blood to fuel Blood Mend."
				return false
			blood_stock -= cost
			var healing := 26.0 if power_key == "sanguine_mend" else 52.0
			health = minf(max_health, health + healing)
			last_message = "Vitae threads through your wounds. Health restored by %.0f." % healing
		"sanguine_tide":
			if blood_stock < 15:
				last_message = "Insufficient stored blood to call the Blood Tide."
				return false
			blood_stock -= 15
			hunger = maxf(0.0, hunger - 72.0)
			last_message = "The Blood Tide quiets your hunger."
		"veil_step", "veil_mist", "veil_wraith":
			var tiles := 3 if power_key == "veil_step" else (8 if power_key == "veil_mist" else 11)
			var displacement := facing.normalized() * float(tiles * 32)
			if displacement.length_squared() < 1.0 or test_move(global_transform, displacement):
				last_message = "The shadow ahead is blocked."
				return false
			global_position += displacement
			if power_key == "veil_wraith":
				_start_buff("stealth", 5.0, 60.0)
			last_message = "You fold into shadow and emerge farther along your path."
		"eclipsed_vigil":
			_start_buff("hunger", 0.35, 120.0)
			health = minf(max_health, health + 8.0)
			last_message = "The Long Vigil steadies your body. Your already muted gifts stir."
		"eclipsed_dawn":
			_start_buff("solar", 0.20, 120.0)
			last_message = "You turn toward the day without fear. Sunlight resistance deepens."
		"eclipsed_stillness":
			_start_buff("hunger", 0.20, 180.0)
			health = minf(max_health, health + 24.0)
			last_message = "Stillness Beyond Sleep restores body and composure."
		_:
			last_message = "This bloodline gift is not yet known."
			return false

	power_cooldown_minutes = 90.0
	_record_lifestyle_action("power_use", power_key)
	return true

func cycle_bloodline_power() -> String:
	power_key = lifestyle.cycle_active_power()
	profile["power_key"] = power_key
	last_message = "You attune yourself to %s." % _power_display_name_for_pawn(power_key)
	return power_key

func get_lifestyle_summary() -> Dictionary:
	return lifestyle.get_public_summary()

func record_lifestyle_event(action: String) -> void:
	_record_lifestyle_action(action)

func _record_lifestyle_action(action: String, detail: String = "") -> void:
	var old_endurance := int(attributes.get("endurance", 4))
	var events: Array[Dictionary] = lifestyle.record_action(action, detail)
	attributes = lifestyle.attributes.duplicate(true)
	for event in events:
		if str(event.get("type", "")) == "awakening":
			var stat_key := str(event.get("stat", ""))
			if stat_key == "endurance":
				max_health += 10.0
				health = minf(max_health, health + 10.0)
			elif not stat_key.is_empty():
				last_message = "Your bloodline awakens. %s has increased." % stat_key.capitalize()
		elif str(event.get("type", "")) == "power":
			last_message = "A new bloodline gift awakens: %s." % str(event.get("name", "Unknown gift"))
	profile["attributes"] = attributes.duplicate(true)
	profile["max_health"] = max_health
	profile["health"] = health
	profile["power_key"] = power_key
	profile["progression"] = lifestyle.get_public_summary()
	if int(attributes.get("endurance", 4)) > old_endurance:
		profile["max_health"] = max_health
	queue_redraw()

func _power_display_name_for_pawn(key: String) -> String:
	return str(LifestyleProgression.POWER_DISPLAY_NAMES.get(key, key))

func get_effective_presence() -> int:
	return int(attributes.get("presence", 4)) + presence_bonus

func get_effective_endurance() -> int:
	return int(attributes.get("endurance", 4)) + endurance_bonus

func get_effective_stealth() -> int:
	return int(attributes.get("stealth", 4)) + stealth_bonus

func get_current_hunger_label() -> String:
	if hunger < 25.0:
		return "Sated"
	if hunger < 55.0:
		return "Hungry"
	if hunger < 80.0:
		return "Very hungry"
	if hunger < 100.0:
		return "Starving"
	return "Frenzied"

func _start_buff(kind: String, strength: float, duration_minutes: float) -> void:
	_clear_buff()
	active_buff_kind = kind
	active_buff_strength = strength
	active_buff_minutes = duration_minutes
	if kind == "speed":
		move_speed_multiplier = strength
	elif kind == "presence":
		presence_bonus = int(strength)
	elif kind == "endurance":
		endurance_bonus = int(strength)
		max_health += float(endurance_bonus * 10)
	elif kind == "stealth":
		stealth_bonus = int(strength)
	elif kind == "solar":
		solar_ward_multiplier = strength
	elif kind == "hunger":
		hunger_suppression = strength

func _clear_buff() -> void:
	if active_buff_kind == "endurance" and endurance_bonus > 0:
		max_health = maxf(1.0, max_health - float(endurance_bonus * 10))
		health = minf(health, max_health)
	active_buff_kind = ""
	active_buff_strength = 0.0
	move_speed_multiplier = 1.0
	presence_bonus = 0
	endurance_bonus = 0
	stealth_bonus = 0
	solar_ward_multiplier = 1.0
	hunger_suppression = 1.0

func _die(cause: String) -> void:
	is_dead = true
	is_resting = false
	velocity = Vector2.ZERO
	last_message = "Your unlife ends: %s." % cause

func _draw() -> void:
	# A compact readable placeholder sprite; replaceable by an animated pixel-art sheet later.
	var cloak := Color(0.12, 0.10, 0.17)
	var trim := Color(0.48, 0.11, 0.18)
	var skin := Color(0.72, 0.67, 0.62)
	var hair := Color(0.12, 0.10, 0.11)
	match bloodline:
		"Ferox": trim = Color(0.63, 0.27, 0.12)
		"Sovereign": trim = Color(0.62, 0.48, 0.25)
		"Sanguine": trim = Color(0.62, 0.08, 0.18)
		"Veilborn": trim = Color(0.31, 0.30, 0.56)
		"Eclipsed": trim = Color(0.57, 0.62, 0.68)
	draw_rect(Rect2(-8, -2, 16, 13), cloak)
	draw_rect(Rect2(-7, 7, 14, 5), trim)
	draw_rect(Rect2(-5, -12, 10, 10), skin)
	draw_rect(Rect2(-6, -14, 12, 5), hair)
	draw_rect(Rect2(-4, -5, 2, 2), Color(0.78, 0.07, 0.13))
	draw_rect(Rect2(2, -5, 2, 2), Color(0.78, 0.07, 0.13))
	draw_rect(Rect2(-1, -16, 2, 3), Color(0.82, 0.82, 0.86))
