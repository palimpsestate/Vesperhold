extends RefCounted
## Lifestyle-driven vampire evolution. The player never chooses which attribute or gift is gained.

const AWAKENING_INTERVAL: int = 5
const ATTRIBUTE_GROWTH_CAP: int = 15

const AFFINITY_LABELS: Dictionary = {
	"ferocity": "ferocity",
	"resilience": "fortitude",
	"dominion": "command",
	"bloodcraft": "bloodcraft",
	"shadow": "shadowcraft",
	"adaptation": "adaptation",
	"predation": "predatory instinct"
}

const GROWTH_STAT_PREFERENCES: Dictionary = {
	"ferocity": ["might", "agility"],
	"resilience": ["endurance", "will"],
	"dominion": ["presence", "will"],
	"bloodcraft": ["will", "endurance"],
	"shadow": ["stealth", "agility"],
	"adaptation": ["endurance", "will"],
	"predation": ["might", "endurance"]
}

const POWER_UNLOCKS: Dictionary = {
	"Ferox": [
		{"affinity": "ferocity", "threshold": 4, "power": "ferox_apex"},
		{"affinity": "resilience", "threshold": 4, "power": "ferox_ironhide"}
	],
	"Sovereign": [
		{"affinity": "dominion", "threshold": 4, "power": "sovereign_writ"},
		{"affinity": "dominion", "threshold": 8, "power": "sovereign_crown"}
	],
	"Sanguine": [
		{"affinity": "bloodcraft", "threshold": 4, "power": "sanguine_tide"},
		{"affinity": "bloodcraft", "threshold": 8, "power": "sanguine_renewal"}
	],
	"Veilborn": [
		{"affinity": "shadow", "threshold": 4, "power": "veil_mist"},
		{"affinity": "shadow", "threshold": 8, "power": "veil_wraith"}
	],
	"Eclipsed": [
		{"affinity": "adaptation", "threshold": 4, "power": "eclipsed_dawn"},
		{"affinity": "adaptation", "threshold": 8, "power": "eclipsed_stillness"}
	]
}

const POWER_AFFINITIES: Dictionary = {
	"ferox_surge": "ferocity",
	"ferox_apex": "ferocity",
	"ferox_ironhide": "resilience",
	"sovereign_presence": "dominion",
	"sovereign_writ": "dominion",
	"sovereign_crown": "dominion",
	"sanguine_mend": "bloodcraft",
	"sanguine_renewal": "bloodcraft",
	"sanguine_tide": "bloodcraft",
	"veil_step": "shadow",
	"veil_mist": "shadow",
	"veil_wraith": "shadow",
	"eclipsed_vigil": "adaptation",
	"eclipsed_dawn": "adaptation",
	"eclipsed_stillness": "adaptation"
}

const POWER_DISPLAY_NAMES: Dictionary = {
	"ferox_surge": "Predator's Surge",
	"ferox_apex": "Apex Hunt",
	"ferox_ironhide": "Ironhide",
	"sovereign_presence": "Imperious Bearing",
	"sovereign_crown": "Crown of Command",
	"sovereign_writ": "Voice of the Throne",
	"sanguine_mend": "Blood Mend",
	"sanguine_renewal": "Crimson Renewal",
	"sanguine_tide": "Blood Tide",
	"veil_step": "Umbral Step",
	"veil_mist": "Mist Passage",
	"veil_wraith": "Wraith Form",
	"eclipsed_vigil": "Long Vigil",
	"eclipsed_dawn": "Dawn-Treader",
	"eclipsed_stillness": "Stillness Beyond Sleep"
}

var bloodline: String = "Sovereign"
var attributes: Dictionary = {}
var affinities: Dictionary = {
	"ferocity": 0,
	"resilience": 0,
	"dominion": 0,
	"bloodcraft": 0,
	"shadow": 0,
	"adaptation": 0,
	"predation": 0
}
var total_practice: int = 0
var awakening_count: int = 0
var growth_counts: Dictionary = {}
var unlocked_powers: Array[String] = []
var active_power: String = ""
var latest_transformation: String = "Your bloodline has not yet begun to change."
var latest_unlock: String = ""
var practice_event_count: int = 0

func configure(
	p_bloodline: String,
	p_attributes: Dictionary,
	starting_power: String,
	normal_power: String = ""
) -> void:
	bloodline = p_bloodline
	attributes = p_attributes.duplicate(true)
	for stat_key in ["might", "agility", "endurance", "presence", "will", "stealth"]:
		growth_counts[stat_key] = 0
	unlocked_powers.clear()
	if not normal_power.is_empty():
		unlocked_powers.append(normal_power)
	if not starting_power.is_empty() and not unlocked_powers.has(starting_power):
		unlocked_powers.append(starting_power)
	active_power = starting_power if not starting_power.is_empty() else normal_power
	latest_transformation = "Your habits have not yet left a lasting mark."
	latest_unlock = ""

func record_action(action: String, detail: String = "") -> Array[Dictionary]:
	var affinity: String = ""
	var amount: int = 1
	match action:
		"feed":
			affinity = "predation"
		"crypt_rest":
			affinity = "adaptation"
		"night_travel":
			affinity = "shadow"
		"sunlight_survival":
			affinity = "resilience"
		"power_use":
			affinity = str(POWER_AFFINITIES.get(detail, ""))
			amount = 2
		"bribe":
			affinity = "dominion"
		"intimidate":
			affinity = "ferocity"
		"enthrall":
			affinity = "dominion"
			amount = 2
		_:
			return []

	if affinity.is_empty():
		return []

	affinities[affinity] = int(affinities.get(affinity, 0)) + amount
	total_practice += amount
	practice_event_count += 1

	var events: Array[Dictionary] = []
	for unlock in POWER_UNLOCKS.get(bloodline, []):
		var unlock_power := str(unlock["power"])
		if not unlocked_powers.has(unlock_power) and int(affinities.get(str(unlock["affinity"]), 0)) >= int(unlock["threshold"]):
			unlocked_powers.append(unlock_power)
			latest_unlock = str(POWER_DISPLAY_NAMES.get(unlock_power, unlock_power))
			events.append({"type": "power", "power": unlock_power, "name": latest_unlock})

	while total_practice >= (awakening_count + 1) * AWAKENING_INTERVAL:
		var growth_event := _perform_awakening()
		if not growth_event.is_empty():
			events.append(growth_event)
	return events

func _perform_awakening() -> Dictionary:
	var dominant_affinity := _get_dominant_affinity()
	if dominant_affinity.is_empty():
		return {}

	var preferred_stats: Array = GROWTH_STAT_PREFERENCES.get(dominant_affinity, ["will"])
	var selected_stat := ""
	var lowest_growth_count := 2147483647
	for candidate in preferred_stats:
		var candidate_key := str(candidate)
		var current_value := int(attributes.get(candidate_key, 4))
		var growth_count := int(growth_counts.get(candidate_key, 0))
		if current_value < ATTRIBUTE_GROWTH_CAP and growth_count < lowest_growth_count:
			selected_stat = candidate_key
			lowest_growth_count = growth_count
	if selected_stat.is_empty():
		for candidate in ["might", "agility", "endurance", "presence", "will", "stealth"]:
			if int(attributes.get(candidate, 4)) < ATTRIBUTE_GROWTH_CAP:
				selected_stat = candidate
				break

	awakening_count += 1
	if selected_stat.is_empty():
		latest_transformation = "Your blood deepens, but no further physical attribute can grow."
		return {"type": "awakening", "stat": "", "affinity": dominant_affinity, "stage": awakening_count}

	attributes[selected_stat] = int(attributes.get(selected_stat, 4)) + 1
	growth_counts[selected_stat] = int(growth_counts.get(selected_stat, 0)) + 1
	latest_transformation = "%s rises through your %s nature." % [
		_stat_display_name(selected_stat),
		str(AFFINITY_LABELS.get(dominant_affinity, dominant_affinity))
	]
	return {
		"type": "awakening",
		"stat": selected_stat,
		"value": int(attributes[selected_stat]),
		"affinity": dominant_affinity,
		"stage": awakening_count
	}

func _get_dominant_affinity() -> String:
	var best_affinity := ""
	var best_score := 0
	# Stable order makes ties predictable; the order is not exposed as a player choice.
	for key in ["ferocity", "resilience", "dominion", "bloodcraft", "shadow", "adaptation", "predation"]:
		var score := int(affinities.get(key, 0))
		if score > best_score:
			best_score = score
			best_affinity = key
	return best_affinity

func cycle_active_power() -> String:
	if unlocked_powers.is_empty():
		return active_power
	var index := unlocked_powers.find(active_power)
	index = (index + 1) % unlocked_powers.size()
	active_power = unlocked_powers[index]
	return active_power

func set_active_power(power: String) -> bool:
	if not unlocked_powers.has(power):
		return false
	active_power = power
	return true

func get_awakening_label() -> String:
	if awakening_count <= 0:
		return "Unawakened"
	return "Awakening %s" % _to_roman(awakening_count)

func get_lifestyle_forecast() -> String:
	var sorted_affinities: Array[String] = []
	for key in ["ferocity", "resilience", "dominion", "bloodcraft", "shadow", "adaptation", "predation"]:
		if int(affinities.get(key, 0)) > 0:
			sorted_affinities.append(key)
	if sorted_affinities.is_empty():
		return "Your nature is still taking shape."
	sorted_affinities.sort_custom(func(a: String, b: String) -> bool:
		var score_a := int(affinities.get(a, 0))
		var score_b := int(affinities.get(b, 0))
		if score_a == score_b:
			return ["ferocity", "resilience", "dominion", "bloodcraft", "shadow", "adaptation", "predation"].find(a) < ["ferocity", "resilience", "dominion", "bloodcraft", "shadow", "adaptation", "predation"].find(b)
		return score_a > score_b
	)
	var first := str(AFFINITY_LABELS.get(sorted_affinities[0], sorted_affinities[0]))
	if sorted_affinities.size() == 1:
		return "Your habits lean toward %s." % first
	var second := str(AFFINITY_LABELS.get(sorted_affinities[1], sorted_affinities[1]))
	return "Your habits lean toward %s and %s." % [first, second]

func get_latest_transformation() -> String:
	return latest_transformation

func get_latest_unlock() -> String:
	return latest_unlock

func get_unlocked_power_names() -> Array[String]:
	var names: Array[String] = []
	for power in unlocked_powers:
		names.append(str(POWER_DISPLAY_NAMES.get(power, power)))
	return names

func get_public_summary() -> Dictionary:
	return {
		"awakening": get_awakening_label(),
		"forecast": get_lifestyle_forecast(),
		"latest_transformation": latest_transformation,
		"latest_unlock": latest_unlock,
		"unlocked_power_names": get_unlocked_power_names()
	}

func _stat_display_name(stat_key: String) -> String:
	match stat_key:
		"might": return "Might"
		"agility": return "Agility"
		"endurance": return "Endurance"
		"presence": return "Presence"
		"will": return "Will"
		"stealth": return "Stealth"
	return stat_key.capitalize()

func _to_roman(number: int) -> String:
	var numerals := [
		[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]
	]
	var remaining := number
	var result := ""
	for pair in numerals:
		while remaining >= int(pair[0]):
			result += str(pair[1])
			remaining -= int(pair[0])
	return result
