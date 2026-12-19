extends SceneTree
## Smoke test for the actual scrollable Codex UI, independent of the full estate scene.

const MainScript = preload("res://scripts/main.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var controller = MainScript.new()
	controller.set("interface_layer", layer)
	controller.call("_toggle_codex")
	await process_frame

	var overlay: Control = layer.get_node_or_null("VampireCodexOverlay")
	_check(overlay != null, "Codex opens as an overlay")
	var scroll := _find_node_of_type(overlay, "ScrollContainer")
	_check(scroll != null, "Codex uses a vertical scroll container")
	var entries: VBoxContainer
	if scroll != null and scroll.get_child_count() > 0:
		entries = scroll.get_child(0) as VBoxContainer
	_check(entries != null and entries.get_child_count() >= 25, "Codex lays out all attribute, power and human-relations sections")
	var all_text := _collect_label_text(overlay)
	_check(all_text.contains("Might") and all_text.contains("Stealth"), "Codex shows the full attribute glossary")
	_check(all_text.contains("Predator's Surge") and all_text.contains("Stillness Beyond Sleep"), "Codex includes the first and final bloodline gift entries")
	_check(all_text.contains("15 stored blood") and all_text.contains("352 pixels"), "Codex includes numerical blood costs and transformation distances")
	_check(all_text.contains("Enthrallment") and all_text.contains("human Will"), "Codex explains the M4 social interaction mechanics")
	var body_label := _find_label_with_text(overlay, "Each point above 4 increases the sire's movement speed")
	_check(body_label != null and body_label.autowrap_mode != TextServer.AUTOWRAP_OFF, "Long Codex descriptions wrap instead of being clipped")

	layer.queue_free()
	controller.free()
	await process_frame
	print("\nCodex UI tests: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + description)
	else:
		failed += 1
		push_error("FAIL: " + description)

func _find_node_of_type(node: Node, type_name: String) -> Node:
	if node == null:
		return null
	for child in node.get_children():
		if child.get_class() == type_name:
			return child
		var nested := _find_node_of_type(child, type_name)
		if nested != null:
			return nested
	return null

func _collect_label_text(node: Node) -> String:
	var content := ""
	if node is Label:
		content += (node as Label).text + "\n"
	for child in node.get_children():
		content += _collect_label_text(child)
	return content

func _find_label_with_text(node: Node, fragment: String) -> Label:
	if node is Label and (node as Label).text.contains(fragment):
		return node as Label
	for child in node.get_children():
		var found := _find_label_with_text(child, fragment)
		if found != null:
			return found
	return null
