extends SceneTree
## Ensures the game boots into a working sire-creation interface.

const CREATION_SCENE: PackedScene = preload("res://scenes/character_creation.tscn")

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var creator: Control = CREATION_SCENE.instantiate()
	root.add_child(creator)
	await process_frame
	var has_bloodline_picker := creator.get("bloodline_option") != null
	var has_attribute_labels := creator.get("attribute_value_labels") != null
	var has_create_button := creator.get("create_button") != null
	assert(has_bloodline_picker, "character creation builds the bloodline picker")
	assert(has_attribute_labels, "character creation builds attribute controls")
	assert(has_create_button, "character creation builds the awaken button")
	print("PASS: character creation UI instantiates and exposes core controls")
	creator.queue_free()
	await process_frame
	quit(0)
