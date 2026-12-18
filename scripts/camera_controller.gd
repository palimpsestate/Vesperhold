extends RefCounted
## Camera state for follow-the-sire gameplay and temporary free-look panning.

var follow_enabled: bool = true
var is_panning: bool = false

func set_follow_enabled(camera: Camera2D, target_position: Vector2, enabled: bool) -> void:
	follow_enabled = enabled
	is_panning = false
	if follow_enabled:
		camera.global_position = target_position

func toggle_follow(camera: Camera2D, target_position: Vector2) -> void:
	set_follow_enabled(camera, target_position, not follow_enabled)

func begin_pan() -> void:
	is_panning = true
	follow_enabled = false

func end_pan() -> void:
	is_panning = false

func update(camera: Camera2D, target_position: Vector2) -> void:
	if follow_enabled and not is_panning:
		# Camera2D's built-in smoothing interpolates this target for a fluid follow.
		camera.global_position = target_position
