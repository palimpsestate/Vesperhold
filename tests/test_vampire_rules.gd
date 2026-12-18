extends SceneTree
## Headless tests for character creation rules, trait credits, and bloodline inheritance.

const VampireRules = preload("res://scripts/vampire_rules.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	_test_standard_credit_budget()
	_test_standard_drawback_cap()
	_test_legendary_is_only_over_cap_start()
	_test_dark_parent_drawback()
	_test_bloodline_modifiers()
	_test_eclipsed_lifestyle()
	_test_legendary_profile_flags()
	_test_boons_consume_credits()
	_test_boon_pricing_matches_benefits()
	print("\nVampire rules tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)

func _test_standard_credit_budget() -> void:
	_check(VampireRules.calculate_creation_credits([]) == 10, "standard sire begins with 10 credits")

func _test_standard_drawback_cap() -> void:
	var drawbacks: Array[String] = ["restless_hunger", "sun_frail", "sacred_aversion"]
	_check(VampireRules.calculate_creation_credits(drawbacks) == 17, "selected regular drawbacks add their credits")
	var capped: Array[String] = ["restless_hunger", "sun_frail", "sacred_aversion", "riverbound"]
	_check(VampireRules.calculate_creation_credits(capped) == 18, "standard credit ceiling is 18")

func _test_legendary_is_only_over_cap_start() -> void:
	var standard_max: Array[String] = ["restless_hunger", "sun_frail", "sacred_aversion", "riverbound"]
	var legendary: Array[String] = ["legendary", "restless_hunger", "sun_frail", "sacred_aversion", "riverbound"]
	_check(VampireRules.calculate_creation_credits(standard_max) == 18, "standard start cannot exceed 18 credits")
	_check(VampireRules.calculate_creation_credits(legendary) == 24, "Legendary Vampire uniquely raises the maximum to 24")

func _test_dark_parent_drawback() -> void:
	var traits: Array[String] = ["dark_parent"]
	var profile := VampireRules.build_profile("Mara", "Mother", "Sanguine", _base_stats(), traits, "")
	_check(profile["dark_parent"] == true, "Dark Father/Mother restriction is retained in sire profile")
	_check(profile["presentation"] == "Mother", "sire presentation determines the parent title")
	_check(VampireRules.calculate_creation_credits(traits) == 15, "Dark Father/Mother grants five credits")

func _test_bloodline_modifiers() -> void:
	var ferox := VampireRules.calculate_final_attributes("Ferox", _base_stats(), [])
	var sovereign := VampireRules.calculate_final_attributes("Sovereign", _base_stats(), [])
	var veilborn := VampireRules.calculate_final_attributes("Veilborn", _base_stats(), [])
	_check(ferox["might"] == 6, "Ferox improves Might")
	_check(sovereign["presence"] == 6, "Sovereign improves Presence")
	_check(veilborn["stealth"] == 6, "Veilborn improves Stealth")

func _test_eclipsed_lifestyle() -> void:
	var profile := VampireRules.build_profile("Ilyra", "Mother", "Eclipsed", _base_stats(), [], "")
	_check(profile["requires_sleep"] == false, "Eclipsed vampires never require sleep")
	_check(is_equal_approx(float(profile["hunger_multiplier"]), 0.45), "Eclipsed vampires need substantially less blood")
	_check(is_equal_approx(float(profile["sunlight_damage_multiplier"]), 0.30), "Eclipsed vampires tolerate sunlight better")
	_check(profile["power_key"] == "eclipsed_vigil", "Eclipsed vampires receive their weaker signature gift")

func _test_legendary_profile_flags() -> void:
	var traits: Array[String] = ["legendary"]
	var profile := VampireRules.build_profile("The Old One", "Father", "Ferox", _base_stats(), traits, "ferox_apex")
	_check(profile["is_legendary"] == true, "Legendary drawback is retained")
	_check(profile["safe_house_count"] == 3, "Legendary start records multiple safe houses")
	_check(profile["starting_alertness"] >= 70, "Legendary start begins with high authority alertness")
	_check(profile["power_key"] == "ferox_apex", "Legendary start equips a bloodline-specific unique gift")

func _test_boons_consume_credits() -> void:
	var stats := _base_stats()
	var traits: Array[String] = ["iron_will", "graceful_predator"]
	var spent := VampireRules.calculate_spent_credits(stats, traits)
	_check(spent == 2, "two +1 attribute boons cost two credits total")
	var directly_purchased := _base_stats()
	directly_purchased["will"] = 5
	directly_purchased["agility"] = 5
	_check(spent == VampireRules.calculate_spent_credits(directly_purchased, []), "buying two +1 attributes directly costs the same as the equivalent boons")

func _test_boon_pricing_matches_benefits() -> void:
	_check(VampireRules.TRAITS["iron_will"]["cost"] == 1, "Iron Will +1 attribute boon costs one credit")
	_check(VampireRules.TRAITS["graceful_predator"]["cost"] == 1, "Graceful Predator +1 attribute boon costs one credit")
	_check(VampireRules.TRAITS["commanding_presence"]["cost"] == 1, "Commanding Presence +1 attribute boon costs one credit")
	_check(VampireRules.TRAITS["predator_constitution"]["cost"] == 2, "20 additional health costs two credits")
	_check(VampireRules.TRAITS["blood_reserve"]["cost"] == 1, "30 additional stored blood units cost one credit")
	var one_boon: Array[String] = ["iron_will"]
	var final_attributes: Dictionary = VampireRules.calculate_final_attributes("Sovereign", _base_stats(), one_boon)
	_check(int(final_attributes["will"]) == 5, "one-credit attribute boon actually grants +1 to its attribute")
	var profile := VampireRules.build_profile("Test", "Father", "Sovereign", _base_stats(), one_boon, "")
	_check(int(profile["attributes"]["will"]) == 5, "built sire profile retains the one-credit attribute boon")

func _base_stats() -> Dictionary:
	return {"might": 4, "agility": 4, "endurance": 4, "presence": 4, "will": 4, "stealth": 4}
