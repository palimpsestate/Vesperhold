extends RefCounted
## Shared rules and data definitions for founding-vampire creation.

const BASE_CREATION_CREDITS: int = 10
const MAX_STANDARD_CREDITS: int = 18
const MAX_DRAWBACK_CREDITS: int = 8
const LEGENDARY_BONUS_CREDITS: int = 6
const BASE_ATTRIBUTE_VALUE: int = 4
const MAX_PURCHASED_ATTRIBUTE: int = 8
const STAT_KEYS: Array[String] = ["might", "agility", "endurance", "presence", "will", "stealth"]

const BLOODLINES: Dictionary = {
	"Ferox": {
		"description": "The feral line: physically formidable, impulsive, and difficult to conceal. Ferox vampires are frighteningly effective predators, but their bestial bearing makes authority and secrecy harder.",
		"modifiers": {"might": 2, "agility": 1, "presence": -1},
		"hunger_multiplier": 1.20,
		"sun_multiplier": 1.0,
		"requires_sleep": true,
		"conspicuousness": 2,
		"normal_power": "ferox_surge",
		"normal_power_name": "Predator's Surge",
		"normal_power_description": "A short burst of bestial speed.",
		"legendary_powers": [
			{"key": "ferox_apex", "name": "Apex Hunt", "description": "A longer, stronger movement surge."},
			{"key": "ferox_ironhide", "name": "Ironhide", "description": "A brief surge of endurance and recovery."}
		]
	},
	"Sovereign": {
		"description": "The ruling line: magnetic, composed, and naturally suited to command. Sovereigns excel at Presence and enthrallment, though they often mistake obedience for loyalty.",
		"modifiers": {"presence": 2, "will": 1, "might": -1},
		"hunger_multiplier": 1.0,
		"sun_multiplier": 1.0,
		"requires_sleep": true,
		"conspicuousness": 0,
		"normal_power": "sovereign_presence",
		"normal_power_name": "Imperious Bearing",
		"normal_power_description": "Temporarily heightens Presence; future enthrallment systems will use this bonus.",
		"legendary_powers": [
			{"key": "sovereign_crown", "name": "Crown of Command", "description": "A powerful and sustained Presence enhancement."},
			{"key": "sovereign_writ", "name": "Voice of the Throne", "description": "A shorter but exceptionally potent Presence enhancement."}
		]
	},
	"Sanguine": {
		"description": "The blood-working line: patient manipulators of vitae who turn blood into sustenance and power. Their gifts are versatile, but their arts consume precious reserves.",
		"modifiers": {"will": 1, "stealth": 1},
		"hunger_multiplier": 0.95,
		"sun_multiplier": 1.0,
		"requires_sleep": true,
		"conspicuousness": 0,
		"normal_power": "sanguine_mend",
		"normal_power_name": "Blood Mend",
		"normal_power_description": "Spend stored blood to restore health.",
		"legendary_powers": [
			{"key": "sanguine_renewal", "name": "Crimson Renewal", "description": "A powerful healing rite fueled by stored blood."},
			{"key": "sanguine_tide", "name": "Blood Tide", "description": "Consume stored blood to sharply reduce hunger."}
		]
	},
	"Veilborn": {
		"description": "The hidden line: masters of concealment, misdirection, and uncanny transformation. Veilborn are difficult to track, but less robust in direct confrontation.",
		"modifiers": {"agility": 1, "stealth": 2, "endurance": -1},
		"hunger_multiplier": 1.0,
		"sun_multiplier": 1.0,
		"requires_sleep": true,
		"conspicuousness": -1,
		"normal_power": "veil_step",
		"normal_power_name": "Umbral Step",
		"normal_power_description": "Slip several tiles in the direction you are facing.",
		"legendary_powers": [
			{"key": "veil_mist", "name": "Mist Passage", "description": "Cross a much greater distance in a single shadow-step."},
			{"key": "veil_wraith", "name": "Wraith Form", "description": "A long shadow-step combined with a short stealth surge."}
		]
	},
	"Eclipsed": {
		"description": "The deathless line: they need less blood, never require sleep, and withstand sunlight far better than other vampires. Their supernatural gifts are comparatively muted.",
		"modifiers": {"endurance": 1, "will": 1, "might": -1},
		"hunger_multiplier": 0.45,
		"sun_multiplier": 0.30,
		"requires_sleep": false,
		"conspicuousness": 0,
		"normal_power": "eclipsed_vigil",
		"normal_power_name": "Long Vigil",
		"normal_power_description": "Briefly suppresses hunger and steadies the body; weaker than other bloodline gifts.",
		"legendary_powers": [
			{"key": "eclipsed_dawn", "name": "Dawn-Treader", "description": "Temporarily improves the line's already exceptional sunlight tolerance."},
			{"key": "eclipsed_stillness", "name": "Stillness Beyond Sleep", "description": "A strong recovery and hunger-suppression effect."}
		]
	}
}

const TRAITS: Dictionary = {
	"iron_will": {
		"name": "Iron Will", "kind": "boon", "cost": 1,
		"description": "Will +1. Resists panic and mental pressure.",
		"modifiers": {"will": 1}
	},
	"graceful_predator": {
		"name": "Graceful Predator", "kind": "boon", "cost": 1,
		"description": "Agility +1. Moves with preternatural precision.",
		"modifiers": {"agility": 1}
	},
	"commanding_presence": {
		"name": "Commanding Presence", "kind": "boon", "cost": 1,
		"description": "Presence +1. Supports future enthrallment and authority checks.",
		"modifiers": {"presence": 1}
	},
	"predator_constitution": {
		"name": "Predator's Constitution", "kind": "boon", "cost": 2,
		"description": "Maximum health +20.",
		"max_health_bonus": 20
	},
	"blood_reserve": {
		"name": "Deep Blood Reserve", "kind": "boon", "cost": 1,
		"description": "Begin with 30 additional units of stored human blood.",
		"blood_stock_bonus": 30
	},
	"restless_hunger": {
		"name": "Restless Hunger", "kind": "drawback", "credit": 2,
		"description": "Hunger rises 35% faster."
	},
	"sun_frail": {
		"name": "Sun-Frail", "kind": "drawback", "credit": 3,
		"description": "Sunlight inflicts 75% more damage."
	},
	"sacred_aversion": {
		"name": "Sacred Aversion", "kind": "drawback", "credit": 2,
		"description": "A severe reaction to sanctified objects and places; full mechanics arrive with the regional simulation."
	},
	"riverbound": {
		"name": "Riverbound", "kind": "drawback", "credit": 2,
		"description": "Cannot willingly cross running water; traversal mechanics arrive in a later milestone."
	},
	"narrow_appetite": {
		"name": "Narrow Appetite", "kind": "drawback", "credit": 3,
		"description": "Will feed only from a narrow adult human preference; eligible donors will be restricted when humans are simulated."
	},
	"dark_parent": {
		"name": "Dark Father / Dark Mother", "kind": "drawback", "credit": 5,
		"description": "Will only sire children as vampires. The restriction uses the sire's chosen presentation; child-vampire mechanics arrive with the dynasty milestone."
	},
	"legendary": {
		"name": "Legendary Vampire", "kind": "drawback", "credit": 6,
		"description": "Begin as a feared, notorious power: +6 credits beyond the standard ceiling, three safe houses, high authority alertness, and one unique bloodline gift. Regional investigations and safe-house travel arrive later."
	}
}

static func get_bloodline_names() -> Array[String]:
	var names: Array[String] = []
	for key in BLOODLINES.keys():
		names.append(str(key))
	return names

static func get_trait_names_by_kind(kind: String) -> Array[String]:
	var names: Array[String] = []
	for key in TRAITS.keys():
		if str(TRAITS[key].get("kind", "")) == kind:
			names.append(str(key))
	return names

static func calculate_creation_credits(selected_traits: Array[String]) -> int:
	var drawback_credits: int = 0
	var legendary: bool = false
	for trait_key in selected_traits:
		var trait_data: Dictionary = TRAITS.get(trait_key, {})
		if trait_data.get("kind", "") == "drawback":
			if trait_key == "legendary":
				legendary = true
			else:
				drawback_credits += int(trait_data.get("credit", 0))
	var standard_budget := mini(MAX_STANDARD_CREDITS, BASE_CREATION_CREDITS + mini(drawback_credits, MAX_DRAWBACK_CREDITS))
	return standard_budget + (LEGENDARY_BONUS_CREDITS if legendary else 0)

static func calculate_spent_credits(attributes: Dictionary, selected_traits: Array[String]) -> int:
	var spent: int = 0
	for stat_key in STAT_KEYS:
		spent += maxi(0, int(attributes.get(stat_key, BASE_ATTRIBUTE_VALUE)) - BASE_ATTRIBUTE_VALUE)
	for trait_key in selected_traits:
		var trait_data: Dictionary = TRAITS.get(trait_key, {})
		if trait_data.get("kind", "") == "boon":
			spent += int(trait_data.get("cost", 0))
	return spent

static func calculate_final_attributes(bloodline: String, attributes: Dictionary, selected_traits: Array[String]) -> Dictionary:
	var final_attributes := {}
	var bloodline_data: Dictionary = BLOODLINES.get(bloodline, {})
	var bloodline_modifiers: Dictionary = bloodline_data.get("modifiers", {})
	for stat_key in STAT_KEYS:
		var value := int(attributes.get(stat_key, BASE_ATTRIBUTE_VALUE))
		value += int(bloodline_modifiers.get(stat_key, 0))
		for trait_key in selected_traits:
			var trait_data: Dictionary = TRAITS.get(trait_key, {})
			var trait_modifiers: Dictionary = trait_data.get("modifiers", {})
			value += int(trait_modifiers.get(stat_key, 0))
		final_attributes[stat_key] = clampi(value, 1, 12)
	return final_attributes

static func build_profile(
	sire_name: String,
	presentation: String,
	bloodline: String,
	attributes: Dictionary,
	selected_traits: Array[String],
	legendary_power: String
) -> Dictionary:
	var line_data: Dictionary = BLOODLINES.get(bloodline, BLOODLINES["Sovereign"])
	var final_attributes := calculate_final_attributes(bloodline, attributes, selected_traits)
	var max_health := 80 + int(final_attributes.get("endurance", 4)) * 10
	var blood_stock := 60
	var hunger_multiplier := float(line_data.get("hunger_multiplier", 1.0))
	var sunlight_multiplier := float(line_data.get("sun_multiplier", 1.0))
	var max_health_bonus := 0
	for trait_key in selected_traits:
		var trait_data: Dictionary = TRAITS.get(trait_key, {})
		if trait_key == "restless_hunger":
			hunger_multiplier *= 1.35
		elif trait_key == "sun_frail":
			sunlight_multiplier *= 1.75
		max_health_bonus += int(trait_data.get("max_health_bonus", 0))
		blood_stock += int(trait_data.get("blood_stock_bonus", 0))
	max_health += max_health_bonus

	var is_legendary := selected_traits.has("legendary")
	var normal_power := str(line_data.get("normal_power", ""))
	var active_power := legendary_power if is_legendary and not legendary_power.is_empty() else normal_power
	var budget := calculate_creation_credits(selected_traits)
	var spent := calculate_spent_credits(attributes, selected_traits)
	return {
		"name": sire_name.strip_edges(),
		"presentation": presentation,
		"bloodline": bloodline,
		"attributes": final_attributes,
		"purchased_attributes": attributes.duplicate(true),
		"traits": selected_traits.duplicate(),
		"starting_credits": budget,
		"spent_credits": spent,
		"unspent_credits": budget - spent,
		"max_health": max_health,
		"health": max_health,
		"hunger": 30.0,
		"blood_stock": blood_stock,
		"hunger_multiplier": hunger_multiplier,
		"sunlight_damage_multiplier": sunlight_multiplier,
		"requires_sleep": bool(line_data.get("requires_sleep", true)),
		"conspicuousness": int(line_data.get("conspicuousness", 0)),
		"power_key": active_power,
		"normal_power_key": normal_power,
		"is_legendary": is_legendary,
		"legendary_power": legendary_power if is_legendary else "",
		"safe_house_count": 3 if is_legendary else 1,
		"starting_alertness": 75 if is_legendary else 0,
		"has_sacred_aversion": selected_traits.has("sacred_aversion"),
		"riverbound": selected_traits.has("riverbound"),
		"narrow_appetite": selected_traits.has("narrow_appetite"),
		"dark_parent": selected_traits.has("dark_parent")
	}
