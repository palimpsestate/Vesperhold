extends SceneTree
## Ensures the game boots into a working sire-creation interface.
## Use explicit checks so an assertion failure cannot leave a headless test hanging.

const CREATION_SCENE: PackedScene = preload("res://scenes/character_creation.tscn")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	root.size = Vector2i(1124, 612)
	var creator: Control = CREATION_SCENE.instantiate()
	root.add_child(creator)
	await process_frame
	await process_frame
	_check(creator.get("bloodline_option") != null, "character creation builds the bloodline picker")
	_check(creator.get("attribute_value_labels") != null, "character creation builds attribute controls")
	_check(creator.get("create_button") != null, "character creation builds the awaken button")
	_check(creator.get("legendary_power_option") != null, "character creation prepares Legendary Vampire gift selection")
	var awaken: Button = creator.get("create_button")
	_check(awaken.visible and awaken.is_visible_in_tree(), "Awaken action is visible in the character creator")
	var awaken_rect := awaken.get_global_rect()
	_check(awaken_rect.size.y > 0.0 and awaken_rect.position.y >= 0.0, "Awaken button has a non-zero on-screen rectangle")
	var viewport_bottom: float = creator.get_viewport().get_visible_rect().end.y
	_check(awaken_rect.end.y <= viewport_bottom, "Awaken button remains inside the visible stretched viewport at compact window size")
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
