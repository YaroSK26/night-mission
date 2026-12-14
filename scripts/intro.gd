extends Control

const GAME_LOADING := preload("res://scripts/game_loading.gd")
const UI_THEME := preload("res://scripts/ui_theme.gd")
const TYPE_SOUND: AudioStream = preload("res://audio/ui/keyboard_typing.mp3")
const TYPE_DELAY := 0.045
const SENTENCE_PAUSE := 0.48
const SHORT_PAUSE := 0.18
const STORY := "Dad dropped me off outside the cabin in the woods. When I was little, we came here as a family almost every week. My sister and I would play in the snow until our gloves were soaked.\n\nA lot has changed since then. Now someone comes up once a year to tidy the place. This time, Dad asked me.\n\n\"Hey, get the place in order. I'll be back for you in the morning,\" he said, then drove off."

var story_label: Label
var continue_button: Button
var reveal_timer: Timer
var type_sound: AudioStreamPlayer
var input_ready := false
var skip_button: Button
var fade_cover: ColorRect
var is_transitioning := false
var typing_finished := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_intro()
	reveal_timer = Timer.new()
	reveal_timer.wait_time = TYPE_DELAY
	reveal_timer.one_shot = true
	reveal_timer.timeout.connect(_show_next_character)
	add_child(reveal_timer)
	reveal_timer.start()
	get_tree().create_timer(0.25).timeout.connect(_enable_intro_input)

func _build_intro() -> void:
	var background := ColorRect.new()
	background.color = Color(0.012, 0.02, 0.035, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	story_label = Label.new()
	story_label.text = STORY
	story_label.visible_characters = 0
	story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_label.anchor_left = 0.12
	story_label.anchor_top = 0.25
	story_label.anchor_right = 0.88
	story_label.anchor_bottom = 0.76
	story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	story_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	story_label.add_theme_color_override("font_color", Color(0.8, 0.82, 0.83))
	story_label.add_theme_font_override("font", UI_THEME.typewriter_font())
	story_label.add_theme_font_size_override("font_size", 21)
	story_label.add_theme_constant_override("line_spacing", 12)
	add_child(story_label)

	var buttons := HBoxContainer.new()
	buttons.anchor_left = 0.12
	buttons.anchor_top = 0.84
	buttons.anchor_right = 0.88
	buttons.anchor_bottom = 0.94
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 22)
	add_child(buttons)

	skip_button = _make_button("SKIP")
	skip_button.disabled = true
	skip_button.pressed.connect(_skip_intro)
	buttons.add_child(skip_button)
	continue_button = _make_button("CONTINUE")
	continue_button.disabled = true
	continue_button.modulate.a = 0.0
	continue_button.pressed.connect(_start_game)
	buttons.add_child(continue_button)

	type_sound = AudioStreamPlayer.new()
	type_sound.bus = "Effects"
	var keyboard_loop := TYPE_SOUND.duplicate() as AudioStreamMP3
	if keyboard_loop:
		keyboard_loop.loop = true
	type_sound.stream = keyboard_loop
	type_sound.volume_db = 0.0
	add_child(type_sound)

	fade_cover = ColorRect.new()
	fade_cover.color = Color.BLACK
	fade_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_cover.modulate.a = 0.0
	fade_cover.z_index = 10
	add_child(fade_cover)

func _make_button(label_text: String) -> Button:
	var button := Button.new()
	button.text = label_text
	button.flat = true
	button.custom_minimum_size = Vector2(150.0, 46.0)
	button.add_theme_font_override("font", UI_THEME.typewriter_font())
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(0.72, 0.75, 0.76))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.91, 0.72))
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", _make_hover_style())
	return button

func _make_hover_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.18, 0.19, 0.28)
	style.set_border_width_all(0)
	style.set_corner_radius_all(0)
	return style

func _show_next_character() -> void:
	if story_label.visible_characters < story_label.get_total_character_count():
		var character_index := story_label.visible_characters
		var next_character := STORY.substr(character_index, 1)
		story_label.visible_characters += 1
		var following_character := STORY.substr(character_index + 1, 1)
		var next_delay := TYPE_DELAY
		if next_character in [".", "?", "!"] and (following_character.is_empty() or following_character.strip_edges().is_empty()):
			next_delay = SENTENCE_PAUSE
			type_sound.stream_paused = true
		elif next_character in [",", ";", ":"] or next_character == "\n":
			next_delay = SHORT_PAUSE
			type_sound.stream_paused = true
		else:
			if not next_character.strip_edges().is_empty():
				if type_sound.playing:
					type_sound.stream_paused = false
				else:
					type_sound.stream_paused = false
					type_sound.play()
		reveal_timer.start(next_delay)
		return
	reveal_timer.stop()
	_finish_typing()

func _finish_typing() -> void:
	if typing_finished:
		return
	typing_finished = true
	if type_sound:
		type_sound.stop()
	if is_instance_valid(skip_button):
		skip_button.hide()
	continue_button.disabled = false
	var tween := create_tween()
	tween.tween_property(continue_button, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _unhandled_input(event: InputEvent) -> void:
	if is_transitioning:
		return
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
		return
	if not input_ready:
		return
	if event.is_action_pressed("ui_accept"):
		if continue_button.disabled:
			_skip_intro()
		else:
			_start_game()

func _skip_intro() -> void:
	if typing_finished:
		return
	story_label.visible_characters = -1
	reveal_timer.stop()
	type_sound.stop()
	_finish_typing()

func _enable_intro_input() -> void:
	input_ready = true
	if is_instance_valid(skip_button):
		skip_button.disabled = false

func _start_game() -> void:
	if is_transitioning:
		return
	is_transitioning = true
	if reveal_timer:
		reveal_timer.stop()
	if type_sound:
		type_sound.stop()
	continue_button.disabled = true
	var tween := create_tween()
	tween.tween_property(fade_cover, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween.finished
	await GAME_LOADING.new().open_game(self)
	is_transitioning = false
	continue_button.disabled = false
	fade_cover.modulate.a = 0.0
