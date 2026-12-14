extends Node

const REQUIRED_FIRE_LOGS := 3
const CAR_INTERACTION_DISTANCE := 2.2
const RADIO_TRACK: AudioStream = preload("res://audio/ambience/radio_jazz.mp3")
const RADIO_STATIC: AudioStream = preload("res://audio/ambience/radio_static.wav")
const TYPE_SOUND: AudioStream = preload("res://audio/ui/keyboard_typing.mp3")
const DAD_MESSAGE_SOUND: AudioStream = preload("res://audio/ui/phone_notification.mp3")
const NIGHT_ATTACK_SOUND: AudioStream = preload("res://audio/sfx/jumpscare.mp3")
const WOOD_SOUND: AudioStream = preload("res://audio/sfx/log_impact.mp3")
const PHONE_DIAL_SOUND: AudioStream = preload("res://audio/ui/phone_call.mp3")
const TYPE_DELAY := 0.04
const SENTENCE_PAUSE := 0.48
const SHORT_PAUSE := 0.18
const SNOW_SCOOPS_REQUIRED := 3
const SNOW_SCOOP_SOUND_SECONDS := 1.5
const PHONE_TIME_STEP_SECONDS := 30.0
const DAD_MESSAGE_DELAY_SECONDS := 35.0
const DAD_REPLY_DELAY_SECONDS := 8.0
const STORY_RETURN_NOTIFICATION_DELAY_SECONDS := 3.0
const FIRST_DAD_MESSAGE := "I had to go to work. I'll be back in the morning. Please get the cabin in order. Take care of yourself. You never know what's out in these woods after dark."
const SECOND_DAD_MESSAGE := "Are you okay? Please text me back. There's something I should've told you about your sister."
const DAD_QUESTIONS := ["What happened to my sister?", "What was that thing outside?"]
const DAD_ANSWERS := [
	"Last winter, she went out to play. I fell sound asleep and she froze outside. I think her spirit is still here in front of the cabin. She blames me. Find her favorite red scarf in the tall pine at the far left and put it by the stove. It always calmed her. I'm coming as fast as I can.",
	"I think that was your sister. Last winter, I slept through the night she froze. Her spirit never left the cabin. I think she's still angry at me. Find her favorite red scarf in the tall pine at the far left and put it by the stove. It always comforted her. I'm coming as fast as I can."
]
const CRASH_SMS_TEXT := "He deserved to die. He left his daughter outside to die. He left his son in that cabin to die."
const CRASH_REPLIES := ["?", "???"]
const SISTER_SMS_TEXT := "I'm here now. IT'S JUST YOU AND ME."
const FATHER_SMS_TEXT := "If you want to say goodbye, look under the snowdrift beside his car."
const KNOCKOUT_SOUND := preload("res://audio/sfx/frost_death.wav")
const CAR_PULL_SOUND := preload("res://audio/vehicle/car_pull.mp3")
const REPAIR_SMS := "So you're still alive. How sweet of you to bury Dad. He didn't deserve it. Just wait till I get you!"
const CROSS_ITEM := "grave_cross"
const REPAIR_THOUGHT := "I need to get out of here. First I've got to get the car running."
const SPLASH := preload("res://audio/sfx/water_splash.mp3")
const WATER_PICKUP := preload("res://audio/sfx/bucket_fill.mp3")
const PULL_PANEL := preload("res://scripts/car_pull_panel.gd")
const ESCAPE_FINALE := preload("res://scripts/escape_finale.gd")
const ESCAPE_CLICKS := 6
const GRAVE_BREATH: AudioStream = preload("res://audio/sfx/grave_breath.wav")
const BURIAL_SITE := preload("res://scripts/burial_site.gd")
const SCARF_SMS_TEXT := "I'm coming to you."
const SCARF_ITEM := "sister_scarf"
const BEDTIME_TEXT := "You feel exhausted already. You should lie down."
const SAVE_SLOTS := preload("res://scripts/save_slots.gd")
const FIREWOOD_STORY_POINT := Vector3(5.2, 0.0, -17.1)
const NIGHT_FIGURE_STORY_POINT := Vector3(12.35, 0.0, -13.65)
const CHASE_CHECKPOINT := Vector3(5.45, 1.0, -17.15)
const BEDSIDE_POSITION := Vector3(1.5, 1.0, -13.35)
const UI_THEME := preload("res://scripts/ui_theme.gd")
const INVENTORY_ICON_SCRIPT: Script = preload("res://scripts/inventory_icon.gd")

enum StoryStage {
	CHORES,
	FOLLOW_TRACKS,
	LOOK_BACK,
	FACE_FIGURE,
	RETURN_HOME,
	WAIT_FOR_DAD,
	WAIT_FOR_REPLY,
	REPLIED,
	RETURN_SCARF,
	WAIT_FOR_CRASH,
	INVESTIGATE_CRASH,
	WAIT_FOR_CRASH_MESSAGE,
	CRASH_MESSAGE,
	SISTER_MESSAGE,
	UNCOVER_FATHER,
	FOUND_FATHER,
	DRAG_FATHER,
	DIG_GRAVE,
	PART_ONE_END,
	FINISH_GRAVE,
	PLACE_CROSS,
	FATHER_BURIED,
	BURIED_ALIVE,
	COOL_CAR,
	PULL_CAR,
	RETURN_TO_CABIN,
	LAST_SLEEP,
	LAST_SLEEP_STARTED,
	ESCAPE_FIRE,
	CAR_STARTED,
	ESCAPED
}

@onready var player: CharacterBody3D = get_node("../Player") as CharacterBody3D
@onready var world_dressing: Node = get_node("../WorldDressing")
@onready var interaction_ray: RayCast3D = player.get_node("Camera3D/InteractionRay") as RayCast3D
@onready var background_music: AudioStreamPlayer = get_node("/root/BackgroundMusic") as AudioStreamPlayer

var wardrobe_key_ray: RayCast3D
var woodpile: StaticBody3D
var fireplace: StaticBody3D
var radio: StaticBody3D
var task_note: StaticBody3D
var flashlight_pickup: StaticBody3D
var light_switch: StaticBody3D
var front_door: StaticBody3D
var nightstand_drawer: StaticBody3D
var sleep_bed: StaticBody3D
var television: StaticBody3D
var tv_remote: StaticBody3D
var shovel_pickup: StaticBody3D
var outhouse_snow: StaticBody3D
var outhouse_door: StaticBody3D
var outhouse_latch: StaticBody3D
var snowman: StaticBody3D
var latrine_key: StaticBody3D
var fire_glow: GPUParticles3D
var fire_light: OmniLight3D
var fire_sound: AudioStreamPlayer3D
var chimney_smoke: GPUParticles3D
var radio_song: AudioStreamPlayer3D
var radio_static: AudioStreamPlayer3D
var prompt_label: Label
var aim_dot: Label
var mission_label: Label
var dialogue_label: Label
var dialogue_type_timer: Timer
var dialogue_type_sound: AudioStreamPlayer
var inventory_panel: PanelContainer
var inventory_slot_panels: Array[PanelContainer] = []
var inventory_slot_icons: Array[Control] = []
var inventory_selection_label: Label
var check_loaded_drops := false
var phone_panel: PanelContainer
var phone_viewport: SubViewport
var phone_view: SubViewportContainer
var phone_time_label: Label
var phone_label: Label
var phone_reply_hint: Label
var phone_dad_message_row: HBoxContainer
var phone_player_reply_row: HBoxContainer
var phone_player_reply_card: PanelContainer
var phone_player_reply_label: Label
var phone_dad_reply_row: HBoxContainer
var phone_scarf_message_row: HBoxContainer
var phone_call_status: Label
var phone_dad_reply_card: PanelContainer
var phone_dad_reply_label: Label
var phone_message_card: PanelContainer
var phone_empty_label: Label
var phone_notice: Label
var phone_message_timer: Timer
var dad_reply_timer: Timer
var dad_message_sound_player: AudioStreamPlayer
var snow_scoop_sound_timer: Timer
var logs_in_fireplace := 0
var task_started := false
var task_note_knock_played := false
var television_knock_played := false
var snowman_dialogue_shown := false
var dialogue_time_left := 0.0
var fire_is_lit := false
var shovel_quest_complete := false
var latrine_latch_released := false
var latrine_door_open := false
var radio_is_playing := false
var radio_sequence_id := 0
var snow_scoops_collected := 0
var snow_scoop_cooldown_left := 0.0
var flashlight_ground_items_cleared := false
var dad_message_received := false
var dad_message_read := false
var dad_message_notice_dismissed := false
var dad_reply_notice_dismissed := false
var dad_second_message_received := false
var dad_reply_received := false
var dad_reply_read := false
var phone_clock_minutes := 87
var phone_clock_elapsed := 0.0
var story_stage := StoryStage.CHORES
var dad_reply_choice := -1
var crash_reply_choice := -1
var emergency_call_running := false
var emergency_call_failed := false
var burial_site: BURIAL_SITE
var burial_scoops := 0
var burial_ending := false
var scarf_reclaimed := false
var cross_collected := false
var father_in_grave := false
var recovery_breath: AudioStreamPlayer
var grave_escape_clicks := 0
var grave_escape_hint: Label
var ice_broken := false
var bucket_filled := false
var water_pours := 0
var pull_progress := 0.0
var pull_streak := 0
var pull_clock := 0.0
var pull_cursor := 0.0
var pull_last_crossing := -1
var pull_shown_at := 0
var pull_audio: AudioStreamPlayer3D
var pull_screen: VBoxContainer
var pull_bar: PULL_PANEL
var repair_intro_waiting := false
var repair_intro_seen := false
var moving_car := false
var escape_finale: ESCAPE_FINALE
var woodpile_turn_running := false
var night_attack_running := false
var chase_knocking := false
var sleep_sequence_running := false
var sleep_overlay_layer: CanvasLayer
var sleep_blackout: ColorRect
var night_death_label: Label
var night_continue_button: Button
var progress_saved_label: Label
var progress_saved_tween: Tween

func _ready() -> void:
	interaction_ray.target_position = Vector3(0.0, -0.04, -3.4)
	interaction_ray.collision_mask |= 2 | int(world_dressing.DROPPED_ITEM_LAYER)
	interaction_ray.add_exception(player)
	wardrobe_key_ray = RayCast3D.new()
	wardrobe_key_ray.name = "WardrobeKeyRay"
	wardrobe_key_ray.target_position = interaction_ray.target_position
	wardrobe_key_ray.collision_mask = interaction_ray.collision_mask
	wardrobe_key_ray.add_exception(player)
	interaction_ray.get_parent().add_child(wardrobe_key_ray)
	woodpile = get_tree().get_first_node_in_group("woodpile") as StaticBody3D
	fireplace = get_tree().get_first_node_in_group("fireplace") as StaticBody3D
	radio = get_tree().get_first_node_in_group("radio") as StaticBody3D
	task_note = get_tree().get_first_node_in_group("cabin_note") as StaticBody3D
	flashlight_pickup = get_tree().get_first_node_in_group("flashlight_pickup") as StaticBody3D
	light_switch = get_tree().get_first_node_in_group("light_switch") as StaticBody3D
	front_door = get_tree().get_first_node_in_group("front_door") as StaticBody3D
	nightstand_drawer = get_tree().get_first_node_in_group("nightstand_drawer") as StaticBody3D
	sleep_bed = get_tree().get_first_node_in_group("sleep_bed") as StaticBody3D
	television = get_tree().get_first_node_in_group("television") as StaticBody3D
	tv_remote = get_tree().get_first_node_in_group("tv_remote") as StaticBody3D
	shovel_pickup = get_tree().get_first_node_in_group("shovel_pickup") as StaticBody3D
	outhouse_snow = get_tree().get_first_node_in_group("outhouse_snow") as StaticBody3D
	outhouse_door = get_tree().get_first_node_in_group("outhouse_door") as StaticBody3D
	outhouse_latch = get_tree().get_first_node_in_group("outhouse_latch") as StaticBody3D
	snowman = get_tree().get_first_node_in_group("snowman") as StaticBody3D
	latrine_key = get_tree().get_first_node_in_group("latrine_key") as StaticBody3D
	if fireplace:
		fire_glow = fireplace.get_node("FireGlow") as GPUParticles3D
		fire_light = fireplace.get_node("FireLight") as OmniLight3D
		fire_sound = fireplace.get_node("FireSound") as AudioStreamPlayer3D
		chimney_smoke = get_tree().get_first_node_in_group("chimney_smoke") as GPUParticles3D
	if radio:
		radio_song = radio.get_node("Song") as AudioStreamPlayer3D
		radio_static = radio.get_node("Static") as AudioStreamPlayer3D
	_create_ui()
	burial_site = BURIAL_SITE.new()
	burial_site.name = "BurialSite"
	add_child(burial_site)
	burial_site.setup(world_dressing)
	escape_finale = ESCAPE_FINALE.new()
	add_child(escape_finale)
	escape_finale.setup(self)
	_create_sleep_sequence_ui()
	world_dressing.connect("night_pursuer_caught_player", _play_night_attack)
	dad_message_sound_player = AudioStreamPlayer.new()
	dad_message_sound_player.name = "DadMessageNotification"
	dad_message_sound_player.stream = DAD_MESSAGE_SOUND
	dad_message_sound_player.bus = "Effects"
	dad_message_sound_player.volume_db = -5.0
	add_child(dad_message_sound_player)
	dad_reply_timer = Timer.new()
	dad_reply_timer.name = "DadReplyTimer"
	dad_reply_timer.wait_time = DAD_REPLY_DELAY_SECONDS
	dad_reply_timer.one_shot = true
	dad_reply_timer.timeout.connect(_receive_dad_reply)
	add_child(dad_reply_timer)
	snow_scoop_sound_timer = Timer.new()
	snow_scoop_sound_timer.name = "SnowScoopSoundTimer"
	snow_scoop_sound_timer.wait_time = SNOW_SCOOP_SOUND_SECONDS
	snow_scoop_sound_timer.one_shot = true
	snow_scoop_sound_timer.timeout.connect(_stop_snow_scoop_sound)
	add_child(snow_scoop_sound_timer)
	player.connect("inventory_changed", Callable(self, "_update_inventory_panel"))
	player.connect("inventory_item_dropped", _save_inventory_checkpoint)
	var initial_inventory: Array[String] = player.get("inventory_items")
	_update_inventory_panel(initial_inventory, int(player.get("selected_inventory_slot")), bool(player.get("inventory_open")))
	var checkpoint := _load_saved_progress()
	if checkpoint:
		_restore_saved_progress(checkpoint)
	else:
		_save_checkpoint("Arrived at the cabin")
	if not dad_message_received and story_stage != StoryStage.WAIT_FOR_DAD and phone_message_timer.is_stopped():
		phone_message_timer.start()

func _process(delta: float) -> void:
	_update_pull_panel(delta)
	if story_stage == StoryStage.PART_ONE_END and not burial_ending and bool(world_dressing.call("is_near_lit_fireplace", player.global_position)) and float(player.get("cold_exposure_time")) <= 3.0:
		_finish_warming_up()
	_advance_phone_clock(delta)
	snow_scoop_cooldown_left = maxf(0.0, snow_scoop_cooldown_left - delta)
	var has_flashlight := bool(player.get("flashlight_unlocked"))
	if has_flashlight and not flashlight_ground_items_cleared:
		_remove_ground_flashlights()
		flashlight_ground_items_cleared = true
	elif not has_flashlight:
		flashlight_ground_items_cleared = false
	if night_attack_running or burial_ending or moving_car or sleep_sequence_running or story_stage == StoryStage.BURIED_ALIVE:
		prompt_label.hide()
		aim_dot.hide()
		mission_label.hide()
	else:
		_update_prompt()
		_update_mission()
		_update_night_story()
	if dialogue_time_left > 0.0:
		dialogue_time_left -= delta
		if dialogue_time_left <= 0.0 and dialogue_label:
			dialogue_label.hide()
	if snowman and not snowman_dialogue_shown and not bool(player.get("story_controls_locked")) and not bool(player.get("is_dead_from_cold")) and player.global_position.distance_to(snowman.global_position) < 2.2:
		snowman_dialogue_shown = true
		_show_dialogue("Brr... This snowman has been here since last winter. We built it together with my sister. Strange...")
	if fire_is_lit and fire_light:
		fire_light.light_energy = 1.12
		if bool(get_node("/root/GameSettings").get("light_flicker")):
			var flicker_time := float(Time.get_ticks_msec()) * 0.001
			fire_light.light_energy += sin(flicker_time * 9.0) * 0.14 + sin(flicker_time * 17.3) * 0.07

func _physics_process(_delta: float) -> void:
	if check_loaded_drops:
		check_loaded_drops = false
		for item in get_tree().get_nodes_in_group("dropped_inventory_item"):
			player.call("recover_blocked_drop", item)
	if story_stage == StoryStage.DRAG_FATHER:
		burial_site.follow_player(player)

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or bool(player.get("inventory_open")):
		return
	if escape_finale and escape_finale.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if story_stage == StoryStage.BURIED_ALIVE and not burial_ending and event.is_action_pressed("secondary_interact"):
		_claw_through_snow()
		get_viewport().set_input_as_handled()
		return
	if story_stage == StoryStage.PULL_CAR and pull_screen.visible and event.is_action_pressed("interact"):
		if not is_phone_open() and _is_close_to_car_handle():
			_pull_car()
		get_viewport().set_input_as_handled()
		return
	if sleep_sequence_running or woodpile_turn_running or night_attack_running or burial_ending or moving_car or story_stage == StoryStage.BURIED_ALIVE or bool(player.get("is_dead_from_cold")):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("phone"):
		_toggle_phone()
		get_viewport().set_input_as_handled()
		return
	if is_phone_open() or bool(player.get("story_controls_locked")) or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	interaction_ray.force_raycast_update()
	var target := _get_target()
	if target == null:
		_toggle_worn_scarf()
		return
	var previous_stage := story_stage
	var chores_before := _chore_progress()
	var inventory_before := PackedStringArray(player.get("inventory_items"))
	if target == task_note:
		_read_task_note()
	elif target == flashlight_pickup:
		_pick_up_flashlight()
	elif target == tv_remote:
		_pick_up_tv_remote()
	elif target != null and target.is_in_group("latrine_key"):
		_pick_up_latrine_key(target)
	elif target == nightstand_drawer:
		world_dressing.call("toggle_nightstand_drawer")
	elif target == sleep_bed:
		if story_stage == StoryStage.LAST_SLEEP:
			_start_last_sleep()
		else:
			_try_start_sleep()
	elif target != null and target.is_in_group("wardrobe"):
		world_dressing.call("toggle_wardrobe")
	elif target == television:
		_toggle_television()
	elif target == shovel_pickup:
		_pick_up_shovel()
	elif target == outhouse_snow:
		_take_outhouse_snow()
	elif target == outhouse_latch or target == outhouse_door:
		_toggle_outhouse_door()
	elif target.is_in_group("sister_scarf") and story_stage == StoryStage.REPLIED:
		_collect_scarf()
	elif target.is_in_group("sister_scarf") and story_stage >= StoryStage.INVESTIGATE_CRASH:
		if bool(player.call("add_inventory_item", SCARF_ITEM)):
			scarf_reclaimed = true
			world_dressing.call("hide_sister_scarf")
			_show_dialogue("Select the scarf and interact while looking away from objects to put it on.")
	elif target == woodpile:
		_pick_up_log()
	elif target.get_parent() == burial_site:
		_interact_with_burial_site(target)
	elif target.is_in_group("repair_pond") or target.is_in_group("crash_engine") or target.is_in_group("car_pull_handle"):
		_interact_with_car_repair(target)
	elif target.is_in_group("escape_driver_door"):
		escape_finale.enter_car()
	elif target.is_in_group("escape_item_pickup"):
		if bool(player.call("add_inventory_item", str(target.get_meta("inventory_item_id")))):
			_retire_pickup(target)
	elif target != null and target.is_in_group("dropped_log"):
		_pick_up_dropped_log(target)
	elif target != null and target.is_in_group("dropped_inventory_item"):
		_pick_up_dropped_item(target)
	elif target == fireplace:
		if story_stage == StoryStage.RETURN_SCARF:
			_bring_scarf_to_stove()
		else:
			_add_log_to_fireplace()
	elif target == radio:
		_toggle_radio()
	elif target == light_switch:
		world_dressing.call("toggle_cabin_light")
	elif target == front_door and not chase_knocking:
		world_dressing.call("toggle_front_door", -player.global_transform.basis.z)
	if story_stage == previous_stage and story_stage != StoryStage.FACE_FIGURE and story_stage != StoryStage.RETURN_HOME and not sleep_sequence_running:
		if chores_before != _chore_progress():
			_save_checkpoint()
		elif inventory_before != PackedStringArray(player.get("inventory_items")):
			_save_checkpoint()

func _get_target() -> Node:
	if not interaction_ray.is_colliding():
		return null
	var collider := interaction_ray.get_collider() as Node
	if collider != null and collider.is_in_group("wardrobe") and bool(world_dressing.call("is_wardrobe_open")):
		wardrobe_key_ray.clear_exceptions()
		wardrobe_key_ray.add_exception(player)
		for door in get_tree().get_nodes_in_group("wardrobe"):
			if door is CollisionObject3D:
				wardrobe_key_ray.add_exception(door as CollisionObject3D)
		wardrobe_key_ray.force_raycast_update()
		var target_behind_door := wardrobe_key_ray.get_collider() as Node
		if target_behind_door != null and target_behind_door.is_in_group("latrine_key"):
			return target_behind_door
	if collider != null and collider.is_in_group("interactable"):
		if collider.is_in_group("repair_pond") and story_stage != StoryStage.COOL_CAR:
			return null
		if collider.is_in_group("crash_engine") and story_stage != StoryStage.COOL_CAR:
			return null
		if collider.is_in_group("crash_engine") or collider.is_in_group("car_pull_handle") or collider.is_in_group("escape_driver_door"):
			if _horizontal_distance(interaction_ray.global_position, interaction_ray.get_collision_point()) > CAR_INTERACTION_DISTANCE:
				return null
		return collider
	return null

func _update_prompt() -> void:
	prompt_label.hide()
	aim_dot.visible = not is_phone_open() and not pull_screen.visible and not bool(player.get("inventory_open")) and not bool(player.get("story_controls_locked")) and not bool(player.get("is_dead_from_cold"))
	if not aim_dot.visible:
		return
	var target := _get_target()
	aim_dot.modulate.a = 0.52 if target == null else 1.0
	if target == null:
		if _is_scarf_selected():
			prompt_label.text = "Interact - Take off the scarf" if bool(player.get("scarf_worn")) else "Interact - Put on the scarf (slows freezing)"
			prompt_label.show()
		return
	prompt_label.visible = true
	if target.is_in_group("repair_pond"):
		prompt_label.text = _pond_prompt()
	elif target.is_in_group("crash_engine"):
		prompt_label.text = "Interact - Pour water on the engine (%d/2)" % water_pours if bucket_filled and bool(player.call("has_inventory_item", "bucket")) else "Bring a bucket of water from the pond."
	elif target.is_in_group("car_pull_handle"):
		prompt_label.text = "Interact - Get a grip on the rear bumper"
	elif target.is_in_group("escape_driver_door"):
		prompt_label.text = "Interact - Get in the car" if bool(player.call("has_inventory_item", "car_keys")) else "I need the car keys."
	elif target == burial_site.grave and story_stage == StoryStage.PLACE_CROSS:
		prompt_label.text = "Interact - Place the cross"
	elif target == burial_site.snow or target == burial_site.grave:
		if story_stage == StoryStage.FINISH_GRAVE and not father_in_grave:
			prompt_label.text = "Interact - Lower Dad into the grave"
		elif story_stage == StoryStage.FINISH_GRAVE and not bool(player.get("is_crouching")):
			var crouch_key: String = get_node("/root/GameSettings").call("get_key_binding_text", "crouch")
			prompt_label.text = "Crouch (%s) to keep out of sight." % crouch_key
		elif not bool(player.get("has_shovel")):
			prompt_label.text = "You need the shovel."
		else:
			var action := "Clear the snow" if target == burial_site.snow else "Dig the grave"
			if story_stage == StoryStage.FINISH_GRAVE:
				action = "Cover Dad with snow"
			prompt_label.text = "Interact - %s (%d/%d)" % [action, burial_scoops, BURIAL_SITE.SCOOPS]
	elif target == burial_site.father:
		prompt_label.text = "Interact - Drag Dad back to the cabin"
	elif target == burial_site.placement:
		prompt_label.text = "Interact - Lay Dad down here"
	elif target == burial_site.cross_pickup:
		prompt_label.text = "Interact - Take the cross" if _inventory_count() < 3 else "Inventory full - drop an item with G"
	elif target == task_note:
		prompt_label.text = "Interact - Read the paper"
	elif target == flashlight_pickup:
		if bool(player.get("flashlight_unlocked")):
			_retire_pickup(target)
			flashlight_pickup = null
			prompt_label.hide()
			return
		prompt_label.text = "Interact - Pick up the flashlight" if _inventory_count() < 3 else "Inventory full - drop an item with G"
	elif target == tv_remote:
		prompt_label.text = "Interact - Pick up the TV remote" if _inventory_count() < 3 else "Inventory full - drop an item with G"
	elif target.is_in_group("latrine_key"):
		prompt_label.text = "Interact - Pick up the latrine key" if _inventory_count() < 3 else "Inventory full - drop an item with G"
	elif target == nightstand_drawer:
		var drawer_is_open := bool(world_dressing.call("is_nightstand_drawer_open"))
		prompt_label.text = "Interact - Close the drawer" if drawer_is_open else "Interact - Open the drawer"
	elif target == sleep_bed:
		if story_stage == StoryStage.LAST_SLEEP:
			prompt_label.text = "Interact - Lie down until morning" if dad_reply_read else "Check your phone before going to sleep."
		elif story_stage != StoryStage.CHORES:
			prompt_label.text = "The bed is no longer safe."
		elif not latrine_latch_released:
			prompt_label.text = "Finish the chores before going to bed."
		else:
			prompt_label.text = BEDTIME_TEXT
	elif target.is_in_group("wardrobe"):
		var wardrobe_is_open := bool(world_dressing.call("is_wardrobe_open"))
		prompt_label.text = "Interact - Close the cupboard" if wardrobe_is_open else "Interact - Open the cupboard"
	elif target == television:
		if not bool(player.get("has_tv_remote")):
			prompt_label.text = "The TV needs its remote"
		else:
			var tv_is_on := bool(world_dressing.call("is_television_on"))
			prompt_label.text = "Interact - Turn off the TV" if tv_is_on else "Interact - Turn on the TV"
	elif target == shovel_pickup:
		prompt_label.text = "Interact - Pick up the shovel" if _inventory_count() < 3 else "Inventory full - drop an item with G"
	elif target == outhouse_snow:
		if not bool(player.get("has_shovel")):
			prompt_label.text = "You need the shovel"
		elif snow_scoop_cooldown_left > 0.0:
			prompt_label.text = "Clear another scoop in a moment"
		else:
			prompt_label.text = "Interact - Clear snow in front of the latrine (%d/%d)" % [snow_scoops_collected, SNOW_SCOOPS_REQUIRED]
	elif target == outhouse_latch or target == outhouse_door:
		if latrine_door_open:
			prompt_label.text = "Interact - Close the latrine door"
		elif not shovel_quest_complete:
			prompt_label.text = "Clear the snow in front of the latrine first"
		elif not latrine_latch_released and not bool(player.call("has_inventory_item", "latrine_key")):
			prompt_label.text = "Find the latrine key."
		elif not latrine_latch_released:
			prompt_label.text = "Interact - Use the key and open the latrine"
		else:
			prompt_label.text = "Interact - Open the latrine door"
	elif target.is_in_group("sister_scarf"):
		prompt_label.text = "Interact - Take your sister's scarf" if _inventory_count() < 3 else "Inventory full - drop an item with G"
	elif target == woodpile:
		var log_count := woodpile.get_node("WoodLogs").get_child_count()
		if bool(player.get("carrying_log")):
			prompt_label.text = "Hands full. Drop the log before taking another"
		elif _inventory_count() >= 3:
			prompt_label.text = "Inventory full - drop an item with G"
		elif log_count == 0:
			prompt_label.text = "The woodpile is empty"
		else:
			prompt_label.text = "Interact - Take one log - %d left" % log_count
	elif target == fireplace:
		if story_stage == StoryStage.RETURN_SCARF:
			prompt_label.text = "Interact - Set the scarf beside the stove" if bool(player.call("has_inventory_item", SCARF_ITEM)) else "Bring your sister's scarf here."
		elif fire_is_lit:
			prompt_label.text = "The stove is burning"
		elif bool(player.get("carrying_log")):
			prompt_label.text = "Interact - Feed the stove"
		else:
			prompt_label.text = "The stone stove is cold."
	elif target == radio:
		prompt_label.text = "Interact - Turn off the radio" if radio_is_playing else "Interact - Turn on the radio"
	elif target == light_switch:
		prompt_label.text = "Interact - Turn the cabin light on or off"
	elif target == front_door:
		var door_open := bool(world_dressing.call("is_front_door_open"))
		prompt_label.text = "Interact - Close the door" if door_open else "Interact - Open the door"
	elif target.is_in_group("dropped_log"):
		prompt_label.text = "Interact - Pick up the log" if _inventory_count() < 3 else "Inventory full - drop an item with G"
	elif target.is_in_group("dropped_inventory_item") or target.is_in_group("escape_item_pickup"):
		var dropped_item_id := str(target.get_meta("inventory_item_id", "item"))
		if dropped_item_id == "flashlight" and bool(player.get("flashlight_unlocked")):
			_retire_pickup(target)
			prompt_label.hide()
			return
		if _inventory_count() >= 3:
			prompt_label.text = "Inventory full - drop an item with G"
		else:
			prompt_label.text = "Interact - Pick up %s" % _item_name(dropped_item_id)

func _read_task_note() -> void:
	if not task_started:
		task_started = true
	if not task_note_knock_played:
		task_note_knock_played = true
		world_dressing.call("play_door_knock")
	_update_mission()

func _pick_up_flashlight() -> void:
	if bool(player.get("flashlight_unlocked")):
		_remove_ground_flashlights()
		return
	if not bool(player.call("pick_up_flashlight")):
		return
	_remove_ground_flashlights()
	flashlight_ground_items_cleared = true

func _remove_ground_flashlights() -> void:
	if is_instance_valid(flashlight_pickup):
		_retire_pickup(flashlight_pickup)
	flashlight_pickup = null
	for dropped_item in get_tree().get_nodes_in_group("dropped_inventory_item"):
		if not is_instance_valid(dropped_item):
			continue
		if str(dropped_item.get_meta("inventory_item_id", "")) == "flashlight":
			_retire_pickup(dropped_item)

func _retire_pickup(target: Node) -> void:
	if not is_instance_valid(target):
		return
	target.remove_from_group("interactable")
	target.remove_from_group("flashlight_pickup")
	target.remove_from_group("tv_remote")
	target.remove_from_group("shovel_pickup")
	target.remove_from_group("dropped_inventory_item")
	if target is Node3D:
		var pickup_model: Node3D = target as Node3D
		pickup_model.visible = false
	if target is CollisionObject3D:
		var pickup_body: CollisionObject3D = target as CollisionObject3D
		pickup_body.set_deferred("collision_layer", 0)
		pickup_body.set_deferred("collision_mask", 0)
	target.queue_free()

func _pick_up_tv_remote() -> void:
	if not bool(player.call("pick_up_tv_remote")):
		if bool(player.call("has_inventory_item", "tv_remote")):
			_retire_item_pickups("tv_remote")
		return
	_retire_item_pickups("tv_remote")

func _pick_up_shovel() -> void:
	if not bool(player.call("pick_up_shovel")):
		if bool(player.call("has_inventory_item", "shovel")):
			_retire_item_pickups("shovel")
		return
	_retire_item_pickups("shovel")

func _retire_item_pickups(item_id: String) -> void:
	if item_id == "tv_remote":
		for original_pickup in get_tree().get_nodes_in_group("tv_remote"):
			_retire_pickup(original_pickup)
		tv_remote = null
	elif item_id == "shovel":
		for original_pickup in get_tree().get_nodes_in_group("shovel_pickup"):
			_retire_pickup(original_pickup)
		shovel_pickup = null
	for dropped_item in get_tree().get_nodes_in_group("dropped_inventory_item"):
		if is_instance_valid(dropped_item) and str(dropped_item.get_meta("inventory_item_id", "")) == item_id:
			_retire_pickup(dropped_item)

func _pick_up_latrine_key(target: Node) -> void:
	if not bool(player.call("pick_up_latrine_key")):
		return
	if is_instance_valid(target):
		target.queue_free()
	latrine_key = null
	_update_mission()

func _take_outhouse_snow() -> void:
	if not bool(player.get("has_shovel")) or snow_scoop_cooldown_left > 0.0 or snow_scoops_collected >= SNOW_SCOOPS_REQUIRED:
		return
	if not bool(world_dressing.call("take_outhouse_snow")):
		return
	if snow_scoop_sound_timer:
		snow_scoop_sound_timer.start()
	snow_scoops_collected += 1
	snow_scoop_cooldown_left = 1.0
	if snow_scoops_collected >= SNOW_SCOOPS_REQUIRED:
		outhouse_snow = null
		shovel_quest_complete = true
	_update_mission()

func _stop_snow_scoop_sound() -> void:
	var snow_audio: AudioStreamPlayer3D = world_dressing.get("snow_scoop_player") as AudioStreamPlayer3D
	if is_instance_valid(snow_audio):
		snow_audio.stop()

func _release_outhouse_latch() -> void:
	if not shovel_quest_complete or latrine_latch_released or not bool(player.call("has_inventory_item", "latrine_key")):
		return
	latrine_latch_released = bool(world_dressing.call("release_outhouse_latch"))
	if latrine_latch_released:
		player.call("remove_inventory_item", "latrine_key")
	_update_mission()

func _toggle_outhouse_door() -> void:
	if not latrine_latch_released:
		if not shovel_quest_complete or not bool(player.call("has_inventory_item", "latrine_key")):
			return
		_release_outhouse_latch()
		if not latrine_latch_released:
			return
	if not bool(world_dressing.call("toggle_outhouse_door")):
		_show_dialogue("I should step back so the door can swing.")
	latrine_door_open = bool(world_dressing.call("is_outhouse_door_open"))
	_update_mission()

func _toggle_television() -> void:
	if not bool(player.get("has_tv_remote")):
		return
	var television_was_on := bool(world_dressing.call("is_television_on"))
	world_dressing.call("toggle_television")
	if not television_was_on and not television_knock_played:
		television_knock_played = true
		world_dressing.call("play_door_knock")

func _pick_up_dropped_log(target: Node) -> void:
	if bool(player.get("carrying_log")):
		return
	if not bool(player.call("take_log")):
		return
	if is_instance_valid(target):
		escape_finale.play_at(WOOD_SOUND, (target as Node3D).global_position, -9.0).pitch_scale = 1.14
		target.queue_free()

func _pick_up_dropped_item(target: Node) -> void:
	if not is_instance_valid(target):
		return
	var item_id := str(target.get_meta("inventory_item_id", ""))
	if item_id == "flashlight" and bool(player.get("flashlight_unlocked")):
		_retire_pickup(target)
		return
	if item_id.is_empty():
		return
	if not bool(player.call("add_inventory_item", item_id)):
		if bool(player.call("has_inventory_item", item_id)):
			_retire_item_pickups(item_id)
		return
	_retire_item_pickups(item_id)

func _pick_up_log() -> void:
	var logs := woodpile.get_node("WoodLogs")
	if bool(player.get("carrying_log")) or logs.get_child_count() == 0:
		return
	if not bool(player.call("take_log")):
		return
	escape_finale.play_at(WOOD_SOUND, woodpile.global_position + Vector3.UP * 0.55, -9.0).pitch_scale = 1.14
	var log_piece := logs.get_child(logs.get_child_count() - 1)
	logs.remove_child(log_piece)
	if is_instance_valid(log_piece):
		log_piece.queue_free()

func _add_log_to_fireplace() -> void:
	if fire_is_lit or not bool(player.get("carrying_log")):
		return
	var landing_point := fireplace.global_position + Vector3(0.0, 0.82, 0.72)
	if not bool(player.call("throw_log", landing_point)):
		return
	var fire_log := fireplace.get_node("FireLog_%d" % logs_in_fireplace) as MeshInstance3D
	fire_log.visible = true
	logs_in_fireplace += 1
	if logs_in_fireplace >= REQUIRED_FIRE_LOGS:
		_ignite_fireplace()
	await get_tree().create_timer(0.28, false).timeout
	escape_finale.play_at(WOOD_SOUND, landing_point, -3.0).pitch_scale = 0.88

func _ignite_fireplace() -> void:
	fire_is_lit = true
	fire_glow.visible = true
	fire_glow.emitting = true
	fire_light.visible = true
	if fire_sound:
		fire_sound.play()
	chimney_smoke.emitting = true
	mission_label.hide()
	_show_dialogue("Whew... Finally, warmth. I feel better already.")
	_update_mission()

func _toggle_radio() -> void:
	radio_is_playing = not radio_is_playing
	radio_sequence_id += 1
	var current_sequence := radio_sequence_id
	if radio_is_playing:
		background_music.volume_db = -36.0
		radio_song.stream = RADIO_TRACK
		radio_static.play()
		await radio_static.finished
		if radio_is_playing and current_sequence == radio_sequence_id:
			radio_song.play()
	else:
		radio_static.stop()
		radio_song.stop()
		background_music.volume_db = -22.0

func _show_dialogue(message: String) -> void:
	if not dialogue_label:
		return
	dialogue_type_timer.stop()
	dialogue_type_sound.stop()
	dialogue_type_sound.stream_paused = false
	dialogue_label.text = message
	dialogue_label.visible_characters = 0
	dialogue_label.show()
	dialogue_time_left = 0.0
	dialogue_type_timer.start(TYPE_DELAY)

func _show_next_dialogue_character() -> void:
	var character_index := dialogue_label.visible_characters
	if character_index >= dialogue_label.get_total_character_count():
		dialogue_type_timer.stop()
		dialogue_type_sound.stop()
		dialogue_time_left = 5.5
		return
	var next_character := dialogue_label.text.substr(character_index, 1)
	dialogue_label.visible_characters += 1
	var following_character := dialogue_label.text.substr(character_index + 1, 1)
	var next_delay := TYPE_DELAY
	if next_character in [".", "?", "!"] and (following_character.is_empty() or following_character.strip_edges().is_empty()):
		next_delay = SENTENCE_PAUSE
		dialogue_type_sound.stream_paused = true
	elif next_character in [",", ";", ":"] or next_character == "\n":
		next_delay = SHORT_PAUSE
		dialogue_type_sound.stream_paused = true
	else:
		if not next_character.strip_edges().is_empty():
			if dialogue_type_sound.playing:
				dialogue_type_sound.stream_paused = false
			else:
				dialogue_type_sound.stream_paused = false
				dialogue_type_sound.play()
	dialogue_type_timer.start(next_delay)

func _create_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_create_pull_panel(layer)

	aim_dot = Label.new()
	aim_dot.text = "·"
	aim_dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aim_dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	aim_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aim_dot.add_theme_color_override("font_outline_color", Color.BLACK)
	aim_dot.add_theme_constant_override("outline_size", 2)
	layer.add_child(aim_dot)
	aim_dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)

	prompt_label = Label.new()
	prompt_label.anchor_left = 0.15
	prompt_label.anchor_top = 0.86
	prompt_label.anchor_right = 0.85
	prompt_label.anchor_bottom = 0.95
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_override("font", UI_THEME.typewriter_font())
	prompt_label.add_theme_font_size_override("font_size", 17)
	prompt_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.86))
	prompt_label.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.02, 1.0))
	prompt_label.add_theme_constant_override("outline_size", 4)
	prompt_label.visible = false
	layer.add_child(prompt_label)


	dialogue_label = Label.new()
	dialogue_label.anchor_left = 0.12
	dialogue_label.anchor_top = 0.7
	dialogue_label.anchor_right = 0.88
	dialogue_label.anchor_bottom = 0.82
	dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.add_theme_font_override("font", UI_THEME.typewriter_font())
	dialogue_label.add_theme_font_size_override("font_size", 19)
	dialogue_label.add_theme_color_override("font_color", Color(0.94, 0.91, 0.82))
	dialogue_label.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.02, 1.0))
	dialogue_label.add_theme_constant_override("outline_size", 5)
	dialogue_label.hide()
	layer.add_child(dialogue_label)

	dialogue_type_timer = Timer.new()
	dialogue_type_timer.wait_time = TYPE_DELAY
	dialogue_type_timer.one_shot = true
	dialogue_type_timer.timeout.connect(_show_next_dialogue_character)
	add_child(dialogue_type_timer)
	dialogue_type_sound = AudioStreamPlayer.new()
	var keyboard_loop := TYPE_SOUND.duplicate() as AudioStreamMP3
	if keyboard_loop:
		keyboard_loop.loop = true
	dialogue_type_sound.stream = keyboard_loop
	dialogue_type_sound.bus = "Effects"
	dialogue_type_sound.volume_db = 0.0
	add_child(dialogue_type_sound)

	mission_label = Label.new()
	mission_label.anchor_left = 0.23
	mission_label.anchor_top = 0.035
	mission_label.anchor_right = 0.77
	mission_label.anchor_bottom = 0.11
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mission_label.add_theme_font_override("font", UI_THEME.title_font())
	mission_label.add_theme_font_size_override("font_size", 18)
	mission_label.add_theme_color_override("font_color", Color(0.82, 0.83, 0.81))
	mission_label.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.02, 1.0))
	mission_label.add_theme_constant_override("outline_size", 4)
	mission_label.visible = false
	layer.add_child(mission_label)

	inventory_panel = PanelContainer.new()
	inventory_panel.name = "InventoryPanel"
	inventory_panel.anchor_left = 0.02
	inventory_panel.anchor_top = 0.04
	inventory_panel.anchor_right = 0.22
	inventory_panel.anchor_bottom = 0.14
	inventory_panel.add_theme_stylebox_override("panel", _make_panel_style())
	inventory_panel.visible = false
	var inventory_center := CenterContainer.new()
	inventory_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inventory_center.mouse_filter = Control.MOUSE_FILTER_PASS
	inventory_panel.add_child(inventory_center)
	var inventory_row := HBoxContainer.new()
	inventory_row.alignment = BoxContainer.ALIGNMENT_CENTER
	inventory_row.add_theme_constant_override("separation", 8)
	inventory_row.mouse_filter = Control.MOUSE_FILTER_PASS
	for slot_index in range(3):
		var slot_panel := PanelContainer.new()
		slot_panel.custom_minimum_size = Vector2(56.0, 56.0)
		slot_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		slot_panel.add_theme_stylebox_override("panel", _make_inventory_slot_style(false))
		var slot_content := Control.new()
		slot_content.custom_minimum_size = Vector2(52.0, 52.0)
		slot_content.mouse_filter = Control.MOUSE_FILTER_PASS
		var slot_icon := INVENTORY_ICON_SCRIPT.new() as Control
		slot_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_icon.offset_left = 3.0
		slot_icon.offset_top = 3.0
		slot_icon.offset_right = -3.0
		slot_icon.offset_bottom = -3.0
		slot_content.add_child(slot_icon)
		var slot_number := Label.new()
		slot_number.text = str(slot_index + 1)
		slot_number.position = Vector2(4.0, 2.0)
		slot_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_number.add_theme_font_size_override("font_size", 11)
		slot_number.add_theme_color_override("font_color", Color(0.72, 0.76, 0.8))
		slot_content.add_child(slot_number)
		slot_panel.add_child(slot_content)
		inventory_row.add_child(slot_panel)
		slot_panel.gui_input.connect(_on_inventory_slot_gui_input.bind(slot_index))
		inventory_slot_panels.append(slot_panel)
		inventory_slot_icons.append(slot_icon)
	var inventory_content := VBoxContainer.new()
	inventory_content.mouse_filter = Control.MOUSE_FILTER_PASS
	inventory_center.add_child(inventory_content)
	inventory_content.add_child(inventory_row)
	inventory_selection_label = Label.new()
	inventory_selection_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inventory_selection_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inventory_selection_label.hide()
	inventory_content.add_child(inventory_selection_label)
	layer.add_child(inventory_panel)

	var model_viewport := _create_phone_viewport()
	phone_viewport = SubViewport.new()
	phone_viewport.name = "PhoneScreenViewport"
	phone_viewport.size = Vector2i(1024, 2048)
	phone_viewport.size_2d_override = Vector2i(512, 1024)
	phone_viewport.size_2d_override_stretch = true
	phone_viewport.transparent_bg = true
	phone_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	phone_viewport.disable_3d = true
	model_viewport.add_child(phone_viewport)

	phone_panel = PanelContainer.new()
	phone_panel.name = "PhonePanel"
	phone_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var phone_screen_style := StyleBoxFlat.new()
	phone_screen_style.bg_color = Color(0.035, 0.045, 0.055, 1.0)
	phone_screen_style.border_color = Color(0.16, 0.2, 0.24, 1.0)
	phone_screen_style.set_border_width_all(1)
	phone_screen_style.set_corner_radius_all(40)
	phone_panel.add_theme_stylebox_override("panel", phone_screen_style)
	phone_panel.visible = false
	phone_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_viewport.add_child(phone_panel)
	var phone_margin := MarginContainer.new()
	phone_margin.add_theme_constant_override("margin_left", 18)
	phone_margin.add_theme_constant_override("margin_top", 18)
	phone_margin.add_theme_constant_override("margin_right", 18)
	phone_margin.add_theme_constant_override("margin_bottom", 18)
	phone_panel.add_child(phone_margin)
	var phone_body := VBoxContainer.new()
	phone_body.add_theme_constant_override("separation", 22)
	phone_margin.add_child(phone_body)
	var phone_status := HBoxContainer.new()
	phone_time_label = Label.new()
	phone_time_label.text = "01:27"
	phone_time_label.add_theme_font_size_override("font_size", 18)
	phone_time_label.add_theme_color_override("font_color", Color(0.86, 0.89, 0.92))
	phone_status.add_child(phone_time_label)
	var status_spacer := Control.new()
	status_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phone_status.add_child(status_spacer)
	var battery_mark := Control.new()
	battery_mark.custom_minimum_size = Vector2(34.0, 20.0)
	var battery_outline := Panel.new()
	battery_outline.position = Vector2(0.0, 2.0)
	battery_outline.size = Vector2(28.0, 16.0)
	var battery_outline_style := StyleBoxFlat.new()
	battery_outline_style.bg_color = Color(0.03, 0.05, 0.06, 1.0)
	battery_outline_style.border_color = Color(0.72, 0.82, 0.78, 1.0)
	battery_outline_style.set_border_width_all(2)
	battery_outline_style.set_corner_radius_all(3)
	battery_outline.add_theme_stylebox_override("panel", battery_outline_style)
	battery_mark.add_child(battery_outline)
	for segment_index in range(3):
		var battery_fill := Panel.new()
		battery_fill.position = Vector2(4.0 + float(segment_index) * 7.0, 5.0)
		battery_fill.size = Vector2(5.0, 10.0)
		var battery_fill_style := StyleBoxFlat.new()
		battery_fill_style.bg_color = Color(0.42, 0.78, 0.51, 1.0)
		battery_fill_style.set_corner_radius_all(1)
		battery_fill.add_theme_stylebox_override("panel", battery_fill_style)
		battery_mark.add_child(battery_fill)
	var battery_terminal := Panel.new()
	battery_terminal.position = Vector2(28.0, 7.0)
	battery_terminal.size = Vector2(4.0, 6.0)
	var battery_terminal_style := StyleBoxFlat.new()
	battery_terminal_style.bg_color = Color(0.72, 0.82, 0.78, 1.0)
	battery_terminal_style.set_corner_radius_all(1)
	battery_terminal.add_theme_stylebox_override("panel", battery_terminal_style)
	battery_mark.add_child(battery_terminal)
	phone_status.add_child(battery_mark)
	phone_body.add_child(phone_status)
	var phone_heading := Label.new()
	phone_heading.text = "Messages"
	phone_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phone_heading.add_theme_font_override("font", UI_THEME.title_font())
	phone_heading.add_theme_font_size_override("font_size", 24)
	phone_heading.add_theme_color_override("font_color", Color(0.9, 0.93, 0.96))
	phone_body.add_child(phone_heading)
	phone_empty_label = Label.new()
	phone_empty_label.text = "No messages yet"
	phone_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phone_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	phone_empty_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	phone_empty_label.add_theme_font_size_override("font_size", 18)
	phone_empty_label.add_theme_color_override("font_color", Color(0.65, 0.7, 0.75))
	phone_body.add_child(phone_empty_label)
	phone_message_card = PanelContainer.new()
	phone_message_card.visible = false
	var message_card_style := StyleBoxFlat.new()
	message_card_style.bg_color = Color(0.14, 0.18, 0.22, 1.0)
	message_card_style.set_corner_radius_all(12)
	phone_message_card.add_theme_stylebox_override("panel", message_card_style)
	var message_card_margin := MarginContainer.new()
	message_card_margin.add_theme_constant_override("margin_left", 10)
	message_card_margin.add_theme_constant_override("margin_top", 10)
	message_card_margin.add_theme_constant_override("margin_right", 10)
	message_card_margin.add_theme_constant_override("margin_bottom", 10)
	phone_message_card.add_child(message_card_margin)
	var message_content := VBoxContainer.new()
	message_content.add_theme_constant_override("separation", 8)
	message_card_margin.add_child(message_content)
	var message_sender := Label.new()
	message_sender.text = "Dad"
	message_sender.add_theme_font_override("font", UI_THEME.title_font())
	message_sender.add_theme_font_size_override("font_size", 28)
	message_sender.add_theme_color_override("font_color", Color(0.91, 0.8, 0.58))
	message_content.add_child(message_sender)
	phone_label = Label.new()
	phone_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone_label.add_theme_font_override("font", UI_THEME.typewriter_font())
	phone_label.add_theme_font_size_override("font_size", 24)
	phone_label.add_theme_color_override("font_color", Color(0.9, 0.92, 0.94))
	message_content.add_child(phone_label)
	phone_dad_message_row = HBoxContainer.new()
	phone_dad_message_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phone_dad_message_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	phone_message_card.custom_minimum_size = Vector2(350.0, 0.0)
	phone_dad_message_row.add_child(phone_message_card)
	phone_body.add_child(phone_dad_message_row)

	phone_player_reply_row = HBoxContainer.new()
	phone_player_reply_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phone_player_reply_row.alignment = BoxContainer.ALIGNMENT_END
	phone_player_reply_card = PanelContainer.new()
	phone_player_reply_card.custom_minimum_size = Vector2(350.0, 0.0)
	var player_bubble_style := StyleBoxFlat.new()
	player_bubble_style.bg_color = Color(0.17, 0.28, 0.36, 1.0)
	player_bubble_style.set_corner_radius_all(12)
	phone_player_reply_card.add_theme_stylebox_override("panel", player_bubble_style)
	var player_bubble_margin := MarginContainer.new()
	player_bubble_margin.add_theme_constant_override("margin_left", 10)
	player_bubble_margin.add_theme_constant_override("margin_top", 9)
	player_bubble_margin.add_theme_constant_override("margin_right", 10)
	player_bubble_margin.add_theme_constant_override("margin_bottom", 9)
	phone_player_reply_card.add_child(player_bubble_margin)
	phone_player_reply_label = Label.new()
	phone_player_reply_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone_player_reply_label.add_theme_font_override("font", UI_THEME.typewriter_font())
	phone_player_reply_label.add_theme_font_size_override("font_size", 24)
	phone_player_reply_label.add_theme_color_override("font_color", Color(0.92, 0.95, 0.97))
	player_bubble_margin.add_child(phone_player_reply_label)
	phone_player_reply_row.add_child(phone_player_reply_card)
	phone_body.add_child(phone_player_reply_row)

	phone_dad_reply_row = HBoxContainer.new()
	phone_dad_reply_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phone_dad_reply_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	phone_dad_reply_card = PanelContainer.new()
	phone_dad_reply_card.custom_minimum_size = Vector2(420.0, 0.0)
	var dad_bubble_style := StyleBoxFlat.new()
	dad_bubble_style.bg_color = Color(0.12, 0.16, 0.2, 1.0)
	dad_bubble_style.set_corner_radius_all(12)
	phone_dad_reply_card.add_theme_stylebox_override("panel", dad_bubble_style)
	var dad_bubble_margin := MarginContainer.new()
	dad_bubble_margin.add_theme_constant_override("margin_left", 10)
	dad_bubble_margin.add_theme_constant_override("margin_top", 9)
	dad_bubble_margin.add_theme_constant_override("margin_right", 10)
	dad_bubble_margin.add_theme_constant_override("margin_bottom", 9)
	phone_dad_reply_card.add_child(dad_bubble_margin)
	phone_dad_reply_label = Label.new()
	phone_dad_reply_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone_dad_reply_label.add_theme_font_override("font", UI_THEME.typewriter_font())
	phone_dad_reply_label.add_theme_font_size_override("font_size", 24)
	phone_dad_reply_label.add_theme_color_override("font_color", Color(0.86, 0.9, 0.93))
	dad_bubble_margin.add_child(phone_dad_reply_label)
	phone_dad_reply_row.add_child(phone_dad_reply_card)
	phone_body.add_child(phone_dad_reply_row)

	phone_scarf_message_row = HBoxContainer.new()
	var scarf_card := PanelContainer.new()
	var scarf_style := dad_bubble_style.duplicate() as StyleBoxFlat
	scarf_style.set_content_margin_all(10.0)
	scarf_card.add_theme_stylebox_override("panel", scarf_style)
	var scarf_label := Label.new()
	scarf_label.text = SCARF_SMS_TEXT
	scarf_label.add_theme_font_override("font", UI_THEME.typewriter_font())
	scarf_label.add_theme_font_size_override("font_size", 24)
	scarf_label.add_theme_color_override("font_color", Color(0.86, 0.9, 0.93))
	scarf_card.add_child(scarf_label)
	phone_scarf_message_row.add_child(scarf_card)
	phone_body.add_child(phone_scarf_message_row)
	phone_scarf_message_row.hide()

	phone_reply_hint = Label.new()
	phone_reply_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone_reply_hint.add_theme_font_override("font", UI_THEME.typewriter_font())
	phone_reply_hint.add_theme_font_size_override("font_size", 24)
	phone_reply_hint.add_theme_color_override("font_color", Color(0.9, 0.92, 0.88))
	phone_reply_hint.custom_minimum_size = Vector2(0.0, 200.0)
	phone_reply_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	phone_body.add_child(phone_reply_hint)
	phone_call_status = Label.new()
	phone_call_status.add_theme_font_override("font", UI_THEME.typewriter_font())
	phone_call_status.add_theme_font_size_override("font_size", 21)
	phone_call_status.add_theme_color_override("font_color", Color(0.88, 0.75, 0.56))
	phone_call_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phone_body.add_child(phone_call_status)
	phone_player_reply_row.hide()
	phone_dad_reply_row.hide()
	_create_phone_view_model(model_viewport)

	phone_notice = Label.new()
	phone_notice.anchor_left = 0.7
	phone_notice.anchor_top = 0.04
	phone_notice.anchor_right = 0.96
	phone_notice.anchor_bottom = 0.1
	phone_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	phone_notice.add_theme_font_size_override("font_size", 16)
	phone_notice.add_theme_color_override("font_color", Color(0.94, 0.91, 0.82))
	phone_notice.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.02, 1.0))
	phone_notice.add_theme_constant_override("outline_size", 4)
	phone_notice.text = "NEW MESSAGE"
	phone_notice.hide()
	layer.add_child(phone_notice)

	phone_message_timer = Timer.new()
	phone_message_timer.name = "DadMessageTimer"
	phone_message_timer.wait_time = DAD_MESSAGE_DELAY_SECONDS
	phone_message_timer.one_shot = true
	phone_message_timer.timeout.connect(_receive_dad_message)
	add_child(phone_message_timer)
	_refresh_phone_ui()

func _create_phone_viewport() -> SubViewport:
	# Render the phone separately so room geometry cannot clip it.
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)

	phone_view = SubViewportContainer.new()
	phone_view.name = "PhoneView"
	phone_view.stretch = true
	phone_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_view.hide()
	layer.add_child(phone_view)
	phone_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var model_viewport := SubViewport.new()
	model_viewport.name = "PhoneModelViewport"
	model_viewport.own_world_3d = true
	model_viewport.transparent_bg = true
	model_viewport.msaa_3d = Viewport.MSAA_4X
	model_viewport.gui_disable_input = true
	phone_view.add_child(model_viewport)
	return model_viewport

func _create_phone_view_model(model_viewport: SubViewport) -> void:
	var camera := Camera3D.new()
	var lighting := Environment.new()
	lighting.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lighting.ambient_light_color = Color(0.8, 0.87, 1.0)
	lighting.ambient_light_energy = 0.85
	camera.environment = lighting
	model_viewport.add_child(camera)
	camera.make_current()

	var phone_model := Node3D.new()
	phone_model.name = "HeldPhone"
	phone_model.position = Vector3(0.15, -0.05, -0.52)
	phone_model.scale = Vector3.ONE * 1.15
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.045, 0.059, 0.073, 1.0)
	body_material.roughness = 0.36
	body_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := MeshInstance3D.new()
	body.name = "PhoneBody"
	body.mesh = _make_rounded_phone_mesh(Vector2(0.28, 0.56), 0.036, 0.035)
	body.material_override = body_material
	phone_model.add_child(body)

	var bezel := MeshInstance3D.new()
	bezel.name = "ScreenBezel"
	bezel.mesh = _make_rounded_phone_mesh(Vector2(0.275, 0.554), 0.033, 0.008)
	bezel.position.z = 0.016
	var bezel_material := body_material.duplicate() as StandardMaterial3D
	bezel_material.albedo_color = Color(0.013, 0.018, 0.024)
	bezel.material_override = bezel_material
	phone_model.add_child(bezel)

	var screen_mesh := _make_rounded_phone_screen_mesh(Vector2(0.262, 0.528), 0.027)
	var screen_material := StandardMaterial3D.new()
	screen_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	screen_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	screen_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	screen_material.albedo_texture = phone_viewport.get_texture()
	var screen := MeshInstance3D.new()
	screen.name = "PhoneScreen"
	screen.mesh = screen_mesh
	screen.material_override = screen_material
	screen.position.z = 0.021
	phone_model.add_child(screen)
	var speaker_mesh := BoxMesh.new()
	speaker_mesh.size = Vector3(0.05, 0.004, 0.003)
	var speaker := MeshInstance3D.new()
	speaker.name = "PhoneSpeaker"
	speaker.mesh = speaker_mesh
	speaker.position = Vector3(0.0, 0.269, 0.023)
	speaker.material_override = body_material
	phone_model.add_child(speaker)
	camera.add_child(phone_model)

func _make_rounded_phone_mesh(size: Vector2, radius: float, depth: float) -> ArrayMesh:
	var outline: PackedVector2Array = _make_phone_outline(size, radius)
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front_z: float = depth * 0.5
	var back_z: float = -depth * 0.5
	var front_center := Vector3(0.0, 0.0, front_z)
	var back_center := Vector3(0.0, 0.0, back_z)
	for point_index in range(outline.size()):
		var next_index := (point_index + 1) % outline.size()
		var point: Vector2 = outline[point_index]
		var next_point: Vector2 = outline[next_index]
		var front_point := Vector3(point.x, point.y, front_z)
		var next_front_point := Vector3(next_point.x, next_point.y, front_z)
		var back_point := Vector3(point.x, point.y, back_z)
		var next_back_point := Vector3(next_point.x, next_point.y, back_z)
		_add_phone_triangle(surface, front_center, front_point, next_front_point)
		_add_phone_triangle(surface, back_center, next_back_point, back_point)
		_add_phone_triangle(surface, front_point, next_back_point, next_front_point)
		_add_phone_triangle(surface, front_point, back_point, next_back_point)
	return surface.commit()

func _make_rounded_phone_screen_mesh(size: Vector2, radius: float) -> ArrayMesh:
	var outline: PackedVector2Array = _make_phone_outline(size, radius)
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector3.ZERO
	for point_index in range(outline.size()):
		var next_index := (point_index + 1) % outline.size()
		var point: Vector2 = outline[point_index]
		var next_point: Vector2 = outline[next_index]
		var point_3d := Vector3(point.x, point.y, 0.0)
		var next_3d := Vector3(next_point.x, next_point.y, 0.0)
		_add_phone_screen_vertex(surface, center, Vector2(0.5, 0.5))
		_add_phone_screen_vertex(surface, point_3d, _phone_uv(point, size))
		_add_phone_screen_vertex(surface, next_3d, _phone_uv(next_point, size))
	return surface.commit()

func _make_phone_outline(size: Vector2, radius: float) -> PackedVector2Array:
	var safe_radius: float = minf(maxf(radius, 0.0), minf(size.x, size.y) * 0.5)
	var corner_centers: Array[Vector2] = [
		Vector2(size.x * 0.5 - safe_radius, size.y * 0.5 - safe_radius),
		Vector2(-size.x * 0.5 + safe_radius, size.y * 0.5 - safe_radius),
		Vector2(-size.x * 0.5 + safe_radius, -size.y * 0.5 + safe_radius),
		Vector2(size.x * 0.5 - safe_radius, -size.y * 0.5 + safe_radius)
	]
	var start_angles: Array[float] = [0.0, PI * 0.5, PI, PI * 1.5]
	var outline := PackedVector2Array()
	for corner_index in range(corner_centers.size()):
		var corner_center: Vector2 = corner_centers[corner_index]
		var start_angle: float = start_angles[corner_index]
		for step_index in range(13):
			var angle: float = start_angle + PI * 0.5 * float(step_index) / 12.0
			outline.append(corner_center + Vector2(cos(angle), sin(angle)) * safe_radius)
	return outline

func _phone_uv(point: Vector2, size: Vector2) -> Vector2:
	return Vector2(point.x / size.x + 0.5, 0.5 - point.y / size.y)

func _add_phone_triangle(surface: SurfaceTool, point_a: Vector3, point_b: Vector3, point_c: Vector3) -> void:
	var normal: Vector3 = (point_b - point_a).cross(point_c - point_a).normalized()
	surface.set_normal(normal)
	surface.add_vertex(point_a)
	surface.set_normal(normal)
	surface.add_vertex(point_b)
	surface.set_normal(normal)
	surface.add_vertex(point_c)

func _add_phone_screen_vertex(surface: SurfaceTool, point: Vector3, uv: Vector2) -> void:
	surface.set_normal(Vector3.BACK)
	surface.set_uv(uv)
	surface.add_vertex(point)

func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = Color(0.0, 0.0, 0.0, 0.0)
	style.set_border_width_all(0)
	return style

func _make_inventory_slot_style(is_selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.12, 0.96)
	if is_selected:
		style.bg_color = Color(0.18, 0.23, 0.27, 0.98)
	style.border_color = Color(0.86, 0.9, 0.94, 0.95) if is_selected else Color(0.42, 0.48, 0.53, 0.85)
	style.set_border_width_all(3 if is_selected else 1)
	style.set_corner_radius_all(0)
	return style

func _update_inventory_panel(items: Array[String], selected_slot: int, is_open: bool) -> void:
	if not inventory_panel:
		return
	inventory_panel.visible = true
	inventory_selection_label.visible = is_open and selected_slot < items.size()
	if inventory_selection_label.visible:
		inventory_selection_label.text = _item_name(items[selected_slot])
	inventory_panel.mouse_filter = Control.MOUSE_FILTER_PASS if is_open else Control.MOUSE_FILTER_IGNORE
	for slot in range(inventory_slot_panels.size()):
		var item_id: String = str(items[slot]) if slot < items.size() else ""
		inventory_slot_icons[slot].call("set_item", item_id)
		inventory_slot_panels[slot].mouse_filter = Control.MOUSE_FILTER_STOP if is_open else Control.MOUSE_FILTER_IGNORE
		inventory_slot_panels[slot].tooltip_text = _item_name(item_id) if not item_id.is_empty() else ""
		inventory_slot_panels[slot].add_theme_stylebox_override("panel", _make_inventory_slot_style(slot == selected_slot))

func _on_inventory_slot_gui_input(event: InputEvent, slot_index: int) -> void:
	if not inventory_panel.visible or not bool(player.get("inventory_open")) or not event is InputEventMouseButton:
		return
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if not mouse_event.pressed or mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return
	get_viewport().set_input_as_handled()
	var items: Array = player.get("inventory_items")
	if slot_index < 0 or slot_index >= items.size():
		return
	player.call("select_inventory_slot", slot_index)

func _item_name(item_id: String) -> String:
	match item_id:
		"tv_remote":
			return "TV remote"
		"shovel":
			return "Shovel"
		"latrine_key":
			return "Latrine key"
		"car_keys":
			return "Car keys"
		"bucket":
			return "Bucket"
		CROSS_ITEM:
			return "Wooden cross"
		SCARF_ITEM:
			return "Sister's scarf"
		"flashlight":
			return "Flashlight"
		"snow":
			return "Snow"
		"log":
			return "Firewood"
	return item_id.capitalize()

func _inventory_count() -> int:
	var items: Array = player.get("inventory_items")
	return items.size()

func _toggle_phone() -> void:
	if bool(player.get("inventory_open")):
		return
	phone_panel.visible = not phone_panel.visible
	player.call("set_phone_open", phone_panel.visible)
	if phone_panel.visible:
		if dad_reply_received:
			dad_reply_read = true
		else:
			dad_message_read = true
	_refresh_phone_ui()

func is_phone_open() -> bool:
	return phone_panel != null and phone_panel.visible

func close_phone() -> void:
	if not is_phone_open():
		return
	phone_panel.hide()
	player.call("set_phone_open", false)
	_refresh_phone_ui()

func _advance_phone_clock(delta: float) -> void:
	phone_clock_elapsed += delta
	if phone_clock_elapsed < PHONE_TIME_STEP_SECONDS:
		return
	while phone_clock_elapsed >= PHONE_TIME_STEP_SECONDS:
		phone_clock_elapsed -= PHONE_TIME_STEP_SECONDS
		phone_clock_minutes = (phone_clock_minutes + 1) % 1440
	_update_phone_time_label()

func _update_phone_time_label() -> void:
	if not is_instance_valid(phone_time_label):
		return
	var hour: int = floori(float(phone_clock_minutes) / 60.0)
	var minute: int = phone_clock_minutes % 60
	phone_time_label.text = "%02d:%02d" % [hour, minute]

func _refresh_phone_ui() -> void:
	var has_crash_message := story_stage >= StoryStage.CRASH_MESSAGE
	var has_scarf_message := story_stage >= StoryStage.RETURN_SCARF and story_stage < StoryStage.WAIT_FOR_CRASH_MESSAGE
	phone_empty_label.visible = not dad_message_received
	phone_dad_message_row.visible = dad_message_received
	phone_message_card.visible = dad_message_received
	phone_player_reply_row.visible = crash_reply_choice >= 0 if has_crash_message else dad_reply_choice >= 0
	phone_dad_reply_row.visible = dad_reply_received and not has_crash_message
	phone_scarf_message_row.visible = has_scarf_message
	if dad_message_received:
		phone_label.text = SECOND_DAD_MESSAGE if dad_second_message_received else FIRST_DAD_MESSAGE
		if dad_reply_choice >= 0:
			phone_player_reply_label.text = DAD_QUESTIONS[dad_reply_choice]
			if dad_reply_received:
				phone_dad_reply_label.text = DAD_ANSWERS[dad_reply_choice]
		if dad_reply_choice < 0:
			if story_stage == StoryStage.WAIT_FOR_DAD and dad_second_message_received:
				phone_reply_hint.custom_minimum_size = Vector2(0.0, 200.0)
				var settings := get_node("/root/GameSettings")
				var first_key := str(settings.call("get_key_binding_text", "inventory_slot_1"))
				var second_key := str(settings.call("get_key_binding_text", "inventory_slot_2"))
				phone_reply_hint.text = "Choose a reply:\n%s  %s\n\n%s  %s" % [first_key, DAD_QUESTIONS[0], second_key, DAD_QUESTIONS[1]]
			else:
				phone_reply_hint.text = ""
				phone_reply_hint.custom_minimum_size = Vector2.ZERO
		elif dad_reply_received:
			phone_reply_hint.text = ""
			phone_reply_hint.custom_minimum_size = Vector2.ZERO
		else:
			phone_reply_hint.text = "Message sent. Dad hasn't replied yet."
			phone_reply_hint.custom_minimum_size = Vector2(0.0, 48.0)
	else:
		phone_reply_hint.text = ""
		phone_reply_hint.custom_minimum_size = Vector2.ZERO
	if has_crash_message:
		phone_label.text = CRASH_SMS_TEXT
		phone_reply_hint.custom_minimum_size = Vector2.ZERO
		if crash_reply_choice >= 0:
			phone_player_reply_label.text = CRASH_REPLIES[crash_reply_choice]
			if story_stage >= StoryStage.SISTER_MESSAGE:
				phone_dad_reply_row.show()
				phone_dad_reply_label.text = SISTER_SMS_TEXT
				if story_stage >= StoryStage.UNCOVER_FATHER:
					phone_dad_reply_label.text += "\n\n" + FATHER_SMS_TEXT
				if story_stage >= StoryStage.LAST_SLEEP:
					phone_dad_reply_label.text = REPAIR_SMS
				phone_reply_hint.text = ""
			else:
				phone_reply_hint.text = "Message sent."
		else:
			var settings := get_node("/root/GameSettings")
			var first_key := str(settings.call("get_key_binding_text", "inventory_slot_1"))
			var second_key := str(settings.call("get_key_binding_text", "inventory_slot_2"))
			phone_reply_hint.text = "Choose a reply:\n%s  %s\n\n%s  %s" % [first_key, CRASH_REPLIES[0], second_key, CRASH_REPLIES[1]]
	phone_reply_hint.visible = not phone_reply_hint.text.is_empty()
	phone_call_status.visible = story_stage >= StoryStage.WAIT_FOR_CRASH_MESSAGE
	if emergency_call_running:
		phone_call_status.text = "Calling 112..."
	elif emergency_call_failed:
		phone_call_status.text = "112 - Number unavailable"
	elif phone_call_status.visible:
		var call_key: String = get_node("/root/GameSettings").call("get_key_binding_text", "inventory_slot_3")
		phone_call_status.text = "%s  Call 112" % call_key
	phone_view.visible = phone_panel.visible
	_update_mission()
	if phone_viewport:
		phone_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if phone_panel.visible else SubViewport.UPDATE_DISABLED
	if phone_notice:
		var new_reply := dad_reply_received and not dad_reply_read and not dad_reply_notice_dismissed
		var new_message := dad_message_received and not dad_message_read and not dad_message_notice_dismissed
		var phone_key: String = get_node("/root/GameSettings").call("get_key_binding_text", "phone")
		phone_notice.text = ("NEW REPLY - " if new_reply and not has_crash_message and not has_scarf_message else "NEW MESSAGE - ") + phone_key
		phone_notice.visible = (new_message or new_reply) and not phone_panel.visible

func try_call_emergency_services() -> void:
	if not is_phone_open() or story_stage < StoryStage.WAIT_FOR_CRASH_MESSAGE or emergency_call_running or emergency_call_failed:
		return
	emergency_call_running = true
	_refresh_phone_ui()
	var dial := AudioStreamPlayer.new()
	dial.stream = PHONE_DIAL_SOUND
	dial.bus = "Effects"
	dial.volume_db = -4.0
	add_child(dial)
	dial.play()
	await get_tree().create_timer(maxf(1.4, PHONE_DIAL_SOUND.get_length()), false).timeout
	dial.queue_free()
	emergency_call_running = false
	emergency_call_failed = true
	_refresh_phone_ui()
	_show_dialogue("How the hell can 112 be unavailable?")
	_save_checkpoint("112 unavailable")
	_update_mission()
	if story_stage == StoryStage.WAIT_FOR_CRASH_MESSAGE:
		_send_crash_message()

func _receive_dad_message() -> void:
	if sleep_sequence_running:
		phone_message_timer.start(5.0)
		return
	if dad_message_received:
		return
	dad_message_received = true
	dad_message_read = false
	dad_message_notice_dismissed = false
	if is_instance_valid(dad_message_sound_player):
		dad_message_sound_player.stop()
		dad_message_sound_player.play()
	_refresh_phone_ui()
	_show_dialogue("Your phone buzzes. Dad sent you a message.")
	_save_checkpoint()
	_update_mission()

func _receive_dad_reply() -> void:
	if story_stage != StoryStage.WAIT_FOR_REPLY or dad_reply_choice < 0 or dad_reply_received:
		return
	dad_reply_received = true
	dad_reply_read = false
	dad_reply_notice_dismissed = false
	story_stage = StoryStage.REPLIED
	world_dressing.call("set_sister_scarf_pickup_enabled", true)
	if is_instance_valid(dad_message_sound_player):
		dad_message_sound_player.stop()
		dad_message_sound_player.play()
	_refresh_phone_ui()
	_show_dialogue("Your phone buzzes again. Dad replied.")
	_save_checkpoint()
	_update_mission()

func choose_dad_reply(choice: int) -> void:
	if not phone_panel or not phone_panel.visible or not dad_message_received:
		return
	if choice < 0 or choice >= DAD_QUESTIONS.size():
		return
	if story_stage == StoryStage.CRASH_MESSAGE:
		if crash_reply_choice < 0:
			crash_reply_choice = choice
			_refresh_phone_ui()
			_save_checkpoint()
			_send_sister_message()
		return
	if story_stage != StoryStage.WAIT_FOR_DAD or not dad_second_message_received or dad_reply_choice >= 0:
		return
	dad_reply_choice = choice
	dad_message_read = true
	story_stage = StoryStage.WAIT_FOR_REPLY
	dad_reply_timer.start()
	_refresh_phone_ui()
	_save_checkpoint()
	_update_mission()

func _create_pull_panel(layer: CanvasLayer) -> void:
	pull_screen = VBoxContainer.new()
	pull_screen.anchor_left = 0.30
	pull_screen.anchor_right = 0.70
	pull_screen.anchor_top = 0.70
	pull_screen.anchor_bottom = 0.79
	pull_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(pull_screen)
	var instructions := Label.new()
	instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instructions.add_theme_font_override("font", UI_THEME.typewriter_font())
	instructions.add_theme_font_size_override("font_size", 17)
	instructions.add_theme_constant_override("outline_size", 5)
	var key: String = get_node("/root/GameSettings").call("get_key_binding_text", "interact")
	instructions.text = "Press %s when the line hits green" % key
	pull_screen.add_child(instructions)
	pull_bar = PULL_PANEL.new()
	pull_bar.custom_minimum_size.y = 52.0
	pull_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pull_screen.add_child(pull_bar)
	pull_screen.hide()

func _create_sleep_sequence_ui() -> void:
	sleep_overlay_layer = CanvasLayer.new()
	sleep_overlay_layer.name = "SleepSequenceUI"
	sleep_overlay_layer.layer = 30
	add_child(sleep_overlay_layer)

	sleep_blackout = ColorRect.new()
	sleep_blackout.name = "SleepBlackout"
	sleep_blackout.color = Color(0.0, 0.0, 0.0, 0.0)
	sleep_blackout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sleep_blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sleep_overlay_layer.add_child(sleep_blackout)

	night_death_label = Label.new()
	night_death_label.name = "NightDeathLabel"
	night_death_label.text = "You died"
	night_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	night_death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	night_death_label.add_theme_font_override("font", UI_THEME.title_font())
	night_death_label.add_theme_font_size_override("font_size", 48)
	night_death_label.add_theme_color_override("font_color", Color(0.87, 0.21, 0.18))
	night_death_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sleep_blackout.add_child(night_death_label)
	night_death_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	night_death_label.hide()
	night_continue_button = UI_THEME.add_continue_button(sleep_blackout)
	grave_escape_hint = Label.new()
	grave_escape_hint.anchor_left = 0.12
	grave_escape_hint.anchor_right = 0.88
	grave_escape_hint.anchor_top = 0.65
	grave_escape_hint.anchor_bottom = 0.75
	grave_escape_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grave_escape_hint.add_theme_font_override("font", UI_THEME.typewriter_font())
	grave_escape_hint.add_theme_font_size_override("font_size", 22)
	grave_escape_hint.hide()
	sleep_blackout.add_child(grave_escape_hint)

	progress_saved_label = Label.new()
	progress_saved_label.name = "ProgressSaved"
	progress_saved_label.anchor_left = 0.68
	progress_saved_label.anchor_top = 0.035
	progress_saved_label.anchor_right = 0.97
	progress_saved_label.anchor_bottom = 0.095
	progress_saved_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progress_saved_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	progress_saved_label.text = "PROGRESS SAVED"
	progress_saved_label.add_theme_font_override("font", UI_THEME.typewriter_font())
	progress_saved_label.add_theme_font_size_override("font_size", 18)
	progress_saved_label.add_theme_color_override("font_color", Color(0.9, 0.92, 0.89))
	progress_saved_label.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.02, 1.0))
	progress_saved_label.add_theme_constant_override("outline_size", 4)
	progress_saved_label.modulate.a = 0.0
	progress_saved_label.hide()
	sleep_overlay_layer.add_child(progress_saved_label)

func _try_start_sleep() -> void:
	if sleep_sequence_running or story_stage != StoryStage.CHORES:
		return
	if not latrine_latch_released:
		_show_dialogue("I should finish the chores first.")
		return
	sleep_sequence_running = true
	player.set("story_controls_locked", true)
	world_dressing.call("close_front_door_for_sleep")
	var camera := player.get_node("Camera3D") as Camera3D
	sleep_blackout.color.a = 0.0
	sleep_blackout.show()
	var close_eyes := create_tween()
	close_eyes.tween_property(sleep_blackout, "color:a", 1.0, 1.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await close_eyes.finished

	player.global_position = BEDSIDE_POSITION
	player.rotation = Vector3(0.0, PI, 0.0)
	camera.position = Vector3(0.0, 0.65, 0.0)
	camera.rotation = Vector3.ZERO
	var flashlight_light := player.get("flashlight") as SpotLight3D
	flashlight_light.visible = false
	phone_clock_minutes = 197
	phone_clock_elapsed = 0.0
	story_stage = StoryStage.FOLLOW_TRACKS
	world_dressing.call("start_night_horror")
	world_dressing.call("create_night_footprints")
	_update_mission()

	await get_tree().create_timer(3.5).timeout
	world_dressing.call("play_door_knock", true)
	await get_tree().create_timer(2.0).timeout
	var wake_up := create_tween()
	wake_up.tween_property(sleep_blackout, "color:a", 0.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await wake_up.finished
	await get_tree().create_timer(1.0).timeout
	world_dressing.call("open_front_door_for_story")
	await get_tree().create_timer(0.45).timeout
	_show_dialogue("I know I closed that door... I should look around outside.")
	camera.rotation = Vector3.ZERO
	player.set("story_controls_locked", false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sleep_sequence_running = false
	_save_checkpoint()
	_update_mission()

func _show_saved_toast(save_succeeded: bool) -> void:
	if progress_saved_tween:
		progress_saved_tween.kill()
	progress_saved_label.text = "PROGRESS SAVED" if save_succeeded else "SAVE FAILED"
	progress_saved_label.show()
	progress_saved_label.modulate.a = 0.0
	progress_saved_tween = create_tween()
	progress_saved_tween.tween_property(progress_saved_label, "modulate:a", 1.0, 0.2)
	progress_saved_tween.tween_interval(1.5)
	progress_saved_tween.tween_property(progress_saved_label, "modulate:a", 0.0, 0.45)
	progress_saved_tween.tween_callback(progress_saved_label.hide)

func _load_saved_progress() -> ConfigFile:
	var path := SAVE_SLOTS.active_slot(get_tree())
	var config := ConfigFile.new()
	if path.is_empty() or config.load(path) != OK:
		return null
	story_stage = clampi(int(config.get_value("progress", "story_stage", StoryStage.CHORES)), StoryStage.CHORES, StoryStage.ESCAPED)
	burial_scoops = clampi(int(config.get_value("story", "burial_scoops", 0)), 0, BURIAL_SITE.SCOOPS)
	scarf_reclaimed = bool(config.get_value("story", "scarf_reclaimed", false))
	cross_collected = bool(config.get_value("story", "cross_collected", false))
	father_in_grave = bool(config.get_value("story", "father_in_grave", story_stage == StoryStage.FINISH_GRAVE and burial_scoops > 0))
	grave_escape_clicks = clampi(int(config.get_value("story", "grave_escape_clicks", 0)), 0, ESCAPE_CLICKS - 1)
	ice_broken = bool(config.get_value("story", "ice_broken", false))
	repair_intro_seen = bool(config.get_value("story", "repair_intro_seen", true))
	bucket_filled = bool(config.get_value("story", "bucket_filled", false))
	water_pours = clampi(int(config.get_value("story", "water_pours", 0)), 0, 2)
	pull_progress = clampf(float(config.get_value("story", "pull_progress", 0.0)), 0.0, 1.0)
	dad_message_received = bool(config.get_value("story", "dad_message_received", false))
	dad_message_read = bool(config.get_value("story", "dad_message_read", false))
	dad_second_message_received = bool(config.get_value("story", "dad_second_message_received", false))
	var skip_checkpoint_notices := str(get_tree().get_meta(&"night_mission_skip_notices", "")) == path
	get_tree().remove_meta(&"night_mission_skip_notices")
	dad_message_notice_dismissed = skip_checkpoint_notices or bool(config.get_value("story", "dad_message_notice_dismissed", false))
	dad_reply_notice_dismissed = skip_checkpoint_notices or bool(config.get_value("story", "dad_reply_notice_dismissed", false))
	snowman_dialogue_shown = bool(config.get_value("story", "snowman_dialogue_shown", false))
	dad_reply_received = bool(config.get_value("story", "dad_reply_received", false))
	dad_reply_read = bool(config.get_value("story", "dad_reply_read", false))
	dad_reply_choice = clampi(int(config.get_value("story", "dad_reply_choice", -1)), -1, DAD_QUESTIONS.size() - 1)
	crash_reply_choice = clampi(int(config.get_value("story", "crash_reply_choice", -1)), -1, CRASH_REPLIES.size() - 1)
	emergency_call_failed = bool(config.get_value("story", "emergency_call_failed", false))
	phone_clock_minutes = int(config.get_value("progress", "phone_minutes", 87 if story_stage == StoryStage.CHORES else 197))
	phone_clock_elapsed = float(config.get_value("progress", "phone_seconds", 0.0))
	return config

func _restore_saved_progress(config: ConfigFile) -> void:
	var at_night := story_stage != StoryStage.CHORES
	var camera := player.get_node("Camera3D") as Camera3D
	player.global_position = config.get_value("progress", "player_position", BEDSIDE_POSITION if at_night else player.global_position)
	player.rotation = config.get_value("progress", "player_rotation", Vector3(0.0, PI, 0.0) if at_night else player.rotation)
	camera.rotation = config.get_value("progress", "camera_rotation", Vector3.ZERO)
	if story_stage == StoryStage.LOOK_BACK and _horizontal_distance(player.global_position, FIREWOOD_STORY_POINT) > 4.0:
		story_stage = StoryStage.FOLLOW_TRACKS
	_restore_chore_progress(config, at_night)
	_restore_inventory(config)
	player.call("set_scarf_worn", bool(player.call("has_inventory_item", SCARF_ITEM)) and bool(config.get_value("progress", "scarf_worn", false)))
	var door_open := bool(config.get_value("progress", "front_door_open", at_night))
	# Old night checkpoints at the bed were saved before the door opened.
	if at_night and story_stage < StoryStage.WAIT_FOR_DAD and not config.has_section("chores"):
		door_open = true
	world_dressing.call("restore_front_door_for_story", door_open, bool(config.get_value("progress", "front_door_scare_played", at_night)))
	world_dressing.call("restore_cabin_light", bool(config.get_value("chores", "cabin_light_on", at_night)))
	if at_night:
		_restore_night_progress(config, camera)
	_restore_burial_progress()
	_restore_car_repair()
	_restore_escape_pickups()
	_update_phone_time_label()
	_refresh_phone_ui()
	_update_mission()

func _chore_progress() -> Dictionary:
	return {
		"cabin_light_on": bool(world_dressing.get("cabin_light_enabled")),
		"task_started": task_started,
		"logs_in_fireplace": logs_in_fireplace,
		"woodpile_logs": woodpile.get_node("WoodLogs").get_child_count(),
		"snow_scoops": snow_scoops_collected,
		"latrine_unlocked": latrine_latch_released,
		"latrine_open": latrine_door_open
	}

func _restore_chore_progress(config: ConfigFile, at_night: bool) -> void:
	task_started = bool(config.get_value("chores", "task_started", at_night))
	task_note_knock_played = bool(config.get_value("chores", "note_knock_played", task_started))
	television_knock_played = bool(config.get_value("chores", "tv_knock_played", false))
	logs_in_fireplace = clampi(int(config.get_value("chores", "logs_in_fireplace", REQUIRED_FIRE_LOGS if at_night else 0)), 0, REQUIRED_FIRE_LOGS)
	fire_is_lit = logs_in_fireplace >= REQUIRED_FIRE_LOGS
	for log_index in range(logs_in_fireplace):
		fireplace.get_node("FireLog_%d" % log_index).show()
	fire_glow.visible = fire_is_lit
	fire_glow.emitting = fire_is_lit
	fire_light.visible = fire_is_lit
	chimney_smoke.emitting = fire_is_lit
	if fire_is_lit:
		fire_sound.play()

	var logs := woodpile.get_node("WoodLogs")
	var log_count := clampi(int(config.get_value("chores", "woodpile_logs", 0 if at_night else logs.get_child_count())), 0, logs.get_child_count())
	for index in range(logs.get_child_count() - 1, log_count - 1, -1):
		var log_piece := logs.get_child(index)
		logs.remove_child(log_piece)
		log_piece.queue_free()

	snow_scoops_collected = clampi(int(config.get_value("chores", "snow_scoops", SNOW_SCOOPS_REQUIRED if at_night else 0)), 0, SNOW_SCOOPS_REQUIRED)
	shovel_quest_complete = snow_scoops_collected == SNOW_SCOOPS_REQUIRED
	latrine_latch_released = bool(config.get_value("chores", "latrine_unlocked", at_night))
	latrine_door_open = bool(config.get_value("chores", "latrine_open", at_night))
	world_dressing.call("restore_outhouse", snow_scoops_collected, latrine_latch_released, latrine_door_open)
	if shovel_quest_complete:
		outhouse_snow = null

func _restore_inventory(config: ConfigFile) -> void:
	var taken_items: Array[String] = []
	for item_id: String in config.get_value("progress", "inventory", PackedStringArray()):
		if item_id == "log":
			player.call("take_log")
		else:
			player.call("add_inventory_item", item_id)
		taken_items.append(item_id)
	var dropped_items: Array = config.get_value("progress", "dropped_items", [])
	check_loaded_drops = not dropped_items.is_empty()
	for item: Dictionary in dropped_items:
		taken_items.append(str(item["id"]))
	if "flashlight" in taken_items:
		_remove_ground_flashlights()
	if "shovel" in taken_items:
		_retire_item_pickups("shovel")
	if "tv_remote" in taken_items:
		_retire_item_pickups("tv_remote")
	if latrine_latch_released or "latrine_key" in taken_items:
		_retire_pickup(latrine_key)
		latrine_key = null
	if bool(player.get("flashlight_unlocked")):
		(player.get("flashlight") as SpotLight3D).visible = bool(config.get_value("progress", "flashlight_on", false))
		flashlight_ground_items_cleared = true
	player.call("select_inventory_slot", int(config.get_value("progress", "selected_slot", 0)))
	for item: Dictionary in dropped_items:
		var position: Vector3 = item["position"]
		var orientation: Vector3 = item["rotation"]
		if item["id"] == "log":
			player.call_deferred("spawn_dropped_log", position, orientation)
		else:
			world_dressing.call("drop_inventory_item", str(item["id"]), position, orientation.y)
	if story_stage in [StoryStage.FINISH_GRAVE, StoryStage.PLACE_CROSS] and cross_collected and CROSS_ITEM not in taken_items:
		# Older checkpoints stored the cross as a quest flag.
		if not bool(player.call("add_inventory_item", CROSS_ITEM)):
			world_dressing.call("drop_inventory_item", CROSS_ITEM, burial_site.cross_pickup.global_position - Vector3.UP * 1.32)
	# Saves made before the scarf was an item still resume with it available.
	if story_stage == StoryStage.RETURN_SCARF and SCARF_ITEM not in taken_items:
		if not bool(player.call("add_inventory_item", SCARF_ITEM)):
			var position := player.global_position
			position.y = float(world_dressing.call("get_drop_surface_height", position))
			world_dressing.call("drop_inventory_item", SCARF_ITEM, position)

func _restore_escape_pickups() -> void:
	var dropped_ids: Array[String] = []
	for item in get_tree().get_nodes_in_group("dropped_inventory_item"):
		dropped_ids.append(str(item.get_meta("inventory_item_id")))
	for pickup in get_tree().get_nodes_in_group("escape_item_pickup"):
		var item_id := str(pickup.get_meta("inventory_item_id"))
		if item_id in dropped_ids or bool(player.call("has_inventory_item", item_id)):
			_retire_pickup(pickup)

func _restore_night_progress(config: ConfigFile, camera: Camera3D) -> void:
	world_dressing.call("start_night_horror")
	world_dressing.call("create_night_footprints")
	if story_stage == StoryStage.REPLIED:
		world_dressing.call("set_sister_scarf_pickup_enabled", true)
	elif story_stage == StoryStage.RETURN_SCARF:
		world_dressing.call("hide_sister_scarf")
	elif story_stage >= StoryStage.WAIT_FOR_CRASH and not scarf_reclaimed:
		world_dressing.call("place_sister_scarf_by_stove", fireplace)
		if story_stage == StoryStage.WAIT_FOR_CRASH:
			(world_dressing.get("sister_scarf") as StaticBody3D).collision_layer = 0
	if story_stage >= StoryStage.INVESTIGATE_CRASH:
		world_dressing.call("show_car_crash", false)
	if story_stage == StoryStage.FACE_FIGURE or story_stage == StoryStage.RETURN_HOME:
		# Resume the chase from its marked checkpoint.
		story_stage = StoryStage.FACE_FIGURE
		player.global_position = CHASE_CHECKPOINT
		player.rotation.y = _chase_checkpoint_yaw()
		camera.rotation = Vector3.ZERO
		world_dressing.call("restore_front_door_for_story", true)
		world_dressing.call("spawn_night_figure", NIGHT_FIGURE_STORY_POINT)
	if story_stage >= StoryStage.WAIT_FOR_DAD:
		world_dressing.call("rearrange_cabin_props")
		background_music.volume_db = -34.0
		world_dressing.call("start_story_lamp_flicker")
		if story_stage < StoryStage.WAIT_FOR_CRASH:
			radio_is_playing = true
			world_dressing.call("play_story_radio_laughter")
		if story_stage == StoryStage.WAIT_FOR_DAD and not dad_second_message_received:
			_notify_dad_after_return()
		elif story_stage == StoryStage.WAIT_FOR_REPLY and not dad_reply_received:
			dad_reply_timer.start(maxf(0.1, float(config.get_value("story", "dad_reply_seconds", DAD_REPLY_DELAY_SECONDS))))
		elif story_stage == StoryStage.WAIT_FOR_CRASH:
			_start_car_crash()
		elif story_stage == StoryStage.WAIT_FOR_CRASH_MESSAGE and emergency_call_failed:
			_send_crash_message()
		elif story_stage == StoryStage.CRASH_MESSAGE and crash_reply_choice >= 0:
			_send_sister_message()

func _save_inventory_checkpoint() -> void:
	if story_stage != StoryStage.FACE_FIGURE and story_stage != StoryStage.RETURN_HOME:
		_save_checkpoint()

func _dropped_items_for_save() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var dropped := get_tree().get_nodes_in_group("dropped_inventory_item")
	dropped.append_array(get_tree().get_nodes_in_group("dropped_log"))
	for node in dropped:
		var item := node as Node3D
		if item.is_queued_for_deletion():
			continue
		items.append({
			"id": str(item.get_meta("inventory_item_id", "log")),
			"position": item.global_position,
			"rotation": item.global_rotation
		})
	return items

func _save_checkpoint(label: String = "") -> void:
	if bool(player.get("is_dead_from_cold")):
		return
	var config := ConfigFile.new()
	var camera := player.get_node("Camera3D") as Camera3D
	var in_chase := story_stage == StoryStage.FACE_FIGURE or story_stage == StoryStage.RETURN_HOME
	config.set_value("progress", "story_stage", StoryStage.FACE_FIGURE if in_chase else story_stage)
	config.set_value("progress", "inventory", PackedStringArray(player.get("inventory_items")))
	config.set_value("progress", "dropped_items", _dropped_items_for_save())
	config.set_value("progress", "selected_slot", player.get("selected_inventory_slot"))
	config.set_value("progress", "player_position", CHASE_CHECKPOINT if in_chase else player.global_position)
	config.set_value("progress", "player_rotation", Vector3(0.0, _chase_checkpoint_yaw(), 0.0) if in_chase else player.rotation)
	config.set_value("progress", "camera_rotation", Vector3.ZERO if in_chase else camera.rotation)
	config.set_value("progress", "front_door_open", world_dressing.call("is_front_door_open"))
	config.set_value("progress", "front_door_scare_played", world_dressing.get("front_door_jumpscare_played"))
	config.set_value("progress", "flashlight_on", (player.get("flashlight") as SpotLight3D).visible)
	config.set_value("progress", "phone_minutes", phone_clock_minutes)
	config.set_value("progress", "phone_seconds", phone_clock_elapsed)
	var chores := _chore_progress()
	for key: String in chores:
		config.set_value("chores", key, chores[key])
	config.set_value("chores", "note_knock_played", task_note_knock_played)
	config.set_value("chores", "tv_knock_played", television_knock_played)
	config.set_value("story", "dad_message_received", dad_message_received)
	config.set_value("story", "dad_message_read", dad_message_read)
	config.set_value("story", "dad_second_message_received", dad_second_message_received)
	config.set_value("story", "dad_reply_received", dad_reply_received)
	config.set_value("story", "dad_reply_read", dad_reply_read)
	config.set_value("story", "dad_reply_choice", dad_reply_choice)
	config.set_value("story", "dad_reply_seconds", dad_reply_timer.time_left)
	config.set_value("story", "crash_reply_choice", crash_reply_choice)
	config.set_value("story", "emergency_call_failed", emergency_call_failed)
	config.set_value("story", "burial_scoops", burial_scoops)
	config.set_value("story", "scarf_reclaimed", scarf_reclaimed)
	config.set_value("story", "cross_collected", cross_collected)
	config.set_value("story", "father_in_grave", father_in_grave)
	config.set_value("story", "grave_escape_clicks", grave_escape_clicks)
	config.set_value("story", "ice_broken", ice_broken)
	config.set_value("story", "repair_intro_seen", repair_intro_seen)
	config.set_value("story", "bucket_filled", bucket_filled)
	config.set_value("story", "water_pours", water_pours)
	config.set_value("story", "pull_progress", pull_progress)
	config.set_value("progress", "scarf_worn", player.get("scarf_worn"))
	config.set_value("story", "snowman_dialogue_shown", snowman_dialogue_shown)
	config.set_value("story", "dad_message_notice_dismissed", dad_message_notice_dismissed)
	config.set_value("story", "dad_reply_notice_dismissed", dad_reply_notice_dismissed)
	var description := _checkpoint_label() if label.is_empty() else label
	_show_saved_toast(SAVE_SLOTS.save_slot(get_tree(), config, description) == OK)

func _checkpoint_label() -> String:
	match story_stage:
		StoryStage.CHORES:
			if latrine_latch_released:
				return "Latrine unlocked"
			if shovel_quest_complete:
				return "Snow cleared"
			if fire_is_lit:
				return "Stove lit"
			return "Cabin chores"
		StoryStage.FOLLOW_TRACKS, StoryStage.LOOK_BACK:
			return "Footprints in the snow"
		StoryStage.FACE_FIGURE, StoryStage.RETURN_HOME:
			return "The figure on the path"
		StoryStage.WAIT_FOR_DAD:
			return "Back at the cabin"
		StoryStage.WAIT_FOR_REPLY:
			return "Waiting for Dad"
		StoryStage.REPLIED:
			return "Dad's reply"
		StoryStage.RETURN_SCARF:
			return "Scarf found"
		StoryStage.WAIT_FOR_CRASH:
			return "Scarf by the stove"
		StoryStage.INVESTIGATE_CRASH, StoryStage.WAIT_FOR_CRASH_MESSAGE:
			return "The crash"
		StoryStage.CRASH_MESSAGE:
			return "Message from Dad's phone"
		StoryStage.SISTER_MESSAGE:
			return "The second message"
		StoryStage.UNCOVER_FATHER, StoryStage.FOUND_FATHER:
			return "Dad by the wreck"
		StoryStage.DRAG_FATHER:
			return "Back to the cabin"
		StoryStage.DIG_GRAVE:
			return "Digging the grave"
		StoryStage.PART_ONE_END:
			return "Back to the stove"
		StoryStage.FINISH_GRAVE, StoryStage.PLACE_CROSS:
			return "Finish Dad's grave"
		StoryStage.FATHER_BURIED:
			return "Dad's grave"
		StoryStage.BURIED_ALIVE:
			return "Under the snow"
		StoryStage.COOL_CAR, StoryStage.PULL_CAR:
			return "Repairing the car"
		StoryStage.RETURN_TO_CABIN:
			return "Car ready"
		StoryStage.LAST_SLEEP, StoryStage.LAST_SLEEP_STARTED:
			return "Waiting for morning"
		StoryStage.ESCAPED:
			return "Escaped"
		StoryStage.ESCAPE_FIRE, StoryStage.CAR_STARTED:
			return "Cabin fire"
	return "Checkpoint"

func dismiss_checkpoint_notices() -> void:
	dad_message_notice_dismissed = dad_message_received
	dad_reply_notice_dismissed = dad_reply_received
	dialogue_type_timer.stop()
	dialogue_time_left = 0.0
	dialogue_label.hide()
	_refresh_phone_ui()
	get_tree().set_meta(&"night_mission_skip_notices", SAVE_SLOTS.active_slot(get_tree()))

func _horizontal_distance(first: Vector3, second: Vector3) -> float:
	return Vector2(first.x - second.x, first.z - second.z).length()

func _chase_checkpoint_yaw() -> float:
	var toward_figure := NIGHT_FIGURE_STORY_POINT - CHASE_CHECKPOINT
	return atan2(-toward_figure.x, -toward_figure.z)

func _update_night_story() -> void:
	if story_stage == StoryStage.CHORES or sleep_sequence_running or woodpile_turn_running or night_attack_running or chase_knocking or bool(player.get("is_dead_from_cold")):
		return
	if story_stage == StoryStage.FATHER_BURIED and bool(world_dressing.call("is_inside_cabin", player.global_position)):
		story_stage = StoryStage.COOL_CAR
		repair_intro_seen = false
		_show_repair_intro()
		_save_checkpoint()
	elif story_stage == StoryStage.ESCAPE_FIRE:
		escape_finale.update_chase()
	elif story_stage == StoryStage.RETURN_TO_CABIN and bool(world_dressing.call("is_inside_cabin", player.global_position)):
		story_stage = StoryStage.LAST_SLEEP
		dad_reply_read = is_phone_open()
		dad_reply_notice_dismissed = false
		dad_message_sound_player.play()
		_refresh_phone_ui()
		_save_checkpoint()
	if story_stage == StoryStage.FOLLOW_TRACKS:
		if _horizontal_distance(player.global_position, FIREWOOD_STORY_POINT) < 1.35:
			story_stage = StoryStage.LOOK_BACK
			_save_checkpoint()
			_turn_at_woodpile()
	elif story_stage == StoryStage.LOOK_BACK:
		_turn_at_woodpile()
	elif story_stage == StoryStage.FACE_FIGURE or story_stage == StoryStage.RETURN_HOME:
		if _is_safe_inside():
			_finish_chase_at_door()
			return
		var pursuer = world_dressing.get("night_figure")
		if story_stage == StoryStage.FACE_FIGURE and is_instance_valid(pursuer) and pursuer.chasing:
			story_stage = StoryStage.RETURN_HOME
			_update_mission()
	elif story_stage == StoryStage.INVESTIGATE_CRASH and bool(world_dressing.call("is_near_car_crash", player.global_position)):
		story_stage = StoryStage.WAIT_FOR_CRASH_MESSAGE
		_refresh_phone_ui()
		_update_mission()
		_save_checkpoint()

func _turn_at_woodpile() -> void:
	woodpile_turn_running = true
	player.set("story_controls_locked", true)
	player.velocity = Vector3.ZERO
	(player.get_node("FootstepAudio") as AudioStreamPlayer3D).stop()
	close_phone()
	_update_mission()
	var camera := player.get_node("Camera3D") as Camera3D
	var direction := NIGHT_FIGURE_STORY_POINT + Vector3.UP * 1.25 - camera.global_position
	var yaw := atan2(-direction.x, -direction.z)
	var pitch := atan2(direction.y, Vector2(direction.x, direction.z).length())
	var turn := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	turn.tween_property(player, "rotation:y", lerp_angle(player.rotation.y, yaw, 1.0), 0.85)
	turn.tween_property(camera, "rotation:x", pitch, 0.85)
	await turn.finished
	world_dressing.call("spawn_night_figure", NIGHT_FIGURE_STORY_POINT)
	_show_dialogue("Someone's on the path... Is that my sister?")
	await get_tree().create_timer(2.5, false).timeout
	story_stage = StoryStage.FACE_FIGURE
	player.set("story_controls_locked", false)
	woodpile_turn_running = false
	_save_checkpoint()
	_update_mission()

func _is_safe_inside() -> bool:
	return bool(world_dressing.call("is_inside_cabin", player.global_position)) and bool(world_dressing.call("can_end_night_chase"))

func _finish_chase_at_door() -> void:
	chase_knocking = true
	story_stage = StoryStage.WAIT_FOR_DAD
	world_dressing.call("finish_night_chase")
	world_dressing.call("rearrange_cabin_props")
	phone_message_timer.stop()
	_save_checkpoint()
	_update_mission()
	await get_tree().create_timer(0.8, false).timeout
	world_dressing.call("play_door_knock", true)
	await get_tree().create_timer(3.2, false).timeout
	chase_knocking = false
	_start_story_radio()

func play_sister_catch(pursuer: Node3D, camera: Camera3D) -> void:
	var target: Vector3 = pursuer.face_position()
	var to_face := (target - camera.global_position).normalized()
	var yaw := atan2(-to_face.x, -to_face.z)
	var turn := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	turn.tween_property(player, "rotation:y", lerp_angle(player.rotation.y, yaw, 1.0), 0.16)
	turn.tween_property(camera, "rotation:x", asin(to_face.y), 0.16)
	await turn.finished

	sleep_blackout.color.a = 0.0
	var attack_sound := AudioStreamPlayer.new()
	attack_sound.name = "NightAttackSound"
	attack_sound.stream = NIGHT_ATTACK_SOUND
	attack_sound.bus = "Effects"
	attack_sound.volume_db = -4.0
	add_child(attack_sound)
	attack_sound.finished.connect(attack_sound.queue_free)
	attack_sound.play()
	await pursuer.play_jumpscare(sleep_blackout)

func _play_night_attack() -> void:
	if story_stage == StoryStage.ESCAPE_FIRE:
		escape_finale.caught(false, world_dressing.get("night_figure"))
		return
	if _is_safe_inside():
		_finish_chase_at_door()
		return
	night_attack_running = true
	player.set("story_controls_locked", true)
	player.velocity = Vector3.ZERO
	(player.get_node("FootstepAudio") as AudioStreamPlayer3D).stop()
	close_phone()
	var camera := player.get_node("Camera3D") as Camera3D
	await play_sister_catch(world_dressing.get("night_figure"), camera)

	sleep_blackout.color.a = 0.0
	sleep_blackout.show()
	var ground_height := float(world_dressing.call("get_drop_surface_height", player.global_position))
	var fall_height := ground_height + 0.21 - player.global_position.y
	var fall := create_tween().set_parallel()
	fall.tween_property(camera, "position", Vector3(0.16, fall_height, 0.0), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(camera, "rotation", Vector3(-0.2, 0.0, 1.12), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(sleep_blackout, "color:a", 1.0, 0.22).set_delay(0.32)
	await fall.finished
	night_death_label.modulate.a = 0.0
	night_death_label.show()
	var death_screen := create_tween()
	death_screen.tween_property(night_death_label, "modulate:a", 1.0, 0.22)
	await death_screen.finished
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	night_continue_button.show()
	night_continue_button.grab_focus()
	await night_continue_button.pressed
	dismiss_checkpoint_notices()
	night_continue_button.hide()
	night_death_label.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	world_dressing.call("finish_night_chase")
	world_dressing.call("restore_front_door_for_story", true)
	story_stage = StoryStage.FOLLOW_TRACKS
	player.global_position = BEDSIDE_POSITION
	player.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	player.call("recover_after_night_attack")
	camera.position = Vector3(0.0, 0.2, 0.0)
	camera.rotation = Vector3(0.05, 0.0, -0.19)

	var wake := create_tween().set_parallel()
	wake.tween_property(sleep_blackout, "color:a", 0.0, 0.8)
	wake.tween_property(camera, "position:y", 0.65, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	wake.tween_property(camera, "rotation", Vector3.ZERO, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await wake.finished
	sleep_blackout.hide()
	_save_checkpoint()
	night_attack_running = false
	player.set("story_controls_locked", false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_mission()

func _start_story_radio() -> void:
	story_stage = StoryStage.WAIT_FOR_DAD
	radio_is_playing = true
	background_music.volume_db = -34.0
	world_dressing.call("start_story_lamp_flicker")
	world_dressing.call("play_story_radio_laughter")
	phone_message_timer.stop()
	_notify_dad_after_return()
	_save_checkpoint()
	_update_mission()

func _notify_dad_after_return() -> void:
	await get_tree().create_timer(STORY_RETURN_NOTIFICATION_DELAY_SECONDS).timeout
	if story_stage != StoryStage.WAIT_FOR_DAD or dad_second_message_received:
		return
	var fireplace_node := get_tree().get_first_node_in_group("fireplace") as Node3D
	while fireplace_node and story_stage == StoryStage.WAIT_FOR_DAD and not dad_second_message_received and player.global_position.distance_to(fireplace_node.global_position) > 4.0:
		await get_tree().create_timer(0.25).timeout
	if story_stage != StoryStage.WAIT_FOR_DAD or dad_second_message_received:
		return
	if not dad_message_received:
		_receive_dad_message()
		if not dad_message_received:
			return
		await get_tree().create_timer(1.5).timeout
		if story_stage != StoryStage.WAIT_FOR_DAD or dad_second_message_received:
			return
	dad_second_message_received = true
	dad_message_read = false
	dad_message_notice_dismissed = false
	if is_instance_valid(dad_message_sound_player):
		dad_message_sound_player.stop()
		dad_message_sound_player.play()
	_refresh_phone_ui()
	_show_dialogue("Your phone buzzes. Dad sent another message.")
	_save_checkpoint()
	_update_mission()

func _collect_scarf() -> void:
	if not bool(player.call("add_inventory_item", SCARF_ITEM)):
		return
	story_stage = StoryStage.RETURN_SCARF
	world_dressing.call("hide_sister_scarf")
	dad_reply_read = is_phone_open()
	dad_reply_notice_dismissed = false
	dad_message_sound_player.play()
	_refresh_phone_ui()
	_show_dialogue("Her red scarf. It could help me stay warm outside.")
	_save_checkpoint()
	_update_mission()

func _toggle_worn_scarf() -> void:
	if not _is_scarf_selected():
		return
	var worn := not bool(player.get("scarf_worn"))
	player.call("set_scarf_worn", worn)
	_show_dialogue("The scarf will help me stay warm longer outside." if worn else "I took off the scarf.")
	_save_checkpoint()
	get_viewport().set_input_as_handled()

func _is_scarf_selected() -> bool:
	var items: Array = player.get("inventory_items")
	var slot := int(player.get("selected_inventory_slot"))
	return slot < items.size() and items[slot] == SCARF_ITEM

func _bring_scarf_to_stove() -> void:
	if not bool(player.call("remove_inventory_item", SCARF_ITEM)):
		return
	story_stage = StoryStage.WAIT_FOR_CRASH
	world_dressing.call("place_sister_scarf_by_stove", fireplace)
	(world_dressing.get("sister_scarf") as StaticBody3D).collision_layer = 0
	radio_sequence_id += 1
	radio_is_playing = false
	radio_song.stop()
	radio_static.stop()
	_show_dialogue("The radio goes quiet.")
	_save_checkpoint()
	_update_mission()
	_start_car_crash()

func _start_car_crash() -> void:
	await get_tree().create_timer(5.0, false).timeout
	if story_stage != StoryStage.WAIT_FOR_CRASH:
		return
	world_dressing.call("show_car_crash", true)
	await get_tree().create_timer(2.8, false).timeout
	_show_dialogue("What was that sound?")
	await get_tree().create_timer(2.25, false).timeout
	story_stage = StoryStage.INVESTIGATE_CRASH
	(world_dressing.get("sister_scarf") as StaticBody3D).collision_layer = 2
	_save_checkpoint()
	_update_mission()

func _send_crash_message() -> void:
	await get_tree().create_timer(6.0, false).timeout
	if story_stage != StoryStage.WAIT_FOR_CRASH_MESSAGE:
		return
	story_stage = StoryStage.CRASH_MESSAGE
	dad_reply_read = is_phone_open()
	dad_reply_notice_dismissed = false
	dad_message_sound_player.play()
	_refresh_phone_ui()
	_save_checkpoint()
	_update_mission()

func _send_sister_message() -> void:
	await get_tree().create_timer(5.0, false).timeout
	if story_stage != StoryStage.CRASH_MESSAGE or crash_reply_choice < 0:
		return
	story_stage = StoryStage.SISTER_MESSAGE
	dad_reply_read = is_phone_open()
	dad_reply_notice_dismissed = false
	dad_message_sound_player.play()
	_refresh_phone_ui()
	_save_checkpoint()
	_update_mission()
	_send_father_location()

func _send_father_location() -> void:
	await get_tree().create_timer(4.0, false).timeout
	if story_stage != StoryStage.SISTER_MESSAGE:
		return
	story_stage = StoryStage.UNCOVER_FATHER
	dad_reply_read = is_phone_open()
	dad_reply_notice_dismissed = false
	dad_message_sound_player.play()
	burial_site.show_buried(0)
	_refresh_phone_ui()
	_update_mission()
	_save_checkpoint()

func _restore_burial_progress() -> void:
	if cross_collected:
		_hide_cabin_cross()
	match story_stage:
		StoryStage.SISTER_MESSAGE:
			_send_father_location()
		StoryStage.UNCOVER_FATHER:
			burial_site.show_buried(burial_scoops)
		StoryStage.FOUND_FATHER:
			burial_site.show_uncovered()
		StoryStage.DRAG_FATHER:
			_begin_dragging_father()
		StoryStage.DIG_GRAVE:
			burial_site.show_grave(burial_scoops)
		StoryStage.PART_ONE_END:
			burial_site.show_grave(BURIAL_SITE.SCOOPS)
			burial_site.fill_grave()
			_start_grave_recovery()
		StoryStage.FINISH_GRAVE:
			burial_site.show_grave(BURIAL_SITE.SCOOPS)
			burial_site.show_cross_pickup(not cross_collected)
			if father_in_grave:
				_cover_father()
		StoryStage.PLACE_CROSS:
			burial_site.show_grave(BURIAL_SITE.SCOOPS)
			burial_site.finish_burial()
			burial_site.grave_cross.hide()
			burial_site.show_cross_pickup(not cross_collected)
			burial_site.grave.collision_layer = 2
			burial_site.grave.get_node("Marker").show()
		StoryStage.BURIED_ALIVE:
			_show_buried_escape()
		StoryStage.FATHER_BURIED, StoryStage.COOL_CAR, StoryStage.PULL_CAR, StoryStage.RETURN_TO_CABIN, StoryStage.LAST_SLEEP, StoryStage.LAST_SLEEP_STARTED, StoryStage.ESCAPE_FIRE, StoryStage.CAR_STARTED, StoryStage.ESCAPED:
			burial_site.show_grave(BURIAL_SITE.SCOOPS)
			burial_site.finish_burial()

func _interact_with_burial_site(target: Node) -> void:
	if target == burial_site.cross_pickup and story_stage in [StoryStage.FINISH_GRAVE, StoryStage.PLACE_CROSS]:
		if bool(player.call("add_inventory_item", CROSS_ITEM)):
			cross_collected = true
			burial_site.show_cross_pickup(false)
			_hide_cabin_cross()
		return
	match story_stage:
		StoryStage.FINISH_GRAVE:
			if target == burial_site.grave and not father_in_grave:
				father_in_grave = true
				burial_site.lay_father_in_grave()
			elif target == burial_site.grave and bool(player.get("has_shovel")) and bool(player.get("is_crouching")) and snow_scoop_cooldown_left <= 0.0:
				snow_scoop_cooldown_left = 0.75
				burial_scoops += 1
				burial_site.play_shovel(burial_site.grave.global_position, true)
				_cover_father()
				if burial_scoops == BURIAL_SITE.SCOOPS:
					story_stage = StoryStage.PLACE_CROSS
					_restore_burial_progress()
			else:
				return
		StoryStage.PLACE_CROSS:
			if not bool(player.call("remove_inventory_item", CROSS_ITEM)):
				_show_dialogue("I need the cross from inside the cabin.")
				return
			story_stage = StoryStage.FATHER_BURIED
			burial_site.finish_burial()
			_show_dialogue("Rest easy, Dad.")
		StoryStage.UNCOVER_FATHER, StoryStage.DIG_GRAVE:
			if not bool(player.get("has_shovel")) or snow_scoop_cooldown_left > 0.0:
				return
			snow_scoop_cooldown_left = 0.75
			burial_scoops += 1
			if story_stage == StoryStage.UNCOVER_FATHER:
				player.call("animate_shovel_scoop")
				burial_site.scoop_snow(burial_scoops, player.global_position)
				if burial_scoops == BURIAL_SITE.SCOOPS - 1:
					_show_dialogue("Dad... I can't leave you here. I'll take you back to the cabin and dig you a grave.")
				if burial_scoops == BURIAL_SITE.SCOOPS:
					story_stage = StoryStage.FOUND_FATHER
			else:
				burial_site.play_shovel((target as Node3D).global_position)
				burial_site.show_grave(burial_scoops)
				if burial_scoops == BURIAL_SITE.SCOOPS:
					_play_burial_ending()
					return
		StoryStage.FOUND_FATHER:
			story_stage = StoryStage.DRAG_FATHER
			_begin_dragging_father()
		StoryStage.DRAG_FATHER:
			story_stage = StoryStage.DIG_GRAVE
			burial_scoops = 0
			player.set("dragging_father", false)
			burial_site.show_grave(0)
		_:
			return
	_save_checkpoint()
	_update_mission()

func _hide_cabin_cross() -> void:
	for plank in ["WallCrossVertical", "WallCrossHorizontal"]:
		var mesh := world_dressing.find_child(plank, true, false) as Node3D
		if mesh:
			mesh.hide()

func _cover_father() -> void:
	burial_site.lay_father_in_grave()
	burial_site.disturbed_snow.position.y = -1.08 + burial_scoops * 0.34

func _begin_dragging_father() -> void:
	player.set("dragging_father", true)
	burial_site.start_dragging()
	burial_site.follow_player(player)

func _play_burial_ending() -> void:
	burial_ending = true
	player.set("story_controls_locked", true)
	player.velocity = Vector3.ZERO
	close_phone()
	(player.get_node("FootstepAudio") as AudioStreamPlayer3D).stop()
	var camera := player.get_node("Camera3D") as Camera3D
	var toward_grave := burial_site.grave.global_position - player.global_position
	var behind := -Vector3(toward_grave.x, 0.0, toward_grave.z).normalized()
	var apparition := player.global_position + behind * 2.25
	apparition.y = 0.0
	world_dressing.call("spawn_night_figure", apparition)
	var look_back := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var yaw := atan2(-behind.x, -behind.z)
	look_back.tween_property(player, "rotation:y", lerp_angle(player.rotation.y, yaw, 1.0), 1.25)
	look_back.tween_property(camera, "rotation:x", 0.0, 1.25)
	await look_back.finished
	await get_tree().create_timer(0.55, false).timeout
	var figure = world_dressing.get("night_figure")
	figure.animations.play(&"attack", 0.08, 1.8)
	var lunge := create_tween()
	var stop_at := player.global_position + behind * 1.03
	stop_at.y = 0.0
	lunge.tween_property(figure, "global_position", stop_at, 0.41).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await lunge.finished
	await play_sister_catch(figure, camera)
	sleep_blackout.show()
	escape_finale.play_at(KNOCKOUT_SOUND, camera.global_position, -3.0)
	var fall := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(player, "global_position", burial_site.grave.global_position - Vector3.UP * 0.45, 0.72)
	fall.tween_property(camera, "rotation", Vector3(-0.15, 0.0, -0.5), 0.72)
	fall.tween_property(sleep_blackout, "color:a", 1.0, 0.12)
	await fall.finished
	world_dressing.call("finish_night_chase")
	for scoop in range(3):
		burial_site.play_shovel(burial_site.grave.global_position)
		await get_tree().create_timer(0.72, false).timeout
	await get_tree().create_timer(2.0, false).timeout
	story_stage = StoryStage.BURIED_ALIVE
	burial_ending = false
	_show_buried_escape()
	_save_checkpoint()

func _start_grave_recovery() -> void:
	burial_ending = false
	if player.global_position.y < 0.75:
		player.global_position = burial_site.grave.global_position + Vector3.UP * 0.95
	player.set("story_controls_locked", false)
	player.set("crawling_from_grave", true)
	player.set("cold_exposure_time", 27.0)
	player.set("cold_cough_time_left", 0.2)
	_start_recovery_breath()
	_refresh_phone_ui()
	_update_mission()

func _start_recovery_breath() -> void:
	if is_instance_valid(recovery_breath):
		return
	recovery_breath = AudioStreamPlayer.new()
	var breathing := GRAVE_BREATH.duplicate() as AudioStreamWAV
	breathing.loop_mode = AudioStreamWAV.LOOP_FORWARD
	breathing.loop_end = int(breathing.get_length() * breathing.mix_rate) - 1
	recovery_breath.stream = breathing
	recovery_breath.bus = "Effects"
	recovery_breath.volume_db = 4.0
	add_child(recovery_breath)
	recovery_breath.play()

func _show_buried_escape() -> void:
	burial_site.show_trapped_in_grave()
	player.set("story_controls_locked", true)
	player.global_position = burial_site.grave.global_position - Vector3.UP * 0.48
	var camera := player.get_node("Camera3D") as Camera3D
	camera.position.y = 0.22
	camera.rotation = Vector3(0.75, 0.0, -0.14)
	sleep_blackout.show()
	_start_recovery_breath()
	_update_grave_escape_hint()

func _update_grave_escape_hint() -> void:
	sleep_blackout.color.a = lerpf(1.0, 0.32, float(grave_escape_clicks) / ESCAPE_CLICKS)
	grave_escape_hint.text = "Right-click repeatedly to dig yourself out (%d/%d)" % [grave_escape_clicks, ESCAPE_CLICKS]
	grave_escape_hint.show()

func _claw_through_snow() -> void:
	grave_escape_clicks += 1
	burial_site.play_shovel(burial_site.grave.global_position, true)
	if grave_escape_clicks < ESCAPE_CLICKS:
		burial_site.grave_fill.scale.y = 1.0 - grave_escape_clicks * 0.14
		_update_grave_escape_hint()
		return
	grave_escape_hint.hide()
	burial_ending = true
	burial_site.grave_fill.hide()
	var camera := player.get_node("Camera3D") as Camera3D
	var climb := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	climb.tween_property(player, "global_position", burial_site.grave.global_position + Vector3(0.0, 0.92, 1.28), 1.25)
	climb.tween_property(camera, "rotation", Vector3.ZERO, 1.25)
	climb.tween_property(sleep_blackout, "color:a", 0.0, 1.25)
	await climb.finished
	burial_site.fill_grave()
	story_stage = StoryStage.PART_ONE_END
	_start_grave_recovery()
	_show_dialogue("I need to get warm. Now.")
	_save_checkpoint()

func _finish_warming_up() -> void:
	recovery_breath.stop()
	recovery_breath.queue_free()
	player.set("crawling_from_grave", false)
	story_stage = StoryStage.FINISH_GRAVE
	burial_scoops = 0
	father_in_grave = false
	_restore_burial_progress()
	_show_dialogue("I'll take the cross from the wall and finish Dad's grave quietly. She can't see me out there.")
	_save_checkpoint()

func _pond_prompt() -> String:
	if repair_intro_waiting:
		return ""
	if not ice_broken:
		return "Interact - Break the ice with the shovel" if bool(player.get("has_shovel")) else "You need the shovel to break the ice."
	if not bool(player.call("has_inventory_item", "bucket")):
		return "You need the bucket."
	return "The bucket is full." if bucket_filled else "Interact - Fill the bucket"

func _interact_with_car_repair(target: Node) -> void:
	if moving_car:
		return
	if story_stage == StoryStage.PULL_CAR and target.is_in_group("car_pull_handle"):
		pull_clock = 0.0
		pull_last_crossing = -1
		pull_cursor = 0.0
		pull_bar.update_bar(0.0, pull_progress)
		pull_screen.show()
		return
	if story_stage != StoryStage.COOL_CAR or repair_intro_waiting:
		return
	if target.is_in_group("repair_pond"):
		if not ice_broken and bool(player.get("has_shovel")):
			ice_broken = true
			world_dressing.call("show_pond_opening")
			burial_site.play_shovel(player.global_position)
			_show_dialogue("There's water under the ice.")
		elif ice_broken and not bucket_filled and bool(player.call("has_inventory_item", "bucket")):
			bucket_filled = true
			var opening := world_dressing.get("pond_opening") as Node3D
			escape_finale.play_at(WATER_PICKUP, opening.to_global(Vector3(-1.45, 0.08, -1.9)))
		else:
			return
	elif target.is_in_group("crash_engine") and bucket_filled and bool(player.call("has_inventory_item", "bucket")):
		bucket_filled = false
		water_pours += 1
		escape_finale.play_at(SPLASH, (world_dressing.get("car_crash") as Node3D).to_global(Vector3(0, 0.94, 1.36)))
		world_dressing.call("set_car_cooling", water_pours)
		if water_pours == 2:
			story_stage = StoryStage.PULL_CAR
			world_dressing.call("enable_car_pull")
			_show_dialogue("The smoke's gone. I need to pull it back onto the road.")
		else:
			_show_dialogue("It's cooling down. One more bucket should do it.")
	else:
		return
	_save_checkpoint()
	_update_mission()

func _show_repair_intro() -> void:
	repair_intro_waiting = true
	_show_dialogue(REPAIR_THOUGHT)
	while dialogue_label.text == REPAIR_THOUGHT and not dialogue_type_timer.is_stopped():
		await dialogue_type_timer.timeout
		await get_tree().process_frame
	await get_tree().create_timer(2.0, false).timeout
	repair_intro_waiting = false
	repair_intro_seen = true
	_update_mission()
	_save_checkpoint()

func _update_pull_panel(delta: float) -> void:
	if not pull_screen or not pull_screen.visible:
		return
	if is_phone_open() or not _is_close_to_car_handle():
		pull_screen.hide()
		pull_streak = 0
		return
	pull_clock += delta * (0.68 + pull_progress * 0.88)
	pull_cursor = pingpong(pull_clock, 1.0)
	pull_shown_at = Time.get_ticks_msec()
	pull_bar.update_bar(pull_cursor, pull_progress)

func _is_close_to_car_handle() -> bool:
	var rear := world_dressing.get("car_pull_handle") as Node3D
	return is_instance_valid(rear) and _horizontal_distance(player.global_position, rear.global_position) <= CAR_INTERACTION_DISTANCE + 0.25

func _pull_car() -> void:
	if moving_car:
		return
	var crossing := floori(pull_clock)
	if crossing == pull_last_crossing:
		return
	var speed := 0.68 + pull_progress * 0.88
	var elapsed := clampf(float(Time.get_ticks_msec() - pull_shown_at) * 0.001, 0.0, 0.035)
	var estimated := pingpong(pull_clock + speed * elapsed, 1.0)
	var closest := clampf(0.5, minf(pull_cursor, estimated), maxf(pull_cursor, estimated))
	if absf(closest - 0.5) > PULL_PANEL.GREEN_HALF_WIDTH + 0.036:
		pull_streak = 0
		pull_bar.update_bar(pull_cursor, pull_progress, -1)
		return
	pull_last_crossing = crossing
	pull_streak += 1
	pull_progress = minf(1.0, pull_progress + 0.12 + minf(pull_streak - 1, 4) * 0.035)
	pull_bar.update_bar(pull_cursor, pull_progress, 1)
	moving_car = true
	var car := world_dressing.get("car_crash") as Node3D
	if is_instance_valid(pull_audio):
		pull_audio.stop()
		pull_audio.queue_free()
	pull_audio = escape_finale.play_at(CAR_PULL_SOUND, car.global_position, -4.0)
	var movement := world_dressing.call("set_car_pull_progress", pull_progress, true) as Tween
	await movement.finished
	if is_instance_valid(pull_audio):
		pull_audio.stop()
		pull_audio.queue_free()
	moving_car = false
	if pull_progress < 1.0:
		_save_checkpoint()
		return
	pull_screen.hide()
	world_dressing.call("finish_car_pull")
	story_stage = StoryStage.RETURN_TO_CABIN
	_show_dialogue("The car's ready, but I'm afraid to drive in the dark. I'll wait inside and leave in the morning.")
	_save_checkpoint()
	_update_mission()

func _restore_car_repair() -> void:
	if ice_broken:
		world_dressing.call("show_pond_opening")
	if water_pours > 0:
		world_dressing.call("set_car_cooling", water_pours)
	if story_stage == StoryStage.PULL_CAR:
		world_dressing.call("set_car_pull_progress", pull_progress, false)
		world_dressing.call("enable_car_pull")
	elif story_stage >= StoryStage.RETURN_TO_CABIN:
		world_dressing.call("finish_car_pull")
	match story_stage:
		StoryStage.COOL_CAR:
			if not repair_intro_seen:
				_show_repair_intro()
		StoryStage.LAST_SLEEP_STARTED:
			escape_finale.wake_in_fire.call_deferred()
		StoryStage.ESCAPE_FIRE:
			escape_finale.restore_fire()
		StoryStage.CAR_STARTED:
			escape_finale.resume_drive.call_deferred()
		StoryStage.ESCAPED:
			escape_finale.show_end.call_deferred()

func _start_last_sleep() -> void:
	if sleep_sequence_running or not dad_reply_read:
		return
	sleep_sequence_running = true
	player.set("story_controls_locked", true)
	player.velocity = Vector3.ZERO
	sleep_blackout.show()
	var fade := create_tween()
	fade.tween_property(sleep_blackout, "color:a", 1.0, 1.75)
	await fade.finished
	player.global_position = BEDSIDE_POSITION
	story_stage = StoryStage.LAST_SLEEP_STARTED
	_save_checkpoint()
	escape_finale.wake_in_fire()

func _update_mission() -> void:
	if not mission_label:
		return
	mission_label.hide()
	if not is_phone_open():
		return
	if story_stage != StoryStage.CHORES:
		match story_stage:
			StoryStage.FOLLOW_TRACKS:
				mission_label.text = "Look around outside and follow the tracks in the snow."
			StoryStage.LOOK_BACK:
				mission_label.hide()
				return
			StoryStage.FACE_FIGURE, StoryStage.RETURN_HOME:
				mission_label.text = "Run inside and close the door."
			StoryStage.WAIT_FOR_DAD:
				if not dad_second_message_received:
					mission_label.hide()
					return
				mission_label.text = "Check your phone and reply to Dad."
			StoryStage.WAIT_FOR_REPLY:
				mission_label.text = "You sent your reply. Wait for Dad to respond."
			StoryStage.REPLIED:
				mission_label.text = "Find the scarf in the tall pine at the far left of the clearing."
			StoryStage.RETURN_SCARF:
				mission_label.text = "Bring your sister's scarf back to the stove."
			StoryStage.WAIT_FOR_CRASH:
				mission_label.hide()
				return
			StoryStage.INVESTIGATE_CRASH:
				mission_label.text = "Go outside and see what happened."
			StoryStage.WAIT_FOR_CRASH_MESSAGE:
				if emergency_call_failed:
					mission_label.hide()
					return
				mission_label.text = "Try calling 112 from your phone."
			StoryStage.CRASH_MESSAGE:
				mission_label.text = "Check the message from Dad's phone."
			StoryStage.SISTER_MESSAGE:
				mission_label.hide()
				return
			StoryStage.UNCOVER_FATHER:
				mission_label.text = "Dig out the snowdrift beside the wreck." if bool(player.get("has_shovel")) else "Get the shovel and check the snowdrift beside the wreck."
			StoryStage.FOUND_FATHER:
				mission_label.text = "Drag Dad back to the cabin."
			StoryStage.DRAG_FATHER:
				mission_label.text = "Lay Dad down in the marked spot in front of the cabin."
			StoryStage.DIG_GRAVE:
				mission_label.text = "Dig at the marked spot beside Dad."
			StoryStage.PART_ONE_END:
				mission_label.text = "Get to the stove and warm up."
			StoryStage.FINISH_GRAVE:
				mission_label.text = "Stay low and quietly cover Dad with snow." if father_in_grave else "Lower Dad into the grave. Take the cross from the cabin wall."
			StoryStage.PLACE_CROSS:
				mission_label.text = "Place the cross at Dad's grave."
			StoryStage.FATHER_BURIED:
				mission_label.text = "Go back inside the cabin."
			StoryStage.BURIED_ALIVE:
				mission_label.hide()
				return
			StoryStage.COOL_CAR:
				if repair_intro_waiting:
					mission_label.hide()
					return
				mission_label.text = "Break the ice at the pond and bring water to the car." if not ice_broken else "Cool the engine with two buckets of water (%d/2)." % water_pours
			StoryStage.PULL_CAR:
				mission_label.text = "Get behind the car. Pull when the line hits green."
			StoryStage.RETURN_TO_CABIN:
				mission_label.text = "Go back to the cabin and wait until morning."
			StoryStage.LAST_SLEEP:
				mission_label.text = "Check your phone, then lie down." if not dad_reply_read else "Lie down until morning."
			StoryStage.LAST_SLEEP_STARTED:
				mission_label.hide()
				return
			StoryStage.ESCAPE_FIRE:
				mission_label.text = "Get to the car with the keys."
			StoryStage.CAR_STARTED, StoryStage.ESCAPED:
				mission_label.hide()
				return
		mission_label.show()
		return
	if not task_started:
		return
	if not fire_is_lit:
		mission_label.text = "Light the stone stove."
	elif not shovel_quest_complete:
		if not bool(player.get("has_shovel")):
			mission_label.text = "Find the shovel and clear snow in front of the latrine."
		else:
			mission_label.text = "Clear snow in front of the latrine. (%d/%d)" % [snow_scoops_collected, SNOW_SCOOPS_REQUIRED]
	elif not bool(player.get("has_latrine_key")) and not latrine_latch_released:
		mission_label.text = "Find the latrine key."
	elif not latrine_latch_released:
		mission_label.text = "Use the key to unlock and open the latrine."
	else:
		mission_label.text = BEDTIME_TEXT
	mission_label.show()
