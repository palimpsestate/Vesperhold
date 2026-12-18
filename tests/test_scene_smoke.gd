extends SceneTree
## Integration smoke tests for the demo manor and the founding vampire.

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

	main.game_minute = 12 * 60
	main._update_environment(true)
	_check(
		main.exposed_cells.has(Vector2i(22, 13)),
		"open interior of the east wing remains sun-exposed at midday"
	)
	_check(
		not main.exposed_cells.has(Vector2i(14, 13)),
		"roofed west wing remains protected at midday"
	)

	_check(main.player != null, "founding vampire spawns in the manor")
	_check(main.player.bloodline == "Sovereign", "default smoke-test sire receives fallback bloodline")
	_check(main._world_to_cell(main.player.global_position) == Vector2i(14, 13), "founding vampire begins inside the crypt")

	var stock_before: int = main.player.blood_stock
	main.player.hunger = 70.0
	_check(main.player.feed_from_stored_blood(), "founding vampire can feed from the blood reserve")
	_check(main.player.blood_stock == stock_before - 25, "feeding consumes reserve blood")

	main.player.health -= 20.0
	var health_before: float = main.player.health
	main.player.begin_rest()
	main.player.advance_simulation(60, false, 0.0, false)
	_check(main.player.health > health_before, "rest restores health over simulated time")

	main.player.end_rest()
	main.player.global_position = Vector2(22 * 32 + 16, 13 * 32 + 16)
	main._update_environment(true)
	var exposed_now: bool = main.exposed_cells.has(Vector2i(22, 13))
	var health_before_sun: float = main.player.health
	main.player.advance_simulation(5, exposed_now, main.daylight_strength, true)
	_check(exposed_now, "open east wing tile is exposed during midday")
	_check(main.player.health < health_before_sun, "direct sunlight damages the exposed founding vampire")

	main.queue_free()
	await process_frame
	print("\nScene integration tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)
