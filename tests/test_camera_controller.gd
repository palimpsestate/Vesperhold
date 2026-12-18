extends SceneTree
## Tests camera follow, temporary free pan, and recenter behavior.

const CameraController = preload("res://scripts/camera_controller.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var camera := Camera2D.new()
	root.add_child(camera)
	var sire := Node2D.new()
	root.add_child(sire)
	var rig = CameraController.new()

	sire.global_position = Vector2(420, 310)
	rig.set_follow_enabled(camera, sire.global_position, true)
	_check(rig.follow_enabled, "camera follow is enabled by default")
	_check(camera.global_position.is_equal_approx(sire.global_position), "enabling follow centers the camera on the sire")

	sire.global_position = Vector2(520, 360)
	rig.update(camera, sire.global_position)
	_check(camera.global_position.is_equal_approx(sire.global_position), "camera follows the sire as the vampire moves")

	rig.begin_pan()
	_check(not rig.follow_enabled and rig.is_panning, "starting a drag releases the camera from the sire")
	camera.global_position = Vector2(100, 120)
	sire.global_position = Vector2(620, 410)
	rig.update(camera, sire.global_position)
	_check(camera.global_position.is_equal_approx(Vector2(100, 120)), "free camera remains at the manually panned position")

	rig.end_pan()
	_check(not rig.follow_enabled and not rig.is_panning, "releasing drag leaves camera in free-look mode")
	rig.toggle_follow(camera, sire.global_position)
	_check(rig.follow_enabled, "follow can be re-enabled")
	_check(camera.global_position.is_equal_approx(sire.global_position), "re-enabling follow recenters immediately on the sire")

	camera.queue_free()
	sire.queue_free()
	print("\nCamera controller tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)
