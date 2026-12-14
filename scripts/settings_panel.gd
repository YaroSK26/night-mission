extends ScrollContainer

const UI_THEME := preload("res://scripts/ui_theme.gd")

var waiting_action := ""
var binding_buttons: Dictionary = {}
var status_label: Label

func _ready() -> void:
	custom_minimum_size = Vector2(520.0, 360.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	add_child(content)
	_add_section_title(content, "AUDIO")
	_add_slider_row(content, "Music", "music_volume")
	_add_slider_row(content, "Sound effects", "effects_volume")
	_add_section_title(content, "ACCESSIBILITY")
	var flicker := CheckButton.new()
	flicker.text = "Light flicker"
	var settings := get_node("/root/GameSettings")
	flicker.button_pressed = bool(settings.get("light_flicker"))
	flicker.toggled.connect(Callable(settings, "set_light_flicker"))
	_make_row(content).add_child(flicker)
	_add_section_title(content, "MOVEMENT MODES")
	_add_mode_row(content, "Sprint", "sprint_toggle")
	_add_mode_row(content, "Crouch", "crouch_toggle")
	_add_section_title(content, "KEYBOARD CONTROLS")
	var controls := [
		{"label": "Move forward", "action": "move_forward"},
		{"label": "Move back", "action": "move_back"},
		{"label": "Move left", "action": "move_left"},
		{"label": "Move right", "action": "move_right"},
		{"label": "Interact", "action": "interact"},
		{"label": "Flashlight", "action": "flashlight"},
		{"label": "Drop item", "action": "drop_item"},
		{"label": "Crouch", "action": "crouch"},
		{"label": "Sprint", "action": "sprint"},
		{"label": "Inventory", "action": "inventory"},
		{"label": "Phone", "action": "phone"},
		{"label": "Inventory slot 1", "action": "inventory_slot_1"},
		{"label": "Inventory slot 2", "action": "inventory_slot_2"},
		{"label": "Inventory slot 3", "action": "inventory_slot_3"},
		{"label": "Pause / back", "action": "ui_cancel"}
	]
	for control in controls:
		_add_binding_row(content, str(control["label"]), str(control["action"]))
	status_label = Label.new()
	status_label.text = "Press Pause to cancel a bind. Click the Pause field again to stop binding it."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color(0.82, 0.76, 0.61))
	content.add_child(status_label)

func reset_view() -> void:
	scroll_vertical = 0
	if not waiting_action.is_empty():
		_finish_rebind("Binding cancelled.")

func _add_section_title(parent: VBoxContainer, title_text: String) -> void:
	var heading := Label.new()
	heading.text = title_text
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", UI_THEME.title_font())
	heading.add_theme_font_size_override("font_size", 19)
	heading.add_theme_color_override("font_color", Color(0.88, 0.78, 0.57))
	parent.add_child(heading)

func _make_row(parent: VBoxContainer) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_row_style())
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 38.0
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	return row

func _add_slider_row(parent: VBoxContainer, label_text: String, setting: String) -> void:
	var row := _make_row(parent)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 175.0
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.tooltip_text = "100% is full volume. Lower this slider to reduce the sound."
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var settings := get_node("/root/GameSettings")
	var setting_value := float(settings.get(setting))
	slider.value = setting_value * 100.0
	var value_label := Label.new()
	value_label.text = "%d%%" % roundi(slider.value)
	value_label.custom_minimum_size.x = 42.0
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(_on_volume_changed.bind(setting, value_label))
	row.add_child(slider)
	row.add_child(value_label)

func _add_mode_row(parent: VBoxContainer, label_text: String, setting: String) -> void:
	var row := _make_row(parent)
	var label := Label.new()
	label.text = "%s mode" % label_text
	label.custom_minimum_size.x = 175.0
	row.add_child(label)
	var mode := OptionButton.new()
	mode.add_item("Hold")
	mode.add_item("Toggle")
	mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var settings := get_node("/root/GameSettings")
	mode.select(1 if bool(settings.get(setting)) else 0)
	mode.item_selected.connect(_on_mode_changed.bind(setting))
	row.add_child(mode)

func _add_binding_row(parent: VBoxContainer, label_text: String, action: String) -> void:
	var row := _make_row(parent)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var button := Button.new()
	button.custom_minimum_size = Vector2(135.0, 32.0)
	button.text = str(get_node("/root/GameSettings").call("get_key_binding_text", action))
	button.add_theme_stylebox_override("normal", _make_button_style(Color(0.12, 0.16, 0.19, 1.0)))
	button.add_theme_stylebox_override("hover", _make_button_style(Color(0.2, 0.25, 0.28, 1.0)))
	button.add_theme_color_override("font_color", Color(0.88, 0.9, 0.9))
	button.pressed.connect(_begin_rebind.bind(action))
	row.add_child(button)
	binding_buttons[action] = button

func _begin_rebind(action: String) -> void:
	if waiting_action == action:
		_finish_rebind("Binding cancelled.")
		return
	if binding_buttons.has(waiting_action):
		(binding_buttons[waiting_action] as Button).text = str(get_node("/root/GameSettings").call("get_key_binding_text", waiting_action))
	waiting_action = action
	(binding_buttons[action] as Button).text = "Press a key..."
	status_label.text = "Press a key for %s." % action.replace("_", " ")

func _unhandled_key_input(event: InputEvent) -> void:
	if waiting_action.is_empty() or not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var key_code := key_event.physical_keycode if key_event.physical_keycode > 0 else key_event.keycode
	if event.is_action_pressed("ui_cancel") and waiting_action != "ui_cancel":
		_finish_rebind("Binding cancelled.")
	elif bool(get_node("/root/GameSettings").call("set_key_binding", waiting_action, key_code)):
		(binding_buttons[waiting_action] as Button).text = str(get_node("/root/GameSettings").call("get_key_binding_text", waiting_action))
		_finish_rebind("Key saved.")
	else:
		status_label.text = "That key is already assigned. Choose another."
	get_viewport().set_input_as_handled()

func _finish_rebind(message: String) -> void:
	if binding_buttons.has(waiting_action):
		(binding_buttons[waiting_action] as Button).text = str(get_node("/root/GameSettings").call("get_key_binding_text", waiting_action))
	waiting_action = ""
	status_label.text = message

func _on_volume_changed(value: float, setting: String, value_label: Label) -> void:
	value_label.text = "%d%%" % roundi(value)
	if setting == "music_volume":
		get_node("/root/GameSettings").call("set_music_volume", value / 100.0)
	else:
		get_node("/root/GameSettings").call("set_effects_volume", value / 100.0)

func _on_mode_changed(index: int, setting: String) -> void:
	var settings := get_node("/root/GameSettings")
	if setting == "sprint_toggle":
		settings.call("set_sprint_toggle", index == 1)
	else:
		settings.call("set_crouch_toggle", index == 1)

func _make_row_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.07, 0.085, 0.96)
	style.border_color = Color(0.2, 0.25, 0.27, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style

func _make_button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.45, 0.51, 0.52, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style
