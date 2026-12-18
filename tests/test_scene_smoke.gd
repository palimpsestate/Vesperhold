extends SceneTree
## Fast integration smoke test for main estate scene and vampire spawn.
## Detailed survival behavior is covered separately by test_vampire_pawn.gd.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var main: Variant = MAIN_SCENE.instantiate()
	root.add_child(main)
	await process_frame

	_check(main.get_node_or_null("Ground") != null, "main scene creates the ground layer")
	_check(main.get_node_or_null("Floors") != null, "main scene creates the floor layer")
	_check(main.get_node_or_null("Structures") != null, "main scene creates the structure layer")
	_check(main.get_node_or_null("Roofs") != null, "main scene creates the roof layer")
	var ground_layer: TileMapLayer = main.get_node_or_null("Ground") as TileMapLayer
	_check(ground_layer != null and ground_layer.tile_set != null, "runtime tileset is initialized")

	if main.player == null:
		_check(false, "main scene spawns the founding vampire")
		print("\nEstate smoke tests: %d passed, %d failed" % [passed, failed])
		quit(1)
		return

	_check(main.player.bloodline == "Sovereign", "fallback smoke-test sire receives default bloodline")
	_check(main._world_to_cell(main.player.global_position) == Vector2i(14, 13), "founding vampire begins in the crypt")
	_check(main.player.blood_stock > 0, "founding vampire begins with stored blood")
	_check(main.exposed_cells.has(Vector2i(22, 13)) == false or main.daylight_strength < 0.06, "sunlight model is initialized for the estate")

	print("\nEstate smoke tests: %d passed, %d failed" % [passed, failed])
	main.queue_free()
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)
