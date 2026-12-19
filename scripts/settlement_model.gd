extends RefCounted
## Deterministic human settlement simulation rules and social calculations.

const BRIBE_COST: int = 10
const DUTIES: Array[String] = ["household", "estate_steward", "blood_courier", "night_watch"]
const DUTY_NAMES: Dictionary = {
	"household": "Household",
	"estate_steward": "Estate Steward",
	"blood_courier": "Blood Courier",
	"night_watch": "Night Watch"
}

static func create_demo_population() -> Array[Dictionary]:
	var people: Array[Dictionary] = []
	var records: Array[Dictionary] = [
		{"id":"alder_tom", "name":"Tomlin Alder", "occupation":"Miller", "household":"Alder", "home":Vector2i(7,24), "work":Vector2i(13,24), "will":5, "temper":48},
		{"id":"alder_els", "name":"Elsbeth Alder", "occupation":"Weaver", "household":"Alder", "home":Vector2i(7,24), "work":Vector2i(12,27), "will":4, "temper":60},
		{"id":"reed_huw", "name":"Huw Reed", "occupation":"Woodcutter", "household":"Reed", "home":Vector2i(32,24), "work":Vector2i(35,26), "will":4, "temper":52},
		{"id":"reed_agnes", "name":"Agnes Reed", "occupation":"Herbalist", "household":"Reed", "home":Vector2i(32,24), "work":Vector2i(29,26), "will":7, "temper":58},
		{"id":"mill_edric", "name":"Edric Mill", "occupation":"Reeve", "household":"Mill", "home":Vector2i(7,27), "work":Vector2i(20,22), "will":7, "temper":50},
		{"id":"mill_bran", "name":"Bran Mill", "occupation":"Guard", "household":"Mill", "home":Vector2i(7,27), "work":Vector2i(20,22), "will":6, "temper":38},
		{"id":"thorn_maud", "name":"Maud Thorn", "occupation":"Farmer", "household":"Thorn", "home":Vector2i(32,27), "work":Vector2i(36,23), "will":5, "temper":64},
		{"id":"thorn_cadan", "name":"Cadan Thorn", "occupation":"Farmer", "household":"Thorn", "home":Vector2i(32,27), "work":Vector2i(35,23), "will":4, "temper":54}
	]
	for record in records:
		var person: Dictionary = record.duplicate(true)
		person["home_cell"] = person["home"]
		person["work_cell"] = person["work"]
		person["human_will"] = int(person["will"])
		person["temperament"] = int(person["temper"])
		person["trust"] = 18.0
		person["fear"] = 4.0
		person["suspicion"] = 8.0
		person["loyalty"] = 8.0
		person["hunger"] = 18.0
		person["fatigue"] = 12.0
		person["safety"] = 82.0
		person["morale"] = 62.0
		person["rumor"] = 0.0
		person["enthralled"] = false
		person["bribed"] = false
		person["duty"] = "household"
		person["routine_state"] = "home"
		person["destination_cell"] = person["home_cell"]
		person["relationship_bonds"] = {}
		person["memory"] = "The new lord has not yet drawn their attention."
		people.append(person)

	for person in people:
		var bonds: Dictionary = {}
		for other in people:
			if person["id"] != other["id"] and person["household"] == other["household"]:
				bonds[str(other["id"])] = 68.0
		person["relationship_bonds"] = bonds
	return people

static func get_routine_state(person: Dictionary, hour: int) -> String:
	var duty := str(person.get("duty", "household"))
	if bool(person.get("enthralled", false)):
		match duty:
			"estate_steward":
				return "estate_service" if hour >= 7 and hour < 19 else "home"
			"blood_courier":
				return "blood_service" if hour >= 7 and hour < 19 else "home"
			"night_watch":
				return "night_watch" if hour >= 19 or hour < 6 else "home"
	if hour >= 21 or hour < 6:
		if str(person.get("occupation", "")) == "Guard" and (hour >= 22 or hour < 5):
			return "patrol"
		return "home"
	if hour >= 12 and hour < 14:
		return "meal"
	if hour >= 18 and hour < 21:
		return "leisure"
	return "work"

static func get_destination_cell(person: Dictionary, routine_state: String) -> Vector2i:
	match routine_state:
		"home": return person.get("home_cell", Vector2i.ZERO)
		"work": return person.get("work_cell", Vector2i.ZERO)
		"meal", "leisure": return Vector2i(20, 24)
		"patrol", "night_watch": return Vector2i(20, 22)
		"estate_service": return Vector2i(20, 19)
		"blood_service": return Vector2i(16, 14)
	return person.get("home_cell", Vector2i.ZERO)

static func advance_person(person: Dictionary, minutes: int, hour: int) -> void:
	if minutes <= 0:
		return
	var state := get_routine_state(person, hour)
	person["routine_state"] = state
	person["destination_cell"] = get_destination_cell(person, state)
	var elapsed := float(minutes)
	var hunger := float(person.get("hunger", 0.0)) + elapsed * 0.025
	var fatigue := float(person.get("fatigue", 0.0))
	var morale := float(person.get("morale", 50.0))
	var safety := float(person.get("safety", 80.0))
	if state == "work" or state == "patrol" or state == "night_watch" or state == "estate_service" or state == "blood_service":
		fatigue += elapsed * 0.022
	elif state == "home":
		fatigue -= elapsed * 0.055
	if state == "meal":
		hunger -= elapsed * 0.11
	elif state == "home":
		hunger -= elapsed * 0.009
	if hunger > 75.0:
		morale -= elapsed * 0.012
	elif hunger < 35.0:
		morale += elapsed * 0.003
	if fatigue > 80.0:
		morale -= elapsed * 0.008
	var fear_level := float(person.get("fear", 0.0))
	if fear_level > 50.0:
		morale -= elapsed * 0.006
	if fear_level > 35.0:
		safety -= elapsed * 0.012
	elif (state == "home" or state == "leisure") and fear_level < 25.0:
		safety += elapsed * 0.006
	if safety < 35.0:
		morale -= elapsed * 0.004
	if bool(person.get("enthralled", false)):
		morale = maxf(morale, 35.0)
	person["hunger"] = clampf(hunger, 0.0, 100.0)
	person["fatigue"] = clampf(fatigue, 0.0, 100.0)
	person["morale"] = clampf(morale, 0.0, 100.0)
	person["safety"] = clampf(safety, 0.0, 100.0)

static func observe_vampire(person: Dictionary, daylight: bool, vampire_stealth: int, minutes: int) -> void:
	if bool(person.get("enthralled", false)) or minutes <= 0:
		return
	var exposure := 2.0 if daylight else 0.8
	exposure *= clampf(1.0 - float(vampire_stealth - 4) * 0.055, 0.45, 1.5)
	person["suspicion"] = clampf(float(person.get("suspicion", 0.0)) + exposure * float(minutes) / 20.0, 0.0, 100.0)
	person["rumor"] = maxf(float(person.get("rumor", 0.0)), float(person.get("suspicion", 0.0)))

static func simulate_social_hour(people: Array[Dictionary]) -> void:
	# Bonds within households rise with healthy morale and fray under persistent hardship.
	for person in people:
		var bonds: Dictionary = person.get("relationship_bonds", {})
		for other_id in bonds.keys():
			var other: Dictionary = _find_person(people, str(other_id))
			if other.is_empty():
				continue
			var adjustment := 0.65 if float(person.get("morale", 50.0)) >= 45.0 and float(other.get("morale", 50.0)) >= 45.0 else -0.9
			bonds[other_id] = clampf(float(bonds[other_id]) + adjustment, 0.0, 100.0)
		person["relationship_bonds"] = bonds

	# Rumors are local and imperfect. Household members exchange concern unless enthrallment muffles it.
	for person in people:
		if bool(person.get("enthralled", false)):
			continue
		var shared_rumor := 0.0
		for other in people:
			if person["id"] == other["id"]:
				continue
			if person["household"] == other["household"]:
				shared_rumor = maxf(shared_rumor, float(other.get("rumor", 0.0)))
		if shared_rumor > float(person.get("rumor", 0.0)):
			var bond_mean := get_household_bond_mean(person)
			var spread := (shared_rumor - float(person.get("rumor", 0.0))) * (0.06 + bond_mean / 250.0)
			person["rumor"] = minf(100.0, float(person.get("rumor", 0.0)) + spread)
			person["suspicion"] = maxf(float(person.get("suspicion", 0.0)), float(person["rumor"]) * 0.55)

static func get_household_bond_mean(person: Dictionary) -> float:
	var bonds: Dictionary = person.get("relationship_bonds", {})
	if bonds.is_empty():
		return 0.0
	var total := 0.0
	for value in bonds.values():
		total += float(value)
	return total / float(bonds.size())

static func apply_bribe(person: Dictionary, available_silver: int) -> Dictionary:
	if bool(person.get("enthralled", false)):
		return {"success": false, "cost": 0, "message": "They are already bound to your will."}
	if available_silver < BRIBE_COST:
		return {"success": false, "cost": 0, "message": "The estate treasury cannot cover the bribe."}
	person["bribed"] = true
	person["trust"] = clampf(float(person.get("trust", 0.0)) + 16.0, 0.0, 100.0)
	person["loyalty"] = clampf(float(person.get("loyalty", 0.0)) + 18.0, 0.0, 100.0)
	person["suspicion"] = maxf(0.0, float(person.get("suspicion", 0.0)) - 7.0)
	person["morale"] = clampf(float(person.get("morale", 50.0)) + 4.0, 0.0, 100.0)
	person["memory"] = "A private gift from the lord has softened their view."
	return {"success": true, "cost": BRIBE_COST, "message": "Silver changes hands; trust and loyalty increase."}

static func apply_intimidation(person: Dictionary, vampire_presence: int, vampire_might: int) -> Dictionary:
	if bool(person.get("enthralled", false)):
		return {"success": false, "message": "They are already bound to your will."}
	var impact := clampf(8.0 + float(vampire_presence) * 1.4 + float(vampire_might) * 0.8 - float(person.get("human_will", 4)) * 0.9, 4.0, 28.0)
	person["fear"] = clampf(float(person.get("fear", 0.0)) + impact, 0.0, 100.0)
	person["trust"] = maxf(0.0, float(person.get("trust", 0.0)) - impact * 0.55)
	person["suspicion"] = clampf(float(person.get("suspicion", 0.0)) + impact * 0.45, 0.0, 100.0)
	person["loyalty"] = clampf(float(person.get("loyalty", 0.0)) + impact * 0.18, 0.0, 100.0)
	person["memory"] = "They remember being frightened by the lord's presence."
	return {"success": true, "message": "Fear takes root, but suspicion and resentment follow."}

static func calculate_enthrall_score(person: Dictionary, vampire_presence: int, vampire_will: int, vampire_stealth: int) -> float:
	var trust := float(person.get("trust", 0.0))
	var fear := float(person.get("fear", 0.0))
	var suspicion := float(person.get("suspicion", 0.0))
	var human_will := float(person.get("human_will", 4))
	var influence := float(vampire_presence) * 7.0 + float(vampire_will) * 1.0 + float(vampire_stealth) * 0.8
	influence += trust * 0.40 + fear * 0.25 - suspicion * 0.50
	var resistance := 35.0 + human_will * 4.0
	if str(person.get("occupation", "")) == "Guard":
		resistance += 8.0
	return influence - resistance

static func apply_enthrall(person: Dictionary, vampire_presence: int, vampire_will: int, vampire_stealth: int, roll: float = 0.0) -> Dictionary:
	if bool(person.get("enthralled", false)):
		return {"success": false, "message": "They already belong to the coven."}
	var score := calculate_enthrall_score(person, vampire_presence, vampire_will, vampire_stealth) + roll
	if score >= 0.0:
		person["enthralled"] = true
		person["loyalty"] = 82.0
		person["trust"] = maxf(float(person.get("trust", 0.0)), 42.0)
		person["fear"] = maxf(float(person.get("fear", 0.0)), 24.0)
		person["suspicion"] = minf(100.0, float(person.get("suspicion", 0.0)) + 4.0)
		person["duty"] = "household"
		person["memory"] = "An unnatural bond has tied their loyalty to the vampire."
		return {"success": true, "score": score, "message": "Their will bends. They are now enthralled."}
	person["suspicion"] = clampf(float(person.get("suspicion", 0.0)) + 14.0, 0.0, 100.0)
	person["fear"] = clampf(float(person.get("fear", 0.0)) + 10.0, 0.0, 100.0)
	person["trust"] = maxf(0.0, float(person.get("trust", 0.0)) - 6.0)
	person["memory"] = "They remember an unsettling attempt to command their mind."
	return {"success": false, "score": score, "message": "The enthrallment attempt fails; suspicion rises."}

static func assign_duty(person: Dictionary, duty: String) -> bool:
	if not bool(person.get("enthralled", false)) or not DUTIES.has(duty):
		return false
	person["duty"] = duty
	person["memory"] = "Their new duty is %s." % str(DUTY_NAMES.get(duty, duty))
	return true

static func get_relationship_description(person: Dictionary) -> String:
	var trust := float(person.get("trust", 0.0))
	var fear := float(person.get("fear", 0.0))
	var suspicion := float(person.get("suspicion", 0.0))
	var loyalty := float(person.get("loyalty", 0.0))
	var words: Array[String] = []
	if bool(person.get("enthralled", false)):
		words.append("Enthralled")
	elif loyalty >= 65.0:
		words.append("Loyal")
	elif trust >= 50.0:
		words.append("Trusting")
	elif fear >= 50.0:
		words.append("Fearful")
	else:
		words.append("Wary")
	if suspicion >= 55.0:
		words.append("suspicious")
	elif suspicion <= 18.0:
		words.append("unsuspecting")
	return " · ".join(words)

static func _find_person(people: Array[Dictionary], person_id: String) -> Dictionary:
	for person in people:
		if str(person.get("id", "")) == person_id:
			return person
	return {}
