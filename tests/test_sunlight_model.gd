extends SceneTree
## Headless unit tests for the sunlight grid model.
## Run: godot --headless --path . --script res://tests/test_sunlight_model.gd

const SunlightModel = preload("res://scripts/sunlight_model.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	_test_empty_daylight_exposes_entire_map()
	_test_night_has_no_exposure()
	_test_roof_protects_its_tile_and_casts_shadow()
	_test_wall_shadows_are_finite_and_directional()
	_test_sun_direction_reverses_shadow()
	_test_low_sun_casts_longer_shadows()

	print("\nSunlight tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)

func _test_empty_daylight_exposes_entire_map() -> void:
	var exposed := SunlightModel.calculate_exposed_cells(
		Vector2i(7, 4), {}, {}, Vector2.RIGHT, 1.0
	)
	_check(exposed.size() == 28, "empty map is fully sun-exposed during daylight")

func _test_night_has_no_exposure() -> void:
	var exposed := SunlightModel.calculate_exposed_cells(
		Vector2i(7, 4), {}, {}, Vector2.RIGHT, 0.0
	)
	_check(exposed.is_empty(), "nighttime produces no direct-sun exposure")

func _test_roof_protects_its_tile_and_casts_shadow() -> void:
	var roofs := {Vector2i(2, 1): true}
	var exposed := SunlightModel.calculate_exposed_cells(
		Vector2i(8, 3), roofs, {}, Vector2.RIGHT, 1.0
	)
	_check(not exposed.has(Vector2i(2, 1)), "roofed tile is protected")
	_check(not exposed.has(Vector2i(3, 1)), "roof casts a downstream shadow")
	_check(exposed.has(Vector2i(1, 1)), "roof does not shade the up-sun side")

func _test_wall_shadows_are_finite_and_directional() -> void:
	var structures := {Vector2i(2, 1): true}
	var exposed := SunlightModel.calculate_exposed_cells(
		Vector2i(10, 3), {}, structures, Vector2.RIGHT, 1.0
	)
	_check(not exposed.has(Vector2i(2, 1)), "wall tile is not treated as a walkable exposed tile")
	_check(not exposed.has(Vector2i(3, 1)), "wall shades the first downstream tile")
	_check(not exposed.has(Vector2i(4, 1)), "wall shades the second downstream tile")
	_check(exposed.has(Vector2i(5, 1)), "wall shadow ends after its finite range")
	_check(exposed.has(Vector2i(1, 1)), "wall does not shade the up-sun side")

func _test_sun_direction_reverses_shadow() -> void:
	var structures := {Vector2i(4, 1): true}
	var exposed := SunlightModel.calculate_exposed_cells(
		Vector2i(9, 3), {}, structures, Vector2.LEFT, 1.0
	)
	_check(not exposed.has(Vector2i(3, 1)), "reversed sun direction reverses the shadow")
	_check(exposed.has(Vector2i(5, 1)), "reversed sun direction leaves the opposite side lit")

func _test_low_sun_casts_longer_shadows() -> void:
	var structures := {Vector2i(1, 1): true}
	var low_sun := SunlightModel.calculate_exposed_cells(
		Vector2i(13, 3), {}, structures, Vector2.RIGHT, 0.2
	)
	var high_sun := SunlightModel.calculate_exposed_cells(
		Vector2i(13, 3), {}, structures, Vector2.RIGHT, 1.0
	)
	_check(not low_sun.has(Vector2i(8, 1)), "low sun casts a longer shadow")
	_check(high_sun.has(Vector2i(8, 1)), "high sun casts a shorter shadow")
