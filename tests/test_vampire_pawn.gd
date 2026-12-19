extends SceneTree
## Headless behavior tests for the founding vampire pawn.

const PawnScript = preload("res://scripts/vampire_pawn.gd")
const VampireRules = preload("res://scripts/vampire_rules.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	# Physics queries such as CharacterBody2D.test_move require the test pawn
	# to have entered the SceneTree before the behavior test invokes them.
	await process_frame
	_test_feeding_consumes_stored_blood()
	_test_empty_blood_stock_blocks_feeding()
	_test_sunlight_damages_vampire()
	_test_eclipsed_suffers_less_sun_damage()
	_test_crypt_rest_recovers_health()
	_test_sanguine_power_consumes_blood_and_heals()
	_test_feeding_records_lifestyle()
	_test_power_use_drives_growth_and_unlocks()
	_test_ironhide_endurance_buff_matches_codex()
	_test_wraith_form_stealth_buff_matches_codex()
	print("\nVampire pawn tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)

func _test_feeding_consumes_stored_blood() -> void:
	var pawn := _create_pawn("Sovereign")
	pawn.hunger = 70.0
	var before_stock: int = pawn.blood_stock
	var result: bool = pawn.feed_from_stored_blood()
	_check(result, "vampire can feed from stored blood")
	_check(pawn.blood_stock == before_stock - 25, "feeding consumes 25 stored blood units")
	_check(pawn.hunger == 22.0, "feeding sharply reduces hunger")
	pawn.queue_free()

func _test_empty_blood_stock_blocks_feeding() -> void:
	var pawn := _create_pawn("Sovereign")
	pawn.hunger = 80.0
	pawn.blood_stock = 0
	var result: bool = pawn.feed_from_stored_blood()
	_check(not result, "feeding fails without stored blood")
	_check(pawn.hunger == 80.0, "failed feeding does not reduce hunger")
	pawn.queue_free()

func _test_sunlight_damages_vampire() -> void:
	var pawn := _create_pawn("Ferox")
	var before_health: float = pawn.health
	pawn.advance_simulation(10, true, 1.0, true)
	_check(pawn.health < before_health, "direct sunlight damages an exposed vampire")
	pawn.queue_free()

func _test_eclipsed_suffers_less_sun_damage() -> void:
	var normal := _create_pawn("Sovereign")
	var eclipsed := _create_pawn("Eclipsed")
	normal.advance_simulation(10, true, 1.0, true)
	eclipsed.advance_simulation(10, true, 1.0, true)
	var normal_damage: float = normal.max_health - normal.health
	var eclipsed_damage: float = eclipsed.max_health - eclipsed.health
	_check(eclipsed_damage < normal_damage, "Eclipsed line takes less sunlight damage")
	normal.queue_free()
	eclipsed.queue_free()

func _test_crypt_rest_recovers_health() -> void:
	var pawn := _create_pawn("Sovereign")
	pawn.health -= 30.0
	var before_health: float = pawn.health
	pawn.begin_rest()
	pawn.advance_simulation(60, false, 0.0, false)
	_check(pawn.health > before_health, "crypt rest restores health")
	pawn.queue_free()

func _test_sanguine_power_consumes_blood_and_heals() -> void:
	var pawn := _create_pawn("Sanguine")
	pawn.health -= 35.0
	var before_health: float = pawn.health
	var before_blood: int = pawn.blood_stock
	var result: bool = pawn.activate_power()
	_check(result, "Sanguine can activate Blood Mend")
	_check(pawn.health > before_health, "Blood Mend restores health")
	_check(pawn.blood_stock == before_blood - 15, "Blood Mend consumes stored blood")
	pawn.queue_free()

func _test_feeding_records_lifestyle() -> void:
	var pawn := _create_pawn("Sovereign")
	pawn.hunger = 70.0
	_check(pawn.feed_from_stored_blood(), "feeding action succeeds for lifestyle tracking")
	_check(int(pawn.lifestyle.affinities["predation"]) == 1, "feeding contributes to predatory lifestyle")
	pawn.queue_free()

func _test_power_use_drives_growth_and_unlocks() -> void:
	var pawn := _create_pawn("Sanguine")
	var starting_will: int = int(pawn.attributes["will"])
	for use_index in range(3):
		if use_index > 0:
			pawn.advance_simulation(90, false, 0.0, false)
		_check(pawn.activate_power(), "Sanguine power activation records a lived behavior")
	_check(pawn.lifestyle.unlocked_powers.has("sanguine_tide"), "bloodcraft practice unlocks Blood Tide automatically")
	_check(pawn.lifestyle.awakening_count == 1, "repeated bloodcraft practice triggers an awakening")
	_check(int(pawn.attributes["will"]) > starting_will, "the Sanguine sire automatically gains Will from bloodcraft")
	_check(pawn.cycle_bloodline_power() == "sanguine_tide", "newly earned power can be cycled into active use")
	pawn.queue_free()


func _test_ironhide_endurance_buff_matches_codex() -> void:
	var pawn := _create_pawn("Ferox")
	pawn.power_key = "ferox_ironhide"
	var starting_max_health: float = pawn.max_health
	var starting_endurance: int = pawn.get_effective_endurance()
	_check(pawn.activate_power(), "Ironhide activates successfully")
	_check(pawn.get_effective_endurance() == starting_endurance + 3, "Ironhide grants +3 effective Endurance")
	_check(pawn.max_health == starting_max_health + 30.0, "Ironhide adds 30 maximum health while active")
	pawn.advance_simulation(90, false, 0.0, false)
	_check(pawn.max_health == starting_max_health, "Ironhide maximum-health bonus expires after 90 in-game minutes")
	_check(pawn.get_effective_endurance() == starting_endurance, "Ironhide Endurance bonus expires with its duration")
	pawn.queue_free()

func _test_wraith_form_stealth_buff_matches_codex() -> void:
	var pawn := _create_pawn("Veilborn")
	pawn.power_key = "veil_wraith"
	pawn.facing = Vector2.RIGHT
	var starting_stealth: int = pawn.get_effective_stealth()
	var result: bool = pawn.activate_power()
	_check(result, "Wraith Form activates successfully")
	_check(pawn.get_effective_stealth() == starting_stealth + 5, "Wraith Form grants +5 effective Stealth")
	pawn.advance_simulation(60, false, 0.0, false)
	_check(pawn.get_effective_stealth() == starting_stealth, "Wraith Form Stealth bonus expires after 60 in-game minutes")
	pawn.queue_free()

func _create_pawn(bloodline: String) -> CharacterBody2D:
	var profile := VampireRules.build_profile(
		"Test Sire",
		"Father",
		bloodline,
		{"might": 4, "agility": 4, "endurance": 4, "presence": 4, "will": 4, "stealth": 4},
		[],
		""
	)
	var pawn := CharacterBody2D.new()
	pawn.set_script(PawnScript)
	root.add_child(pawn)
	pawn.configure(profile)
	return pawn
