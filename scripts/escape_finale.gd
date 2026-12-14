extends Node3D

const ENGINE_FAIL := preload("res://audio/vehicle/engine_failure.mp3")
const ENGINE_RUN := preload("res://audio/vehicle/engine_running.mp3")
const DOOR_BANG := preload("res://audio/sfx/door_slam.mp3")
const GLASS_BREAK := preload("res://audio/sfx/glass_break.mp3")
const SCREAM := preload("res://audio/sfx/jumpscare.mp3")
const COUGH := preload("res://audio/sfx/cough.mp3")
const FIRESOUND := preload("res://audio/ambience/cabin_fire.mp3")
const DEATH_SOUND := preload("res://audio/sfx/frost_death.wav")
const FINALE_MONOLOGUE := "I hope Dad would've been proud of how I drove.\nOne thing's for sure. Nobody's getting me back to that cabin."
const SMOKE_LIMIT := 19.0
const IGNITION_IDLE_LIMIT := 7.0
const MIRROR_LAYER := 32
const CABIN_CHASE_STARTS: Array[Vector3] = [
	Vector3(-3.8, 0.0, -3.0),
	Vector3(-5.2, 0.0, -5.2),
	Vector3(3.75, 0.0, -3.0),
]
const UI := preload("res://scripts/ui_theme.gd")

var house
var world
var player: CharacterBody3D
var camera: Camera3D
var driver_door: StaticBody3D
var burning_cabin: Node3D
var fire_lights: Array[OmniLight3D] = []
var snowbank: Node3D
var warning: Label
var seated := false
var entering_car := false
var ignition_idle := 0.0
var ignition_busy := false
var ignition_queued := false
var attempts := 0
var glass_broken := false
var bang_delay := 0.0
var failed := false
var smoke_exposure := 0.0
var smoke_overlay: ColorRect
var interior: Node3D
var window_light: OmniLight3D
var next_scream := 0.0
var fire_texture: ImageTexture
var smoke_texture: ImageTexture
var door_hinge: Node3D
var driver_window: MeshInstance3D
var mirror_camera: Camera3D
var mirror_viewport: SubViewport

func setup(owner_script: Node) -> void:
	house = owner_script
	world = house.world_dressing
	player = house.player
	camera = player.get_node("Camera3D")
	var hud := CanvasLayer.new()
	hud.layer = 12
	add_child(hud)
	smoke_overlay = ColorRect.new()
	smoke_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	smoke_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	smoke_overlay.color = Color(0.055, 0.043, 0.04, 0.0)
	hud.add_child(smoke_overlay)
	warning = Label.new()
	warning.anchor_left = 0.16
	warning.anchor_right = 0.84
	warning.anchor_top = 0.82
	warning.anchor_bottom = 0.90
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.add_theme_font_override("font", UI.typewriter_font())
	warning.add_theme_font_size_override("font_size", 20)
	warning.add_theme_constant_override("outline_size", 6)
	hud.add_child(warning)
	warning.hide()

func handle_input(event: InputEvent) -> bool:
	if entering_car:
		if event.is_action_pressed("secondary_interact"):
			ignition_queued = true
			warning.text = "Ready to turn the key"
		return true
	if not seated:
		return false
	if event.is_action_pressed("secondary_interact"):
		if ignition_busy and attempts < 3:
			ignition_queued = true
		else:
			_try_ignition()
	return true

func _process(delta: float) -> void:
	_update_rearview()
	if not fire_lights.is_empty():
		var flicker_enabled := bool(get_node("/root/GameSettings").get("light_flicker"))
		var time := Time.get_ticks_msec() * 0.001
		for index in range(fire_lights.size()):
			fire_lights[index].light_energy = 1.8 + (0.42 * sin(time * 15.0 + index) if flicker_enabled else 0.0)
	if house.story_stage == house.StoryStage.ESCAPE_FIRE and not seated and not failed and not bool(player.get("is_dead_from_cold")):
		_update_smoke(delta)
	if not seated or attempts >= 3:
		return
	if not ignition_busy:
		ignition_idle += delta
		if ignition_idle >= IGNITION_IDLE_LIMIT:
			_fail_in_car()
			return
		if ignition_idle >= IGNITION_IDLE_LIMIT - 2.5:
			warning.text = "Start the car! Right-click"
	bang_delay -= delta
	if bang_delay <= 0.0:
		bang_delay = 1.35
		play_at(DOOR_BANG, world.car_crash.to_global(Vector3(1.0, 0.78, -0.27)), -5.0)
		_lunge_at_window()
		if not glass_broken and not ignition_busy:
			_glance_at_window(0.32)
	if glass_broken:
		next_scream -= delta
		if next_scream <= 0.0:
			next_scream = 3.2
			play_at(SCREAM, window_light.global_position, -9.0)

func _update_smoke(delta: float) -> void:
	if bool(world.is_inside_cabin(player.global_position)):
		smoke_exposure += delta
	else:
		smoke_exposure = maxf(0.0, smoke_exposure - delta * 2.4)
	smoke_overlay.color.a = smoothstep(1.0, SMOKE_LIMIT, smoke_exposure) * 0.86
	if smoke_exposure >= SMOKE_LIMIT:
		caught(true)

func wake_in_fire() -> void:
	house.sleep_sequence_running = true
	player.set("story_controls_locked", true)
	house.sleep_blackout.show()
	house.sleep_blackout.color.a = 1.0
	await get_tree().create_timer(1.5, false).timeout
	_begin_fire_scene()
	player.set("smoke_coughing", false)
	play_at(COUGH, player.global_position, 1.0)
	await get_tree().create_timer(1.1, false).timeout
	play_at(COUGH, player.global_position, -4.0)
	await get_tree().create_timer(1.8, false).timeout
	player.set("smoke_coughing", true)
	player.set("cold_cough_time_left", 1.7)
	camera.rotation.x = 0.25
	var wake := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	wake.tween_property(house.sleep_blackout, "color:a", 0.0, 2.0)
	wake.tween_property(camera, "rotation:x", 0.0, 2.0)
	await wake.finished
	house.story_stage = house.StoryStage.ESCAPE_FIRE
	house.sleep_sequence_running = false
	player.set("story_controls_locked", false)
	house._show_dialogue("What the fuck? She set the cabin on fire. I have to get to the car!")
	house._save_checkpoint()
	house._update_mission()

func restore_fire() -> void:
	_begin_fire_scene()
	player.set("story_controls_locked", false)

func _begin_fire_scene() -> void:
	_make_cabin_fire()
	_make_driver_door()
	player.set("smoke_coughing", true)
	player.set("cold_cough_time_left", 0.1)
	world.finale_chase_waiting = true
	world.spawn_night_figure(CABIN_CHASE_STARTS.pick_random())

func update_chase() -> void:
	if not entering_car and not seated and not failed and not bool(world.is_inside_cabin(player.global_position)):
		world.finale_chase_waiting = false

func _make_driver_door() -> void:
	if is_instance_valid(driver_door):
		return
	driver_door = world.call("_add_collision_box", world.car_crash, "EscapeDriverDoor", Vector3(0.16, 1.0, 1.12), Vector3(0.975, 0.78, -0.23))
	driver_door.collision_layer = 2
	driver_door.collision_mask = 0
	driver_door.add_to_group("interactable")
	driver_door.add_to_group("escape_driver_door")

func enter_car() -> void:
	if entering_car or seated or failed or house.story_stage != house.StoryStage.ESCAPE_FIRE:
		return
	if not bool(player.call("has_inventory_item", "car_keys")):
		house._show_dialogue("I need the keys before I can leave.")
		return
	house.close_phone()
	entering_car = true
	warning.text = "Right-click to turn the key"
	warning.show()
	player.set("smoke_coughing", false)
	player.set("story_controls_locked", true)
	player.velocity = Vector3.ZERO
	player.get_node("FootstepAudio").stop()
	world.finale_chase_waiting = true
	world.finish_night_chase()
	var car := world.car_crash as Node3D
	_prepare_car_interior(car)
	var outside := car.to_global(Vector3(1.4, player.global_position.y - car.global_position.y, -0.26))
	var toward_door := car.to_global(Vector3(0.68, 1.02, -0.20)) - camera.global_position
	var facing := atan2(-toward_door.x, -toward_door.z)
	var approach := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	approach.tween_property(player, "global_position", outside, 0.30)
	approach.tween_property(player, "rotation:y", lerp_angle(player.rotation.y, facing, 1.0), 0.30)
	approach.tween_property(camera, "rotation", Vector3(-0.08, 0, 0), 0.30)
	await approach.finished
	play_at(world.DOOR_CREAK, door_hinge.global_position, -3.0)
	var open := create_tween().set_trans(Tween.TRANS_SINE)
	open.tween_property(door_hinge, "rotation:y", -1.14, 0.35)
	await open.finished
	var duck := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	duck.tween_property(camera, "position:y", car.to_global(Vector3(0.0, 1.15, 0.0)).y - outside.y, 0.22)
	duck.tween_property(camera, "rotation", Vector3(-0.16, 0, -0.09), 0.22)
	await duck.finished
	var enter := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	enter.tween_property(player, "global_position", car.to_global(Vector3(0.47, 1.15, -0.26)), 0.34)
	enter.tween_property(camera, "position:y", 0.0, 0.34)
	await enter.finished
	var settle := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	settle.tween_property(player, "global_position", car.to_global(Vector3(0.34, 1.24, -0.45)), 0.26)
	settle.tween_property(player, "rotation:y", lerp_angle(player.rotation.y, car.rotation.y + PI, 1.0), 0.26)
	settle.tween_property(camera, "rotation", Vector3(-0.09, 0, 0), 0.26)
	await settle.finished
	var close := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	close.tween_property(door_hinge, "rotation:y", 0.0, 0.32)
	await close.finished
	play_at(DOOR_BANG, door_hinge.global_position, -10.0)
	world.spawn_night_figure(car.to_global(Vector3(1.76, -0.08, -0.23)))
	entering_car = false
	seated = true
	ignition_idle = 0.0
	bang_delay = 0.85
	_glance_at_window(0.48)
	warning.text = "Right-click to start the car"
	warning.show()
	_run_queued_ignition()

func _seat_player() -> void:
	var car := world.car_crash as Node3D
	player.global_position = car.to_global(Vector3(0.34, 1.24, -0.45))
	player.rotation = Vector3(0, car.rotation.y + PI, 0)
	camera.position = Vector3.ZERO
	camera.rotation = Vector3(-0.09, 0.0, 0.0)
	_prepare_car_interior(car)

func _prepare_car_interior(car: Node3D) -> void:
	if is_instance_valid(interior):
		return
	var glass := car.get_node("SlopingWindows") as MeshInstance3D
	var tinted := glass.get_active_material(0).duplicate() as StandardMaterial3D
	tinted.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinted.albedo_color.a = 0.19
	tinted.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.material_override = tinted
	_remove_driver_glass(glass)
	_open_front_footwell(car.get_node("Body"))
	camera.fov = 80.0
	var handle := player.get("flashlight_model") as Node3D
	handle.hide()
	player.set("seated_in_car", true)
	(player.get("flashlight") as SpotLight3D).hide()
	(player.get("shovel_view_model") as Node3D).hide()
	smoke_overlay.color.a = 0.0
	_build_car_interior(car)
	_build_animated_door(car, tinted)
	_build_rearview(car)

func _open_front_footwell(body: MeshInstance3D) -> void:
	var original := body.mesh
	var data := original.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, vertices.size(), 3):
		var a := vertices[i]
		var b := vertices[i + 1]
		var c := vertices[i + 2]
		var low_z := minf(a.z, minf(b.z, c.z))
		var high_z := maxf(a.z, maxf(b.z, c.z))
		var low_y := minf(a.y, minf(b.y, c.y))
		var low_x := minf(a.x, minf(b.x, c.x))
		var in_door_section := low_z >= -0.651 and high_z <= 0.721
		var driver_side := low_x > 0.74 and low_y >= 0.54
		if in_door_section and (low_y > 0.95 or driver_side):
			continue
		surface.add_vertex(a)
		surface.add_vertex(b)
		surface.add_vertex(c)
	surface.generate_normals()
	surface.set_material(original.surface_get_material(0))
	body.mesh = surface.commit()

func _build_animated_door(car: Node3D, glass_material: StandardMaterial3D) -> void:
	door_hinge = Node3D.new()
	door_hinge.name = "DriverDoorHinge"
	door_hinge.position = Vector3(0.86, 0.0, 0.70)
	car.add_child(door_hinge)
	var outer := world.call("_make_material", Color("#37434a"), 0.66) as StandardMaterial3D
	var upholstery := world.call("_make_material", Color("#373133"), 0.84) as StandardMaterial3D
	world.call("_add_rounded_box", door_hinge, "DoorShell", Vector3(0.13, 0.46, 1.34), Vector3(0, 0.77, -0.675), 0.033, outer)
	world.call("_add_rounded_box", door_hinge, "Armrest", Vector3(0.12, 0.075, 0.6), Vector3(-0.1, 0.91, -0.61), 0.025, upholstery)
	var window := SurfaceTool.new()
	window.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in [
		Vector3(-0.02, 0.97, -0.46), Vector3(-0.21, 1.37, -0.50), Vector3(-0.21, 1.37, -1.26),
		Vector3(-0.02, 0.97, -0.46), Vector3(-0.21, 1.37, -1.26), Vector3(-0.02, 0.97, -1.33)
	]:
		window.add_vertex(point)
	window.generate_normals()
	window.set_material(glass_material)
	driver_window = MeshInstance3D.new()
	driver_window.mesh = window.commit()
	door_hinge.add_child(driver_window)

func _build_rearview(car: Node3D) -> void:
	mirror_viewport = SubViewport.new()
	mirror_viewport.size = Vector2i(256, 80)
	mirror_viewport.world_3d = car.get_world_3d()
	mirror_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(mirror_viewport)
	mirror_camera = Camera3D.new()
	mirror_camera.fov = 58.0
	mirror_camera.cull_mask &= ~MIRROR_LAYER
	mirror_viewport.add_child(mirror_camera)
	mirror_camera.make_current()
	var frame := interior.get_node("RearviewMirror") as MeshInstance3D
	var face := MeshInstance3D.new()
	face.layers = MIRROR_LAYER
	face.position = Vector3(0, 0, -0.022)
	face.rotation.y = PI
	var mirror := QuadMesh.new()
	mirror.size = Vector2(0.253, 0.044)
	var reflective := StandardMaterial3D.new()
	reflective.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	reflective.albedo_texture = mirror_viewport.get_texture()
	reflective.uv1_scale.x = -1.0
	reflective.uv1_offset.x = 1.0
	mirror.material = reflective
	face.mesh = mirror
	frame.add_child(face)
	_update_rearview()

func _update_rearview() -> void:
	if not is_instance_valid(mirror_camera):
		return
	var car := world.car_crash as Node3D
	var eye := car.to_global(Vector3(0, 1.45, -1.48))
	mirror_camera.global_position = eye
	mirror_camera.look_at(eye - car.global_basis.z * 6.0 - Vector3.UP * 0.35)

func _build_car_interior(car: Node3D) -> void:
	if is_instance_valid(interior):
		return
	interior = Node3D.new()
	interior.name = "DriverInterior"
	car.add_child(interior)
	var dash := world.call("_make_material", Color("#2d3134"), 0.92) as StandardMaterial3D
	var seat := world.call("_make_material", Color("#474043"), 0.93) as StandardMaterial3D
	var trim := world.call("_make_material", Color("#829195"), 0.51) as StandardMaterial3D
	var black := world.call("_make_material", Color("#171b1d"), 0.78) as StandardMaterial3D
	var rubber := world.call("_make_material", Color("#222426"), 0.96) as StandardMaterial3D
	var vinyl := world.call("_make_material", Color("#555056"), 0.92) as StandardMaterial3D
	var lit := world.call("_make_material", Color("#6aab98"), 0.5) as StandardMaterial3D
	lit.emission_enabled = true
	lit.emission = Color("#659e90")
	lit.emission_energy_multiplier = 0.55
	world.call("_add_rounded_box", interior, "Dashboard", Vector3(1.35, 0.22, 0.37), Vector3(0.0, 0.99, 0.55), 0.045, dash)
	world.call("_add_rounded_box", interior, "DashboardPad", Vector3(1.30, 0.058, 0.34), Vector3(0, 1.105, 0.58), 0.024, vinyl)
	world.call("_add_rounded_box", interior, "InstrumentCluster", Vector3(0.44, 0.158, 0.15), Vector3(0.34, 1.125, 0.405), 0.036, black)
	world.call("_add_rounded_box", interior, "InstrumentHood", Vector3(0.47, 0.062, 0.19), Vector3(0.34, 1.202, 0.397), 0.026, dash)
	world.call("_add_rounded_box", interior, "Glovebox", Vector3(0.42, 0.12, 0.047), Vector3(-0.40, 0.973, 0.351), 0.017, vinyl)
	world.call("_add_box", interior, "GloveboxLatch", Vector3(0.082, 0.018, 0.013), Vector3(-0.40, 0.995, 0.321), trim)
	_add_center_stack(interior, black, trim, lit)
	world.call("_add_rounded_box", interior, "PassengerSeat", Vector3(0.42, 0.56, 0.19), Vector3(-0.34, 1.03, -0.65), 0.058, seat)
	world.call("_add_box", interior, "Console", Vector3(0.18, 0.14, 0.59), Vector3(0.0, 0.93, 0.02), dash)
	world.call("_add_box", interior, "GearLever", Vector3(0.034, 0.13, 0.034), Vector3(0.0, 1.06, 0.08), trim)
	world.call("_add_rounded_box", interior, "GearKnob", Vector3(0.063, 0.046, 0.054), Vector3(0, 1.13, 0.08), 0.018, black)
	world.call("_add_rounded_box", interior, "RearviewMirror", Vector3(0.28, 0.059, 0.038), Vector3(0, 1.36, 0.31), 0.013, dash)
	world.call("_add_box", interior, "MirrorMount", Vector3(0.03, 0.08, 0.027), Vector3(0, 1.41, 0.326), dash)
	world.call("_add_box", interior, "CabinFloor", Vector3(1.55, 0.09, 1.37), Vector3(0, 0.66, 0.035), dash)
	world.call("_add_rounded_box", interior, "PassengerFootwell", Vector3(0.56, 0.046, 0.55), Vector3(-0.33, 0.716, 0.15), 0.02, seat)
	world.call("_add_rounded_box", interior, "DriverSeat", Vector3(0.48, 0.16, 0.39), Vector3(0.34, 0.82, -0.42), 0.045, seat)
	world.call("_add_rounded_box", interior, "PassengerSeatBase", Vector3(0.48, 0.16, 0.39), Vector3(-0.34, 0.82, -0.42), 0.045, seat)
	for x in [-0.53, -0.15]:
		world.call("_add_rounded_box", interior, "SeatBolster", Vector3(0.071, 0.42, 0.09), Vector3(x, 1.035, -0.56), 0.026, vinyl)
	world.call("_add_rounded_box", interior, "Headrest", Vector3(0.27, 0.13, 0.14), Vector3(-0.34, 1.34, -0.65), 0.035, seat)
	world.call("_add_box", interior, "WindshieldHeader", Vector3(1.10, 0.064, 0.085), Vector3(0, 1.412, 0.31), black)
	for x in [-0.615, 0.615]:
		var windshield_post := world.call("_add_rounded_box", interior, "WindshieldPost", Vector3(0.073, 0.065, 0.52), Vector3(x, 1.251, 0.485), 0.020, black) as Node3D
		windshield_post.rotation.x = 0.65
	var wiper := world.call("_add_box", interior, "Wiper", Vector3(0.43, 0.015, 0.023), Vector3(-0.24, 1.022, 0.79), black) as Node3D
	wiper.rotation.y = -0.15
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.143
	wheel.outer_radius = 0.173
	wheel.material = rubber
	var steering := MeshInstance3D.new()
	steering.name = "SteeringWheel"
	steering.mesh = wheel
	steering.position = Vector3(0.34, 1.086, 0.158)
	steering.rotation.x = PI * 0.4
	interior.add_child(steering)
	var hub := world.call("_add_rounded_box", steering, "WheelHub", Vector3(0.145, 0.043, 0.095), Vector3.ZERO, 0.016, dash) as Node3D
	world.call("_add_box", steering, "WheelSpoke", Vector3(0.30, 0.024, 0.031), Vector3.ZERO, black)
	world.call("_add_box", steering, "WheelSpoke", Vector3(0.031, 0.024, 0.137), Vector3(0, 0, 0.066), black)
	world.call("_add_box", hub, "WheelBadge", Vector3(0.029, 0.008, 0.023), Vector3(0, -0.024, 0), trim)
	var needle := world.call("_make_material", Color("#aa4228"), 0.6) as StandardMaterial3D
	_add_gauge(interior, Vector3(0.247, 1.131, 0.322), 0.056, black, trim, lit, needle, -0.65)
	_add_gauge(interior, Vector3(0.436, 1.131, 0.322), 0.056, black, trim, lit, needle, 0.72)
	world.call("_add_box", interior, "Odometer", Vector3(0.061, 0.016, 0.006), Vector3(0.341, 1.111, 0.322), lit)
	for x in [-0.71, 0.71]:
		world.call("_add_rounded_box", interior, "InnerDoorTrim", Vector3(0.065, 0.22, 1.22), Vector3(x, 0.94, -0.18), 0.026, seat)
	var instrument_light := OmniLight3D.new()
	instrument_light.light_color = Color("#a6bac9")
	instrument_light.light_energy = 0.48
	instrument_light.omni_range = 1.7
	instrument_light.position = Vector3(0.16, 1.29, -0.38)
	interior.add_child(instrument_light)
	window_light = OmniLight3D.new()
	window_light.light_color = Color("#c4d6eb")
	window_light.light_energy = 1.25
	window_light.omni_range = 2.45
	window_light.position = Vector3(0.83, 1.42, -0.28)
	interior.add_child(window_light)

func _add_center_stack(dashboard: Node3D, black: StandardMaterial3D, trim: StandardMaterial3D, display: StandardMaterial3D) -> void:
	for x in [-0.075, 0.075]:
		world.call("_add_box", dashboard, "Vent", Vector3(0.113, 0.051, 0.013), Vector3(x, 1.065, 0.355), black)
		for slat in range(3):
			world.call("_add_box", dashboard, "VentSlat", Vector3(0.099, 0.004, 0.007), Vector3(x, 1.048 + slat * 0.014, 0.345), trim)
	world.call("_add_rounded_box", dashboard, "RadioFace", Vector3(0.27, 0.084, 0.034), Vector3(0.0, 0.988, 0.338), 0.014, black)
	world.call("_add_box", dashboard, "RadioDisplay", Vector3(0.105, 0.022, 0.008), Vector3(-0.035, 1.002, 0.319), display)
	for x in [-0.10, 0.0, 0.10]:
		var knob := world.call("_add_round_detail", dashboard, "DashboardKnob", Vector3(x, 0.934, 0.327), 0.017, 0.012, trim) as Node3D
		knob.rotation.x = PI * 0.5

func _add_gauge(parent: Node3D, location: Vector3, radius: float, face: StandardMaterial3D, bezel: StandardMaterial3D, markings: StandardMaterial3D, needle: StandardMaterial3D, angle: float) -> void:
	var ring := world.call("_add_round_detail", parent, "GaugeBezel", location, radius, 0.008, bezel) as Node3D
	ring.rotation.x = PI * 0.5
	var dial := world.call("_add_round_detail", parent, "GaugeDial", location - Vector3(0, 0, 0.005), radius - 0.006, 0.006, face) as Node3D
	dial.rotation.x = PI * 0.5
	for tick in range(9):
		var rotation := lerpf(-2.25, 2.25, tick / 8.0)
		var offset := Vector3(-sin(rotation), cos(rotation), 0.0) * (radius - 0.014)
		var mark := world.call("_add_box", parent, "DialMark", Vector3(0.003, 0.008, 0.002), location + offset - Vector3(0, 0, 0.010), markings) as Node3D
		mark.rotation.z = rotation
	var pointer := world.call("_add_box", parent, "DialNeedle", Vector3(0.003, 0.033, 0.002), location + Vector3(-sin(angle), cos(angle), 0.0) * 0.013 - Vector3(0, 0, 0.011), needle) as Node3D
	pointer.rotation.z = angle

func _glance_at_window(duration: float) -> void:
	var car := world.car_crash as Node3D
	var target := car.to_global(Vector3(1.78, 1.43, -0.10))
	if is_instance_valid(world.night_figure) and not world.night_figure.emerging:
		target = world.night_figure.face_position()
	var look := camera.global_transform.looking_at(target, Vector3.UP)
	var angle := (player.global_basis.inverse() * look.basis).get_euler()
	var glance := create_tween().set_trans(Tween.TRANS_SINE)
	glance.tween_property(camera, "rotation", angle, 0.25)
	glance.tween_interval(duration)
	glance.tween_property(camera, "rotation", Vector3(-0.09, 0.0, 0.0), 0.43)

func _lunge_at_window() -> void:
	var figure := world.night_figure as Node3D
	if not is_instance_valid(figure) or world.night_figure.emerging:
		return
	var car := world.car_crash as Node3D
	var waiting_position := car.to_global(Vector3(1.76, -0.08, -0.23))
	var strike_position := car.to_global(Vector3(1.31, -0.08, -0.20))
	var motion := create_tween().set_trans(Tween.TRANS_SINE)
	motion.tween_property(figure, "global_position", strike_position, 0.17)
	motion.tween_property(figure, "global_position", waiting_position, 0.39)

func _try_ignition() -> void:
	if ignition_busy or attempts >= 3:
		return
	ignition_busy = true
	ignition_idle = 0.0
	attempts += 1
	if attempts < 3:
		play_at(ENGINE_FAIL, world.car_crash.to_global(Vector3(0, 0.7, 1.25)))
		warning.text = "The engine won't start..."
		await get_tree().create_timer(1.6, false).timeout
		if attempts == 2:
			_break_window()
			await get_tree().create_timer(1.05, false).timeout
		warning.text = "Right-click to try again"
		ignition_busy = false
		_run_queued_ignition()
		return
	warning.text = "The engine's running!"
	house.story_stage = house.StoryStage.CAR_STARTED
	house._save_checkpoint()
	await get_tree().create_timer(0.42, false).timeout
	_drive_out()

func _run_queued_ignition() -> void:
	if ignition_queued:
		ignition_queued = false
		_try_ignition()

func _break_window() -> void:
	if glass_broken:
		return
	glass_broken = true
	next_scream = 2.8
	_lunge_at_window()
	var car := world.car_crash as Node3D
	var impact := car.to_global(Vector3(0.8, 1.12, -0.28))
	_glance_at_window(0.53)
	play_at(GLASS_BREAK, impact, 0.0)
	play_at(SCREAM, impact + Vector3.UP * 0.25, -2.0)
	driver_window.hide()
	_burst(impact, Color(0.62, 0.83, 0.88, 0.84), 22, 0.04)

func _fail_in_car() -> void:
	ignition_busy = true
	_break_window()
	warning.hide()
	var figure := world.night_figure as Node3D
	if is_instance_valid(figure):
		if world.night_figure.animations.has_animation(&"attack"):
			world.night_figure.animations.play(&"attack", 0.15)
		await get_tree().create_timer(0.42, false).timeout
	seated = false
	caught()

func _remove_driver_glass(glass: MeshInstance3D) -> void:
	var surface := glass.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var glass_mesh := SurfaceTool.new()
	glass_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, vertices.size(), 3):
		if vertices[i].x > 0.57 and vertices[i + 1].x > 0.57 and vertices[i + 2].x > 0.57:
			continue
		for vertex in range(3):
			glass_mesh.add_vertex(vertices[i + vertex])
	glass_mesh.generate_normals()
	glass.mesh = glass_mesh.commit()

func resume_drive() -> void:
	world.finale_chase_waiting = true
	player.set("story_controls_locked", true)
	_seat_player()
	driver_window.hide()
	_drive_out()

func _drive_out() -> void:
	seated = false
	warning.hide()
	world.finish_night_chase()
	var car := world.car_crash as Node3D
	var sound := play_at(ENGINE_RUN, car.global_position)
	sound.reparent(car)
	car.collision_layer = 0
	var rally := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_make_road_snowbank()
	var destination := Vector3(49.0, 1.6, car.global_position.z)
	rally.tween_method(_drive_frame, car.global_position, destination, 4.6)
	await rally.finished
	house.story_stage = house.StoryStage.ESCAPED
	house._save_checkpoint()
	show_end()

func _drive_frame(location: Vector3) -> void:
	var car := world.car_crash as Node3D
	car.global_position = location
	if is_instance_valid(snowbank) and car.global_position.x + 2.0 >= snowbank.global_position.x:
		_burst(snowbank.global_position + Vector3.UP * 0.17, Color("#d3e1ef"), 42, 0.095)
		play_at(DOOR_BANG, snowbank.global_position, -7.0)
		snowbank.queue_free()
		snowbank = null
	if location.x > 44.0:
		house.sleep_blackout.show()
		house.sleep_blackout.color.a = clampf((location.x - 44.0) / 5.0, 0.0, 1.0)
	player.global_position = car.to_global(Vector3(0.34, 1.24, -0.45))

func _make_road_snowbank() -> void:
	snowbank = MeshInstance3D.new()
	snowbank.mesh = world.call("_make_snow_drift", Vector3(1.12, 0.85, 3.4), 2.6)
	add_child(snowbank)
	snowbank.global_position = Vector3(35.5, 0.0, world.car_crash.global_position.z)

func caught(from_smoke: bool = false, pursuer: Node3D = null) -> void:
	if failed or seated:
		return
	failed = true
	player.set("story_controls_locked", true)
	house.close_phone()
	if is_instance_valid(pursuer):
		player.velocity = Vector3.ZERO
		(player.get_node("FootstepAudio") as AudioStreamPlayer3D).stop()
		await house.play_sister_catch(pursuer, camera)
	else:
		play_at(COUGH if from_smoke else SCREAM, player.global_position, -3.0)
	house.sleep_blackout.show()
	play_at(DEATH_SOUND, player.global_position, -2.0)
	var fade := create_tween()
	fade.parallel().tween_property(camera, "rotation:z", -0.82, 0.65)
	fade.tween_property(house.sleep_blackout, "color:a", 1.0, 0.65)
	await fade.finished
	if from_smoke:
		house.night_death_label.text = "You suffocated in the smoke."
		house.night_death_label.show()
		await get_tree().create_timer(2.0, false).timeout
	get_tree().reload_current_scene()

func show_end() -> void:
	house.sleep_sequence_running = true
	player.set("story_controls_locked", true)
	house.sleep_blackout.show()
	house.sleep_blackout.color.a = 1.0
	var layout := VBoxContainer.new()
	layout.name = "EscapeEnd"
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 28.0
	layout.offset_right = -28.0
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 22)
	house.sleep_blackout.add_child(layout)
	var heading := Label.new()
	heading.text = "You escaped."
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", UI.title_font())
	heading.add_theme_font_size_override("font_size", 48)
	heading.add_theme_color_override("font_color", Color("#e6ddd0"))
	layout.add_child(heading)
	var monologue := Label.new()
	monologue.text = FINALE_MONOLOGUE
	monologue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	monologue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	monologue.add_theme_font_override("font", UI.typewriter_font())
	monologue.add_theme_font_size_override("font_size", 20)
	layout.add_child(monologue)
	var menu := Button.new()
	menu.text = "MAIN MENU"
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu.custom_minimum_size = Vector2(180, 44)
	menu.add_theme_font_override("font", UI.typewriter_font())
	menu.add_theme_font_size_override("font_size", 20)
	layout.add_child(menu)
	menu.modulate.a = 0.0
	menu.disabled = true
	await get_tree().create_timer(5.5, false).timeout
	menu.modulate.a = 1.0
	menu.disabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.grab_focus()
	await menu.pressed
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func play_at(stream: AudioStream, location: Vector3, volume: float = 0.0) -> AudioStreamPlayer3D:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.bus = "Effects"
	sound.volume_db = volume
	sound.unit_size = 5.0
	add_child(sound)
	sound.global_position = location
	sound.finished.connect(sound.queue_free)
	sound.play()
	return sound

func _make_cabin_fire() -> void:
	if is_instance_valid(burning_cabin):
		return
	burning_cabin = Node3D.new()
	burning_cabin.name = "BurningCabin"
	add_child(burning_cabin)
	fire_texture = world.call("make_fire_texture")
	smoke_texture = _make_smoke_texture()
	for location in [
		Vector3(-3.5, 0.8, -8.25), Vector3(4.6, 0.6, -8.8),
		Vector3(-4.8, 0.5, -12.2), Vector3(4.7, 0.8, -13.0),
		Vector3(-2.8, 0.95, -15.9), Vector3(2.5, 0.6, -15.7),
		Vector3(-2.7, 3.5, -11.2), Vector3(2.55, 3.6, -13.4)
	]:
		_fire_column(location, false)
		_fire_column(location + Vector3.UP * 1.3, true)
	for location in [Vector3(-2.95, 0.36, -10.5), Vector3(2.3, 0.45, -11.4), Vector3(1.85, 1.0, -14.3), Vector3(-1.8, 0.2, -14.5)]:
		_fire_column(location, false)
		_fire_column(location + Vector3.UP * 0.8, true)
	for location in [Vector3(-2.4, 1.8, -8.2), Vector3(2.0, 1.5, -13.4), Vector3(0.0, 3.8, -11.7)]:
		var glow := OmniLight3D.new()
		glow.light_color = Color("#ff8b43")
		glow.omni_range = 10.0
		glow.light_energy = 1.8
		burning_cabin.add_child(glow)
		glow.global_position = location
		fire_lights.append(glow)
	var loop := FIRESOUND.duplicate() as AudioStreamMP3
	loop.loop = true
	play_at(loop, Vector3(0, 1.4, -12), -3.0)

func _fire_column(location: Vector3, smoke: bool) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = smoke_texture if smoke else fire_texture
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	var puff := QuadMesh.new()
	puff.material = material
	puff.size = Vector2(3.2, 2.9) if smoke else Vector2(1.24, 2.1)
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3(0.12, 1, 0.08)
	motion.spread = 20
	motion.initial_velocity_min = 0.9 if smoke else 1.15
	motion.initial_velocity_max = 2.4 if smoke else 2.9
	motion.gravity = Vector3(0.2, 0.45, 0.0)
	motion.scale_min = 0.5
	motion.scale_max = 1.35
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.68, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.72), Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	motion.color_ramp = ramp
	var particles := GPUParticles3D.new()
	particles.amount = 13 if smoke else 22
	particles.lifetime = 3.4 if smoke else 1.15
	particles.preprocess = 2.0
	particles.draw_pass_1 = puff
	particles.process_material = motion
	particles.visibility_aabb = AABB(Vector3(-5, -2, -5), Vector3(10, 13, 10))
	burning_cabin.add_child(particles)
	particles.global_position = location

func _make_smoke_texture() -> ImageTexture:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 882
	noise.frequency = 0.10
	for y in range(64):
		for x in range(64):
			var point := Vector2(x, y) / 31.5 - Vector2.ONE
			var density := (1.0 - smoothstep(0.16, 0.96, point.length())) * (0.64 + noise.get_noise_2d(x, y) * 0.46)
			image.set_pixel(x, y, Color(0.22, 0.195, 0.18, density * 0.47))
	return ImageTexture.create_from_image(image)

func _burst(location: Vector3, color: Color, count: int, radius: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var chunk := BoxMesh.new()
	chunk.size = Vector3(radius * 1.4, radius * 0.62, radius * 1.2)
	chunk.material = material
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3(1.0, 0.68, 0.0)
	motion.spread = 80
	motion.initial_velocity_min = 0.9
	motion.initial_velocity_max = 4.6
	motion.gravity = Vector3(0, -5.0, 0)
	var burst := GPUParticles3D.new()
	burst.emitting = false
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = count
	burst.lifetime = 1.25
	burst.process_material = motion
	burst.draw_pass_1 = chunk
	add_child(burst)
	burst.global_position = location
	burst.finished.connect(burst.queue_free)
	burst.emitting = true
