extends Control

const INTRO_SCENE := "res://scenes/intro.tscn"
const GAME_LOADING := preload("res://scripts/game_loading.gd")
const SAVE_SLOTS := preload("res://scripts/save_slots.gd")
const UI_THEME := preload("res://scripts/ui_theme.gd")
const SETTINGS_PANEL := preload("res://scripts/settings_panel.gd")
const STARTUP_LOGO: Texture2D = preload("res://icon.webp")
const STARTUP_LOGO_DURATION := 3.0

var menu_page: VBoxContainer
var settings_page: VBoxContainer
var saves_page: VBoxContainer
var loading_game := false
var settings_controls: ScrollContainer

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Show the logo only on the first visit to the menu in this launch.
	var tree := get_tree()
	if not tree.has_meta("startup_logo_shown"):
		tree.set_meta("startup_logo_shown", true)
		set_process_unhandled_input(false)
		await _show_startup_logo()
		set_process_unhandled_input(true)
	_build_menu()

func _show_startup_logo() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color.BLACK
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var logo := TextureRect.new()
	logo.texture = STARTUP_LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	logo.offset_left = -160.0
	logo.offset_top = -160.0
	logo.offset_right = 160.0
	logo.offset_bottom = 160.0
	backdrop.add_child(logo)

	await get_tree().process_frame
	await get_tree().create_timer(STARTUP_LOGO_DURATION).timeout
	backdrop.queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if not loading_game and is_instance_valid(menu_page) and event.is_action_pressed("ui_cancel") and not menu_page.visible:
		_show_menu()
		get_viewport().set_input_as_handled()

func _build_menu() -> void:
	var background := ColorRect.new()
	background.color = Color(0.012, 0.02, 0.035, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var side_glow := ColorRect.new()
	side_glow.color = Color(0.12, 0.09, 0.065, 0.1)
	side_glow.anchor_right = 0.32
	side_glow.anchor_bottom = 1.0
	add_child(side_glow)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var pages := VBoxContainer.new()
	pages.custom_minimum_size = Vector2(560.0, 670.0)
	pages.add_theme_constant_override("separation", 22)
	center.add_child(pages)

	menu_page = VBoxContainer.new()
	menu_page.add_theme_constant_override("separation", 18)
	menu_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_page.alignment = BoxContainer.ALIGNMENT_CENTER
	pages.add_child(menu_page)
	_add_title(menu_page, "NIGHT MISSION")
	var title_gap := Control.new()
	title_gap.custom_minimum_size = Vector2(0.0, 72.0)
	menu_page.add_child(title_gap)
	var slots := SAVE_SLOTS.list_slots()
	if not slots.is_empty():
		_add_button(menu_page, "CONTINUE", _load_game.bind(str(slots[0]["path"])))
		_add_button(menu_page, "LOAD GAME", _show_saves)
		_add_button(menu_page, "NEW GAME", _start_new_game)
	else:
		_add_button(menu_page, "PLAY", _start_new_game)
	_add_button(menu_page, "SETTINGS", _show_settings)

	settings_page = VBoxContainer.new()
	settings_page.add_theme_constant_override("separation", 24)
	settings_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	settings_page.alignment = BoxContainer.ALIGNMENT_CENTER
	settings_page.visible = false
	pages.add_child(settings_page)
	_add_title(settings_page, "SETTINGS")
	settings_controls = SETTINGS_PANEL.new()
	settings_page.add_child(settings_controls)
	_add_button(settings_page, "BACK", _show_menu)

	saves_page = VBoxContainer.new()
	saves_page.add_theme_constant_override("separation", 20)
	saves_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	saves_page.hide()
	pages.add_child(saves_page)
	_add_title(saves_page, "SAVED GAMES")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560.0, 415.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	saves_page.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 5)
	scroll.add_child(rows)
	for slot in slots:
		var label := "%s   %s" % [SAVE_SLOTS.display_time(slot), slot["label"]]
		_add_button(rows, label, _load_game.bind(str(slot["path"])), 18)
	_add_button(saves_page, "BACK", _show_menu)

func _add_title(parent: VBoxContainer, title_text: String) -> void:
	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UI_THEME.title_font())
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.91, 0.88, 0.81))
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 3)
	parent.add_child(title)

func _add_button(parent: VBoxContainer, label_text: String, action: Callable, font_size: int = 22) -> void:
	var button := Button.new()
	button.text = label_text
	button.flat = true
	button.custom_minimum_size = Vector2(300.0, 50.0)
	button.add_theme_font_override("font", UI_THEME.typewriter_font())
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(0.78, 0.8, 0.8))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.91, 0.72))
	button.add_theme_color_override("font_pressed_color", Color(0.9, 0.72, 0.48))
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", _make_hover_style())
	button.add_theme_stylebox_override("pressed", _make_hover_style())
	button.pressed.connect(action)
	parent.add_child(button)

func _make_hover_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.18, 0.19, 0.3)
	style.set_border_width_all(0)
	style.set_corner_radius_all(0)
	return style

func _start_game() -> void:
	_start_new_game()

func _start_new_game() -> void:
	SAVE_SLOTS.select_slot(get_tree(), "")
	var background_music := get_node_or_null("/root/BackgroundMusic") as AudioStreamPlayer
	if background_music:
		background_music.volume_db = -18.0
	get_tree().change_scene_to_file(INTRO_SCENE)

func _load_game(path: String) -> void:
	if loading_game:
		return
	loading_game = true
	SAVE_SLOTS.select_slot(get_tree(), path)
	await GAME_LOADING.new().open_game(self)
	loading_game = false

func _show_saves() -> void:
	menu_page.hide()
	saves_page.show()

func _show_settings() -> void:
	menu_page.visible = false
	settings_page.visible = true
	settings_controls.call("reset_view")

func _show_menu() -> void:
	saves_page.hide()
	settings_page.visible = false
	menu_page.visible = true
