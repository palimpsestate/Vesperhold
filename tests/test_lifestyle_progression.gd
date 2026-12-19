extends SceneTree
## Tests lifestyle-driven automatic stat growth, bloodline gifts, and broad-only forecast.

const LifestyleProgression = preload("res://scripts/lifestyle_progression.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	_test_no_growth_before_meaningful_lifestyle()
	_test_lifestyle_determines_automatic_stat_growth()
	_test_bloodline_gift_unlocks_from_practice()
	_test_gift_unlocks_can_be_cycled()
	_test_forecast_is_broad_and_hides_exact_scores()
	_test_attribute_growth_has_a_cap()
	_test_bloodlines_develop_from_distinct_behaviors()
	print("\nLifestyle progression tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)

func _test_no_growth_before_meaningful_lifestyle() -> void:
	var lifestyle = _create_lifestyle("Sanguine")
	_check(lifestyle.awakening_count == 0, "new sire begins without awakenings")
	_check(lifestyle.attributes["will"] == 4, "creation stats are unchanged at campaign start")
	_check(lifestyle.get_lifestyle_forecast() == "Your nature is still taking shape.", "early forecast does not reveal a predetermined growth path")

func _test_lifestyle_determines_automatic_stat_growth() -> void:
	var lifestyle = _create_lifestyle("Sanguine")
	for _i in range(2):
		lifestyle.record_action("power_use", "sanguine_mend")
	_check(lifestyle.awakening_count == 0, "stat growth waits until the first awakening milestone")
	_check(lifestyle.attributes["will"] == 4, "no stat is selected or increased before the milestone")
	lifestyle.record_action("feed")
	_check(lifestyle.awakening_count == 1, "meaningful actions trigger an automatic awakening")
	_check(lifestyle.attributes["will"] == 5, "bloodcraft-heavy lifestyle automatically increases Will")
	_check(lifestyle.attributes["might"] == 4, "the player cannot redirect lifestyle-based growth into another stat")
	_check(lifestyle.get_latest_transformation().contains("Will"), "the chronicle records the actual transformation")

func _test_bloodline_gift_unlocks_from_practice() -> void:
	var lifestyle = _create_lifestyle("Sanguine")
	lifestyle.record_action("power_use", "sanguine_mend")
	lifestyle.record_action("power_use", "sanguine_mend")
	_check(lifestyle.unlocked_powers.has("sanguine_tide"), "repeated bloodcraft practice automatically unlocks Blood Tide")
	_check(not lifestyle.unlocked_powers.has("sanguine_renewal"), "advanced gift remains locked until deeper practice")
	lifestyle.record_action("power_use", "sanguine_mend")
	lifestyle.record_action("power_use", "sanguine_mend")
	_check(lifestyle.unlocked_powers.has("sanguine_renewal"), "sustained bloodcraft automatically unlocks Crimson Renewal")

func _test_gift_unlocks_can_be_cycled() -> void:
	var lifestyle = _create_lifestyle("Veilborn")
	var initial_power: String = lifestyle.active_power
	for _i in range(2):
		lifestyle.record_action("power_use", "veil_step")
	_check(lifestyle.unlocked_powers.has("veil_mist"), "shadow practice grants Mist Passage")
	var new_power: String = lifestyle.cycle_active_power()
	_check(new_power == "veil_mist", "player can cycle to an automatically earned gift")
	_check(new_power != initial_power, "cycling changes the active gift without choosing its acquisition")

func _test_forecast_is_broad_and_hides_exact_scores() -> void:
	var lifestyle = _create_lifestyle("Sovereign")
	for _i in range(2):
		lifestyle.record_action("power_use", "sovereign_presence")
	var forecast: String = lifestyle.get_lifestyle_forecast()
	_check(forecast.contains("command"), "forecast communicates a broad command tendency")
	_check(not forecast.contains("4"), "forecast hides exact affinity values")
	_check(not forecast.contains("sovereign_writ"), "forecast does not reveal the precise next gift")
	_check(lifestyle.get_public_summary().has("awakening"), "public summary reports broad awakening stage")

func _test_attribute_growth_has_a_cap() -> void:
	var lifestyle = _create_lifestyle("Ferox")
	for stat_key in ["might", "agility", "endurance", "presence", "will", "stealth"]:
		lifestyle.attributes[stat_key] = LifestyleProgression.ATTRIBUTE_GROWTH_CAP
	for _i in range(20):
		lifestyle.record_action("power_use", "ferox_surge")
	_check(lifestyle.attributes["might"] <= LifestyleProgression.ATTRIBUTE_GROWTH_CAP, "automatic growth never exceeds the attribute cap")

func _test_bloodlines_develop_from_distinct_behaviors() -> void:
	var ferox = _create_lifestyle("Ferox")
	var eclipsed = _create_lifestyle("Eclipsed")
	for _i in range(3):
		ferox.record_action("power_use", "ferox_surge")
		eclipsed.record_action("sunlight_survival")
	_check(ferox.get_lifestyle_forecast().contains("ferocity"), "Ferox surge practice shapes a ferocity tendency")
	_check(eclipsed.get_lifestyle_forecast().contains("fortitude"), "Eclipsed exposure survival shapes a fortitude tendency")
	_check(ferox.attributes["might"] > 4, "Ferox physical practice eventually strengthens Might")
	_check(eclipsed.attributes["endurance"] > 5, "Eclipsed adaptation eventually strengthens Endurance")

func _create_lifestyle(bloodline: String):
	var lifestyle = LifestyleProgression.new()
	var stats := {"might": 4, "agility": 4, "endurance": 4, "presence": 4, "will": 4, "stealth": 4}
	var starting_powers := {
		"Ferox": "ferox_surge",
		"Sovereign": "sovereign_presence",
		"Sanguine": "sanguine_mend",
		"Veilborn": "veil_step",
		"Eclipsed": "eclipsed_vigil"
	}
	lifestyle.configure(bloodline, stats, starting_powers[bloodline], starting_powers[bloodline])
	return lifestyle
