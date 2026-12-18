extends Node
## Carries the founding vampire profile from character creation into the estate scene.

var founding_vampire: Dictionary = {}

func set_founding_vampire(profile: Dictionary) -> void:
	found ing_vampire = profile.duplicate(true)

func get_founding_vampire() -> Dictionary:
	if founding_vampire.is_empty():
		return VampireRulesFallback.default_profile()
	return founding_vampire.duplicate(true)

class VampireRulesFallback:
	static func default_profile() -> Dictionary:
		return {
			"name": "Aldric Vesper",
			"presentation": "Father",
			"bloodline": "Sovereign",
			"attributes": {"might": 4, "agility": 4, "endurance": 4, "presence": 6, "will": 5, "stealth": 4},
			"traits": [],
			"max_health": 130,
			"health": 130,
			"hunger": 30.0,
			"blood_stock": 60,
			"hunger_multiplier": 1.0,
			"sunlight_damage_multiplier": 1.0,
			"requires_sleep": true,
			"conspicuousness": 0,
			"power_key": "sovereign_presence",
			"normal_power_key": "sovereign_presence",
			"is_legendary": false,
			"legendary_power": "",
			"safe_house_count": 1,
			"starting_alertness": 0
		}
