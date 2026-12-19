extends SceneTree
## Ensures the player-facing mechanics codex covers every attribute and gift without truncated entries.

const VampireCodex = preload("res://scripts/vampire_codex.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var attributes := VampireCodex.get_attribute_entries()
	var powers := VampireCodex.get_power_entries()
	_check(attributes.size() == 6, "codex defines all six vampire attributes")
	_check(powers.size() == 15, "codex defines all fifteen normal and advanced bloodline gifts")
	for attribute in attributes:
		_check(not str(attribute.get("description", "")).is_empty(), "%s has a mechanical description" % str(attribute.get("name", "Attribute")))
	for power in powers:
		_check(not str(power.get("description", "")).is_empty(), "%s has a full effect description" % str(power.get("name", "Gift")))
		_check(str(power.get("description", "")).length() >= 35, "%s description is detailed enough to explain its effect" % str(power.get("name", "Gift")))
	_check(_find_power("sanguine_mend").contains("15 stored blood"), "Blood Mend documents its blood cost")
	_check(_find_power("sovereign_presence").contains("4 Presence"), "Imperious Bearing documents its Presence bonus")
	_check(_find_power("veil_step").contains("3 tiles"), "Umbral Step documents its travel distance")
	_check(_find_attribute("Agility").contains("5.5%"), "Agility documents its movement modifier")
	_check(_find_attribute("Endurance").contains("10 maximum health"), "Endurance documents its health modifier")
	print("\nVampire codex tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)

func _find_power(key: String) -> String:
	for entry in VampireCodex.get_power_entries():
		if str(entry.get("key", "")) == key:
			return str(entry.get("description", ""))
	return ""

func _find_attribute(name: String) -> String:
	for entry in VampireCodex.get_attribute_entries():
		if str(entry.get("name", "")) == name:
			return str(entry.get("description", ""))
	return ""
