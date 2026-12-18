extends SceneTree
## Ensures the game boots into a working sire-creation interface.
## Use explicit checks so an assertion failure cannot leave a headless test hanging.

const CREATION_SCENE: PackedScene = preload("res://scenes/character_creation.tscn")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var creator: Control = CREATION_SCENE.instantiate()
	root.add_child(creator)
	await process_frame
	_check(creator.get("bloodline_option") != null, "character creation builds the bloodline picker")
	_check(creator.get("attribute_value_labels") != null, "character creation builds attribute controls")
	_check(creator.get("create_button") != null, "character creation builds the awaken button")
	_check(creator.get("legendary_power_option") != null, "character creation prepares Legendary Vampire gift selection")
	creator.queue_free()
	await process_frame
	print("\nCharacter creation UI tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)
