extends SceneTree
## Unit and integration tests for M4 village schedules, needs, relationships and social actions.

const SettlementModel = preload("res://scripts/settlement_model.gd")
const SettlementManagerScript = preload("res://scripts/settlement_manager.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	_test_starter_population()
	_test_daily_schedules()
	_test_needs_and_household_relationships()
	_test_rumor_spread()
	_test_bribery()
	_test_intimidation()
	_test_enthrallment_formula()
	_test_servant_duties()
	_test_manager_spawns_selectable_villagers()
	print("\nSettlement model tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)

func _test_starter_population() -> void:
	var people := SettlementModel.create_demo_population()
	_check(people.size() == 8, "demo village begins with eight named residents")
	var ids: Dictionary = {}
	var households: Dictionary = {}
	for person in people:
		ids[str(person["id"])] = true
		households[str(person["household"])] = true
	_check(ids.size() == 8, "every resident has a unique identity")
	_check(households.size() == 4, "residents belong to four households")
	_check(people[0]["relationship_bonds"].size() == 1, "household members begin with an established social bond")
	_check(people[0]["trust"] < 25.0 and people[0]["suspicion"] < 15.0, "residents begin wary but not already hostile")

func _test_daily_schedules() -> void:
	var person := SettlementModel.create_demo_population()[0]
	_check(SettlementModel.get_routine_state(person, 10) == "work", "ordinary villagers work during the day")
	_check(SettlementModel.get_routine_state(person, 12) == "meal", "villagers gather for the midday meal")
	_check(SettlementModel.get_routine_state(person, 19) == "leisure", "villagers visit the green in the evening")
	_check(SettlementModel.get_routine_state(person, 23) == "home", "ordinary villagers return home at night")
	var guard := SettlementModel.create_demo_population()[5]
	_check(SettlementModel.get_routine_state(guard, 23) == "patrol", "guards patrol during the late night")
	var thrall := SettlementModel.create_demo_population()[0]
	thrall["enthralled"] = true
	thrall["duty"] = "night_watch"
	_check(SettlementModel.get_routine_state(thrall, 23) == "night_watch", "an enthralled servant can receive a broad night-watch duty")

func _test_needs_and_household_relationships() -> void:
	var people := SettlementModel.create_demo_population()
	var person: Dictionary = people[0]
	var hunger_before := float(person["hunger"])
	var fatigue_before := float(person["fatigue"])
	SettlementModel.advance_person(person, 60, 10)
	_check(float(person["hunger"]) > hunger_before, "hunger rises during a work shift")
	_check(float(person["fatigue"]) > fatigue_before, "fatigue rises during work")
	var hunger_at_meal := float(person["hunger"])
	SettlementModel.advance_person(person, 60, 12)
	_check(float(person["hunger"]) < hunger_at_meal, "the scheduled meal reduces hunger")
	var bond_before := SettlementModel.get_household_bond_mean(people[0])
	SettlementModel.simulate_social_hour(people)
	_check(SettlementModel.get_household_bond_mean(people[0]) > bond_before, "healthy household members strengthen their bonds over time")
	var fearful := SettlementModel.create_demo_population()[0]
	fearful["fear"] = 80.0
	var safety_before: float = fearful["safety"]
	SettlementModel.advance_person(fearful, 60, 23)
	_check(float(fearful["safety"]) < safety_before, "fear reduces a villager's sense of safety")
	var secure := SettlementModel.create_demo_population()[0]
	var secure_safety: float = secure["safety"]
	SettlementModel.advance_person(secure, 60, 23)
	_check(float(secure["safety"]) > secure_safety, "a calm villager regains safety at home")

func _test_rumor_spread() -> void:
	var people := SettlementModel.create_demo_population()
	people[0]["suspicion"] = 90.0
	people[0]["rumor"] = 90.0
	var neighbor_before := float(people[1]["rumor"])
	SettlementModel.simulate_social_hour(people)
	_check(float(people[1]["rumor"]) > neighbor_before, "suspicion rumors spread between household members")
	_check(float(people[1]["suspicion"]) > 8.0, "shared rumor increases a neighbor's suspicion")
	people[1]["enthralled"] = true
	var enthralled_rumor := float(people[1]["rumor"])
	people[0]["rumor"] = 100.0
	SettlementModel.simulate_social_hour(people)
	_check(is_equal_approx(float(people[1]["rumor"]), enthralled_rumor), "enthralled servants do not propagate household rumors")

func _test_bribery() -> void:
	var person := SettlementModel.create_demo_population()[0]
	var no_funds := SettlementModel.apply_bribe(person, 9)
	_check(not bool(no_funds["success"]), "bribery fails when treasury cannot pay")
	var result := SettlementModel.apply_bribe(person, 10)
	_check(bool(result["success"]) and int(result["cost"]) == 10, "bribery succeeds at its ten-silver cost")
	_check(float(person["trust"]) > 18.0, "bribery increases trust")
	_check(float(person["loyalty"]) > 8.0, "bribery increases loyalty")
	_check(float(person["suspicion"]) < 8.0, "bribery slightly reduces suspicion")

func _test_intimidation() -> void:
	var person := SettlementModel.create_demo_population()[0]
	var trust_before := float(person["trust"])
	var fear_before := float(person["fear"])
	var suspicion_before := float(person["suspicion"])
	var result := SettlementModel.apply_intimidation(person, 8, 6)
	_check(bool(result["success"]), "intimidation resolves against a non-enthralled villager")
	_check(float(person["fear"]) > fear_before, "intimidation increases fear")
	_check(float(person["trust"]) < trust_before, "intimidation damages trust")
	_check(float(person["suspicion"]) > suspicion_before, "intimidation increases suspicion")

func _test_enthrallment_formula() -> void:
	var trusting := SettlementModel.create_demo_population()[0]
	trusting["trust"] = 90.0
	trusting["fear"] = 65.0
	trusting["suspicion"] = 2.0
	trusting["human_will"] = 3
	var guarded := SettlementModel.create_demo_population()[5]
	guarded["trust"] = 5.0
	guarded["fear"] = 4.0
	guarded["suspicion"] = 90.0
	guarded["human_will"] = 10
	var high_score := SettlementModel.calculate_enthrall_score(trusting, 9, 8, 8)
	var low_score := SettlementModel.calculate_enthrall_score(guarded, 3, 3, 3)
	_check(high_score > low_score, "high vampire Presence and trusted, unsuspecting humans improve enthrallment")
	var success := SettlementModel.apply_enthrall(trusting, 9, 8, 8, 0.0)
	_check(bool(success["success"]) and bool(trusting["enthralled"]), "strong influence can enthrall a receptive villager")
	_check(float(trusting["loyalty"]) >= 80.0, "enthrallment establishes strong loyalty")
	var failure := SettlementModel.apply_enthrall(guarded, 3, 3, 3, 0.0)
	_check(not bool(failure["success"]), "high Will and suspicion resist a weak enthrallment attempt")
	_check(float(guarded["suspicion"]) > 90.0, "failed enthrallment creates a suspicious memory")

func _test_servant_duties() -> void:
	var person := SettlementModel.create_demo_population()[0]
	_check(not SettlementModel.assign_duty(person, "estate_steward"), "unenthralled villagers cannot be assigned coven duties")
	person["enthralled"] = true
	_check(SettlementModel.assign_duty(person, "estate_steward"), "enthralled servants accept a broad estate duty")
	_check(SettlementModel.get_routine_state(person, 10) == "estate_service", "estate stewards follow a daytime service schedule")
	_check(SettlementModel.assign_duty(person, "blood_courier"), "servant duties can be changed at a broad role level")
	_check(SettlementModel.get_destination_cell(person, "blood_service") == Vector2i(16, 14), "blood couriers report to the blood vault")
	_check(not SettlementModel.assign_duty(person, "micromanage_every_task"), "unknown task-level assignments are rejected")

func _test_manager_spawns_selectable_villagers() -> void:
	var manager := Node2D.new()
	manager.set_script(SettlementManagerScript)
	root.add_child(manager)
	manager.call("initialize_population", 10)
	var actors: Array = manager.get("actors")
	_check(actors.size() == 8, "settlement manager creates eight visible villager pawns")
	var first_actor: Node2D = actors[0]
	var hit: Node2D = manager.call("find_person_at", first_actor.global_position)
	_check(hit == first_actor, "villagers can be selected by clicking their map position")
	var selected_data: Dictionary = manager.call("get_person_data", first_actor)
	_check(str(selected_data["name"]) == "Tomlin Alder", "selected villager exposes their simulation record")
	manager.queue_free()
	await process_frame
