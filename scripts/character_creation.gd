extends Control
## Founding vampire character creation, point-buy, and bloodline selection.

const VampireRules = preload("res://scripts/vampire_rules.gd")

var attributes: Dictionary = {}
var selected_traits: Dictionary = {}
var trait_buttons: Dictionary = {}
var attribute_value_labels: Dictionary = {}
var attribute_rows: Dictionary = {}

var sire_name_input: LineEdit
var presentation_option: OptionButton
var bloodline_option: OptionButton
var bloodline_description: Label
var credit_label: Label
var summary_label: Label
var legendary_power_option: OptionButton
var legendary_power_row: HBoxContainer
var create_button: Button
var warning_label: Label

func _ready() -> void:
	for stat_key in VampireRules.STAT_KEYS:
		attributes[stat_key] = VampireRules.BASE_ATTRIBUTE_VALUE
	_build_screen()
	_refresh_screen()

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = Color(0.035, 0.043, 0.060, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	# Fixed header.
	var header := VBoxContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.anchor_top = 0.0
	header.anchor_bottom = 0.0
	header.offset_left = 24
	header.offset_right = -24
	header.offset_top = 16
	header.offset_bottom = 76
	header.add_theme_constant_override("separation", 2)
	add_child(header)

	var title := Label.new()
	title.text = "VESPERHOLD  //  THE FOUNDING BLOOD"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.88, 0.79, 0.68))
	header.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Create the sire. Choose the burden. The life they lead will decide what they become."
	subtitle.add_theme_color_override("font_color", Color(0.63, 0.66, 0.72))
	header.add_child(subtitle)

	# The configuration columns scroll independently from the fixed action bar.
	var content_scroll := ScrollContainer.new()
	content_scroll.anchor_left = 0.0
	content_scroll.anchor_right = 1.0
	content_scroll.anchor_top = 0.0
	content_scroll.anchor_bottom = 1.0
	content_scroll.offset_left = 24
	content_scroll.offset_right = -24
	content_scroll.offset_top = 88
	content_scroll.offset_bottom = -154
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(content_scroll)

	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 12)
	content_scroll.add_child(columns)

	var identity_panel := _make_panel()
	identity_panel.custom_minimum_size = Vector2(275, 0)
	columns.add_child(identity_panel)
	var identity := VBoxContainer.new()
	identity.add_theme_constant_override("separation", 8)
	identity_panel.add_child(identity)
	_add_section_title(identity, "IDENTITY & BLOODLINE")

	_add_label(identity, "Name of the sire")
	sire_name_input = LineEdit.new()
	sire_name_input.text = "Aldric Vesper"
	sire_name_input.placeholder_text = "Enter a name"
	sire_name_input.max_length = 32
	sire_name_input.text_changed.connect(_refresh_screen)
	identity.add_child(sire_name_input)

	_add_label(identity, "Sire presentation")
	presentation_option = OptionButton.new()
	presentation_option.add_item("Father")
	presentation_option.add_item("Mother")
	presentation_option.item_selected.connect(_refresh_screen)
	identity.add_child(presentation_option)

	_add_label(identity, "Bloodline")
	bloodline_option = OptionButton.new()
	for bloodline_name in VampireRules.get_bloodline_names():
		bloodline_option.add_item(bloodline_name)
	bloodline_option.item_selected.connect(_on_bloodline_selected)
	identity.add_child(bloodline_option)
	bloodline_option.select(1)

	bloodline_description = Label.new()
	bloodline_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bloodline_description.custom_minimum_size.y = 130
	bloodline_description.add_theme_color_override("font_color", Color(0.76, 0.75, 0.73))
	identity.add_child(bloodline_description)

	var lineage_note := Label.new()
	lineage_note.text = "Bloodline gifts are shaped by use and lifestyle over the course of a campaign. This screen selects only the starting inheritance."
	lineage_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lineage_note.add_theme_color_override("font_color", Color(0.58, 0.62, 0.69))
	identity.add_child(lineage_note)

	var stats_panel := _make_panel()
	stats_panel.custom_minimum_size = Vector2(300, 0)
	columns.add_child(stats_panel)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	stats_panel.add_child(stats)
	_add_section_title(stats, "STARTING ATTRIBUTES")
	_add_label(stats, "Base value: 4 · Each +1 attribute costs 1 credit. Buy up to 8 before bloodline modifiers.")
	for stat_key in VampireRules.STAT_KEYS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		stats.add_child(row)
		var stat_name := Label.new()
		stat_name.text = _stat_label(stat_key)
		stat_name.custom_minimum_size.x = 98
		stat_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(stat_name)
		var minus := Button.new()
		minus.text = "−"
		minus.custom_minimum_size.x = 30
		minus.pressed.connect(_change_attribute.bind(stat_key, -1))
		row.add_child(minus)
		var value_label := Label.new()
		value_label.text = "4"
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.custom_minimum_size.x = 54
		row.add_child(value_label)
		var plus := Button.new()
		plus.text = "+"
		plus.custom_minimum_size.x = 30
		plus.pressed.connect(_change_attribute.bind(stat_key, 1))
		row.add_child(plus)
		attribute_value_labels[stat_key] = value_label
		attribute_rows[stat_key] = {"minus": minus, "plus": plus}

	var stats_note := Label.new()
	stats_note.text = "Final attributes include bloodline modifiers and selected boons. Physical attributes affect movement and health now; social and stealth values prepare later systems."
	stats_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_note.add_theme_color_override("font_color", Color(0.58, 0.62, 0.69))
	stats.add_child(stats_note)

	var trait_panel := _make_panel()
	trait_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trait_panel.custom_minimum_size.x = 350
	columns.add_child(trait_panel)
	var trait_column := VBoxContainer.new()
	trait_column.add_theme_constant_override("separation", 5)
	trait_panel.add_child(trait_column)
	_add_section_title(trait_column, "TRAITS & BURDENS")
	_add_label(trait_column, "Boons spend credits; drawbacks grant them. A +1 attribute boon costs the same as buying +1 directly.")

	var trait_list := VBoxContainer.new()
	trait_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trait_list.add_theme_constant_override("separation", 2)
	trait_column.add_child(trait_list)

	_add_section_title(trait_list, "BOONS · COST CREDITS")
	for trait_key in VampireRules.get_trait_names_by_kind("boon"):
		_add_trait_button(trait_list, trait_key)
	_add_section_title(trait_list, "DRAWBACKS · EARN CREDITS")
	for trait_key in VampireRules.get_trait_names_by_kind("drawback"):
		_add_trait_button(trait_list, trait_key)

	legendary_power_row = HBoxContainer.new()
	legendary_power_row.visible = false
	trait_column.add_child(legendary_power_row)
	var legendary_label := Label.new()
	legendary_label.text = "Legendary gift"
	legendary_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	legendary_power_row.add_child(legendary_label)
	legendary_power_option = OptionButton.new()
	legendary_power_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legendary_power_option.item_selected.connect(_refresh_screen)
	legendary_power_row.add_child(legendary_power_option)

	# Fixed footer: always visible, even when the configuration columns need scrolling.
	var footer := _make_panel()
	footer.anchor_left = 0.0
	footer.anchor_right = 1.0
	footer.anchor_top = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_left = 24
	footer.offset_right = -24
	footer.offset_top = -142
	footer.offset_bottom = -16
	footer.custom_minimum_size.y = 126
	add_child(footer)

	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 12)
	footer.add_child(footer_row)
	var footer_information := VBoxContainer.new()
	footer_information.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_information.add_theme_constant_override("separation", 3)
	footer_row.add_child(footer_information)

	credit_label = Label.new()
	credit_label.add_theme_font_size_override("font_size", 17)
	credit_label.add_theme_color_override("font_color", Color(0.94, 0.81, 0.57))
	footer_information.add_child(credit_label)
	summary_label = Label.new()
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.add_theme_color_override("font_color", Color(0.70, 0.73, 0.79))
	footer_information.add_child(summary_label)
	warning_label = Label.new()
	warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning_label.add_theme_color_override("font_color", Color(0.88, 0.48, 0.39))
	footer_information.add_child(warning_label)

	var footer_actions := VBoxContainer.new()
	footer_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_actions.add_theme_constant_override("separation", 6)
	footer_row.add_child(footer_actions)
	var reset_button := Button.new()
	reset_button.text = "Reset attributes"
	reset_button.custom_minimum_size = Vector2(180, 32)
	reset_button.pressed.connect(_reset_attributes)
	footer_actions.add_child(reset_button)
	create_button = Button.new()
	create_button.text = "AWAKEN THE FOUNDING VAMPIRE"
	create_button.custom_minimum_size = Vector2(280, 48)
	create_button.pressed.connect(_create_vampire)
	create_button.tooltip_text = "Commit your sire's creation and enter the manor."
	footer_actions.add_child(create_button)

func _make_panel() -> PanelContainer:

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.075, 0.083, 0.108, 0.96)
	style.border_color = Color(0.28, 0.25, 0.25, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _add_section_title(parent: Node, text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	label.add_theme_color_override("font_color", Color(0.88, 0.73, 0.58))
	label.add_theme_font_size_override("font_size", 14)
	parent.add_child(label)

func _add_label(parent: Node, text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	label.add_theme_color_override("font_color", Color(0.67, 0.70, 0.76))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

func _add_trait_button(parent: Node, trait_key: String) -> void:
	var trait_data: Dictionary = VampireRules.TRAITS[trait_key]
	var check := CheckButton.new()
	var cost_text := ""
	if trait_data["kind"] == "boon":
		cost_text = "  (−%d)" % int(trait_data["cost"])
	else:
		cost_text = "  (+%d)" % int(trait_data["credit"])
	var trait_display_name := str(trait_data["name"])
	if trait_key == "dark_parent":
		trait_display_name = "Dark Father"
	check.text = trait_display_name + cost_text
	check.tooltip_text = str(trait_data["description"])
	check.toggled.connect(_on_trait_toggled.bind(trait_key))
	parent.add_child(check)
	trait_buttons[trait_key] = check
	var description := Label.new()
	description.text = "    " + str(trait_data["description"])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 11)
	description.add_theme_color_override("font_color", Color(0.56, 0.60, 0.67))
	parent.add_child(description)

func _on_bloodline_selected(_index: int) -> void:
	_refresh_legendary_powers()
	_refresh_screen()

func _on_trait_toggled(pressed: bool, trait_key: String) -> void:
	if pressed:
		selected_traits[trait_key] = true
	else:
		selected_traits.erase(trait_key)

	if pressed and str(VampireRules.TRAITS[trait_key]["kind"]) == "drawback" and trait_key != "legendary":
		if _regular_drawback_credits() > VampireRules.MAX_DRAWBACK_CREDITS:
			selected_traits.erase(trait_key)
			trait_buttons[trait_key].set_pressed_no_signal(false)
			warning_label.text = "Regular drawback credits cannot exceed %d. Legendary Vampire is separate." % VampireRules.MAX_DRAWBACK_CREDITS
			_refresh_screen()
			return

	if pressed and str(VampireRules.TRAITS[trait_key]["kind"]) == "boon":
		if _spent_credits() > _creation_budget():
			selected_traits.erase(trait_key)
			trait_buttons[trait_key].set_pressed_no_signal(false)
			warning_label.text = "That boon exceeds the credits currently available."
			_refresh_screen()
			return

	if trait_key == "legendary":
		_refresh_legendary_powers()
	_refresh_screen()

func _regular_drawback_credits() -> int:
	var total := 0
	for trait_key in selected_traits.keys():
		if trait_key == "legendary":
			continue
		var data: Dictionary = VampireRules.TRAITS[trait_key]
		if data["kind"] == "drawback":
			total += int(data["credit"])
	return total

func _selected_trait_array() -> Array[String]:
	var result: Array[String] = []
	for trait_key in selected_traits.keys():
		result.append(str(trait_key))
	return result

func _creation_budget() -> int:
	return VampireRules.calculate_creation_credits(_selected_trait_array())

func _spent_credits() -> int:
	return VampireRules.calculate_spent_credits(attributes, _selected_trait_array())

func _change_attribute(stat_key: String, amount: int) -> void:
	var next_value := int(attributes[stat_key]) + amount
	if next_value < VampireRules.BASE_ATTRIBUTE_VALUE or next_value > VampireRules.MAX_PURCHASED_ATTRIBUTE:
		return
	var previous := int(attributes[stat_key])
	attributes[stat_key] = next_value
	if _spent_credits() > _creation_budget():
		attributes[stat_key] = previous
		warning_label.text = "Not enough remaining credits for that attribute increase."
	_refresh_screen()

func _reset_attributes() -> void:
	for stat_key in VampireRules.STAT_KEYS:
		attributes[stat_key] = VampireRules.BASE_ATTRIBUTE_VALUE
	_refresh_screen()

func _refresh_legendary_powers() -> void:
	if legendary_power_option == null or bloodline_option == null:
		return
	var is_legendary := selected_traits.has("legendary")
	legendary_power_row.visible = is_legendary
	legendary_power_option.clear()
	var bloodline_name := bloodline_option.get_item_text(bloodline_option.selected)
	var bloodline_data: Dictionary = VampireRules.BLOODLINES[bloodline_name]
	for power_data in bloodline_data["legendary_powers"]:
		legendary_power_option.add_item(str(power_data["name"]))
		var index := legendary_power_option.item_count - 1
		legendary_power_option.set_item_metadata(index, str(power_data["key"]))
		legendary_power_option.set_item_tooltip(index, str(power_data["description"]))
	if legendary_power_option.item_count > 0:
		legendary_power_option.select(0)

func _refresh_screen(_unused: Variant = null) -> void:
	if credit_label == null:
		return
	var budget := _creation_budget()
	var spent := _spent_credits()
	if trait_buttons.has("dark_parent"):
		var parent_title := "Father" if presentation_option.selected == 0 else "Mother"
		trait_buttons["dark_parent"].text = "Dark %s  (+5)" % parent_title
	var remaining := budget - spent
	var regular_drawbacks := _regular_drawback_credits()
	var is_legendary := selected_traits.has("legendary")
	var bloodline_name := bloodline_option.get_item_text(bloodline_option.selected)
	var bloodline_data: Dictionary = VampireRules.BLOODLINES[bloodline_name]
	bloodline_description.text = str(bloodline_data["description"])
	for stat_key in VampireRules.STAT_KEYS:
		var final_value: int = int(VampireRules.calculate_final_attributes(bloodline_name, attributes, _selected_trait_array())[stat_key])
		var base_value := int(attributes[stat_key])
		var modifier := int(final_value) - base_value
		var mod_text := "  (%+d)" % modifier if modifier != 0 else ""
		attribute_value_labels[stat_key].text = "%d%s" % [final_value, mod_text]
		attribute_rows[stat_key]["minus"].disabled = base_value <= VampireRules.BASE_ATTRIBUTE_VALUE
		attribute_rows[stat_key]["plus"].disabled = base_value >= VampireRules.MAX_PURCHASED_ATTRIBUTE or remaining <= 0
	credit_label.text = "CREDITS  %d available  ·  %d spent  ·  %d remaining" % [budget, spent, remaining]
	summary_label.text = "Regular drawback credits: %d / %d  ·  %s  ·  Starting blood cache: %d" % [
		regular_drawbacks,
		VampireRules.MAX_DRAWBACK_CREDITS,
		"LEGENDARY START · High authority alert · 3 safe houses" if is_legendary else "Standard hidden-estate start",
		60 + (30 if selected_traits.has("blood_reserve") else 0)
	]
	if warning_label.text.is_empty() or remaining >= 0:
		warning_label.text = "Legendary starts begin under active investigation; investigation and safe-house travel systems arrive in a later milestone." if is_legendary else ""
	create_button.disabled = remaining < 0 or sire_name_input.text.strip_edges().is_empty()
	if is_legendary:
		_refresh_legendary_visibility_only()

func _refresh_legendary_visibility_only() -> void:
	legendary_power_row.visible = selected_traits.has("legendary")

func _stat_label(stat_key: String) -> String:
	match stat_key:
		"might": return "Might"
		"agility": return "Agility"
		"endurance": return "Endurance"
		"presence": return "Presence"
		"will": return "Will"
		"stealth": return "Stealth"
	return stat_key.capitalize()

func _create_vampire() -> void:
	if sire_name_input.text.strip_edges().is_empty():
		return
	var bloodline_name := bloodline_option.get_item_text(bloodline_option.selected)
	var presentation := presentation_option.get_item_text(presentation_option.selected)
	var power_key := ""
	if selected_traits.has("legendary") and legendary_power_option.item_count > 0:
		power_key = str(legendary_power_option.get_selected_metadata())
	var profile := VampireRules.build_profile(
		sire_name_input.text,
		presentation,
		bloodline_name,
		attributes,
		_selected_trait_array(),
		power_key
	)
	var game_state := get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("GameState autoload is missing; cannot begin the estate simulation.")
		return
	game_state.call("set_founding_vampire", profile)
	get_tree().change_scene_to_file("res://scenes/main.tscn")
