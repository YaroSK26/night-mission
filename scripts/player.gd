extends CharacterBody3D

signal inventory_changed(items: Array[String], selected_slot: int, is_open: bool)
signal inventory_item_dropped

const MAX_FOOTPRINTS := 150
const MAX_INVENTORY_SLOTS := 3
const UI_THEME: Script = preload("res://scripts/ui_theme.gd")
const SNOW_WALK_SOUND: AudioStream = preload("res://audio/steps/snow_footsteps.mp3")
const COLD_DEATH_SOUND: AudioStream = preload("res://audio/sfx/frost_death.wav")
const COLD_COUGH_SOUND: AudioStream = preload("res://audio/sfx/cough.mp3")
const STANDING_CAPSULE_HEIGHT := 1.8
const CROUCHED_CAPSULE_HEIGHT := 1.12
const STANDING_CAMERA_HEIGHT := 0.65
const CROUCHED_CAMERA_HEIGHT := 0.25
const DRAGGING_CAMERA_HEIGHT := 0.12
const COLD_DEATH_TIME := 45.0
const COLD_SLOW_TIME := 18.0
const MENU_SCENE := "res://scenes/menu.tscn"
const SETTINGS_PANEL := preload("res://scripts/settings_panel.gd")

@export var move_speed := 3.6
@export var mouse_sensitivity := 0.002
@export var sway_side_amount := 0.008
@export var sway_up_amount := 0.012
@export var sway_frequency := 8.0
@export var crouch_speed := 1.6
@export var sprint_speed := 5.6
@export var sprint_stamina_seconds := 4.0
@export var stamina_recovery_delay := 1.2
@export var stamina_recovery_speed := 1.1
@export var step_distance := 0.75
@export var step_volume_db := -10.0

@onready var camera: Camera3D = $Camera3D
@onready var player_collider: CollisionShape3D = $CollisionShape3D
@onready var capsule_shape: CapsuleShape3D = $CollisionShape3D.shape as CapsuleShape3D
@onready var flashlight_model: Node3D = $Camera3D/FlashlightModel
@onready var flashlight: SpotLight3D = $Camera3D/FlashlightModel/FlashlightHead/Flashlight
@onready var footstep_player: AudioStreamPlayer3D = $FootstepAudio
@onready var world_dressing: Node = get_parent().get_node("WorldDressing")

var flashlight_model_home := Vector3.ZERO
var shovel_view_model: Node3D
var current_view_model_pullback: float = 0.0
var inventory_items: Array[String] = []
var selected_inventory_slot := 0
var inventory_open := false
var drop_requested := false
var has_tv_remote := false
var has_shovel := false
var has_latrine_key := false
var toggle_drop := 0.0
var sway_phase := 0.0
var sway_offset := Vector3.ZERO
var flashlight_tween: Tween
var distance_since_step := 0.0
var previous_step_position := Vector3.ZERO
var footstep_side := 1.0
var is_crouching := false
var sprint_toggle_active := false
var sprint_stamina := 4.0
var stamina_recovery_left := 0.0
var stamina_bar: ProgressBar
var pause_layer: CanvasLayer
var pause_menu: Control
var pause_page: VBoxContainer
var settings_page: VBoxContainer
var quit_dialog: ConfirmationDialog
var carrying_log := false
var flashlight_unlocked := false
var phone_view_active := false
var held_log: MeshInstance3D
var flashlight_base_energy := 1.0
var flashlight_flicker_wait := 0.0
var flashlight_flicker_left := 0.0
var flashlight_flicker_step := 0.0
var flashlight_flicker_on := true
var random := RandomNumberGenerator.new()
var footprint_texture: Texture2D
var footprints: Array[MeshInstance3D] = []
var footprint_ages: Dictionary = {}
var cold_exposure_time := 0.0
var cold_speed_scale := 1.0
var is_dead_from_cold := false
var cold_tint: ColorRect
var frost_overlay: TextureRect
var death_blackout: ColorRect
var death_label: Label
var frost_continue_button: Button
var cold_death_sound: AudioStreamPlayer
var cold_cough_player: AudioStreamPlayer
var cold_cough_time_left := 6.0
var story_controls_locked := false
var dragging_father := false
var scarf_worn := false
var crawling_from_grave := false
var scarf_overlay: Panel
var bucket_view_model: Node3D
var smoke_coughing := false
var seated_in_car := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sprint_stamina = sprint_stamina_seconds
	collision_mask |= 4 | int(world_dressing.DROPPED_ITEM_LAYER)
	flashlight_model.scale *= 0.72
	flashlight.shadow_blur = 1.4
	flashlight.light_volumetric_fog_energy = 0.42
	var imported_flashlight := flashlight_model.get_node_or_null("VintageFlashlight") as Node3D
	if imported_flashlight:
		imported_flashlight.hide()
	var casing := world_dressing.call("make_flashlight_model") as Node3D
	for part in casing.get_children():
		(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flashlight_model.add_child(casing)
	(flashlight.get_parent() as Node3D).position = Vector3(0.0, 0.0, 0.276)
	flashlight_model_home = Vector3(0.42, -0.34, -0.48)
	flashlight_model.position = flashlight_model_home
	flashlight_model.visible = false
	flashlight.visible = false
	_create_shovel_view_model()
	bucket_view_model = world_dressing.call("make_bucket")
	bucket_view_model.position = Vector3(-0.38, -0.42, -0.58)
	bucket_view_model.scale = Vector3.ONE * 0.82
	camera.add_child(bucket_view_model)
	bucket_view_model.hide()
	_create_cold_ui()
	_create_stamina_ui()
	_create_pause_ui()
	previous_step_position = global_position
	footprint_texture = world_dressing.call("make_boot_print", false)
	var snow_walk_loop := SNOW_WALK_SOUND as AudioStreamMP3
	if snow_walk_loop:
		snow_walk_loop.loop = true
	footstep_player.stream = SNOW_WALK_SOUND
	footstep_player.bus = "Effects"
	random.randomize()
	flashlight_base_energy = flashlight.light_energy
	flashlight_flicker_wait = random.randf_range(8.0, 18.0)
	cold_cough_player = AudioStreamPlayer.new()
	cold_cough_player.name = "ColdCough"
	cold_cough_player.stream = COLD_COUGH_SOUND
	cold_cough_player.bus = "Effects"
	cold_cough_player.volume_db = -11.0
	add_child(cold_cough_player)

func _input(event: InputEvent) -> void:
	if get_tree().paused or story_controls_locked or is_dead_from_cold:
		return
	if event.is_action_pressed("flashlight") and flashlight_unlocked and not phone_view_active and not inventory_open:
		_toggle_flashlight()
		if event is InputEventMouseButton:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused and not event.is_action_pressed("ui_cancel"):
		return
	if _is_phone_open():
		if event.is_action_pressed("inventory_slot_1"):
			get_parent().get_node("HouseInteractions").call("choose_dad_reply", 0)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("inventory_slot_2"):
			get_parent().get_node("HouseInteractions").call("choose_dad_reply", 1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("inventory_slot_3"):
			get_parent().get_node("HouseInteractions").call("try_call_emergency_services")
			get_viewport().set_input_as_handled()
			return
	if story_controls_locked:
		return
	if event.is_action_pressed("ui_cancel"):
		if is_dead_from_cold:
			return
		if inventory_open:
			inventory_open = false
			inventory_changed.emit(inventory_items, selected_inventory_slot, false)
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif _is_phone_open():
			get_parent().get_node("HouseInteractions").call("close_phone")
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_toggle_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if is_dead_from_cold:
		return
	if event.is_action_pressed("inventory"):
		if _is_phone_open():
			return
		inventory_open = not inventory_open
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if inventory_open else Input.MOUSE_MODE_CAPTURED
		inventory_changed.emit(inventory_items, selected_inventory_slot, inventory_open)
	elif event.is_action_pressed("inventory_slot_1"):
		_select_inventory_slot(0)
	elif event.is_action_pressed("inventory_slot_2"):
		_select_inventory_slot(1)
	elif event.is_action_pressed("inventory_slot_3"):
		_select_inventory_slot(2)
	elif event.is_action_pressed("inventory_previous"):
		_cycle_inventory_slot(-1)
	elif event.is_action_pressed("inventory_next"):
		_cycle_inventory_slot(1)
	elif event.is_action_pressed("drop_item"):
		if not phone_view_active:
			drop_requested = true
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and not inventory_open:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, -PI / 2.0, PI / 2.0)

func _process(delta: float) -> void:
	if bucket_view_model:
		bucket_view_model.visible = not phone_view_active and not story_controls_locked and not dragging_father and selected_inventory_slot < inventory_items.size() and inventory_items[selected_inventory_slot] == "bucket"
		shovel_view_model.visible = has_shovel and not carrying_log and not bucket_view_model.visible and not seated_in_car
	if is_dead_from_cold or get_tree().paused:
		return
	var walking := is_on_floor() and Vector2(velocity.x, velocity.z).length() > 0.1
	var target_sway := Vector3.ZERO
	if walking:
		sway_phase += delta * sway_frequency
		target_sway = Vector3(
			sin(sway_phase) * sway_side_amount,
			abs(sin(sway_phase * 2.0)) * sway_up_amount,
			0.0
		)
	sway_offset = sway_offset.lerp(target_sway, min(delta * 10.0, 1.0))
	_update_flashlight_flicker(delta)
	var pullback: float = current_view_model_pullback
	flashlight_model.position = flashlight_model_home + sway_offset + Vector3(0.0, -toggle_drop, pullback)
	if shovel_view_model:
		shovel_view_model.position = Vector3(-0.38, -0.3, -0.62) + sway_offset * 0.4 + Vector3(0.0, 0.0, pullback)
	if held_log:
		held_log.position = Vector3(-0.16, -0.34, -0.62 + pullback)
	_update_footprint_fade(delta)
	_update_cold_ui()

func _physics_process(_delta: float) -> void:
	if is_dead_from_cold or get_tree().paused or story_controls_locked:
		velocity = Vector3.ZERO
		drop_requested = false
		footstep_player.stop()
		return
	if drop_requested:
		drop_requested = false
		drop_selected_inventory_item()
	var settings := get_node("/root/GameSettings")
	if bool(settings.get("crouch_toggle")):
		if Input.is_action_just_pressed("crouch"):
			is_crouching = not is_crouching
	else:
		is_crouching = Input.is_action_pressed("crouch")
	var target_height := CROUCHED_CAPSULE_HEIGHT if is_crouching else STANDING_CAPSULE_HEIGHT
	if crawling_from_grave or dragging_father:
		target_height = CROUCHED_CAPSULE_HEIGHT
	capsule_shape.height = move_toward(capsule_shape.height, target_height, _delta * 3.5)
	player_collider.position.y = (capsule_shape.height - STANDING_CAPSULE_HEIGHT) * 0.5
	var camera_height := CROUCHED_CAMERA_HEIGHT if is_crouching else STANDING_CAMERA_HEIGHT
	if dragging_father:
		camera_height = DRAGGING_CAMERA_HEIGHT
	if crawling_from_grave:
		camera_height = 0.09
	camera.position.y = move_toward(camera.position.y, camera_height, _delta * 1.8)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := transform.basis * Vector3(input.x, 0.0, input.y)
	if bool(settings.get("sprint_toggle")):
		if Input.is_action_just_pressed("sprint"):
			sprint_toggle_active = not sprint_toggle_active
	else:
		sprint_toggle_active = Input.is_action_pressed("sprint")
	var sprint_requested := sprint_toggle_active and input.length() > 0.0 and not is_crouching and not dragging_father and not crawling_from_grave and sprint_stamina > 0.0
	var current_speed := move_speed
	if is_crouching:
		current_speed = crouch_speed
	elif sprint_requested:
		current_speed = sprint_speed
		sprint_stamina = maxf(0.0, sprint_stamina - _delta)
		stamina_recovery_left = stamina_recovery_delay
		if sprint_stamina <= 0.0 and bool(settings.get("sprint_toggle")):
			sprint_toggle_active = false
	else:
		stamina_recovery_left = maxf(0.0, stamina_recovery_left - _delta)
		if stamina_recovery_left <= 0.0:
			sprint_stamina = minf(sprint_stamina_seconds, sprint_stamina + stamina_recovery_speed * _delta)
	current_speed *= cold_speed_scale
	if dragging_father:
		current_speed *= 0.65
	if crawling_from_grave:
		current_speed = 1.30 * cold_speed_scale
	var horizontal := Vector2(velocity.x, velocity.z)
	var target_velocity := Vector2(direction.x, direction.z) * current_speed
	var acceleration := 24.0 if input.is_zero_approx() else 18.0
	horizontal = horizontal.move_toward(target_velocity, acceleration * _delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	if not is_on_floor():
		velocity.y -= 20.0 * _delta
	else:
		velocity.y = 0.0
	move_and_slide()
	if stamina_bar:
		stamina_bar.value = sprint_stamina / sprint_stamina_seconds * 100.0
		stamina_bar.visible = scarf_worn or sprint_requested or sprint_stamina < sprint_stamina_seconds
	current_view_model_pullback = _get_view_model_pullback() if (flashlight_unlocked and not phone_view_active) or has_shovel or carrying_log else 0.0
	_update_footsteps()
	_update_cold_exposure(_delta)

# Move the hand model when the light switches on or off.
func _toggle_flashlight() -> void:
	if not flashlight_unlocked or phone_view_active:
		return
	flashlight.visible = not flashlight.visible
	var target_drop := 0.0 if flashlight.visible else 0.1
	if flashlight_tween and flashlight_tween.is_running():
		flashlight_tween.kill()
	flashlight_tween = create_tween()
	flashlight_tween.tween_property(self, "toggle_drop", target_drop, 0.14)
	if not flashlight.visible:
		flashlight.light_energy = flashlight_base_energy
		flashlight_flicker_left = 0.0
		flashlight_flicker_on = true
	else:
		flashlight_flicker_wait = random.randf_range(8.0, 18.0)

func _update_flashlight_flicker(delta: float) -> void:
	if not bool(get_node("/root/GameSettings").get("light_flicker")):
		flashlight_flicker_left = 0.0
		flashlight_flicker_on = true
		flashlight.light_energy = flashlight_base_energy
		return
	if not flashlight_unlocked or not flashlight.visible:
		flashlight.light_energy = flashlight_base_energy
		return
	if flashlight_flicker_left > 0.0:
		flashlight_flicker_left -= delta
		flashlight_flicker_step -= delta
		if flashlight_flicker_step <= 0.0:
			flashlight_flicker_on = not flashlight_flicker_on
			flashlight.light_energy = flashlight_base_energy if flashlight_flicker_on else 0.0
			flashlight_flicker_step = random.randf_range(0.035, 0.12)
		if flashlight_flicker_left <= 0.0:
			flashlight.light_energy = flashlight_base_energy
			flashlight_flicker_on = true
			flashlight_flicker_wait = random.randf_range(8.0, 18.0)
	else:
		flashlight_flicker_wait -= delta
		if flashlight_flicker_wait <= 0.0:
			if random.randf() < 0.5:
				flashlight_flicker_left = random.randf_range(0.25, 0.65)
				flashlight_flicker_step = 0.0
			else:
				flashlight_flicker_wait = random.randf_range(8.0, 18.0)

# Show the held torch after the player picks it up.
func pick_up_flashlight() -> bool:
	if flashlight_unlocked:
		return false
	if not add_inventory_item("flashlight"):
		return false
	flashlight_model.visible = true
	flashlight.visible = false
	toggle_drop = 0.1
	return true

# Pull held items back when a wall is near.
func _get_view_model_pullback() -> float:
	var pullback: float = 0.0
	if flashlight_unlocked and not phone_view_active:
		pullback = maxf(pullback, _get_item_ray_pullback(Vector3(0.42, -0.34, -0.86)))
	if has_shovel and not carrying_log:
		pullback = maxf(pullback, _get_item_ray_pullback(Vector3(-0.38, -0.3, -1.0)))
	if carrying_log:
		pullback = maxf(pullback, _get_item_ray_pullback(Vector3(-0.16, -0.34, -0.95)))
	return pullback

func _get_item_ray_pullback(camera_tip: Vector3) -> float:
	var view_model_tip: Vector3 = camera.to_global(camera_tip)
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, view_model_tip)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_position: Vector3 = hit["position"]
		return clampf(0.95 - camera.global_position.distance_to(hit_position), 0.0, 0.35)
	return 0.0

func _make_wood_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.24, 0.12, 0.07, 1.0)
	material.roughness = 0.92
	return material

func _create_shovel_view_model() -> void:
	shovel_view_model = Node3D.new()
	shovel_view_model.name = "ShovelViewModel"
	shovel_view_model.position = Vector3(-0.38, -0.3, -0.62)
	var shovel := world_dressing.call("make_shovel_model", true) as Node3D
	shovel.rotation.z = PI * 0.5
	shovel.scale = Vector3.ONE * 0.82
	for part in shovel.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shovel_view_model.add_child(shovel)
	camera.add_child(shovel_view_model)
	shovel_view_model.hide()

func add_inventory_item(item_id: String) -> bool:
	if item_id.is_empty() or item_id == "snow" or inventory_items.has(item_id) or inventory_items.size() >= MAX_INVENTORY_SLOTS:
		return false
	inventory_items.append(item_id)
	_sync_inventory_flags()
	_emit_inventory_changed()
	return true

func remove_inventory_item(item_id: String) -> bool:
	var item_index := inventory_items.find(item_id)
	if item_index < 0:
		return false
	inventory_items.remove_at(item_index)
	_sync_inventory_flags()
	_emit_inventory_changed()
	return true

func has_inventory_item(item_id: String) -> bool:
	return inventory_items.has(item_id)

func select_inventory_slot(slot_index: int) -> void:
	_select_inventory_slot(slot_index)

func set_phone_open(is_open: bool) -> void:
	if is_open and flashlight.visible:
		_toggle_flashlight()
	phone_view_active = is_open
	flashlight_model.visible = flashlight_unlocked and not phone_view_active

func _sync_inventory_flags() -> void:
	if scarf_worn and not inventory_items.has("sister_scarf"):
		set_scarf_worn(false)
	has_tv_remote = inventory_items.has("tv_remote")
	has_shovel = inventory_items.has("shovel")
	has_latrine_key = inventory_items.has("latrine_key")
	carrying_log = inventory_items.has("log")
	flashlight_unlocked = inventory_items.has("flashlight")
	if shovel_view_model:
		shovel_view_model.visible = has_shovel and not carrying_log
	if flashlight_model:
		flashlight_model.visible = flashlight_unlocked and not phone_view_active
	if flashlight and not flashlight_unlocked:
		flashlight.visible = false

func _emit_inventory_changed() -> void:
	if selected_inventory_slot >= inventory_items.size():
		selected_inventory_slot = maxi(0, inventory_items.size() - 1)
	inventory_changed.emit(inventory_items, selected_inventory_slot, inventory_open)

func _select_inventory_slot(slot_index: int) -> void:
	selected_inventory_slot = clampi(slot_index, 0, MAX_INVENTORY_SLOTS - 1)
	_emit_inventory_changed()

func _cycle_inventory_slot(direction: int) -> void:
	if not phone_view_active and not inventory_items.is_empty():
		_select_inventory_slot(posmod(selected_inventory_slot + direction, inventory_items.size()))
		get_viewport().set_input_as_handled()

func drop_selected_inventory_item() -> void:
	if phone_view_active or inventory_items.is_empty():
		return
	var item_index := clampi(selected_inventory_slot, 0, inventory_items.size() - 1)
	var item_id := inventory_items[item_index]
	if item_id == "log":
		drop_log()
		return
	var dropped := bool(world_dressing.call("drop_inventory_item", item_id, global_position, global_rotation.y, false, self))
	if not dropped:
		return
	remove_inventory_item(item_id)
	inventory_item_dropped.emit()

func pick_up_tv_remote() -> bool:
	if has_tv_remote:
		return false
	return add_inventory_item("tv_remote")

func pick_up_shovel() -> bool:
	if has_shovel:
		return false
	return add_inventory_item("shovel")

func animate_shovel_scoop() -> void:
	var scoop := create_tween().set_trans(Tween.TRANS_SINE)
	scoop.tween_property(shovel_view_model, "rotation", Vector3(-0.45, 0.25, -0.22), 0.12)
	scoop.tween_property(shovel_view_model, "rotation", Vector3(0.33, -0.13, 0.23), 0.17)
	scoop.tween_property(shovel_view_model, "rotation", Vector3.ZERO, 0.22)

func pick_up_latrine_key() -> bool:
	if has_latrine_key:
		return false
	return add_inventory_item("latrine_key")

# Put one log in the player's hand.
func take_log() -> bool:
	if carrying_log:
		return false
	if not add_inventory_item("log"):
		return false

	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.07
	log_mesh.bottom_radius = 0.07
	log_mesh.height = 0.55
	log_mesh.radial_segments = 8
	var held_material := StandardMaterial3D.new()
	held_material.albedo_color = Color(0.24, 0.11, 0.055, 1.0)
	held_material.roughness = 0.9
	log_mesh.material = held_material
	held_log = MeshInstance3D.new()
	held_log.name = "CarriedLog"
	held_log.mesh = log_mesh
	held_log.position = Vector3(-0.16, -0.34, -0.62)
	held_log.rotation.z = PI / 2.0
	camera.add_child(held_log)
	carrying_log = true
	return true

# Throw the held log into the fireplace and remove it after the short flight.
func throw_log(target_position: Vector3) -> bool:
	if not carrying_log or held_log == null:
		return false

	var log_to_throw := held_log
	var starting_transform := log_to_throw.global_transform
	camera.remove_child(log_to_throw)
	get_tree().current_scene.add_child(log_to_throw)
	log_to_throw.global_transform = starting_transform
	held_log = null
	remove_inventory_item("log")
	var tween := create_tween()
	tween.tween_property(log_to_throw, "global_position", target_position, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(Callable(log_to_throw, "queue_free"))
	return true

# Set the held log on the ground in front of the player.
func drop_log() -> void:
	if not carrying_log or held_log == null:
		return
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.58, 0.14, 0.14)
	var drop_point := get_safe_drop_point(shape, 0.07)
	if not drop_point.is_finite():
		return
	spawn_dropped_log(drop_point, Vector3(0.0, global_rotation.y, 0.0))
	camera.remove_child(held_log)
	held_log.queue_free()
	held_log = null
	remove_inventory_item("log")
	inventory_item_dropped.emit()

func spawn_dropped_log(location: Vector3, orientation: Vector3) -> RigidBody3D:
	var dropped_log := RigidBody3D.new()
	dropped_log.name = "DroppedLog"
	dropped_log.add_to_group("interactable")
	dropped_log.add_to_group("dropped_log")
	dropped_log.collision_layer = world_dressing.DROPPED_ITEM_LAYER
	dropped_log.mass = 1.2
	dropped_log.gravity_scale = 1.0
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.58, 0.14, 0.14)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.07
	dropped_log.add_child(collider)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.07
	mesh.bottom_radius = 0.07
	mesh.height = 0.58
	mesh.radial_segments = 8
	mesh.material = _make_wood_material()
	var log_visual := MeshInstance3D.new()
	log_visual.mesh = mesh
	log_visual.rotation.z = PI / 2.0
	log_visual.position.y = 0.07
	dropped_log.add_child(log_visual)
	get_parent().add_child(dropped_log)
	dropped_log.global_position = location
	dropped_log.global_rotation = orientation
	return dropped_log

func get_safe_drop_point(shape: BoxShape3D, center_height: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	var mask := collision_mask | 2 | int(world_dressing.DROPPED_ITEM_LAYER)
	var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, mask, [get_rid()])
	var box := PhysicsShapeQueryParameters3D.new()
	box.shape = shape
	box.collision_mask = mask
	box.exclude = [get_rid()]
	var forward := -global_transform.basis.z
	for angle in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0, PI]:
		var offset := forward.rotated(Vector3.UP, angle) * 0.75
		ray.from = global_position
		ray.to = global_position + offset
		if not space.intersect_ray(ray).is_empty():
			continue
		var drop_point := ray.to
		drop_point.y = float(world_dressing.call("get_drop_surface_height", drop_point))
		box.transform = Transform3D(Basis(Vector3.UP, global_rotation.y), drop_point + Vector3.UP * (center_height + 0.025))
		if space.intersect_shape(box, 1).is_empty():
			return drop_point
	return Vector3.INF

func recover_blocked_drop(item: StaticBody3D) -> void:
	var collider := item.get_node_or_null("PickupCollider") as CollisionShape3D
	if collider == null or not collider.shape is BoxShape3D:
		return
	var box := PhysicsShapeQueryParameters3D.new()
	box.shape = collider.shape
	box.transform = collider.global_transform
	box.transform.origin += Vector3.UP * 0.025
	box.collision_mask = collision_mask | 2
	box.exclude = [get_rid(), item.get_rid()]
	if get_world_3d().direct_space_state.intersect_shape(box, 1).is_empty():
		return
	var location := get_safe_drop_point(collider.shape as BoxShape3D, collider.position.y)
	if location.is_finite():
		item.global_position = location
		item.global_rotation.y = global_rotation.y

func _is_phone_open() -> bool:
	var interactions := get_parent().get_node_or_null("HouseInteractions")
	return interactions != null and bool(interactions.call("is_phone_open"))

func _create_stamina_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "StaminaHUD"
	layer.layer = 4
	add_child(layer)
	stamina_bar = ProgressBar.new()
	stamina_bar.name = "SprintStamina"
	stamina_bar.anchor_left = 0.4
	stamina_bar.anchor_top = 0.88
	stamina_bar.anchor_right = 0.6
	stamina_bar.anchor_bottom = 0.90
	stamina_bar.min_value = 0.0
	stamina_bar.max_value = 100.0
	stamina_bar.value = 100.0
	stamina_bar.show_percentage = false
	stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamina_bar.visible = false
	layer.add_child(stamina_bar)

func _create_pause_ui() -> void:
	pause_layer = CanvasLayer.new()
	pause_layer.name = "PauseMenu"
	pause_layer.layer = 12
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_layer)
	pause_menu = Control.new()
	pause_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_menu.hide()
	pause_layer.add_child(pause_menu)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.02, 0.03, 0.92)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_menu.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_menu.add_child(center)
	var pages := VBoxContainer.new()
	pages.custom_minimum_size = Vector2(520.0, 0.0)
	pages.add_theme_constant_override("separation", 12)
	center.add_child(pages)
	pause_page = VBoxContainer.new()
	pause_page.add_theme_constant_override("separation", 10)
	pages.add_child(pause_page)
	_add_pause_label(pause_page, "PAUSED", 38)
	_add_pause_button(pause_page, "RESUME", _resume_game)
	_add_pause_button(pause_page, "SETTINGS", _show_pause_settings)
	_add_pause_button(pause_page, "QUIT TO MENU", _ask_return_to_menu)
	settings_page = VBoxContainer.new()
	settings_page.add_theme_constant_override("separation", 10)
	settings_page.hide()
	pages.add_child(settings_page)
	_add_pause_label(settings_page, "SETTINGS", 34)
	var settings_controls := SETTINGS_PANEL.new()
	settings_controls.name = "SettingsControls"
	settings_page.add_child(settings_controls)
	_add_pause_button(settings_page, "BACK", _show_pause_main)
	quit_dialog = ConfirmationDialog.new()
	quit_dialog.title = "Return to menu?"
	quit_dialog.dialog_text = "Progress since your last sleep will be lost."
	quit_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	quit_dialog.confirmed.connect(_return_to_menu)
	pause_layer.add_child(quit_dialog)

func _add_pause_label(parent: VBoxContainer, label_text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = label_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UI_THEME.title_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.91, 0.88, 0.81))
	parent.add_child(label)

func _add_pause_button(parent: VBoxContainer, label_text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(400.0, 42.0)
	button.pressed.connect(action)
	parent.add_child(button)

func _toggle_pause_menu() -> void:
	if get_tree().paused:
		if settings_page.visible:
			_show_pause_main()
		else:
			_resume_game()
		return
	pause_menu.show()
	pause_page.show()
	settings_page.hide()
	footstep_player.stop()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _resume_game() -> void:
	get_tree().paused = false
	pause_menu.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _show_pause_settings() -> void:
	pause_page.hide()
	settings_page.show()
	settings_page.get_node("SettingsControls").call("reset_view")

func _show_pause_main() -> void:
	settings_page.hide()
	pause_page.show()

func _ask_return_to_menu() -> void:
	quit_dialog.popup_centered()

func _return_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)

func _create_cold_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ColdScreen"
	layer.layer = 8
	add_child(layer)
	cold_tint = ColorRect.new()
	cold_tint.color = Color(0.65, 0.82, 1.0, 0.0)
	cold_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cold_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cold_tint)
	frost_overlay = TextureRect.new()
	frost_overlay.name = "FrostEdges"
	frost_overlay.texture = _make_frost_texture()
	frost_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frost_overlay.stretch_mode = TextureRect.STRETCH_SCALE
	frost_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frost_overlay.modulate.a = 0.0
	frost_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(frost_overlay)
	scarf_overlay = Panel.new()
	scarf_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scarf_overlay.anchor_left = 0.19
	scarf_overlay.anchor_right = 0.81
	scarf_overlay.anchor_top = 0.93
	scarf_overlay.anchor_bottom = 1.0
	var cloth := StyleBoxFlat.new()
	cloth.bg_color = Color("#ad2138")
	cloth.corner_radius_top_left = 95
	cloth.corner_radius_top_right = 95
	scarf_overlay.add_theme_stylebox_override("panel", cloth)
	scarf_overlay.hide()
	layer.add_child(scarf_overlay)
	death_label = Label.new()
	death_label.anchor_left = 0.1
	death_label.anchor_top = 0.38
	death_label.anchor_right = 0.9
	death_label.anchor_bottom = 0.62
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_label.text = "You died from frost."
	death_label.add_theme_font_override("font", UI_THEME.typewriter_font())
	death_label.add_theme_font_size_override("font_size", 28)
	death_label.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0))
	death_label.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.12, 1.0))
	death_label.add_theme_constant_override("outline_size", 6)
	death_label.hide()
	layer.add_child(death_label)
	death_blackout = ColorRect.new()
	death_blackout.name = "DeathBlackout"
	death_blackout.color = Color(0.0, 0.0, 0.0, 0.0)
	death_blackout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(death_blackout)
	layer.move_child(death_blackout, death_label.get_index())
	cold_death_sound = AudioStreamPlayer.new()
	cold_death_sound.name = "ColdDeathSound"
	cold_death_sound.stream = COLD_DEATH_SOUND
	cold_death_sound.bus = "Effects"
	cold_death_sound.volume_db = -8.0
	layer.add_child(cold_death_sound)
	layer.move_child(death_label, layer.get_child_count() - 1)
	frost_continue_button = UI_THEME.add_continue_button(death_blackout)
	frost_continue_button.pressed.connect(_continue_after_frost)

func _make_frost_texture() -> Texture2D:
	var image := Image.create(384, 256, false, Image.FORMAT_RGBA8)
	var frost := FastNoiseLite.new()
	frost.seed = 8412
	frost.frequency = 0.045
	var grains := FastNoiseLite.new()
	grains.seed = 217
	grains.frequency = 0.32
	grains.noise_type = FastNoiseLite.TYPE_CELLULAR
	grains.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	for y in range(256):
		for x in range(384):
			var edge := minf(mini(x, 383 - x) * 0.82, mini(y, 255 - y))
			var patch := frost.get_noise_2d(x, y)
			var rim := 1.0 - smoothstep(5.0, 44.0 + patch * 36.0, edge)
			var ice := 1.0 - smoothstep(-0.96, -0.72, grains.get_noise_2d(x, y))
			var alpha := rim * (0.22 + ice * 0.55) * (0.74 + patch * 0.24)
			image.set_pixel(x, y, Color(0.66, 0.81, 0.95).lerp(Color(0.91, 0.97, 1.0), ice) * Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(image)

func set_scarf_worn(worn: bool) -> void:
	scarf_worn = worn
	scarf_overlay.visible = worn

func _update_cold_exposure(delta: float) -> void:
	if _is_inside_cabin():
		var warm_rate := 2.0
		if bool(world_dressing.call("is_near_lit_fireplace", global_position)):
			warm_rate = 14.0
		cold_exposure_time = maxf(0.0, cold_exposure_time - delta * warm_rate)
	else:
		var freeze_rate := 0.62 if scarf_worn else 1.0
		if crawling_from_grave:
			freeze_rate *= 0.32
		cold_exposure_time = minf(COLD_DEATH_TIME, cold_exposure_time + delta * freeze_rate)
	_update_cold_cough(delta)
	var slow_amount := clampf((cold_exposure_time - COLD_SLOW_TIME) / (COLD_DEATH_TIME - COLD_SLOW_TIME), 0.0, 1.0)
	cold_speed_scale = lerpf(1.0, 0.45, slow_amount)
	if cold_exposure_time >= COLD_DEATH_TIME:
		_die_from_cold()

func _update_cold_cough(delta: float) -> void:
	if is_dead_from_cold:
		return
	if not smoke_coughing and (_is_inside_cabin() or cold_exposure_time < 10.0):
		cold_cough_time_left = minf(cold_cough_time_left, 2.0)
		return
	cold_cough_time_left -= delta
	if cold_cough_time_left <= 0.0:
		if cold_cough_player and not cold_cough_player.playing:
			cold_cough_player.play()
		cold_cough_time_left = random.randf_range(7.0, 10.0)

func recover_after_night_attack() -> void:
	if inventory_open:
		inventory_open = false
		_emit_inventory_changed()
	cold_exposure_time = 0.0
	cold_speed_scale = 1.0
	cold_cough_player.stop()
	sprint_stamina = sprint_stamina_seconds
	stamina_recovery_left = 0.0
	sprint_toggle_active = false
	is_crouching = false
	capsule_shape.height = STANDING_CAPSULE_HEIGHT
	player_collider.position.y = 0.0
	stamina_bar.hide()
	distance_since_step = 0.0
	previous_step_position = global_position

func _update_cold_ui() -> void:
	var progress := clampf(cold_exposure_time / COLD_DEATH_TIME, 0.0, 1.0)
	if cold_tint:
		cold_tint.color.a = progress * 0.28
	if frost_overlay:
		frost_overlay.modulate.a = clampf((progress - 0.18) / 0.82, 0.0, 1.0) * 0.82

func _die_from_cold() -> void:
	if is_dead_from_cold:
		return
	is_dead_from_cold = true
	velocity = Vector3.ZERO
	get_parent().get_node("HouseInteractions").call("close_phone")
	footstep_player.stop()
	if cold_cough_player and not cold_cough_player.playing:
		cold_cough_player.play()
	# Lower the camera to the surface under the player, including raised snow or ice.
	var floor_ray := PhysicsRayQueryParameters3D.create(camera.global_position, global_position + Vector3.DOWN * 3.0, 1, [get_rid()])
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(floor_ray)
	var ground_height := float(world_dressing.call("get_drop_surface_height", global_position))
	if not floor_hit.is_empty():
		var contact: Vector3 = floor_hit["position"]
		ground_height = contact.y
	var fall_height := minf(camera.position.y, ground_height + 0.21 - global_position.y)
	var death_tween := create_tween()
	death_tween.tween_property(camera, "position:y", fall_height, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	death_tween.parallel().tween_property(camera, "rotation", Vector3(-0.2, 0.0, -1.1), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	death_tween.parallel().tween_property(frost_overlay, "modulate:a", 1.0, 0.45)
	death_tween.parallel().tween_property(cold_tint, "color:a", 0.78, 0.45)
	death_tween.tween_interval(0.06)
	death_tween.tween_callback(cold_death_sound.play)
	death_tween.tween_property(death_blackout, "color:a", 1.0, 0.85)
	death_tween.parallel().tween_property(frost_overlay, "modulate:a", 0.0, 0.85)
	death_tween.tween_callback(_finish_cold_death)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _continue_after_frost() -> void:
	get_parent().get_node("HouseInteractions").call("dismiss_checkpoint_notices")
	get_tree().reload_current_scene()

func _finish_cold_death() -> void:
	death_label.show()
	frost_continue_button.show()
	frost_continue_button.grab_focus()

func _update_footprint_fade(delta: float) -> void:
	for index in range(footprints.size() - 1, -1, -1):
		var footprint := footprints[index]
		if not is_instance_valid(footprint):
			footprints.remove_at(index)
			footprint_ages.erase(footprint)
			continue
		var age := float(footprint_ages.get(footprint, 0.0)) + delta
		footprint_ages[footprint] = age
		footprint.transparency = clampf(age / 20.0, 0.0, 1.0)
		if age >= 20.0:
			footprint.queue_free()
			footprints.remove_at(index)
			footprint_ages.erase(footprint)

# Count real movement so step timing follows walking speed.
func _update_footsteps() -> void:
	var motion := get_position_delta()
	var walking := is_on_floor() and not _is_inside_cabin() and Vector2(motion.x, motion.z).length_squared() > 0.000004
	if not walking:
		distance_since_step = 0.0
		footstep_player.stop()
		previous_step_position = global_position
		return

	distance_since_step += global_position.distance_to(previous_step_position)
	previous_step_position = global_position
	if distance_since_step >= step_distance:
		distance_since_step = 0.0
		_place_footprint()
	if not footstep_player.playing:
		footstep_player.volume_db = step_volume_db
		footstep_player.play()
	footstep_player.pitch_scale = 0.78 if is_crouching else 1.0

func _is_inside_cabin() -> bool:
	return bool(world_dressing.call("is_inside_cabin", global_position))

# Leave a small boot print beside the last one.
func _place_footprint() -> void:
	var right := global_transform.basis.x.normalized()
	var step_position := global_position + right * footstep_side * 0.11
	footstep_side *= -1.0
	if not bool(world_dressing.call("can_leave_snow_print", step_position)):
		return
	var ray := PhysicsRayQueryParameters3D.create(step_position + Vector3.UP * 0.2, step_position - Vector3.UP * 1.2, 1)
	ray.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return
	var surface := hit["collider"] as Node
	if surface.name != "Ground" and surface.name != "SnowyHills" and not str(surface.name).begins_with("SnowMound"):
		return
	var position_on_snow: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	if surface.name == "Ground":
		position_on_snow.y = maxf(position_on_snow.y, float(world_dressing.call("get_drop_surface_height", position_on_snow)))
	var footprint := world_dressing.call("add_snow_print", footprint_texture, Vector2(0.27, 0.40), position_on_snow, normal, global_rotation.y) as MeshInstance3D
	footprints.append(footprint)
	if footprints.size() > MAX_FOOTPRINTS:
		var oldest: MeshInstance3D = footprints.pop_front()
		footprint_ages.erase(oldest)
		if is_instance_valid(oldest):
			oldest.queue_free()
	footprint_ages[footprint] = 0.0
