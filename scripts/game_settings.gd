extends Node

const SETTINGS_PATH := "user://settings.cfg"
# Keep key choices in InputMap so every game script uses the same controls.
const REBINDABLE_ACTIONS: Array[String] = [
	"move_forward", "move_back", "move_left", "move_right", "interact",
	"flashlight", "drop_item", "crouch", "sprint", "inventory", "phone",
	"inventory_slot_1", "inventory_slot_2", "inventory_slot_3", "ui_cancel"
]

var music_volume := 0.7
var effects_volume := 0.5
var sprint_toggle := false
var crouch_toggle := false
var light_flicker := true

func _ready() -> void:
	prepare_audio()
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		music_volume = float(config.get_value("audio", "music", music_volume))
		effects_volume = float(config.get_value("audio", "effects", effects_volume))
		sprint_toggle = bool(config.get_value("controls", "sprint_toggle", sprint_toggle))
		crouch_toggle = bool(config.get_value("controls", "crouch_toggle", crouch_toggle))
		light_flicker = bool(config.get_value("accessibility", "light_flicker", light_flicker))
		for action in REBINDABLE_ACTIONS:
			var key_code := int(config.get_value("keybinds", action, 0))
			if key_code > 0:
				_apply_key_binding(action, key_code)
	_apply_audio()

func prepare_audio() -> void:
	_ensure_bus("Music")
	_ensure_bus("Effects")

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_save()

func set_effects_volume(value: float) -> void:
	effects_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_save()

func set_sprint_toggle(enabled: bool) -> void:
	sprint_toggle = enabled
	_save()

func set_crouch_toggle(enabled: bool) -> void:
	crouch_toggle = enabled
	_save()

func set_light_flicker(enabled: bool) -> void:
	light_flicker = enabled
	_save()

func get_key_binding_text(action: String) -> String:
	var key_code := _get_action_key_code(action)
	return OS.get_keycode_string(key_code) if key_code > 0 else "Unbound"

func get_conflicting_action(action: String, key_code: int) -> String:
	for other_action in REBINDABLE_ACTIONS:
		if other_action != action and _get_action_key_code(other_action) == key_code:
			return other_action
	return ""

func set_key_binding(action: String, key_code: int) -> bool:
	if not REBINDABLE_ACTIONS.has(action) or key_code <= 0:
		return false
	if not get_conflicting_action(action, key_code).is_empty():
		return false
	_apply_key_binding(action, key_code)
	_save()
	return true

func _get_action_key_code(action: String) -> int:
	if not InputMap.has_action(action):
		return 0
	for input_event in InputMap.action_get_events(action):
		if input_event is InputEventKey:
			var key_event := input_event as InputEventKey
			return key_event.physical_keycode if key_event.physical_keycode > 0 else key_event.keycode
	return 0

func _apply_key_binding(action: String, key_code: int) -> void:
	for input_event in InputMap.action_get_events(action):
		if input_event is InputEventKey:
			InputMap.action_erase_event(action, input_event)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = key_code
	InputMap.action_add_event(action, key_event)

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var bus_index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus_index, bus_name)
	AudioServer.set_bus_send(bus_index, "Master")

func _apply_audio() -> void:
	var music_bus := AudioServer.get_bus_index("Music")
	var effects_bus := AudioServer.get_bus_index("Effects")
	if music_bus >= 0:
		AudioServer.set_bus_volume_db(music_bus, linear_to_db(maxf(music_volume, 0.0001)))
	if effects_bus >= 0:
		AudioServer.set_bus_volume_db(effects_bus, linear_to_db(maxf(effects_volume, 0.0001)))

func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "effects", effects_volume)
	config.set_value("controls", "sprint_toggle", sprint_toggle)
	config.set_value("controls", "crouch_toggle", crouch_toggle)
	config.set_value("accessibility", "light_flicker", light_flicker)
	for action in REBINDABLE_ACTIONS:
		config.set_value("keybinds", action, _get_action_key_code(action))
	config.save(SETTINGS_PATH)
