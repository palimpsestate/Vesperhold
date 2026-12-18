extends SceneTree
## Validates the packed estate scene and its required layers without starting a full physics frame.
## Founding-vampire survival is covered by isolated behavior tests; project startup is tested in CI.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var main: Node = MAIN_SCENE.instantiate()
	_check(main.get_node_or_null("Ground") is TileMapLayer, "estate scene contains a ground TileMapLayer")
	_check(main.get_node_or_null("Floors") is TileMapLayer, "estate scene contains a floor TileMapLayer")
	_check(main.get_node_or_null("Structures") is TileMapLayer, "estate scene contains a structure TileMapLayer")
	_check(main.get_node_or_null("Roofs") is TileMapLayer, "estate scene contains a roof TileMapLayer")
	_check(main.get_node_or_null("SunOverlay") != null, "estate scene contains the sunlight overlay")
	_check(main.get_node_or_null("Camera2D") is Camera2D, "estate scene contains the gameplay camera")
	_check(main.get_script() != null, "estate scene is bound to the main controller script")
	main.free()
	print("\nEstate scene resource tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)
