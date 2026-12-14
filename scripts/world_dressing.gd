extends Node3D

signal night_pursuer_caught_player

const NIGHT_PURSUER := preload("res://scripts/night_pursuer.gd")
const CHASE_MUSIC: AudioStream = preload("res://audio/music/dark_drone_loop.ogg")
const SHOVEL_MODEL: PackedScene = preload("res://assets/models/external/shovel.glb")
const SNOWMAN_MODEL: PackedScene = preload("res://assets/models/external/snowman.glb")
const OUTHOUSE_MODEL: PackedScene = preload("res://assets/models/external/outhouse.glb")
const OUTHOUSE_LATCH_MODEL: PackedScene = preload("res://assets/models/external/outhouse_latch.glb")
const TOILET_MODEL: PackedScene = preload("res://assets/models/external/toilet.glb")
const WALL_HOOK_MODEL: PackedScene = preload("res://assets/models/external/wall_hook.glb")
const RADIO_JAZZ: AudioStream = preload("res://audio/ambience/radio_jazz.mp3")
const RADIO_STATIC: AudioStream = preload("res://audio/ambience/radio_static.wav")
const KIDS_LAUGH: AudioStream = preload("res://audio/sfx/children_laughing.mp3")
const DOOR_CREAK: AudioStream = preload("res://audio/sfx/wooden_door_open.mp3")
const DOOR_JUMPSCARE: AudioStream = preload("res://audio/sfx/door_scare.mp3")
const DOOR_KNOCK: AudioStream = preload("res://audio/sfx/heavy_door_knock.mp3")
const SNOW_SHOVEL_SOUND: AudioStream = preload("res://audio/sfx/snow_scoop.wav")
const FIRE_BURN_SOUND: AudioStream = preload("res://audio/ambience/stove_fire.mp3")
const TV_HISS: AudioStream = preload("res://audio/ambience/radio_static.wav")
const TV_FEED_SCRIPT: Script = preload("res://scripts/tv_feed.gd")
const GROUND_SIZE := 88.0
const FOREST_ROAD_Z := -33.0
const FOREST_ROAD_HALF_WIDTH := 3.5
const CAR_CRASH_POSITION := Vector3(14.8, 0.04, -30.7)
const READY_CAR_POSITION := Vector3(18.3, 0.08, FOREST_ROAD_Z)
const CAR_CRASH_SOUND: AudioStream = preload("res://audio/vehicle/car_crash.mp3")
const CRASH_AFTERMATH_SOUND: AudioStream = preload("res://audio/vehicle/crash_aftermath.wav")
const FIRE_LOG_COUNT := 3
const REQUIRED_SNOW_SCOOPS := 3
const WARDROBE_BLOCKER_LAYER := 4
const DROPPED_ITEM_LAYER := 8
const FIREWOOD_PATH_POINTS := [
	Vector3(0.1, 0.0, -7.3), Vector3(1.4, 0.0, -7.3), Vector3(2.7, 0.0, -7.3),
	Vector3(4.0, 0.0, -7.3), Vector3(5.2, 0.0, -7.3), Vector3(5.5, 0.0, -8.5),
	Vector3(5.5, 0.0, -10.1), Vector3(5.5, 0.0, -11.7), Vector3(5.5, 0.0, -13.3),
	Vector3(5.5, 0.0, -14.9), Vector3(5.4, 0.0, -16.1), Vector3(4.8, 0.0, -17.2)
]
const LANTERN_PATH_POINTS := [
	Vector3(4.8, 0.0, -17.2), Vector3(6.2, 0.0, -16.4), Vector3(7.8, 0.0, -15.6), Vector3(9.2, 0.0, -14.2),
	Vector3(10.5, 0.0, -12.7), Vector3(11.8, 0.0, -12.7),
	Vector3(13.8, 0.0, -12.0), Vector3(15.7, 0.0, -10.2), Vector3(17.7, 0.0, -8.8), Vector3(20.0, 0.0, -8.0)
]

var wood_dark: StandardMaterial3D
var wood_light: StandardMaterial3D
var log_light: StandardMaterial3D
var log_dark: StandardMaterial3D
var wood_floor_a: StandardMaterial3D
var wood_floor_b: StandardMaterial3D
var roof_material: StandardMaterial3D
var snow_material: StandardMaterial3D
var pine_material: StandardMaterial3D
var tree_branch_shapes: Array[Shape3D] = []
var fir_material: StandardMaterial3D
var tree_snow_material: StandardMaterial3D
var glass_material: StandardMaterial3D
var door_material: StandardMaterial3D
var stone_material: StandardMaterial3D
var metal_material: StandardMaterial3D
var mattress_material: StandardMaterial3D
var blanket_material: StandardMaterial3D
var ice_material: StandardMaterial3D
var tv_screen_material: StandardMaterial3D
var lamp_bulb_on: StandardMaterial3D
var lamp_bulb_off: StandardMaterial3D
var cabin_light: OmniLight3D
var cabin_bulb: MeshInstance3D
var front_door_pivot: Node3D
var door_creak_player: AudioStreamPlayer
var door_scare_player: AudioStreamPlayer
var door_knock_player: AudioStreamPlayer3D
var outhouse_door_pivot: Node3D
var outhouse_door: StaticBody3D
var outhouse_latch_body: StaticBody3D
var outhouse_latch_model: Node3D
var outhouse_creak_player: AudioStreamPlayer
var nightstand_drawer: StaticBody3D
var nightstand_drawer_tween: Tween
var wardrobe_left_door: Node3D
var wardrobe_right_door: Node3D
var wardrobe_front_blocker: StaticBody3D
var wardrobe_door_tween: Tween
var wardrobe_door_creak_player: AudioStreamPlayer3D
var television_body: StaticBody3D
var television_screen: MeshInstance3D
var television_audio: AudioStreamPlayer3D
var tv_feed_viewport: SubViewport
var tv_feed_node: Node2D
var outhouse_snow: StaticBody3D
var outhouse_snow_visual: Node3D
var snow_scoop_player: AudioStreamPlayer3D
var snow_scoops_taken := 0
var front_door_open := false
var front_door_jumpscare_played := false
var outhouse_door_open := false
var outhouse_door_target := 0.0
var outhouse_latch_released := false
var cabin_light_enabled := false
var drawer_open := false
var wardrobe_open := false
var television_on := false
var lamp_countdown := 0.0
var lamp_blink_count := 0
var lamp_is_flickering := false
var night_horror_mode := false
var night_footprints: Array[MeshInstance3D] = []
var print_materials: Dictionary = {}
var sister_scarf: StaticBody3D
var shelf_books: Array[MeshInstance3D] = []
var car_crash: StaticBody3D
var car_pull_handle: StaticBody3D
var pond_ice: MeshInstance3D
var pond_snow_bank: MeshInstance3D
var pond_opening: Node3D
var night_figure: NIGHT_PURSUER
var finale_chase_waiting := false
var chase_music: AudioStreamPlayer
var front_door_tween: Tween
var night_environment: Environment
var random := RandomNumberGenerator.new()

func _ready() -> void:
	random.randomize()
	night_environment = get_viewport().world_3d.environment
	if night_environment:
		night_environment.ambient_light_energy = 0.1
		night_environment.fog_mode = Environment.FOG_MODE_DEPTH
		night_environment.fog_depth_begin = 4.0
		night_environment.fog_depth_end = 21.0
		night_environment.fog_depth_curve = 1.1
		night_environment.fog_density = 0.94
		night_environment.volumetric_fog_density = 0.045
	door_scare_player = AudioStreamPlayer.new()
	door_scare_player.name = "DoorJumpScare"
	door_scare_player.stream = DOOR_JUMPSCARE
	door_scare_player.volume_db = -8.0
	add_child(door_scare_player)
	_create_materials()
	_create_forest()
	_create_forest_road()
	_create_boundary_fences()
	_create_cabin()
	_create_woodpile()
	_create_sister_scarf()
	_create_outdoor_details()
	for sound_node_2d in find_children("*", "AudioStreamPlayer", true, false):
		var audio_2d := sound_node_2d as AudioStreamPlayer
		if audio_2d:
			audio_2d.bus = "Effects"
	for sound_node_3d in find_children("*", "AudioStreamPlayer3D", true, false):
		var audio_3d := sound_node_3d as AudioStreamPlayer3D
		if audio_3d:
			audio_3d.bus = "Effects"
	_create_chase_music()
	lamp_countdown = random.randf_range(8.0, 14.0)
	_expand_ground()
	_create_map_boundary()

func _create_chase_music() -> void:
	# Raise the quiet parts of the track and limit peaks on a bus routed through Music.
	var chase_bus := AudioServer.get_bus_index("Chase Music")
	if chase_bus < 0:
		AudioServer.add_bus()
		chase_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(chase_bus, "Chase Music")
		AudioServer.set_bus_send(chase_bus, "Music")
		var compressor := AudioEffectCompressor.new()
		compressor.threshold = -18.0
		compressor.ratio = 6.0
		compressor.attack_us = 300.0
		compressor.release_ms = 105.0
		compressor.gain = 10.0
		AudioServer.add_bus_effect(chase_bus, compressor)
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(chase_bus, limiter)
	chase_music = AudioStreamPlayer.new()
	chase_music.name = "ChaseMusic"
	chase_music.stream = CHASE_MUSIC.duplicate()
	(chase_music.stream as AudioStreamOggVorbis).loop = true
	chase_music.bus = "Chase Music"
	chase_music.pitch_scale = 1.18
	add_child(chase_music)

func _expand_ground() -> void:
	var ground := get_parent().get_node_or_null("Ground") as StaticBody3D
	if not ground:
		return
	var ground_collision := ground.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if ground_collision and ground_collision.shape is BoxShape3D:
		var expanded_shape := (ground_collision.shape as BoxShape3D).duplicate() as BoxShape3D
		expanded_shape.size.x = GROUND_SIZE
		expanded_shape.size.z = GROUND_SIZE
		ground_collision.shape = expanded_shape
	var ground_mesh := ground.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if ground_mesh and ground_mesh.mesh is BoxMesh:
		var expanded_mesh := (ground_mesh.mesh as BoxMesh).duplicate() as BoxMesh
		expanded_mesh.size.x = GROUND_SIZE
		expanded_mesh.size.z = GROUND_SIZE
		ground_mesh.mesh = expanded_mesh

func _create_map_boundary() -> void:
	var boundary := Node3D.new()
	boundary.name = "MapBoundary"
	add_child(boundary)
	var thickness := 1.0
	var height := 8.0
	var edge := GROUND_SIZE * 0.5
	var center_y := height * 0.5 - 0.5
	var span := GROUND_SIZE + thickness
	# Overlap the collision boxes at the corners and stop the player before the ground ends.
	_add_collision_box(boundary, "West", Vector3(thickness, height, span), Vector3(-edge, center_y, 0.0))
	_add_collision_box(boundary, "East", Vector3(thickness, height, span), Vector3(edge, center_y, 0.0))
	_add_collision_box(boundary, "North", Vector3(span, height, thickness), Vector3(0.0, center_y, -edge))
	_add_collision_box(boundary, "South", Vector3(span, height, thickness), Vector3(0.0, center_y, edge))
	_add_boundary_hills(boundary, edge)

func _add_boundary_hills(boundary: Node3D, edge: float) -> void:
	var hill_body := StaticBody3D.new()
	hill_body.name = "SnowyHills"
	boundary.add_child(hill_body)
	var terrain := MeshInstance3D.new()
	terrain.mesh = _make_boundary_hills(edge)
	hill_body.add_child(terrain)
	var slope := CollisionShape3D.new()
	slope.shape = terrain.mesh.create_trimesh_shape()
	hill_body.add_child(slope)

func _make_boundary_hills(edge: float) -> ArrayMesh:
	# Continuous strips join the flat snow to a higher, uneven ridge beyond the trees.
	var offsets := PackedFloat32Array([-6.0, -3.8, -1.6, 0.6, 3.5, 7.0, 12.0, 18.0, 24.0])
	var elevations := PackedFloat32Array([-0.16, 0.08, 0.78, 2.55, 4.8, 6.3, 9.0, 7.1, 2.0])
	var corners := PackedVector2Array([
		Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)
	])
	var noise := FastNoiseLite.new()
	noise.seed = 30119
	noise.frequency = 0.062
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var samples_per_side := 48
	var strip_size := samples_per_side * corners.size()
	for row in range(offsets.size()):
		for side in range(corners.size()):
			var next_corner := corners[(side + 1) % corners.size()]
			for sample in range(samples_per_side):
				var edge_point := corners[side].lerp(next_corner, float(sample) / float(samples_per_side))
				var horizontal := edge_point.lerp(edge_point.normalized(), 0.11)
				var map_point := horizontal * edge
				var broad := noise.get_noise_2dv(map_point)
				var detail := noise.get_noise_2d(map_point.x * 2.8 + row * 7.5, map_point.y * 2.8)
				var packed_road_snow := 0.0
				if side == 1 or side == 3:
					packed_road_snow = 1.0 - smoothstep(2.7, 6.2, absf(map_point.y - FOREST_ROAD_Z))
				var distance := edge + offsets[row] + broad * 1.6 - packed_road_snow * 1.8
				var height := elevations[row]
				if row > 0:
					height *= 1.0 + (broad * 0.66 + detail * 0.24) * smoothstep(0.0, 6.0, height)
				var tint := 1.0 - (0.17 + detail * 0.12) * smoothstep(0.6, 8.0, height)
				surface.set_color(Color(tint * 0.97, tint * 0.985, tint))
				surface.set_uv(horizontal * distance)
				surface.add_vertex(Vector3(horizontal.x * distance, height, horizontal.y * distance))
	for row in range(offsets.size() - 1):
		for column in range(strip_size):
			var inner := row * strip_size + column
			var inner_next := row * strip_size + (column + 1) % strip_size
			var outer := inner + strip_size
			var outer_next := inner_next + strip_size
			for index in [inner, outer, outer_next, inner, outer_next, inner_next]:
				surface.add_index(index)
	surface.generate_normals()
	surface.generate_tangents()
	var ground := get_parent().get_node("Ground/MeshInstance3D") as MeshInstance3D
	var material := ground.get_active_material(0).duplicate() as StandardMaterial3D
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	surface.set_material(material)
	return surface.commit()

func _process(delta: float) -> void:
	if not cabin_light_enabled:
		return
	if not bool(get_node("/root/GameSettings").get("light_flicker")):
		if lamp_is_flickering:
			_set_cabin_light_visible(true)
		lamp_is_flickering = false
		lamp_blink_count = 0
		return
	lamp_countdown -= delta
	if lamp_blink_count > 0 and lamp_countdown <= 0.0:
		lamp_is_flickering = not lamp_is_flickering
		_set_cabin_light_visible(not lamp_is_flickering)
		if not lamp_is_flickering:
			lamp_blink_count -= 1
		lamp_countdown = 0.07 if lamp_is_flickering else 0.11
	elif lamp_blink_count == 0 and lamp_countdown <= 0.0:
		var blink_chance := 0.72 if night_horror_mode else 0.24
		if random.randf() < blink_chance:
			lamp_blink_count = random.randi_range(2, 5) if night_horror_mode else random.randi_range(1, 3)
			lamp_is_flickering = true
			_set_cabin_light_visible(false)
			lamp_countdown = 0.07
		else:
			lamp_countdown = random.randf_range(1.5, 4.0) if night_horror_mode else random.randf_range(7.0, 16.0)

func start_night_horror() -> void:
	night_horror_mode = false
	lamp_blink_count = 0
	lamp_is_flickering = false
	lamp_countdown = random.randf_range(7.0, 14.0)
	_set_cabin_light_visible(cabin_light_enabled)
	if night_environment:
		night_environment.ambient_light_energy = 0.035
		night_environment.fog_depth_begin = 4.0
		night_environment.fog_depth_end = 15.5
		night_environment.fog_density = 0.98
		night_environment.volumetric_fog_density = 0.064

func start_story_lamp_flicker() -> void:
	night_horror_mode = true
	lamp_blink_count = 0
	lamp_is_flickering = false
	lamp_countdown = 0.35
	_set_cabin_light_visible(cabin_light_enabled)

func play_story_radio_laughter() -> void:
	var radio_body := get_tree().get_first_node_in_group("radio") as Node
	if not radio_body:
		return
	var song := radio_body.get_node_or_null("Song") as AudioStreamPlayer3D
	var static_player := radio_body.get_node_or_null("Static") as AudioStreamPlayer3D
	if static_player:
		static_player.stop()
	if not song:
		return
	song.stop()
	var laugh_track := KIDS_LAUGH.duplicate() as AudioStreamMP3
	if laugh_track:
		laugh_track.loop = true
	song.stream = laugh_track if laugh_track else KIDS_LAUGH
	song.play()

func create_night_footprints() -> void:
	clear_night_footprints()
	var footprint_texture := _make_night_footprint_texture()
	var positions: Array[Vector3] = []
	for segment_index in range(FIREWOOD_PATH_POINTS.size() - 1):
		var start: Vector3 = FIREWOOD_PATH_POINTS[segment_index]
		var end: Vector3 = FIREWOOD_PATH_POINTS[segment_index + 1]
		var segment_length := Vector2(end.x - start.x, end.z - start.z).length()
		var step_count := maxi(1, ceili(segment_length / 0.68))
		for step_index in range(step_count):
			positions.append(start.lerp(end, float(step_index) / float(step_count)))
	var trail_end: Vector3 = FIREWOOD_PATH_POINTS[FIREWOOD_PATH_POINTS.size() - 1]
	positions.append(trail_end)
	for index in range(positions.size()):
		var previous := positions[maxi(index - 1, 0)]
		var following := positions[mini(index + 1, positions.size() - 1)]
		var direction := Vector2(following.x - previous.x, following.z - previous.z).normalized()
		var side := Vector2(-direction.y, direction.x) * (0.13 if index % 2 == 0 else -0.13)
		var location := positions[index] + Vector3(side.x, 0.0, side.y)
		if not can_leave_snow_print(location):
			continue
		location.y = 0.039
		var yaw := atan2(-direction.x, -direction.y)
		night_footprints.append(add_snow_print(footprint_texture, Vector2(0.36, 0.47), location, Vector3.UP, yaw))

func can_leave_snow_print(location: Vector3) -> bool:
	if absf(location.x) < 5.1 and location.z > -16.7 and location.z < -6.0:
		return false
	if absf(location.z - FOREST_ROAD_Z) < 3.1:
		return false
	return Vector2(location.x - 7.7, location.z - 9.8).length_squared() > 3.38 * 3.38

func add_snow_print(texture: Texture2D, size: Vector2, location: Vector3, normal: Vector3, yaw: float) -> MeshInstance3D:
	var print_mesh := MeshInstance3D.new()
	var patch := QuadMesh.new()
	patch.size = size
	patch.material = print_materials.get(texture)
	if not patch.material:
		var material := StandardMaterial3D.new()
		material.albedo_texture = texture
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 1.0
		patch.material = material
		print_materials[texture] = material
	print_mesh.mesh = patch
	print_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(print_mesh)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	var tangent := forward.slide(normal).normalized()
	print_mesh.global_transform = Transform3D(Basis(tangent.cross(normal), tangent, normal), location + normal * 0.007)
	return print_mesh

func _make_night_footprint_texture() -> Texture2D:
	return make_boot_print(true)

func make_boot_print(sister: bool) -> Texture2D:
	var image := Image.create(64, 112, false, Image.FORMAT_RGBA8)
	var outline := PackedVector2Array([
		Vector2(13, 7), Vector2(38, 5), Vector2(49, 11), Vector2(54, 23), Vector2(54, 48),
		Vector2(47, 65), Vector2(47, 91), Vector2(41, 104), Vector2(20, 104), Vector2(13, 97),
		Vector2(13, 75), Vector2(9, 54), Vector2(7, 27), Vector2(9, 15)
	])
	var tint := Color("#364653") if sister else Color("#6b7a87")
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if not Geometry2D.is_point_in_polygon(Vector2(x, y), outline):
				continue
			var color := tint
			var tread := (y + absi(x - 31) / 2) % 13 < 4 if sister else (y / 7 + x / 8) % 2 == 0
			color.a = 0.57 if tread else 0.24
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func clear_night_footprints() -> void:
	for footprint in night_footprints:
		if is_instance_valid(footprint):
			footprint.queue_free()
	night_footprints.clear()

func spawn_night_figure(location: Vector3) -> void:
	finish_night_chase()
	night_figure = NIGHT_PURSUER.new()
	night_figure.name = "NightFigure"
	night_figure.player = get_parent().get_node("Player") as CharacterBody3D
	night_figure.door = get_tree().get_first_node_in_group("front_door") as StaticBody3D
	night_figure.position = to_local(location)
	night_figure.caught_player.connect(_on_night_pursuer_caught_player)
	add_child(night_figure)

func _physics_process(delta: float) -> void:
	_advance_outhouse_door(delta)
	if not is_instance_valid(night_figure) or finale_chase_waiting:
		return
	var player := night_figure.player
	if bool(player.get("is_dead_from_cold")):
		if chase_music.playing:
			chase_music.stop()
		return
	if night_figure.emerging or night_figure.chasing or bool(player.get("story_controls_locked")):
		return
	night_figure.reveal_time += delta
	var flashlight := player.get_node("Camera3D/FlashlightModel/FlashlightHead/Flashlight") as SpotLight3D
	var to_figure := night_figure.face_position() - flashlight.global_position
	var in_beam := flashlight.visible and to_figure.length() <= flashlight.spot_range and -flashlight.global_basis.z.dot(to_figure.normalized()) > 0.75
	if (night_figure.reveal_time >= 0.45 and in_beam) or night_figure.reveal_time >= 1.8:
		night_figure.start_chase()
		chase_music.play()

func _on_night_pursuer_caught_player() -> void:
	chase_music.stop()
	night_pursuer_caught_player.emit()

func can_end_night_chase() -> bool:
	return is_instance_valid(night_figure) and not front_door_open and not is_inside_cabin(night_figure.global_position)

func finish_night_chase() -> void:
	chase_music.stop()
	if is_instance_valid(night_figure):
		night_figure.set_physics_process(false)
		night_figure.queue_free()
		night_figure = null

func open_front_door_for_story() -> void:
	if not front_door_open:
		toggle_front_door(Vector3.ZERO)

func restore_front_door_for_story(is_open: bool, scare_played: bool = true) -> void:
	front_door_open = is_open
	front_door_jumpscare_played = scare_played
	if front_door_pivot:
		front_door_pivot.rotation.y = deg_to_rad(-100.0) if is_open else 0.0

func close_front_door_for_sleep() -> void:
	if front_door_open:
		toggle_front_door(Vector3.ZERO)

func play_door_knock(loud: bool = false) -> void:
	if door_knock_player:
		door_knock_player.pitch_scale = random.randf_range(0.94, 1.05)
		door_knock_player.volume_db = 5.0 if loud else -5.0
		door_knock_player.play()

func toggle_cabin_light() -> void:
	restore_cabin_light(not cabin_light_enabled)

func restore_cabin_light(enabled: bool) -> void:
	cabin_light_enabled = enabled
	lamp_blink_count = 0
	lamp_is_flickering = false
	lamp_countdown = random.randf_range(7.0, 14.0)
	_set_cabin_light_visible(cabin_light_enabled)

func _set_cabin_light_visible(is_visible: bool) -> void:
	if cabin_light:
		cabin_light.visible = is_visible
	if cabin_bulb:
		cabin_bulb.material_override = lamp_bulb_on if is_visible else lamp_bulb_off

func toggle_front_door(player_facing: Vector3 = Vector3.ZERO) -> void:
	front_door_open = not front_door_open
	if door_creak_player:
		door_creak_player.stop()
		door_creak_player.pitch_scale = random.randf_range(0.94, 1.04)
		door_creak_player.play()
	if front_door_open and not front_door_jumpscare_played:
		front_door_jumpscare_played = true
		_play_door_jumpscare()
	if front_door_pivot:
		var swing_direction := -1.0 if player_facing.dot(front_door_pivot.global_transform.basis.z) >= 0.0 else 1.0
		var target_rotation := deg_to_rad(100.0 * swing_direction) if front_door_open else 0.0
		if front_door_tween:
			front_door_tween.kill()
		front_door_tween = create_tween()
		front_door_tween.tween_property(front_door_pivot, "rotation:y", target_rotation, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func release_outhouse_latch() -> bool:
	if outhouse_snow or outhouse_latch_released or not outhouse_latch_body:
		return false
	outhouse_latch_released = true
	if outhouse_latch_model:
		var tween := create_tween()
		tween.tween_property(outhouse_latch_model, "rotation:z", deg_to_rad(-45.0), 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return true

func is_outhouse_latch_released() -> bool:
	return outhouse_latch_released

func toggle_outhouse_door() -> bool:
	if not outhouse_latch_released or not outhouse_door_pivot:
		return false
	var target := 0.0 if outhouse_door_open else deg_to_rad(-105.0)
	var current_angle := outhouse_door_pivot.rotation.y
	for step in range(1, 13):
		if _is_outhouse_door_blocked(lerpf(current_angle, target, float(step) / 12.0)):
			return false
	outhouse_door_open = not outhouse_door_open
	outhouse_door_target = target
	if outhouse_creak_player:
		outhouse_creak_player.stop()
		outhouse_creak_player.play()
	return true

func _advance_outhouse_door(delta: float) -> void:
	if not outhouse_door_pivot or is_equal_approx(outhouse_door_pivot.rotation.y, outhouse_door_target):
		return
	var angle := move_toward(outhouse_door_pivot.rotation.y, outhouse_door_target, deg_to_rad(220.0) * delta)
	if not _is_outhouse_door_blocked(angle):
		outhouse_door_pivot.rotation.y = angle

func _is_outhouse_door_blocked(angle: float) -> bool:
	var body := get_parent().get_node_or_null("Player") as CharacterBody3D
	if not body:
		return false
	var capsule := (body.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	var hinge := outhouse_door_pivot.global_position
	var parent := outhouse_door_pivot.get_parent() as Node3D
	var tip := hinge + parent.global_basis * Vector3(0.7, 0.0, 0.0).rotated(Vector3.UP, angle)
	var point := Vector2(body.global_position.x, body.global_position.z)
	var nearest := Geometry2D.get_closest_point_to_segment(point, Vector2(hinge.x, hinge.z), Vector2(tip.x, tip.z))
	return point.distance_to(nearest) < capsule.radius + 0.08

func is_outhouse_door_open() -> bool:
	return outhouse_door_open

func toggle_nightstand_drawer() -> void:
	if not nightstand_drawer:
		return
	drawer_open = not drawer_open
	var target_z := 0.32 if drawer_open else 0.08
	if nightstand_drawer_tween and nightstand_drawer_tween.is_running():
		nightstand_drawer_tween.kill()
	nightstand_drawer_tween = create_tween()
	nightstand_drawer_tween.tween_property(nightstand_drawer, "position:z", target_z, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func is_nightstand_drawer_open() -> bool:
	return drawer_open

func toggle_wardrobe() -> void:
	wardrobe_open = not wardrobe_open
	if wardrobe_door_creak_player:
		wardrobe_door_creak_player.stop()
		wardrobe_door_creak_player.pitch_scale = random.randf_range(0.94, 1.04)
		wardrobe_door_creak_player.play()
	if not wardrobe_left_door or not wardrobe_right_door:
		return
	if wardrobe_front_blocker:
		wardrobe_front_blocker.collision_layer = WARDROBE_BLOCKER_LAYER
	_set_wardrobe_door_collision_layer(0)
	if wardrobe_door_tween and wardrobe_door_tween.is_running():
		wardrobe_door_tween.kill()
	wardrobe_door_tween = create_tween().set_parallel(true)
	var left_angle := deg_to_rad(-145.0) if wardrobe_open else 0.0
	var right_angle := deg_to_rad(145.0) if wardrobe_open else 0.0
	wardrobe_door_tween.tween_property(wardrobe_left_door, "rotation:y", left_angle, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	wardrobe_door_tween.tween_property(wardrobe_right_door, "rotation:y", right_angle, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	wardrobe_door_tween.finished.connect(_finish_wardrobe_toggle)

func _finish_wardrobe_toggle() -> void:
	_set_wardrobe_door_collision_layer(2)
	_set_wardrobe_shell_collision_layer(1)
	if wardrobe_open:
		if is_instance_valid(wardrobe_front_blocker):
			wardrobe_front_blocker.collision_layer = 0
	else:
		_enable_wardrobe_front_blocker()

func _set_wardrobe_door_collision_layer(layer: int) -> void:
	for door in get_tree().get_nodes_in_group("wardrobe"):
		if door is CollisionObject3D:
			(door as CollisionObject3D).collision_layer = layer

func _set_wardrobe_shell_collision_layer(layer: int) -> void:
	for shell_part in get_tree().get_nodes_in_group("wardrobe_shell"):
		if shell_part is CollisionObject3D:
			(shell_part as CollisionObject3D).collision_layer = layer

func _enable_wardrobe_front_blocker() -> void:
	if is_instance_valid(wardrobe_front_blocker) and not wardrobe_open:
		wardrobe_front_blocker.collision_layer = WARDROBE_BLOCKER_LAYER

func is_wardrobe_open() -> bool:
	return wardrobe_open

func toggle_television() -> void:
	television_on = not television_on
	if not television_screen or not tv_feed_viewport:
		return
	if television_on:
		tv_feed_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if tv_feed_node:
			tv_feed_node.process_mode = Node.PROCESS_MODE_INHERIT
		television_screen.material_override = tv_screen_material
		tv_screen_material.albedo_texture = tv_feed_viewport.get_texture()
		tv_screen_material.emission_texture = tv_feed_viewport.get_texture()
		tv_screen_material.albedo_color = Color.WHITE
		tv_screen_material.emission_enabled = true
		tv_screen_material.emission = Color.WHITE
		tv_screen_material.emission_energy_multiplier = 0.85
		if television_audio:
			television_audio.play()
	else:
		tv_feed_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if tv_feed_node:
			tv_feed_node.process_mode = Node.PROCESS_MODE_DISABLED
		if television_audio:
			television_audio.stop()
		tv_screen_material.albedo_texture = null
		tv_screen_material.emission_texture = null
		tv_screen_material.albedo_color = Color(0.015, 0.02, 0.03, 1.0)
		tv_screen_material.emission_enabled = false

func is_television_on() -> bool:
	return television_on

func is_near_lit_fireplace(world_position: Vector3) -> bool:
	var stove := get_tree().get_first_node_in_group("fireplace") as Node3D
	if stove == null:
		return false
	var flame := stove.get_node_or_null("FireGlow") as GPUParticles3D
	return flame != null and flame.visible and world_position.distance_to(stove.global_position) <= 3.0

func take_outhouse_snow() -> bool:
	if not is_instance_valid(outhouse_snow) or snow_scoops_taken >= REQUIRED_SNOW_SCOOPS:
		return false
	_apply_outhouse_snow_progress(snow_scoops_taken + 1)
	if snow_scoop_player:
		snow_scoop_player.play()
	return true

func _apply_outhouse_snow_progress(scoops: int) -> void:
	snow_scoops_taken = scoops
	if outhouse_snow_visual:
		var remaining := float(REQUIRED_SNOW_SCOOPS - snow_scoops_taken) / float(REQUIRED_SNOW_SCOOPS)
		outhouse_snow_visual.scale = Vector3(remaining, remaining, remaining)
	if snow_scoops_taken >= REQUIRED_SNOW_SCOOPS:
		var snow_pile: StaticBody3D = outhouse_snow
		outhouse_snow = null
		if is_instance_valid(snow_pile):
			snow_pile.queue_free()

func restore_outhouse(scoops: int, latch_released: bool, door_open: bool) -> void:
	_apply_outhouse_snow_progress(scoops)
	outhouse_latch_released = latch_released
	if outhouse_latch_model:
		outhouse_latch_model.rotation.z = deg_to_rad(-45.0) if latch_released else 0.0
	outhouse_door_open = door_open
	outhouse_door_target = deg_to_rad(-105.0) if door_open else 0.0
	if outhouse_door_pivot:
		outhouse_door_pivot.rotation.y = outhouse_door_target

func drop_inventory_item(item_id: String, location: Vector3, rotation_y: float = 0.0, world_pickup: bool = false, dropper: Node3D = null) -> bool:
	var item := StaticBody3D.new()
	item.name = "Dropped_%s" % item_id
	item.add_to_group("interactable")
	item.add_to_group("escape_item_pickup" if world_pickup else "dropped_inventory_item")
	item.collision_layer = 2 if world_pickup else DROPPED_ITEM_LAYER
	item.collision_mask = 0
	item.set_meta("inventory_item_id", item_id)
	var shape := BoxShape3D.new()
	var model: Node3D
	match item_id:
		"tv_remote":
			shape.size = Vector3(0.2, 0.1, 0.4)
			model = _make_simple_remote_model()
		"shovel":
			shape.size = Vector3(1.05, 0.22, 0.28)
			model = make_shovel_model()
		"latrine_key":
			shape.size = Vector3(0.38, 0.1, 0.16)
			model = _make_simple_key_model()
		"flashlight":
			shape.size = Vector3(0.5, 0.16, 0.18)
			model = _make_flashlight_pickup_model()
		"sister_scarf":
			shape.size = Vector3(0.44, 0.16, 0.48)
			model = Node3D.new()
			_add_scarf_meshes(model)
			model.position = Vector3(0.0, 0.095, -0.11)
		"car_keys":
			shape.size = Vector3(0.38, 0.16, 0.28)
			model = _make_car_keys()
		"bucket":
			shape.size = Vector3(0.38, 0.41, 0.38)
			model = make_bucket()
		"grave_cross":
			shape.size = Vector3(0.44, 0.16, 0.60)
			model = Node3D.new()
			var brass := _make_material(Color("#bb833b"), 0.48)
			_add_box(model, "CrossStem", Vector3(0.08, 0.045, 0.54), Vector3(0.0, 0.03, 0.0), brass)
			_add_box(model, "CrossBar", Vector3(0.36, 0.045, 0.08), Vector3(0.0, 0.03, -0.10), brass)
		_:
			item.free()
			return false
	var collider := CollisionShape3D.new()
	collider.name = "PickupCollider"
	collider.shape = shape
	if item_id == "tv_remote":
		collider.position.y = 0.05
		model.position.y = 0.0275
	elif item_id == "shovel":
		collider.position.y = 0.11
		model.position.y = 0.025
	elif item_id == "latrine_key":
		collider.position.y = 0.05
		model.position.y = 0.0
	elif item_id == "flashlight":
		collider.position.y = 0.08
	elif item_id == "sister_scarf":
		collider.position.y = 0.08
	elif item_id == "car_keys":
		collider.position.y = 0.08
	elif item_id == "bucket":
		collider.position.y = 0.205
	elif item_id == "grave_cross":
		collider.position.y = 0.08
	item.add_child(collider)
	model.name = "DroppedItemModel"
	item.add_child(model)
	if dropper:
		location = dropper.call("get_safe_drop_point", shape, collider.position.y)
		if not location.is_finite():
			item.free()
			return false
	add_child(item)
	item.global_position = location
	item.global_rotation.y = rotation_y
	return true

func _make_car_keys() -> Node3D:
	var keys := Node3D.new()
	var rubber := _make_material(Color("#7a2828"), 0.84)
	var steel := _make_material(Color("#b3bbc7"), 0.45)
	_add_rounded_box(keys, "KeyFob", Vector3(0.15, 0.04, 0.10), Vector3(-0.032, 0.036, 0.0), 0.016, rubber)
	_add_box(keys, "KeyBlade", Vector3(0.1, 0.015, 0.031), Vector3(0.083, 0.028, 0.0), steel)
	for tooth in [0.075, 0.106]:
		_add_box(keys, "Tooth", Vector3(0.015, 0.015, 0.015), Vector3(tooth, 0.028, 0.019), steel)
	var key_ring := TorusMesh.new()
	key_ring.inner_radius = 0.025
	key_ring.outer_radius = 0.036
	key_ring.material = steel
	var ring := MeshInstance3D.new()
	ring.mesh = key_ring
	ring.position = Vector3(-0.121, 0.023, 0.0)
	keys.add_child(ring)
	return keys

func make_bucket() -> Node3D:
	var bucket := Node3D.new()
	var iron := _make_material(Color("#697b84"), 0.62)
	iron.metallic = 0.38
	var wall := CylinderMesh.new()
	wall.top_radius = 0.173
	wall.bottom_radius = 0.127
	wall.height = 0.285
	wall.cap_top = false
	wall.radial_segments = 16
	var double_sided := iron.duplicate() as StandardMaterial3D
	double_sided.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall.material = double_sided
	var body := MeshInstance3D.new()
	body.mesh = wall
	body.position.y = 0.145
	bucket.add_child(body)
	_add_round_detail(bucket, "BucketBottom", Vector3(0.0, 0.026, 0.0), 0.131, 0.015, iron)
	var rim_mesh := TorusMesh.new()
	rim_mesh.inner_radius = 0.161
	rim_mesh.outer_radius = 0.18
	rim_mesh.material = iron
	var rim := MeshInstance3D.new()
	rim.mesh = rim_mesh
	rim.position.y = 0.288
	bucket.add_child(rim)
	for segment in range(8):
		var angle := (float(segment) + 0.5) * PI / 8.0
		var handle := _add_box(bucket, "WireHandle", Vector3(0.074, 0.013, 0.013), Vector3(cos(angle) * 0.171, 0.255 + sin(angle) * 0.17, 0.0), iron)
		handle.rotation.z = angle + PI * 0.5
	return bucket

func _make_mesh_model(size: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var model := MeshInstance3D.new()
	model.mesh = mesh
	return model

func make_shovel_model(wall_mount: bool = false) -> Node3D:
	var root := Node3D.new()
	var shovel := SHOVEL_MODEL.instantiate() as Node3D
	shovel.scale = Vector3.ONE * 0.86
	if wall_mount:
		shovel.rotation.x = PI * 0.5
	root.add_child(shovel)
	return root

func _make_simple_remote_model() -> Node3D:
	var root := Node3D.new()
	var shell := _make_material(Color(0.047, 0.051, 0.057), 0.65)
	var face := _make_material(Color(0.098, 0.11, 0.12), 0.52)
	var rubber := _make_material(Color(0.23, 0.25, 0.26), 0.85)
	var power := _make_material(Color(0.66, 0.11, 0.08), 0.55)
	_add_rounded_box(root, "RemoteBody", Vector3(0.14, 0.055, 0.36), Vector3.ZERO, 0.016, shell)
	_add_rounded_box(root, "RemoteFace", Vector3(0.125, 0.015, 0.337), Vector3(0.0, 0.022, 0.0), 0.007, face)
	_add_round_detail(root, "PowerButton", Vector3(-0.035, 0.032, -0.135), 0.013, 0.012, power)
	_add_box(root, "InfraredWindow", Vector3(0.05, 0.016, 0.005), Vector3(0.0, 0.005, -0.178), power)
	_add_round_detail(root, "DirectionRing", Vector3(0.0, 0.032, -0.068), 0.033, 0.011, rubber)
	_add_round_detail(root, "SelectButton", Vector3(0.0, 0.04, -0.068), 0.013, 0.008, shell)
	for row in range(4):
		for column in range(3):
			var button_position := Vector3((float(column) - 1.0) * 0.032, 0.031, -0.012 + float(row) * 0.039)
			_add_round_detail(root, "KeypadButton", button_position, 0.009, 0.009, rubber)
	return root

func _make_simple_key_model() -> Node3D:
	var root := Node3D.new()
	var brass := _make_material(Color(0.69, 0.43, 0.17), 0.37)
	brass.metallic = 0.65
	var groove := _make_material(Color(0.28, 0.15, 0.05), 0.57)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.042
	ring_mesh.outer_radius = 0.068
	ring_mesh.ring_segments = 24
	ring_mesh.rings = 12
	ring_mesh.material = brass
	var ring := MeshInstance3D.new()
	ring.name = "KeyBow"
	ring.mesh = ring_mesh
	ring.position = Vector3(-0.1, 0.031, 0.0)
	ring.scale.y = 0.62
	root.add_child(ring)
	_add_rounded_box(root, "KeyShoulder", Vector3(0.054, 0.023, 0.069), Vector3(-0.035, 0.031, 0.0), 0.008, brass)
	_add_rounded_box(root, "KeyBlade", Vector3(0.211, 0.019, 0.039), Vector3(0.078, 0.031, 0.0), 0.006, brass)
	_add_box(root, "KeyGroove", Vector3(0.147, 0.002, 0.007), Vector3(0.077, 0.041, 0.004), groove)
	for index in range(3):
		var length := 0.032 + float(index % 2) * 0.016
		_add_rounded_box(root, "KeyTooth", Vector3(0.029, 0.016, length), Vector3(0.099 + float(index) * 0.033, 0.031, -0.025), 0.004, brass)
	return root

func make_flashlight_model() -> Node3D:
	var model := Node3D.new()
	model.name = "FlashlightCasing"
	var casing := _make_material(Color(0.13, 0.1, 0.075), 0.55)
	casing.metallic = 0.28
	var grip := _make_material(Color(0.065, 0.055, 0.045), 0.79)
	var bezel := _make_material(Color(0.29, 0.27, 0.23), 0.4)
	bezel.metallic = 0.45
	var glass := _make_material(Color(0.72, 0.8, 0.8), 0.21)
	var barrel := _add_round_detail(model, "Barrel", Vector3.ZERO, 0.051, 0.38, casing)
	barrel.rotation.x = PI * 0.5
	var barrel_mesh := barrel.mesh as CylinderMesh
	barrel_mesh.bottom_radius = 0.055
	for offset in [-0.141, -0.104, -0.067]:
		_add_round_detail(model, "GripBand", Vector3(0.0, 0.0, offset), 0.056, 0.014, grip).rotation.x = PI * 0.5
	_add_round_detail(model, "TailCap", Vector3(0.0, 0.0, -0.197), 0.058, 0.026, bezel).rotation.x = PI * 0.5
	var head := _add_round_detail(model, "Head", Vector3(0.0, 0.0, 0.211), 0.072, 0.087, casing)
	head.rotation.x = PI * 0.5
	(head.mesh as CylinderMesh).bottom_radius = 0.056
	_add_round_detail(model, "Bezel", Vector3(0.0, 0.0, 0.254), 0.074, 0.022, bezel).rotation.x = PI * 0.5
	_add_round_detail(model, "Lens", Vector3(0.0, 0.0, 0.266), 0.06, 0.004, glass).rotation.x = PI * 0.5
	_add_rounded_box(model, "Switch", Vector3(0.032, 0.014, 0.046), Vector3(0.0, 0.055, 0.082), 0.006, grip)
	return model

func _make_flashlight_pickup_model() -> Node3D:
	var model := make_flashlight_model()
	model.rotation.y = PI * 0.5
	model.position.y = 0.075
	return model

func _play_door_jumpscare() -> void:
	if door_scare_player:
		door_scare_player.stop()
		door_scare_player.play()

func is_front_door_open() -> bool:
	return front_door_open

func _create_materials() -> void:
	wood_dark = _make_material(Color(0.17, 0.075, 0.04, 1.0), 0.9)
	wood_light = _make_material(Color(0.34, 0.19, 0.1, 1.0), 0.86)
	_create_log_materials()
	wood_floor_a = _make_material(Color(0.22, 0.12, 0.07, 1.0), 0.92)
	wood_floor_b = _make_material(Color(0.28, 0.16, 0.09, 1.0), 0.9)
	roof_material = _make_material(Color(0.07, 0.085, 0.11, 1.0), 0.94)
	snow_material = _make_material(Color(0.78, 0.86, 0.94, 1.0), 0.98)
	pine_material = _make_material(Color(0.025, 0.12, 0.09, 1.0), 0.92)
	fir_material = _make_material(Color(0.04, 0.16, 0.12, 1.0), 0.92)
	tree_snow_material = _make_material(Color(0.7, 0.8, 0.9, 1.0), 0.98)
	door_material = _make_material(Color(0.1, 0.045, 0.025, 1.0), 0.88)
	stone_material = _make_material(Color(0.16, 0.18, 0.21, 1.0), 0.96)
	metal_material = _make_material(Color(0.075, 0.085, 0.1, 1.0), 0.55)
	mattress_material = _make_material(Color(0.66, 0.68, 0.64, 1.0), 0.96)
	blanket_material = _make_material(Color(0.24, 0.075, 0.055, 1.0), 0.96)
	ice_material = _make_material(Color(0.35, 0.58, 0.68, 0.86), 0.28)
	ice_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tv_screen_material = _make_material(Color(0.025, 0.045, 0.06, 1.0), 0.42)
	tv_screen_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tv_screen_material.emission_enabled = false
	tv_screen_material.emission = Color.WHITE
	tv_screen_material.emission_energy_multiplier = 2.4

	lamp_bulb_on = StandardMaterial3D.new()
	lamp_bulb_on.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp_bulb_on.albedo_color = Color(1.0, 0.63, 0.27, 1.0)
	lamp_bulb_on.emission_enabled = true
	lamp_bulb_on.emission = Color(1.0, 0.4, 0.1, 1.0)
	lamp_bulb_on.emission_energy_multiplier = 2.2
	lamp_bulb_off = _make_material(Color(0.12, 0.1, 0.08, 1.0), 0.8)

	glass_material = StandardMaterial3D.new()
	glass_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass_material.albedo_color = Color(1.0, 0.43, 0.15, 1.0)
	glass_material.emission_enabled = true
	glass_material.emission = Color(1.0, 0.25, 0.07, 1.0)
	glass_material.emission_energy_multiplier = 1.2

func _make_material(color: Color, roughness_value: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness_value
	return material

func _create_forest() -> void:
	var positions: Array[Vector3] = [
		Vector3(-15.0, 0.0, -17.0), Vector3(-9.0, 0.0, -17.0),
		Vector3(0.0, 0.0, -18.0), Vector3(8.0, 0.0, -24.0), Vector3(15.0, 0.0, -16.0),
		Vector3(-16.0, 0.0, -7.0), Vector3(16.0, 0.0, -7.0),
		Vector3(-17.0, 0.0, 3.0), Vector3(17.0, 0.0, 3.0),
		Vector3(6.9, 0.0, -0.3), Vector3(8.8, 0.0, 5.0), Vector3(3.3, 0.0, 10.0),
		Vector3(13.8, 0.0, 8.4), Vector3(-7.6, 0.0, -2.7), Vector3(-6.3, 0.0, 6.0),
		Vector3(-15.0, 0.0, 13.0), Vector3(-8.0, 0.0, 17.0),
		Vector3(8.0, 0.0, 17.0), Vector3(15.0, 0.0, 13.0),
		Vector3(-7.0, 0.0, -8.0), Vector3(7.0, 0.0, -8.0),
		Vector3(-19.0, 0.0, -16.0), Vector3(19.0, 0.0, -15.0),
		Vector3(-19.0, 0.0, -1.0), Vector3(19.0, 0.0, -3.0),
		Vector3(-18.0, 0.0, 17.0), Vector3(18.0, 0.0, 18.0),
		Vector3(-12.0, 0.0, -19.0), Vector3(12.0, 0.0, -19.0),
		Vector3(-12.0, 0.0, 19.0), Vector3(12.0, 0.0, 19.0),
		Vector3(-11.0, 0.0, -4.0), Vector3(11.0, 0.0, 2.0),
		Vector3(-18.5, 0.0, -18.5), Vector3(18.5, 0.0, -18.5),
		Vector3(-18.5, 0.0, -9.5), Vector3(18.5, 0.0, -8.5),
		Vector3(-18.5, 0.0, 9.5), Vector3(18.5, 0.0, 11.5),
		Vector3(-16.0, 0.0, 18.5), Vector3(16.0, 0.0, 18.5),
		Vector3(-19.0, 0.0, -12.0), Vector3(19.0, 0.0, -12.0),
		Vector3(-19.0, 0.0, 0.0), Vector3(19.0, 0.0, 0.0),
		Vector3(-19.0, 0.0, 14.0), Vector3(19.0, 0.0, 14.0),
		Vector3(-6.0, 0.0, 18.5), Vector3(6.0, 0.0, 18.5),
		Vector3(-25.0, 0.0, -17.0), Vector3(-26.0, 0.0, -7.0), Vector3(-25.0, 0.0, 4.0),
		Vector3(-24.0, 0.0, 15.0), Vector3(-17.0, 0.0, 25.0), Vector3(-6.0, 0.0, 26.0),
		Vector3(7.0, 0.0, 25.0), Vector3(19.0, 0.0, 24.0), Vector3(26.0, 0.0, 17.0),
		Vector3(27.0, 0.0, 5.0), Vector3(26.0, 0.0, -5.0), Vector3(26.0, 0.0, -17.0),
		Vector3(16.0, 0.0, -25.0), Vector3(3.0, 0.0, -26.0), Vector3(-12.0, 0.0, -25.0)
	]
	var forest_random := RandomNumberGenerator.new()
	forest_random.seed = 72491
	for z in range(-43, 42, 5):
		for x in range(-42, 43, 5):
			if abs(x) < 24 and z > -24 and z < 24:
				continue
			var candidate := Vector3(x + forest_random.randf_range(-1.25, 1.25), 0.0, z + forest_random.randf_range(-1.25, 1.25))
			if absf(candidate.z - FOREST_ROAD_Z) < FOREST_ROAD_HALF_WIDTH + 2.3:
				continue
			var has_space := true
			for existing in positions:
				if candidate.distance_squared_to(existing) < 2.5 * 2.5:
					has_space = false
					break
			if has_space:
				positions.append(candidate)

	var sizes: Array[float] = [0.9, 1.05, 1.15, 0.95, 1.1]
	for index in range(positions.size()):
		var tree := StaticBody3D.new()
		tree.name = "Pine_%02d" % index
		tree.position = positions[index]
		tree.rotation.y = float(index) * 0.73
		tree.scale = Vector3.ONE * sizes[index % sizes.size()]
		add_child(tree)
		_create_tree_meshes(tree, index % 3 == 0)

func _create_forest_road() -> void:
	var road := MeshInstance3D.new()
	road.name = "ForestRoad"
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var road_widths := PackedFloat32Array([-3.5, -3.2, -2.97, -2.7, -2.4, -1.6, -0.8, 0.0, 0.8, 1.6, 2.4, 2.7, 2.97, 3.2, 3.5])
	var asphalt := Color(0.25, 0.254, 0.258)
	var weathered_asphalt := Color(0.36, 0.363, 0.37)
	var snow_edge := Color(0.83, 0.89, 0.96)
	var road_random := RandomNumberGenerator.new()
	road_random.seed = 22013
	var steps := 88
	for row in range(steps + 1):
		var x := lerpf(-GROUND_SIZE * 0.5, GROUND_SIZE * 0.5, float(row) / float(steps))
		var edge_offset := road_random.randf_range(-0.12, 0.12)
		for width in road_widths:
			var distance := absf(width)
			var shoulder := smoothstep(3.17, 3.5, distance + signf(width) * edge_offset)
			var wear := sin(x * 0.41 + width * 1.65) * 0.56 + sin(x * 0.19 - width * 2.4) * 0.44
			var tarmac := asphalt.lerp(weathered_asphalt, smoothstep(0.26, 0.8, wear))
			tarmac = tarmac.lightened(road_random.randf_range(0.0, 0.028))
			var edge_weight := smoothstep(3.0, FOREST_ROAD_HALF_WIDTH, distance)
			var snow_at_end := smoothstep(GROUND_SIZE * 0.5 - 8.0, GROUND_SIZE * 0.5 - 3.5, absf(x))
			surface.set_color(tarmac.lerp(snow_edge, maxf(shoulder, snow_at_end)))
			surface.set_uv(Vector2(x, width) * 0.8)
			surface.add_vertex(Vector3(x, lerpf(0.048, 0.01, edge_weight), FOREST_ROAD_Z + width + edge_offset * edge_weight))
	var columns := road_widths.size()
	for row in range(steps):
		for column in range(columns - 1):
			var first := row * columns + column
			var next := first + columns
			for index in [first, next, next + 1, first, next + 1, first + 1]:
				surface.add_index(index)
	surface.generate_normals()
	surface.generate_tangents()
	var grain := FastNoiseLite.new()
	grain.frequency = 0.36
	var asphalt_normal := NoiseTexture2D.new()
	asphalt_normal.width = 128
	asphalt_normal.height = 128
	asphalt_normal.noise = grain
	asphalt_normal.seamless = true
	asphalt_normal.as_normal_map = true
	asphalt_normal.bump_strength = 2.0
	var road_material := _make_material(Color.WHITE, 0.97)
	road_material.vertex_color_use_as_albedo = true
	road_material.vertex_color_is_srgb = true
	var road_grain := NoiseTexture2D.new()
	road_grain.width = 128
	road_grain.height = 128
	road_grain.noise = grain
	road_grain.seamless = true
	var asphalt_variation := Gradient.new()
	asphalt_variation.colors = PackedColorArray([Color(0.64, 0.65, 0.67), Color(0.96, 0.96, 0.96)])
	road_grain.color_ramp = asphalt_variation
	road_material.albedo_texture = road_grain
	road_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	road_material.normal_enabled = true
	road_material.normal_scale = 0.45
	road_material.normal_texture = asphalt_normal
	surface.set_material(road_material)
	road.mesh = surface.commit()
	add_child(road)
	var road_paint := _make_material(Color(0.46, 0.44, 0.37), 0.95)
	for x in range(-38, 42, 7):
		if absf(x) < GROUND_SIZE * 0.5 - 8.0:
			_add_box(road, "FadedCenterStripe", Vector3(2.1, 0.008, 0.09), Vector3(x, 0.052, FOREST_ROAD_Z), road_paint)
	var crash_tree := StaticBody3D.new()
	crash_tree.name = "RoadsidePine"
	crash_tree.position = CAR_CRASH_POSITION + Vector3(-0.44, -0.04, 2.18)
	add_child(crash_tree)
	_create_tree_meshes(crash_tree, true)

func is_near_car_crash(location: Vector3) -> bool:
	return location.distance_to(CAR_CRASH_POSITION) < 4.5

func show_car_crash(play_impact: bool) -> void:
	if not is_instance_valid(car_crash):
		_create_car_crash()
	if play_impact:
		_play_car_crash_sound(CAR_CRASH_SOUND, 2.0)
		await get_tree().create_timer(2.2, false).timeout
		_play_car_crash_sound(CRASH_AFTERMATH_SOUND, 0.0)

func _play_car_crash_sound(stream: AudioStream, volume: float) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.bus = "Effects"
	sound.unit_size = 36.0
	sound.max_distance = 90.0
	sound.volume_db = volume
	car_crash.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()

func _create_car_crash() -> void:
	car_crash = StaticBody3D.new()
	car_crash.name = "DadsWreckedCar"
	car_crash.add_to_group("interactable")
	car_crash.add_to_group("crash_engine")
	car_crash.position = CAR_CRASH_POSITION
	car_crash.rotation.y = -0.19
	add_child(car_crash)
	var collider := CollisionShape3D.new()
	var body_shape := BoxShape3D.new()
	body_shape.size = Vector3(1.81, 1.48, 4.12)
	collider.shape = body_shape
	collider.position.y = 0.77
	car_crash.add_child(collider)

	var paint := _make_material(Color(0.27, 0.33, 0.38), 0.42)
	paint.metallic = 0.52
	var trim := _make_material(Color(0.06, 0.065, 0.07), 0.86)
	var glass := _make_material(Color(0.075, 0.12, 0.16), 0.2)
	var dent := _make_material(Color(0.11, 0.14, 0.16), 0.75)
	var alloy := _make_material(Color(0.46, 0.49, 0.51), 0.64)
	alloy.metallic = 0.68
	# Each section stores distance along the car, half width, sill height and top height.
	_add_car_shell("Body", [
		Vector4(-2.17, 0.72, 0.43, 0.76), Vector4(-1.84, 0.85, 0.43, 0.9),
		Vector4(-0.65, 0.89, 0.43, 0.98), Vector4(0.72, 0.89, 0.43, 0.96),
		Vector4(1.42, 0.87, 0.43, 0.85), Vector4(1.89, 0.71, 0.45, 0.73)
	], 0.12, paint)
	_add_car_shell("SlopingWindows", [
		Vector4(-1.39, 0.70, 0.91, 0.98), Vector4(-0.83, 0.69, 0.94, 1.45),
		Vector4(0.22, 0.65, 0.95, 1.46), Vector4(0.89, 0.75, 0.89, 1.0)
	], 0.04, glass)
	_add_rounded_box(car_crash, "Roof", Vector3(1.27, 0.1, 1.15), Vector3(0.0, 1.445, -0.29), 0.035, paint)
	_add_box(car_crash, "RearBumper", Vector3(1.69, 0.16, 0.18), Vector3(0.0, 0.49, -2.13), trim)
	_add_box(car_crash, "RearPlate", Vector3(0.32, 0.1, 0.025), Vector3(0.0, 0.66, -2.17), stone_material)
	var hood := _add_rounded_box(car_crash, "BuckledHood", Vector3(1.42, 0.16, 1.0), Vector3(0.04, 0.99, 1.37), 0.07, paint)
	hood.rotation = Vector3(-0.48, 0.12, 0.23)
	_add_rounded_box(car_crash, "CrumpledHoodCorner", Vector3(0.52, 0.12, 0.48), Vector3(-0.54, 0.91, 1.68), 0.047, dent).rotation = Vector3(0.32, -0.24, -0.43)
	var bumper := _add_rounded_box(car_crash, "BentFrontBumper", Vector3(1.6, 0.19, 0.23), Vector3(-0.12, 0.43, 1.9), 0.06, dent)
	bumper.rotation = Vector3(0.14, -0.29, -0.16)
	_add_box(car_crash, "DamagedGrille", Vector3(1.0, 0.28, 0.14), Vector3(-0.25, 0.66, 1.82), trim).rotation.y = -0.2

	var tail_material := _make_material(Color(0.75, 0.018, 0.025), 0.48)
	tail_material.emission_enabled = true
	tail_material.emission = Color(0.85, 0.02, 0.025)
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.34
	tire_mesh.bottom_radius = 0.34
	tire_mesh.height = 0.22
	tire_mesh.material = trim
	for side in [-1.0, 1.0]:
		var pillar := _add_rounded_box(car_crash, "WindowPillar", Vector3(0.085, 0.47, 0.083), Vector3(side * 0.682, 1.19, -0.36), 0.012, trim)
		pillar.rotation.z = side * 0.075
		_add_rounded_box(car_crash, "WindowTrim", Vector3(0.056, 0.04, 2.15), Vector3(side * 0.73, 0.971, -0.25), 0.013, alloy)
		_add_rounded_box(car_crash, "SideMoulding", Vector3(0.04, 0.075, 1.97), Vector3(side * 0.892, 0.63, -0.04), 0.015, trim)
		_add_box(car_crash, "DoorHandle", Vector3(0.04, 0.04, 0.18), Vector3(side * 0.89, 0.87, -0.25), trim)
		if side > 0.0:
			_add_rounded_box(car_crash, "MirrorHousing", Vector3(0.23, 0.1, 0.17), Vector3(0.86, 1.06, 0.56), 0.034, paint)
		_add_box(car_crash, "TailLight", Vector3(0.34, 0.14, 0.06), Vector3(side * 0.62, 0.74, -2.13), tail_material)
		for axle in [-1.35, 1.25]:
			var tire := MeshInstance3D.new()
			tire.mesh = tire_mesh
			tire.position = Vector3(side * 0.86, 0.34, axle)
			tire.rotation.z = PI * 0.5
			car_crash.add_child(tire)
			_add_round_detail(car_crash, "WheelRim", Vector3(side * 0.98, 0.34, axle), 0.205, 0.034, alloy).rotation.z = PI * 0.5
			_add_round_detail(car_crash, "WheelHub", Vector3(side * 1.005, 0.34, axle), 0.069, 0.048, trim).rotation.z = PI * 0.5
			for spoke_index in range(5):
				var angle := float(spoke_index) * TAU / 5.0
				var lug := Vector2(cos(angle), sin(angle)) * 0.113
				_add_round_detail(car_crash, "RecessedLug", Vector3(side, 0.34 + lug.x, axle + lug.y), 0.022, 0.016, trim).rotation.z = PI * 0.5

	_add_box(car_crash, "SurvivingHeadlight", Vector3(0.35, 0.15, 0.075), Vector3(0.58, 0.73, 1.91), snow_material)
	_add_rounded_box(car_crash, "BrokenHeadlightHousing", Vector3(0.34, 0.15, 0.08), Vector3(-0.54, 0.69, 1.81), 0.03, trim).rotation.y = -0.31
	var headlight := SpotLight3D.new()
	headlight.position = Vector3(0.58, 0.73, 1.98)
	headlight.rotation.y = PI
	headlight.light_color = Color(1.0, 0.87, 0.61)
	headlight.light_energy = 4.5
	headlight.spot_range = 10.0
	headlight.spot_angle = 33.0
	car_crash.add_child(headlight)
	var headlight_spill := OmniLight3D.new()
	headlight_spill.position = Vector3(0.84, 0.68, 1.85)
	headlight_spill.light_color = headlight.light_color
	headlight_spill.light_energy = 0.8
	headlight_spill.omni_range = 2.4
	car_crash.add_child(headlight_spill)
	var tail_glow := OmniLight3D.new()
	tail_glow.position = Vector3(0.0, 0.85, -2.4)
	tail_glow.light_color = Color(1.0, 0.14, 0.09)
	tail_glow.light_energy = 1.5
	tail_glow.omni_range = 5.0
	car_crash.add_child(tail_glow)
	_create_crash_blood()
	_create_crash_smoke()
	car_pull_handle = _add_collision_box(car_crash, "RearGrip", Vector3(1.55, 0.59, 0.23), Vector3(0, 0.52, -2.19))
	car_pull_handle.add_to_group("interactable")
	car_pull_handle.add_to_group("car_pull_handle")
	car_pull_handle.collision_mask = 0
	car_pull_handle.collision_layer = 0
	drop_inventory_item("car_keys", car_crash.to_global(Vector3(-1.34, 0.03, -0.85)), -0.38, true)

func _add_car_shell(part_name: String, sections: Array[Vector4], bevel: float, material: StandardMaterial3D) -> void:
	var vertices := PackedVector3Array()
	for section in sections:
		var z := section.x
		var width := section.y
		var bottom := section.z
		var top := section.w
		var corner := minf(bevel, (top - bottom) * 0.42)
		vertices.append_array(PackedVector3Array([
			Vector3(-width + bevel, bottom, z), Vector3(width - bevel, bottom, z),
			Vector3(width, bottom + corner, z), Vector3(width, top - corner, z),
			Vector3(width - bevel, top, z), Vector3(-width + bevel, top, z),
			Vector3(-width, top - corner, z), Vector3(-width, bottom + corner, z)
		]))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for section_index in range(sections.size() - 1):
		var rear := section_index * 8
		var front := rear + 8
		for edge in range(8):
			var next := (edge + 1) % 8
			for index in [rear + edge, front + next, rear + next, rear + edge, front + edge, front + next]:
				surface.add_vertex(vertices[index])
	var last := (sections.size() - 1) * 8
	for edge in range(1, 7):
		for index in [0, edge, edge + 1, last, last + edge + 1, last + edge]:
			surface.add_vertex(vertices[index])
	surface.generate_normals()
	surface.set_material(material)
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = surface.commit()
	car_crash.add_child(part)

func _create_crash_blood() -> void:
	var stains := Node3D.new()
	stains.name = "CrashBloodOnSnow"
	add_child(stains)
	stains.global_transform = car_crash.global_transform
	var blood := _make_material(Color(0.24, 0.018, 0.027), 0.52)
	var stain_mesh := CylinderMesh.new()
	stain_mesh.height = 0.009
	stain_mesh.radial_segments = 15
	stain_mesh.material = blood
	var stain_positions: Array[Vector3] = [
		Vector3(1.23, -0.029, 1.42),
		Vector3(1.52, -0.028, 1.48),
		Vector3(1.38, -0.027, 1.84),
		Vector3(1.66, -0.026, 1.97),
		Vector3(1.28, -0.025, 2.23)
	]
	for index in range(stain_positions.size()):
		var stain := MeshInstance3D.new()
		stain.mesh = stain_mesh
		stain.position = stain_positions[index]
		var size := 0.55 / float(index + 1)
		stain.scale = Vector3(size, 1.0, size * 0.67)
		stain.rotation.y = float(index) * 0.7
		stains.add_child(stain)

func _create_crash_smoke() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.21, 0.23, 0.25, 0.46), Color(0.18, 0.19, 0.21, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var puff := QuadMesh.new()
	puff.size = Vector2(1.7, 1.7)
	puff.material = material
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3(0.26, 1.0, 0.08)
	motion.spread = 22.0
	motion.initial_velocity_min = 0.55
	motion.initial_velocity_max = 1.2
	motion.gravity = Vector3(0.14, 0.18, 0.0)
	motion.scale_min = 0.65
	motion.scale_max = 1.6
	var smoke := GPUParticles3D.new()
	smoke.name = "EngineSmoke"
	smoke.position = Vector3(-0.18, 1.01, 1.49)
	smoke.amount = 32
	smoke.lifetime = 3.8
	smoke.process_material = motion
	smoke.draw_pass_1 = puff
	smoke.visibility_aabb = AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 8.0, 6.0))
	car_crash.add_child(smoke)

func set_car_cooling(pours: int) -> void:
	if not is_instance_valid(car_crash):
		return
	var smoke := car_crash.get_node("EngineSmoke") as GPUParticles3D
	smoke.emitting = pours < 2
	smoke.amount_ratio = 0.42 if pours == 1 else 1.0

func enable_car_pull() -> void:
	car_pull_handle.collision_layer = 2

func finish_car_pull() -> void:
	car_pull_handle.collision_layer = 0
	set_car_pull_progress(1.0, false)

func set_car_pull_progress(progress: float, animated: bool) -> Tween:
	var destination := CAR_CRASH_POSITION.lerp(READY_CAR_POSITION, progress)
	var angle := lerpf(-0.19, PI * 0.5, progress)
	if not animated:
		car_crash.position = destination
		car_crash.rotation.y = angle
		return null
	var movement := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	movement.tween_property(car_crash, "position", destination, 0.46)
	movement.tween_property(car_crash, "rotation:y", angle, 0.46)
	return movement

func _create_boundary_fences() -> void:
	var fence_material := _make_material(Color(0.24, 0.14, 0.09, 1.0), 0.92)
	var left_x := -10.5
	var right_x := 10.5
	var front_z := -4.5
	var back_z := -21.5
	var fence_runs: Array[Dictionary] = [
		{"start": Vector3(left_x, 0.0, back_z), "end": Vector3(right_x, 0.0, back_z)},
		{"start": Vector3(left_x, 0.0, back_z), "end": Vector3(left_x, 0.0, front_z)},
		{"start": Vector3(right_x, 0.0, back_z), "end": Vector3(right_x, 0.0, -14.0)},
		{"start": Vector3(right_x, 0.0, -11.4), "end": Vector3(right_x, 0.0, front_z)},
		{"start": Vector3(left_x, 0.0, front_z), "end": Vector3(-4.2, 0.0, front_z)},
		{"start": Vector3(2.7, 0.0, front_z), "end": Vector3(right_x, 0.0, front_z)}
	]
	for fence_run in fence_runs:
		var start: Vector3 = fence_run["start"]
		var end: Vector3 = fence_run["end"]
		_add_property_fence_run(start, end, fence_material)

func _add_property_fence_run(start: Vector3, end: Vector3, material: StandardMaterial3D) -> void:
	var delta := end - start
	var length := Vector2(delta.x, delta.z).length()
	var horizontal := absf(delta.x) >= absf(delta.z)
	var midpoint := (start + end) * 0.5
	var fence_body := StaticBody3D.new()
	fence_body.name = "PropertyFenceCollision"
	fence_body.position = midpoint + Vector3.UP * 0.62
	var fence_shape := BoxShape3D.new()
	fence_shape.size = Vector3(length, 1.35, 0.16) if horizontal else Vector3(0.16, 1.35, length)
	var fence_collider := CollisionShape3D.new()
	fence_collider.shape = fence_shape
	fence_body.add_child(fence_collider)
	add_child(fence_body)
	var post_count := maxi(1, ceili(length / 2.25))
	for index in range(post_count + 1):
		var post_position := start.lerp(end, float(index) / float(post_count))
		post_position.y = 0.62
		_add_box(self, "PropertyFencePost", Vector3(0.18, 1.35, 0.18), post_position, material)
	for rail_y in [0.35, 0.91]:
		var rail_size := Vector3(length, 0.12, 0.14) if horizontal else Vector3(0.14, 0.12, length)
		_add_box(self, "PropertyFenceRail", rail_size, midpoint + Vector3.UP * rail_y, material)

func _create_tree_meshes(tree: StaticBody3D, fir: bool) -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.12
	trunk_mesh.bottom_radius = 0.2
	trunk_mesh.height = 2.8
	trunk_mesh.radial_segments = 6
	trunk_mesh.material = wood_dark
	var trunk := MeshInstance3D.new()
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.4
	tree.add_child(trunk)

	var green_material: StandardMaterial3D = fir_material if fir else pine_material
	var tier_radii: Array[float] = [1.35, 1.08, 0.82, 0.57]
	var tier_heights: Array[float] = [2.25, 2.0, 1.75, 1.45]
	var tier_centers: Array[float] = [2.25, 3.05, 3.82, 4.5]
	for tier in range(tier_radii.size()):
		var foliage_mesh := CylinderMesh.new()
		foliage_mesh.top_radius = 0.0
		foliage_mesh.bottom_radius = tier_radii[tier]
		foliage_mesh.height = tier_heights[tier]
		foliage_mesh.radial_segments = 7
		foliage_mesh.material = green_material
		var foliage := MeshInstance3D.new()
		foliage.mesh = foliage_mesh
		foliage.position.y = tier_centers[tier]
		tree.add_child(foliage)

		var snow_mesh := CylinderMesh.new()
		snow_mesh.top_radius = 0.0
		snow_mesh.bottom_radius = tier_radii[tier] * 0.64
		snow_mesh.height = 0.58 if tier < 3 else 0.42
		snow_mesh.radial_segments = 7
		snow_mesh.material = tree_snow_material
		var snow_cap := MeshInstance3D.new()
		snow_cap.mesh = snow_mesh
		snow_cap.position.y = tier_centers[tier] + tier_heights[tier] * 0.34
		tree.add_child(snow_cap)

		if tree_branch_shapes.size() <= tier:
			tree_branch_shapes.append(foliage_mesh.create_convex_shape())
		var branch_collider := CollisionShape3D.new()
		branch_collider.shape = tree_branch_shapes[tier]
		branch_collider.position.y = tier_centers[tier]
		tree.add_child(branch_collider)

	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.2
	trunk_shape.height = 2.8
	var trunk_collider := CollisionShape3D.new()
	trunk_collider.shape = trunk_shape
	trunk_collider.position.y = 1.4
	tree.add_child(trunk_collider)

# Build a larger room with enough space for the bed, table and stove.
func _create_cabin() -> void:
	var cabin := Node3D.new()
	cabin.name = "Cabin"
	cabin.position = Vector3(0.0, 0.0, -12.0)
	add_child(cabin)

	_add_room_walls(cabin)
	_add_interior_floor(cabin)
	_add_wall_logs(cabin)
	_add_gable_roof(cabin)
	_add_windows(cabin)
	_add_door_and_porch(cabin)
	_add_bed_and_nightstand(cabin)
	_add_table_and_radio(cabin)
	_add_fireplace(cabin)
	_add_cabin_light(cabin)
	_add_interior_props(cabin)
	_add_front_door(cabin)

func _add_front_door(cabin: Node3D) -> void:
	front_door_pivot = Node3D.new()
	front_door_pivot.name = "FrontDoorHinge"
	front_door_pivot.position = Vector3(-0.9, 0.0, 4.48)
	cabin.add_child(front_door_pivot)

	var door := StaticBody3D.new()
	door.name = "FrontDoor"
	door.position = Vector3(0.9, 1.2, 0.0)
	door.add_to_group("interactable")
	door.add_to_group("front_door")
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 2.4, 0.18)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	door.add_child(collider)
	_add_rounded_box(door, "DoorCore", Vector3(1.78, 2.39, 0.095), Vector3.ZERO, 0.018, log_dark)
	for board_index in range(7):
		var board_x := -0.738 + float(board_index) * 0.246
		var grain := log_dark if board_index in [1, 4, 5] else log_light
		_add_rounded_box(door, "VerticalPlank", Vector3(0.238, 2.35, 0.13), Vector3(board_x, 0.0, 0.0), 0.014, grain)
	for face in [-1.0, 1.0]:
		var face_z: float = face * 0.081
		for rail_y in [-0.87, 0.85]:
			_add_rounded_box(door, "DoorCrossrail", Vector3(1.63, 0.16, 0.064), Vector3(0.0, rail_y, face_z), 0.018, log_dark)
			for pin_x in [-0.66, 0.66]:
				_add_round_detail(door, "IronPin", Vector3(pin_x, rail_y, face * 0.114), 0.026, 0.017, metal_material).rotation.x = PI / 2.0
		_add_rounded_box(door, "LockPlate", Vector3(0.14, 0.27, 0.028), Vector3(0.65, -0.04, face * 0.094), 0.012, metal_material)
		_add_rounded_box(door, "IronLever", Vector3(0.24, 0.047, 0.135), Vector3(0.57, 0.012, face * 0.158), 0.018, stone_material)
	var brace := _add_rounded_box(door, "DiagonalBrace", Vector3(1.95, 0.133, 0.055), Vector3(0.0, 0.0, -0.089), 0.016, log_dark)
	brace.rotation.z = 0.87
	for hinge_y in [-0.86, 0.85]:
		_add_rounded_box(door, "IronStrap", Vector3(0.38, 0.079, 0.033), Vector3(-0.64, hinge_y, 0.122), 0.011, metal_material)
		_add_round_detail(door, "HingeBarrel", Vector3(-0.862, hinge_y, 0.121), 0.038, 0.17, metal_material)
	_add_box(cabin, "FrontDoorFrameLeft", Vector3(0.12, 2.55, 0.14), Vector3(-0.96, 1.2, 4.5), wood_dark)
	_add_box(cabin, "FrontDoorFrameRight", Vector3(0.12, 2.55, 0.14), Vector3(0.96, 1.2, 4.5), wood_dark)
	_add_box(cabin, "FrontDoorFrameTop", Vector3(2.04, 0.14, 0.14), Vector3(0.0, 2.48, 4.5), wood_dark)
	front_door_pivot.add_child(door)
	door_creak_player = AudioStreamPlayer.new()
	door_creak_player.name = "DoorCreak"
	door_creak_player.stream = DOOR_CREAK
	door_creak_player.volume_db = 3.0
	cabin.add_child(door_creak_player)
	door_knock_player = AudioStreamPlayer3D.new()
	door_knock_player.name = "DoorKnock"
	door_knock_player.stream = DOOR_KNOCK
	door_knock_player.position = Vector3(0.0, 1.25, 5.05)
	door_knock_player.volume_db = -5.0
	door_knock_player.max_distance = 18.0
	door_knock_player.unit_size = 4.0
	cabin.add_child(door_knock_player)

func _add_cabin_light(cabin: Node3D) -> void:
	_add_box(cabin, "CeilingLampPlate", Vector3(0.52, 0.08, 0.52), Vector3(0.0, 4.36, 0.2), metal_material)
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.13
	bulb_mesh.height = 0.26
	var bulb := MeshInstance3D.new()
	bulb.name = "CeilingBulb"
	bulb.mesh = bulb_mesh
	bulb.position = Vector3(0.0, 3.07, 0.2)
	bulb.material_override = lamp_bulb_off
	cabin.add_child(bulb)
	cabin_bulb = bulb
	_add_box(cabin, "LampSocket", Vector3(0.18, 0.15, 0.18), Vector3(0.0, 3.23, 0.2), metal_material)
	_add_box(cabin, "LampStem", Vector3(0.045, 1.1, 0.045), Vector3(0.0, 3.84, 0.2), metal_material)

	cabin_light = OmniLight3D.new()
	cabin_light.name = "CeilingLight"
	cabin_light.light_color = Color(1.0, 0.68, 0.38)
	cabin_light.light_energy = 2.8
	cabin_light.omni_range = 12.0
	cabin_light.shadow_enabled = true
	cabin_light.shadow_blur = 1.4
	cabin_light.position = Vector3(0.0, 3.0, 0.2)
	cabin_light.visible = cabin_light_enabled
	cabin.add_child(cabin_light)
	_set_cabin_light_visible(cabin_light_enabled)

	var switch := StaticBody3D.new()
	switch.name = "CabinLightSwitch"
	switch.position = Vector3(-4.48, 1.5, 3.15)
	switch.add_to_group("interactable")
	switch.add_to_group("light_switch")
	var switch_shape := BoxShape3D.new()
	switch_shape.size = Vector3(0.12, 0.34, 0.24)
	var switch_collider := CollisionShape3D.new()
	switch_collider.shape = switch_shape
	switch_collider.position.x = 0.06
	switch.add_child(switch_collider)
	var enamel := _make_material(Color(0.64, 0.6, 0.49), 0.43)
	var inset := _make_material(Color(0.24, 0.21, 0.16), 0.68)
	_add_rounded_box(switch, "SwitchPlate", Vector3(0.08, 0.25, 0.18), Vector3(0.02, 0.0, 0.0), 0.018, enamel)
	_add_rounded_box(switch, "SwitchInset", Vector3(0.025, 0.14, 0.10), Vector3(0.063, 0.0, 0.0), 0.009, inset)
	var rocker := _add_rounded_box(switch, "SwitchToggle", Vector3(0.045, 0.092, 0.061), Vector3(0.079, 0.0, 0.0), 0.01, enamel)
	rocker.rotation.z = -0.16
	for y in [-0.096, 0.096]:
		var screw := _add_round_detail(switch, "SwitchScrew", Vector3(0.061, y, 0.0), 0.008, 0.006, metal_material)
		screw.rotation.z = PI * 0.5
		_add_box(switch, "ScrewSlot", Vector3(0.002, 0.0025, 0.012), Vector3(0.065, y, 0.0), inset)
	cabin.add_child(switch)

func _add_interior_props(cabin: Node3D) -> void:
	var cupboard := Node3D.new()
	cupboard.name = "Wardrobe"
	cupboard.position = Vector3(3.95, 1.08, 1.85)
	cupboard.rotation.y = -PI / 2.0
	cabin.add_child(cupboard)
	wardrobe_door_creak_player = AudioStreamPlayer3D.new()
	wardrobe_door_creak_player.name = "WardrobeDoorCreak"
	wardrobe_door_creak_player.stream = DOOR_CREAK
	wardrobe_door_creak_player.volume_db = 3.0
	wardrobe_door_creak_player.max_distance = 18.0
	wardrobe_door_creak_player.unit_size = 4.0
	cupboard.add_child(wardrobe_door_creak_player)
	wardrobe_front_blocker = StaticBody3D.new()
	wardrobe_front_blocker.name = "WardrobeFrontBlocker"
	wardrobe_front_blocker.collision_layer = WARDROBE_BLOCKER_LAYER
	wardrobe_front_blocker.collision_mask = 0
	var wardrobe_front_shape := BoxShape3D.new()
	wardrobe_front_shape.size = Vector3(0.94, 2.15, 0.06)
	var wardrobe_front_collider := CollisionShape3D.new()
	wardrobe_front_collider.shape = wardrobe_front_shape
	wardrobe_front_collider.position = Vector3(0.0, 0.0, 0.445)
	wardrobe_front_blocker.add_child(wardrobe_front_collider)
	cupboard.add_child(wardrobe_front_blocker)
	var wardrobe_interior_blocker := StaticBody3D.new()
	wardrobe_interior_blocker.name = "WardrobeInteriorBlocker"
	wardrobe_interior_blocker.collision_layer = WARDROBE_BLOCKER_LAYER
	wardrobe_interior_blocker.collision_mask = 0
	var wardrobe_interior_shape := BoxShape3D.new()
	wardrobe_interior_shape.size = Vector3(0.76, 1.9, 0.68)
	var wardrobe_interior_collider := CollisionShape3D.new()
	wardrobe_interior_collider.shape = wardrobe_interior_shape
	wardrobe_interior_collider.position = Vector3(0.0, 0.0, -0.015)
	wardrobe_interior_blocker.add_child(wardrobe_interior_collider)
	cupboard.add_child(wardrobe_interior_blocker)
	for shell_data in [
		{"name": "WardrobeLeftSideCollision", "size": Vector3(0.08, 2.15, 0.92), "position": Vector3(-0.43, 0.0, 0.0)},
		{"name": "WardrobeRightSideCollision", "size": Vector3(0.08, 2.15, 0.92), "position": Vector3(0.43, 0.0, 0.0)},
		{"name": "WardrobeBackCollision", "size": Vector3(0.94, 2.15, 0.08), "position": Vector3(0.0, 0.0, -0.42)},
		{"name": "WardrobeTopCollision", "size": Vector3(0.94, 0.08, 0.84), "position": Vector3(0.0, 1.03, 0.0)},
		{"name": "WardrobeBaseCollision", "size": Vector3(0.94, 0.08, 0.84), "position": Vector3(0.0, -1.03, 0.0)}
	]:
		var shell_part := _add_collision_box(cupboard, shell_data["name"], shell_data["size"], shell_data["position"])
		shell_part.add_to_group("wardrobe_shell")
	_add_box(cupboard, "WardrobeLeftSide", Vector3(0.08, 2.15, 0.92), Vector3(-0.43, 0.0, 0.0), wood_dark)
	_add_box(cupboard, "WardrobeRightSide", Vector3(0.08, 2.15, 0.92), Vector3(0.43, 0.0, 0.0), wood_dark)
	_add_box(cupboard, "WardrobeBack", Vector3(0.94, 2.15, 0.08), Vector3(0.0, 0.0, -0.42), wood_dark)
	_add_box(cupboard, "WardrobeTop", Vector3(0.94, 0.08, 0.84), Vector3(0.0, 1.03, 0.0), wood_dark)
	_add_box(cupboard, "WardrobeBase", Vector3(0.94, 0.08, 0.84), Vector3(0.0, -1.03, 0.0), wood_dark)
	_add_box(cupboard, "WardrobeShelfBottom", Vector3(0.78, 0.07, 0.72), Vector3(0.0, -0.7, -0.02), wood_light)
	_add_box(cupboard, "WardrobeShelfLower", Vector3(0.78, 0.07, 0.72), Vector3(0.0, -0.28, -0.02), wood_light)
	_add_box(cupboard, "WardrobeShelfUpper", Vector3(0.78, 0.07, 0.72), Vector3(0.0, 0.38, -0.02), wood_light)
	var fabric_top := blanket_material.duplicate() as StandardMaterial3D
	fabric_top.albedo_color = blanket_material.albedo_color.lightened(0.12)
	_add_rounded_box(cupboard, "WardrobeFoldedClothes", Vector3(0.34, 0.09, 0.34), Vector3(-0.18, -0.205, -0.06), 0.033, blanket_material)
	_add_rounded_box(cupboard, "WardrobeFoldedClothesTop", Vector3(0.32, 0.08, 0.32), Vector3(-0.17, -0.129, -0.059), 0.029, fabric_top)
	var cardboard := _make_material(Color(0.35, 0.235, 0.129), 0.89)
	var box_lid := _make_material(Color(0.47, 0.34, 0.20), 0.83)
	_add_storage_box(cupboard, "WardrobeStorageBox", Vector3(0.18, 0.54, -0.06), Vector3(0.3, 0.25, 0.3), cardboard, box_lid)
	_add_storage_box(cupboard, "WardrobeSmallBox", Vector3(-0.18, 0.485, -0.11), Vector3(0.22, 0.14, 0.23), wood_dark, wood_light)
	_add_box(cupboard, "WardrobeCrown", Vector3(0.99, 0.07, 0.065), Vector3(0.0, 1.025, 0.437), wood_light)
	_add_box(cupboard, "WardrobeBaseTrim", Vector3(0.96, 0.08, 0.075), Vector3(0.0, -0.99, 0.437), wood_light)
	var key_pickup := StaticBody3D.new()
	key_pickup.name = "LatrineKey"
	key_pickup.position = Vector3(0.0, -0.245, 0.31)
	key_pickup.collision_layer = 2
	key_pickup.collision_mask = 0
	key_pickup.add_to_group("interactable")
	key_pickup.add_to_group("latrine_key")
	var key_shape := BoxShape3D.new()
	key_shape.size = Vector3(0.28, 0.08, 0.18)
	var key_collider := CollisionShape3D.new()
	key_collider.shape = key_shape
	key_collider.position.y = 0.03
	key_pickup.add_child(key_collider)
	var key_model := _make_simple_key_model()
	key_model.name = "LatrineKeyModel"
	key_model.position.y = -0.02
	key_pickup.add_child(key_model)
	cupboard.add_child(key_pickup)
	wardrobe_left_door = Node3D.new()
	wardrobe_left_door.name = "WardrobeLeftHinge"
	wardrobe_left_door.position = Vector3(-0.45, 0.0, 0.445)
	cupboard.add_child(wardrobe_left_door)
	var left_door := AnimatableBody3D.new()
	left_door.name = "WardrobeDoorLeft"
	left_door.collision_layer = 2
	left_door.collision_mask = 0
	left_door.add_to_group("interactable")
	left_door.add_to_group("wardrobe")
	var left_door_shape := BoxShape3D.new()
	left_door_shape.size = Vector3(0.48, 1.96, 0.08)
	var left_door_collider := CollisionShape3D.new()
	left_door_collider.shape = left_door_shape
	left_door_collider.position.x = 0.22
	left_door.add_child(left_door_collider)
	_add_wardrobe_door_details(left_door, 1.0, wood_light)
	wardrobe_left_door.add_child(left_door)
	wardrobe_right_door = Node3D.new()
	wardrobe_right_door.name = "WardrobeRightHinge"
	wardrobe_right_door.position = Vector3(0.45, 0.0, 0.445)
	cupboard.add_child(wardrobe_right_door)
	var right_door := AnimatableBody3D.new()
	right_door.name = "WardrobeDoorRight"
	right_door.collision_layer = 2
	right_door.collision_mask = 0
	right_door.add_to_group("interactable")
	right_door.add_to_group("wardrobe")
	var right_door_shape := BoxShape3D.new()
	right_door_shape.size = Vector3(0.48, 1.96, 0.08)
	var right_door_collider := CollisionShape3D.new()
	right_door_collider.shape = right_door_shape
	right_door_collider.position.x = -0.22
	right_door.add_child(right_door_collider)
	_add_wardrobe_door_details(right_door, -1.0, door_material)
	wardrobe_right_door.add_child(right_door)
	var tv_stand := Node3D.new()
	tv_stand.name = "TelevisionStand"
	tv_stand.position = Vector3(0.0, 0.0, -3.82)
	cabin.add_child(tv_stand)
	_add_collision_box(tv_stand, "TVStandCollision", Vector3(1.9, 0.85, 0.68), Vector3(0.0, 0.43, 0.0))
	_add_box(tv_stand, "TVStandBody", Vector3(1.86, 0.78, 0.64), Vector3(0.0, 0.42, 0.0), wood_dark)
	_add_box(tv_stand, "TVStandTop", Vector3(2.0, 0.12, 0.76), Vector3(0.0, 0.86, 0.0), wood_light)
	television_body = StaticBody3D.new()
	television_body.name = "Television"
	television_body.position = Vector3(0.0, 1.42, -0.08)
	television_body.add_to_group("interactable")
	television_body.add_to_group("television")
	var tv_shape := BoxShape3D.new()
	tv_shape.size = Vector3(1.25, 0.92, 0.32)
	var tv_collider := CollisionShape3D.new()
	tv_collider.shape = tv_shape
	television_body.add_child(tv_collider)
	var tv_shell := _make_material(Color(0.075, 0.081, 0.086), 0.58)
	var tv_trim := _make_material(Color(0.18, 0.19, 0.20), 0.44)
	var tv_vents := _make_material(Color(0.023, 0.026, 0.028), 0.85)
	_add_rounded_box(television_body, "TelevisionBody", Vector3(1.25, 0.92, 0.32), Vector3.ZERO, 0.065, tv_shell)
	_add_rounded_box(television_body, "TelevisionBezel", Vector3(1.2, 0.86, 0.073), Vector3(0.0, 0.0, 0.158), 0.032, tv_trim)
	_add_rounded_box(television_body, "TelevisionScreenBacking", Vector3(1.102, 0.742, 0.028), Vector3(0.0, 0.02, 0.185), 0.01, tv_vents)
	for slot in range(12):
		_add_box(television_body, "TelevisionSpeakerSlot", Vector3(0.023, 0.011, 0.003), Vector3(-0.31 + slot * 0.033, -0.385, 0.195), tv_vents)
	_add_rounded_box(television_body, "TelevisionPowerButton", Vector3(0.058, 0.028, 0.019), Vector3(0.41, -0.383, 0.197), 0.006, tv_shell)
	_add_box(television_body, "TelevisionPowerIndicator", Vector3(0.014, 0.008, 0.004), Vector3(0.47, -0.383, 0.198), glass_material)
	var screen_mesh := QuadMesh.new()
	screen_mesh.size = Vector2(1.08, 0.72)
	television_screen = MeshInstance3D.new()
	television_screen.name = "TelevisionScreen"
	television_screen.mesh = screen_mesh
	television_screen.position = Vector3(0.0, 0.02, 0.205)
	television_screen.material_override = tv_screen_material
	television_body.add_child(television_screen)
	tv_feed_viewport = SubViewport.new()
	tv_feed_viewport.name = "TVFeedViewport"
	tv_feed_viewport.size = Vector2i(320, 180)
	tv_feed_viewport.disable_3d = true
	tv_feed_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tv_feed_node = Node2D.new()
	tv_feed_node.name = "TVFeed"
	tv_feed_node.set_script(TV_FEED_SCRIPT)
	tv_feed_node.process_mode = Node.PROCESS_MODE_DISABLED
	tv_feed_viewport.add_child(tv_feed_node)
	television_body.add_child(tv_feed_viewport)
	tv_stand.add_child(television_body)
	television_audio = AudioStreamPlayer3D.new()
	television_audio.name = "TelevisionSound"
	var tv_hiss_loop := TV_HISS.duplicate() as AudioStreamWAV
	if tv_hiss_loop:
		tv_hiss_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	television_audio.stream = tv_hiss_loop
	television_audio.volume_db = -14.0
	television_audio.max_distance = 18.0
	television_audio.unit_size = 4.0
	television_body.add_child(television_audio)
	_add_box(tv_stand, "TelevisionFoot", Vector3(0.32, 0.18, 0.25), Vector3(0.0, 0.94, 0.0), metal_material)
	_add_box(cabin, "WallShelf", Vector3(1.6, 0.12, 0.38), Vector3(2.15, 2.45, -4.0), wood_light)
	for book_index in range(4):
		var book_color := wood_dark if book_index % 2 == 0 else door_material
		var book := _add_box(cabin, "Book", Vector3(0.14, 0.42, 0.24), Vector3(1.55 + float(book_index) * 0.19, 2.72, -4.0), book_color)
		shelf_books.append(book)
	var cross_material := _make_material(Color(0.82, 0.58, 0.17, 1.0), 0.42)
	cross_material.metallic = 0.48
	_add_box(cabin, "WallCrossVertical", Vector3(0.16, 1.25, 0.08), Vector3(-3.55, 2.05, -4.2), cross_material)
	_add_box(cabin, "WallCrossHorizontal", Vector3(0.82, 0.16, 0.08), Vector3(-3.55, 2.25, -4.2), cross_material)

func rearrange_cabin_props() -> void:
	for index in range(shelf_books.size()):
		var book := shelf_books[index]
		book.position = Vector3(2.25, 2.58 + float(index) * 0.14, -3.96)
		book.rotation = Vector3(0.0, 0.0, PI / 2.0)
	var remote := get_tree().get_first_node_in_group("tv_remote") as Node3D
	var nightstand := get_node("Cabin/Nightstand")
	if is_instance_valid(remote) and not remote.is_queued_for_deletion() and remote.get_parent() != nightstand:
		remote.reparent(nightstand, false)
		remote.position = Vector3(0.12, 0.91, 0.04)
		remote.rotation.y = -0.32

func _add_wardrobe_door_details(door: Node3D, side: float, face: StandardMaterial3D) -> void:
	_add_rounded_box(door, "WardrobeDoorFrame", Vector3(0.48, 1.96, 0.06), Vector3(side * 0.22, 0.0, 0.0), 0.018, face)
	for panel_y in [-0.47, 0.47]:
		var panel_centre := Vector3(side * 0.22, panel_y, 0.032)
		_add_rounded_box(door, "PanelTrim", Vector3(0.32, 0.79, 0.036), panel_centre, 0.016, wood_dark)
		_add_rounded_box(door, "RaisedPanel", Vector3(0.257, 0.72, 0.034), panel_centre + Vector3.BACK * 0.022, 0.015, face)
	for hinge_y in [-0.73, 0.73]:
		var hinge := _add_round_detail(door, "HingePin", Vector3(side * 0.029, hinge_y, 0.043), 0.014, 0.14, metal_material)
		hinge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var handle_x := side * 0.39
	_add_rounded_box(door, "HandlePlate", Vector3(0.054, 0.148, 0.017), Vector3(handle_x, -0.05, 0.043), 0.007, metal_material)
	_add_rounded_box(door, "HandlePull", Vector3(0.026, 0.081, 0.032), Vector3(handle_x, -0.043, 0.068), 0.012, stone_material)

func _add_storage_box(cupboard: Node3D, name_prefix: String, location: Vector3, size: Vector3, cardboard: StandardMaterial3D, lid: StandardMaterial3D) -> void:
	var box := Node3D.new()
	box.name = name_prefix
	box.position = location
	cupboard.add_child(box)
	_add_rounded_box(box, "BoxBody", size, Vector3.ZERO, 0.012, cardboard)
	_add_rounded_box(box, "BoxLid", Vector3(size.x + 0.016, 0.038, size.z + 0.016), Vector3.UP * (size.y * 0.5 - 0.01), 0.012, lid)
	_add_rounded_box(box, "LabelHolder", Vector3(0.085, 0.04, 0.009), Vector3(0.0, 0.0, size.z * 0.5 + 0.003), 0.003, lid)
	_add_box(box, "LabelCard", Vector3(0.065, 0.026, 0.004), Vector3(0.0, 0.0, size.z * 0.5 + 0.008), mattress_material)

func is_inside_cabin(world_position: Vector3) -> bool:
	return abs(world_position.x) < 4.6 and world_position.z > -16.5 and world_position.z < -7.5

func get_drop_surface_height(world_position: Vector3) -> float:
	if is_inside_cabin(world_position):
		return 0.105
	if absf(world_position.x) < 1.85 and world_position.z > -7.525 and world_position.z < -6.075:
		return 0.19
	if absf(world_position.x) < 1.2 and world_position.z > -6.125 and world_position.z < -5.575:
		return 0.12
	var path_x: Array[float] = [0.0, 0.0, 0.15, 0.45, 0.9, 1.35, 1.85, 2.3, 2.7]
	for index in range(path_x.size()):
		var main_path_center := Vector3(path_x[index], 0.0, -5.4 + float(index) * 1.85)
		var angle := 0.06 if index % 2 == 0 else -0.04
		var main_path_offset := Vector3(world_position.x - main_path_center.x, 0.0, world_position.z - main_path_center.z).rotated(Vector3.UP, -angle)
		if absf(main_path_offset.x) <= 0.875 and absf(main_path_offset.z) <= 1.075:
			return 0.0375
	for index in range(6):
		var latrine_path_center := Vector3(-2.4 - float(index) * 1.2, 0.0, -4.7 + float(index) * 1.45)
		var latrine_path_offset := Vector3(world_position.x - latrine_path_center.x, 0.0, world_position.z - latrine_path_center.z).rotated(Vector3.UP, 0.45)
		if absf(latrine_path_offset.x) <= 0.725 and absf(latrine_path_offset.z) <= 1.0:
			return 0.0375
	for index in range(FIREWOOD_PATH_POINTS.size() - 1):
		var start: Vector3 = FIREWOOD_PATH_POINTS[index]
		var end: Vector3 = FIREWOOD_PATH_POINTS[index + 1]
		var path_axis := Vector2(end.x - start.x, end.z - start.z)
		var path_offset := Vector2(world_position.x - start.x, world_position.z - start.z)
		var along_path := clampf(path_offset.dot(path_axis) / path_axis.length_squared(), 0.0, 1.0)
		var closest_point := start.lerp(end, along_path)
		if Vector2(world_position.x - closest_point.x, world_position.z - closest_point.z).length() <= 0.8:
			return 0.0375
	for index in range(LANTERN_PATH_POINTS.size() - 1):
		var lantern_start: Vector3 = LANTERN_PATH_POINTS[index]
		var lantern_end: Vector3 = LANTERN_PATH_POINTS[index + 1]
		var lantern_path_axis := Vector2(lantern_end.x - lantern_start.x, lantern_end.z - lantern_start.z)
		var lantern_path_offset := Vector2(world_position.x - lantern_start.x, world_position.z - lantern_start.z)
		var lantern_along_path := clampf(lantern_path_offset.dot(lantern_path_axis) / lantern_path_axis.length_squared(), 0.0, 1.0)
		var lantern_closest_point := lantern_start.lerp(lantern_end, lantern_along_path)
		if Vector2(world_position.x - lantern_closest_point.x, world_position.z - lantern_closest_point.z).length() <= 0.8:
			return 0.0375
	return 0.0

# Keep the front doorway open so the player can leave the house.
func _add_room_walls(cabin: Node3D) -> void:
	_add_static_box(cabin, "BackWall", Vector3(10.0, 3.4, 0.35), Vector3(0.0, 1.7, -4.5), wood_dark)
	for side in [-1.0, 1.0]:
		var wall_x: float = float(side) * 4.825
		var side_name := "Left" if side < 0.0 else "Right"
		_add_static_box(cabin, side_name + "WallFront", Vector3(0.35, 3.4, 3.69), Vector3(wall_x, 1.7, -2.655), wood_dark)
		_add_static_box(cabin, side_name + "WallBack", Vector3(0.35, 3.4, 3.99), Vector3(wall_x, 1.7, 2.505), wood_dark)
		_add_static_box(cabin, side_name + "WallBelowWindow", Vector3(0.35, 1.375, 1.32), Vector3(wall_x, 0.6875, -0.15), wood_dark)
		_add_static_box(cabin, side_name + "WallAboveWindow", Vector3(0.35, 0.975, 1.32), Vector3(wall_x, 2.9125, -0.15), wood_dark)
	_add_static_box(cabin, "FrontWallLeft", Vector3(4.1, 3.4, 0.35), Vector3(-2.95, 1.7, 4.5), wood_dark)
	_add_static_box(cabin, "FrontWallRight", Vector3(4.1, 3.4, 0.35), Vector3(2.95, 1.7, 4.5), wood_dark)
	_add_static_box(cabin, "FrontDoorLintel", Vector3(1.8, 1.05, 0.35), Vector3(0.0, 2.875, 4.5), wood_dark)

func _add_interior_floor(cabin: Node3D) -> void:
	_add_box(cabin, "WoodFloorBase", Vector3(9.5, 0.08, 8.65), Vector3(0.0, 0.04, 0.0), wood_dark)
	for board_index in range(15):
		var board_x: float = -4.34 + float(board_index) * 0.62
		var board_material: StandardMaterial3D = wood_floor_a if board_index % 2 == 0 else wood_floor_b
		_add_box(cabin, "FloorBoard", Vector3(0.6, 0.025, 8.55), Vector3(board_x, 0.092, 0.0), board_material)

func _create_log_materials() -> void:
	var grain_noise := FastNoiseLite.new()
	grain_noise.frequency = 0.12
	var grain_ramp := Gradient.new()
	grain_ramp.offsets = PackedFloat32Array([0.0, 0.38, 0.63, 1.0])
	grain_ramp.colors = PackedColorArray([Color(0.43, 0.31, 0.23), Color(0.71, 0.61, 0.5), Color(0.9, 0.82, 0.72), Color.WHITE])
	var log_texture := NoiseTexture2D.new()
	log_texture.width = 128
	log_texture.height = 128
	log_texture.noise = grain_noise
	log_texture.color_ramp = grain_ramp
	log_texture.seamless = true
	log_light = wood_light.duplicate() as StandardMaterial3D
	log_dark = wood_dark.duplicate() as StandardMaterial3D
	for log_material in [log_light, log_dark]:
		log_material.albedo_texture = log_texture
		log_material.uv1_scale = Vector3(2.4, 0.5, 1.0)

func _add_wall_logs(cabin: Node3D) -> void:
	var front_log_mesh := CylinderMesh.new()
	front_log_mesh.top_radius = 0.14
	front_log_mesh.bottom_radius = 0.14
	front_log_mesh.height = 4.15
	front_log_mesh.radial_segments = 16
	var header_log_mesh := front_log_mesh.duplicate() as CylinderMesh
	header_log_mesh.height = 1.77
	var back_log_mesh := CylinderMesh.new()
	back_log_mesh.top_radius = 0.14
	back_log_mesh.bottom_radius = 0.14
	back_log_mesh.height = 9.9
	back_log_mesh.radial_segments = 16
	var side_log_mesh := CylinderMesh.new()
	side_log_mesh.top_radius = 0.14
	side_log_mesh.bottom_radius = 0.14
	side_log_mesh.height = 9.1
	side_log_mesh.radial_segments = 16

	for row in range(8):
		var log_y: float = 0.22 + float(row) * 0.42
		var log_material: StandardMaterial3D = log_light if row % 2 == 0 else log_dark
		if log_y >= 2.7:
			for face_z in [4.31, 4.68]:
				_add_log(cabin, header_log_mesh, Vector3(0.0, log_y, face_z), Vector3(0.0, 0.0, PI / 2.0), log_material).name = "DoorHeaderLog"
		for side in [-1.0, 1.0]:
			var front_x: float = float(side) * 2.95
			_add_log(cabin, front_log_mesh, Vector3(front_x, log_y, 4.68), Vector3(0.0, 0.0, PI / 2.0), log_material)
			_add_log(cabin, front_log_mesh, Vector3(front_x, log_y, 4.31), Vector3(0.0, 0.0, PI / 2.0), log_material)
		_add_log(cabin, back_log_mesh, Vector3(0.0, log_y, -4.68), Vector3(0.0, 0.0, PI / 2.0), log_material)
		_add_log(cabin, back_log_mesh, Vector3(0.0, log_y, -4.31), Vector3(0.0, 0.0, PI / 2.0), log_material)
		for side in [-1.0, 1.0]:
			_add_side_wall_log(cabin, side_log_mesh, float(side) * 4.99, log_y, log_material)
			_add_side_wall_log(cabin, side_log_mesh, float(side) * 4.64, log_y, log_material)

	for face_z in [4.31, 4.68]:
		_add_rounded_box(cabin, "DoorHeaderBeam", Vector3(1.85, 0.14, 0.23), Vector3(0.0, 2.565, face_z), 0.018, log_dark)
	_add_rounded_box(cabin, "BackWallBaseboard", Vector3(9.34, 0.13, 0.058), Vector3(0.0, 0.15, -4.28), 0.012, wood_light)
	for side in [-1.0, 1.0]:
		_add_rounded_box(cabin, "SideWallBaseboard", Vector3(0.058, 0.13, 8.55), Vector3(float(side) * 4.59, 0.15, 0.0), 0.012, wood_light)
		_add_rounded_box(cabin, "FrontWallBaseboard", Vector3(3.71, 0.13, 0.058), Vector3(float(side) * 2.755, 0.15, 4.27), 0.012, wood_light)

func _add_side_wall_log(parent: Node3D, mesh: CylinderMesh, wall_x: float, log_y: float, material: StandardMaterial3D) -> void:
	var rotation := Vector3(PI / 2.0, 0.0, 0.0)
	var overlaps_window := log_y + mesh.top_radius > 1.49 and log_y - mesh.top_radius < 2.31
	if not overlaps_window:
		_add_log(parent, mesh, Vector3(wall_x, log_y, 0.0), rotation, material)
		return
	var window_center_z := -0.15
	var window_half_length := 1.15 * 0.5
	var log_clearance := mesh.top_radius + 0.04
	var window_gap_start := window_center_z - window_half_length - log_clearance
	var window_gap_end := window_center_z + window_half_length + log_clearance
	for segment in range(2):
		var segment_start: float = -4.55 if segment == 0 else window_gap_end
		var segment_end: float = window_gap_start if segment == 0 else 4.55
		var segment_mesh := CylinderMesh.new()
		segment_mesh.top_radius = mesh.top_radius
		segment_mesh.bottom_radius = mesh.bottom_radius
		segment_mesh.height = segment_end - segment_start
		segment_mesh.radial_segments = mesh.radial_segments
		var segment_center := (segment_start + segment_end) * 0.5
		_add_log(parent, segment_mesh, Vector3(wall_x, log_y, segment_center), rotation, material)

func _add_log(parent: Node3D, mesh: CylinderMesh, location: Vector3, turn: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var log_mesh_instance := MeshInstance3D.new()
	log_mesh_instance.mesh = mesh
	log_mesh_instance.material_override = material
	log_mesh_instance.position = location
	log_mesh_instance.rotation = turn
	parent.add_child(log_mesh_instance)
	return log_mesh_instance

func _add_gable_roof(cabin: Node3D) -> void:
	var gable := MeshInstance3D.new()
	gable.name = "WoodGables"
	gable.mesh = _make_gable_mesh()
	gable.material_override = wood_light
	cabin.add_child(gable)

	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(10.7, 0.22, 5.15)
	roof_mesh.material = roof_material
	for side in [-1.0, 1.0]:
		var roof := MeshInstance3D.new()
		roof.mesh = roof_mesh
		roof.position = Vector3(0.0, 4.36, float(side) * 2.15)
		roof.rotation.x = float(side) * 0.4
		cabin.add_child(roof)
		var snow := MeshInstance3D.new()
		var snow_mesh := BoxMesh.new()
		snow_mesh.size = Vector3(10.55, 0.07, 5.1)
		snow_mesh.material = snow_material
		snow.mesh = snow_mesh
		snow.position = roof.position + Vector3(0.0, 0.14, 0.0)
		snow.rotation = roof.rotation
		cabin.add_child(snow)

func _add_windows(cabin: Node3D) -> void:
	for side in [-1.0, 1.0]:
		var wall_x: float = float(side) * 4.62
		var window_z := -0.15
		var window_name := "Left" if side < 0.0 else "Right"
		_add_collision_box(cabin, window_name + "WindowCollision", Vector3(0.08, 0.82, 1.15), Vector3(wall_x, 1.9, window_z))
		_add_box(cabin, "WindowGlass", Vector3(0.08, 0.82, 1.15), Vector3(wall_x, 1.9, window_z), glass_material)
		_add_box(cabin, "WindowTop", Vector3(0.16, 0.11, 1.32), Vector3(wall_x, 2.37, window_z), wood_light)
		_add_box(cabin, "WindowBottom", Vector3(0.16, 0.11, 1.32), Vector3(wall_x, 1.43, window_z), wood_light)
		_add_box(cabin, "WindowLeft", Vector3(0.16, 1.02, 0.11), Vector3(wall_x, 1.9, window_z - 0.66), wood_light)
		_add_box(cabin, "WindowRight", Vector3(0.16, 1.02, 0.11), Vector3(wall_x, 1.9, window_z + 0.66), wood_light)
		var window_light := OmniLight3D.new()
		window_light.light_color = Color(1.0, 0.38, 0.14)
		window_light.light_energy = 0.35
		window_light.omni_range = 3.2
		window_light.shadow_enabled = false
		window_light.position = Vector3(float(side) * 4.1, 1.9, window_z)
		cabin.add_child(window_light)

func _add_door_and_porch(cabin: Node3D) -> void:
	_add_box(cabin, "Porch", Vector3(3.7, 0.18, 1.45), Vector3(0.0, 0.1, 5.2), wood_dark)
	_add_box(cabin, "PorchStep", Vector3(2.4, 0.16, 0.55), Vector3(0.0, 0.04, 6.15), wood_light)
	_add_box(cabin, "PorchCanopy", Vector3(4.0, 0.18, 1.8), Vector3(0.0, 3.28, 5.35), roof_material)
	_add_box(cabin, "PorchCanopySnow", Vector3(4.02, 0.07, 1.82), Vector3(0.0, 3.42, 5.35), snow_material)
	for side in [-1.0, 1.0]:
		var post_x: float = float(side) * 1.86
		_add_static_box(cabin, "PorchPost", Vector3(0.16, 3.2, 0.16), Vector3(post_x, 1.68, 5.66), wood_light)
	_add_box(cabin, "PorchLamp", Vector3(0.2, 0.22, 0.12), Vector3(0.0, 2.55, 4.66), glass_material)
	var porch_light := OmniLight3D.new()
	porch_light.light_color = Color(1.0, 0.45, 0.18)
	porch_light.light_energy = 0.7
	porch_light.omni_range = 5.0
	porch_light.shadow_enabled = false
	porch_light.position = Vector3(0.0, 2.25, 4.95)
	cabin.add_child(porch_light)

func _add_bed_and_nightstand(cabin: Node3D) -> void:
	var bed := Node3D.new()
	bed.name = "Bed"
	bed.position = Vector3(3.25, 0.0, -1.35)
	cabin.add_child(bed)
	var bed_collision := _add_collision_box(bed, "BedCollision", Vector3(2.2, 0.85, 3.25), Vector3(0.0, 0.45, 0.0))
	bed_collision.add_to_group("interactable")
	bed_collision.add_to_group("sleep_bed")
	var piping := _make_material(Color(0.58, 0.54, 0.45), 0.98)
	var blanket_seam := blanket_material.duplicate() as StandardMaterial3D
	blanket_seam.albedo_color = blanket_material.albedo_color.darkened(0.22)
	_add_rounded_box(bed, "BedFrame", Vector3(2.2, 0.34, 3.25), Vector3(0.0, 0.25, 0.0), 0.042, wood_dark)
	_add_rounded_box(bed, "MattressPiping", Vector3(2.09, 0.026, 3.09), Vector3(0.0, 0.54, 0.0), 0.012, piping)
	_add_rounded_box(bed, "Mattress", Vector3(2.08, 0.32, 3.08), Vector3(0.0, 0.58, 0.0), 0.11, mattress_material)
	_add_rounded_box(bed, "Blanket", Vector3(2.1, 0.16, 1.72), Vector3(0.0, 0.82, 0.5), 0.065, blanket_material)
	_add_rounded_box(bed, "BlanketFold", Vector3(2.03, 0.084, 0.25), Vector3(0.0, 0.879, -0.24), 0.038, blanket_material)
	for seam in range(5):
		_add_box(bed, "BlanketStitching", Vector3(1.88, 0.003, 0.011), Vector3(0.0, 0.901, -0.03 + seam * 0.28), blanket_seam)
	_add_rounded_box(bed, "PillowHem", Vector3(1.18, 0.044, 0.65), Vector3(0.0, 0.81, -1.0), 0.021, piping)
	_add_rounded_box(bed, "Pillow", Vector3(1.15, 0.19, 0.62), Vector3(0.0, 0.82, -1.0), 0.093, mattress_material)
	_add_rounded_box(bed, "Headboard", Vector3(2.19, 0.48, 0.12), Vector3(0.0, 0.67, -1.55), 0.046, wood_light)
	_add_rounded_box(bed, "HeadboardTopRail", Vector3(2.19, 0.065, 0.135), Vector3(0.0, 0.9, -1.55), 0.029, wood_dark)
	for x_side in [-1.0, 1.0]:
		for z_side in [-1.0, 1.0]:
			var leg_x: float = float(x_side) * 0.92
			var leg_z: float = float(z_side) * 1.43
			_add_box(bed, "BedLeg", Vector3(0.16, 0.42, 0.16), Vector3(leg_x, 0.1, leg_z), wood_light)
	var remote := StaticBody3D.new()
	remote.name = "TVRemote"
	remote.position = Vector3(-0.78, 0.9275, 0.95)
	remote.add_to_group("interactable")
	remote.add_to_group("tv_remote")
	var remote_shape := BoxShape3D.new()
	remote_shape.size = Vector3(0.18, 0.09, 0.42)
	var remote_collider := CollisionShape3D.new()
	remote_collider.shape = remote_shape
	remote_collider.position.y = 0.0175
	remote.add_child(remote_collider)
	var remote_model := _make_simple_remote_model()
	remote_model.name = "RemoteModel"
	remote.add_child(remote_model)
	bed.add_child(remote)

	var table := Node3D.new()
	table.name = "Nightstand"
	table.position = Vector3(1.62, 0.0, -3.0)
	cabin.add_child(table)
	_add_collision_box(table, "NightstandLeftCollision", Vector3(0.1, 0.72, 0.7), Vector3(-0.34, 0.43, 0.0))
	_add_collision_box(table, "NightstandRightCollision", Vector3(0.1, 0.72, 0.7), Vector3(0.34, 0.43, 0.0))
	_add_collision_box(table, "NightstandBackCollision", Vector3(0.68, 0.72, 0.1), Vector3(0.0, 0.43, -0.3))
	_add_collision_box(table, "NightstandBottomCollision", Vector3(0.68, 0.1, 0.6), Vector3(0.0, 0.12, 0.0))
	_add_box(table, "NightstandLeftSide", Vector3(0.1, 0.72, 0.7), Vector3(-0.34, 0.43, 0.0), wood_dark)
	_add_box(table, "NightstandRightSide", Vector3(0.1, 0.72, 0.7), Vector3(0.34, 0.43, 0.0), wood_dark)
	_add_box(table, "NightstandBack", Vector3(0.68, 0.72, 0.1), Vector3(0.0, 0.43, -0.3), wood_dark)
	_add_box(table, "NightstandBottom", Vector3(0.68, 0.1, 0.6), Vector3(0.0, 0.12, 0.0), wood_dark)
	_add_box(table, "NightstandTop", Vector3(0.92, 0.12, 0.84), Vector3(0.0, 0.84, 0.0), wood_light)
	_add_box(table, "DrawerRunnerLeft", Vector3(0.035, 0.045, 0.52), Vector3(-0.28, 0.46, 0.02), metal_material)
	_add_box(table, "DrawerRunnerRight", Vector3(0.035, 0.045, 0.52), Vector3(0.28, 0.46, 0.02), metal_material)
	var drawer := StaticBody3D.new()
	drawer.name = "NightstandDrawer"
	drawer.position = Vector3(0.0, 0.61, 0.08)
	drawer.add_to_group("interactable")
	drawer.add_to_group("nightstand_drawer")
	var drawer_shape := BoxShape3D.new()
	drawer_shape.size = Vector3(0.62, 0.22, 0.6)
	var drawer_collider := CollisionShape3D.new()
	drawer_collider.shape = drawer_shape
	drawer_collider.position.z = -0.01
	drawer.add_child(drawer_collider)
	_add_box(drawer, "DrawerBottom", Vector3(0.58, 0.04, 0.52), Vector3(0.0, -0.07, -0.01), wood_dark)
	_add_box(drawer, "DrawerLeftSide", Vector3(0.04, 0.16, 0.52), Vector3(-0.27, 0.0, -0.01), wood_dark)
	_add_box(drawer, "DrawerRightSide", Vector3(0.04, 0.16, 0.52), Vector3(0.27, 0.0, -0.01), wood_dark)
	_add_box(drawer, "DrawerBack", Vector3(0.58, 0.16, 0.04), Vector3(0.0, 0.0, -0.27), wood_dark)
	_add_box(drawer, "DrawerFront", Vector3(0.6, 0.17, 0.055), Vector3(0.0, 0.0, 0.275), wood_light)
	_add_box(drawer, "DrawerHandle", Vector3(0.14, 0.035, 0.04), Vector3(0.0, 0.0, 0.3225), stone_material)
	table.add_child(drawer)
	nightstand_drawer = drawer

func _add_table_and_radio(cabin: Node3D) -> void:
	var table := Node3D.new()
	table.name = "RadioTable"
	table.position = Vector3(-1.75, 0.0, 1.0)
	cabin.add_child(table)
	_add_collision_box(table, "TableCollision", Vector3(2.2, 0.9, 1.2), Vector3(0.0, 0.45, 0.0))
	_add_box(table, "TableTop", Vector3(2.2, 0.16, 1.2), Vector3(0.0, 0.86, 0.0), wood_light)
	for side in [-1.0, 1.0]:
		for depth in [-1.0, 1.0]:
			var leg_x: float = float(side) * 0.92
			var leg_z: float = float(depth) * 0.46
			_add_box(table, "TableLeg", Vector3(0.16, 0.85, 0.16), Vector3(leg_x, 0.42, leg_z), wood_dark)

	var radio := StaticBody3D.new()
	radio.name = "Radio"
	radio.position = Vector3(-0.5, 0.0, -0.03)
	radio.add_to_group("interactable")
	radio.add_to_group("radio")
	var radio_shape := BoxShape3D.new()
	radio_shape.size = Vector3(1.18, 0.72, 0.65)
	var radio_collider := CollisionShape3D.new()
	radio_collider.shape = radio_shape
	radio_collider.position.y = 1.2
	radio.add_child(radio_collider)
	var radio_trim := _make_material(Color(0.18, 0.14, 0.095), 0.48)
	var speaker_cloth := _make_material(Color(0.095, 0.087, 0.073), 0.93)
	_add_rounded_box(radio, "RadioCabinet", Vector3(1.12, 0.58, 0.52), Vector3(0.0, 1.2, 0.0), 0.061, wood_light)
	_add_rounded_box(radio, "RadioFaceplate", Vector3(1.02, 0.48, 0.045), Vector3(0.0, 1.2, 0.245), 0.022, wood_dark)
	for side in [-1.0, 1.0]:
		var speaker_x := float(side) * 0.22
		var rim := _add_round_detail(radio, "SpeakerRim", Vector3(speaker_x, 1.12, 0.275), 0.138, 0.026, radio_trim)
		rim.rotation.x = PI * 0.5
		var grille := _add_round_detail(radio, "SpeakerGrille", Vector3(speaker_x, 1.12, 0.293), 0.118, 0.017, speaker_cloth)
		grille.rotation.x = PI * 0.5
		for bar in range(-4, 5):
			var y := float(bar) * 0.022
			var width := sqrt(0.0117 - y * y) * 2.0
			_add_box(radio, "GrilleBar", Vector3(width, 0.006, 0.005), Vector3(speaker_x, 1.12 + y, 0.303), radio_trim)
	for index in range(2):
		var knob_x := 0.42 + float(index) * 0.09
		var knob := _add_round_detail(radio, "RadioKnob", Vector3(knob_x, 1.17, 0.285), 0.035, 0.055, radio_trim)
		knob.rotation.x = PI * 0.5
		_add_box(radio, "KnobMarker", Vector3(0.006, 0.018, 0.003), Vector3(knob_x, 1.181, 0.314), stone_material)
	var dial_material := StandardMaterial3D.new()
	dial_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dial_material.albedo_color = Color(0.28, 0.52, 0.35, 1.0)
	dial_material.emission_enabled = true
	dial_material.emission = Color(0.18, 0.38, 0.24, 1.0)
	dial_material.emission_energy_multiplier = 0.65
	_add_box(radio, "RadioDial", Vector3(0.58, 0.08, 0.025), Vector3(0.0, 1.38, 0.28), dial_material)
	_add_box(radio, "RadioDialLine", Vector3(0.49, 0.005, 0.005), Vector3(0.0, 1.36, 0.296), radio_trim)
	for mark in range(13):
		var tick_height := 0.023 if mark % 3 == 0 else 0.012
		_add_box(radio, "FrequencyTick", Vector3(0.004, tick_height, 0.005), Vector3(-0.23 + mark * 0.038, 1.372, 0.296), radio_trim)
	_add_box(radio, "TuningNeedle", Vector3(0.008, 0.058, 0.005), Vector3(0.082, 1.38, 0.302), glass_material)
	_add_box(radio, "RadioHandleLeft", Vector3(0.06, 0.16, 0.06), Vector3(-0.28, 1.49, 0.0), metal_material)
	_add_box(radio, "RadioHandleRight", Vector3(0.06, 0.16, 0.06), Vector3(0.28, 1.49, 0.0), metal_material)
	_add_box(radio, "RadioHandle", Vector3(0.62, 0.06, 0.06), Vector3(0.0, 1.59, 0.0), metal_material)
	var antenna_mesh := CylinderMesh.new()
	antenna_mesh.top_radius = 0.012
	antenna_mesh.bottom_radius = 0.012
	antenna_mesh.height = 0.38
	antenna_mesh.radial_segments = 6
	antenna_mesh.material = metal_material
	var antenna := MeshInstance3D.new()
	antenna.mesh = antenna_mesh
	antenna.position = Vector3(0.48, 1.5, -0.1)
	antenna.rotation.z = -0.24
	radio.add_child(antenna)

	var song := AudioStreamPlayer3D.new()
	song.name = "Song"
	song.stream = RADIO_JAZZ
	song.position.y = 1.2
	song.volume_db = -10.0
	song.max_distance = 18.0
	song.unit_size = 4.0
	var loop_stream := RADIO_JAZZ as AudioStreamMP3
	if loop_stream:
		loop_stream.loop = true
	radio.add_child(song)
	var static_player := AudioStreamPlayer3D.new()
	static_player.name = "Static"
	static_player.stream = RADIO_STATIC
	static_player.position.y = 1.2
	static_player.volume_db = -17.0
	static_player.max_distance = 15.0
	static_player.unit_size = 4.0
	radio.add_child(static_player)
	table.add_child(radio)
	_add_task_note(table)
	_add_flashlight_pickup(table)

func _add_task_note(table: Node3D) -> void:
	var note := StaticBody3D.new()
	note.name = "TaskNote"
	note.position = Vector3(0.42, 0.94, 0.28)
	note.add_to_group("interactable")
	note.add_to_group("cabin_note")
	var note_shape := BoxShape3D.new()
	note_shape.size = Vector3(0.72, 0.1, 0.52)
	var collider := CollisionShape3D.new()
	collider.shape = note_shape
	note.add_child(collider)
	var backing_material := _make_material(Color(0.23, 0.12, 0.065, 1.0), 0.86)
	_add_rounded_box(note, "NoteBoard", Vector3(0.66, 0.024, 0.46), Vector3(0.0, 0.012, 0.0), 0.011, backing_material)
	var paper_material := _make_material(Color(0.72, 0.68, 0.56, 1.0), 0.96)
	var paper_stack := _make_material(Color(0.59, 0.54, 0.42), 0.95)
	_add_rounded_box(note, "PaperStack", Vector3(0.579, 0.012, 0.376), Vector3(-0.009, 0.027, 0.006), 0.005, paper_stack).rotation.y = 0.045
	_add_rounded_box(note, "Paper", Vector3(0.58, 0.012, 0.38), Vector3(0.0, 0.036, 0.0), 0.005, paper_material)
	var clip_material := _make_material(Color(0.45, 0.48, 0.48), 0.35)
	clip_material.metallic = 0.68
	_add_rounded_box(note, "NoteClip", Vector3(0.17, 0.026, 0.04), Vector3(0.0, 0.049, -0.19), 0.011, clip_material)
	for rivet_x in [-0.062, 0.062]:
		_add_round_detail(note, "NoteClipRivet", Vector3(rivet_x, 0.061, -0.19), 0.008, 0.007, metal_material)
	table.add_child(note)

func _add_flashlight_pickup(table: Node3D) -> void:
	var pickup := StaticBody3D.new()
	pickup.name = "FlashlightPickup"
	pickup.position = Vector3(0.46, 0.92, -0.34)
	pickup.add_to_group("interactable")
	pickup.add_to_group("flashlight_pickup")
	var pickup_shape := BoxShape3D.new()
	pickup_shape.size = Vector3(0.55, 0.5, 0.42)
	var collider := CollisionShape3D.new()
	collider.shape = pickup_shape
	pickup.add_child(collider)
	var model := _make_flashlight_pickup_model()
	model.name = "SimpleFlashlight"
	model.position.y += 0.015
	pickup.add_child(model)
	table.add_child(pickup)

func make_fire_texture() -> ImageTexture:
	var image := Image.create(64, 96, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.09
	for y in range(96):
		var v := float(y) / 95.0
		var center := 0.5 + sin(v * 10.0) * 0.09 * (1.0 - v)
		var width := lerpf(0.025, 0.44, pow(v, 0.65))
		for x in range(64):
			var u := float(x) / 63.0
			var turbulence := noise.get_noise_2d(x, y) * 0.23
			var shape := absf(u - center) / width + turbulence
			var alpha := (1.0 - smoothstep(0.38, 1.0, shape)) * smoothstep(0.02, 0.22, v) * (1.0 - smoothstep(0.84, 1.0, v))
			var hot_core := smoothstep(0.22, 0.9, v) * (1.0 - smoothstep(0.0, 0.8, shape))
			var flame := Color("#c54415").lerp(Color("#ffda84"), hot_core)
			flame.a = alpha * 0.72
			image.set_pixel(x, y, flame)
	return ImageTexture.create_from_image(image)

func _add_fireplace(cabin: Node3D) -> void:
	var stove := StaticBody3D.new()
	stove.name = "Fireplace"
	stove.position = Vector3(-3.1, 0.0, -2.15)
	stove.add_to_group("interactable")
	stove.add_to_group("fireplace")
	var stove_shape := BoxShape3D.new()
	stove_shape.size = Vector3(1.45, 1.35, 1.18)
	var stove_collider := CollisionShape3D.new()
	stove_collider.shape = stove_shape
	stove_collider.position.y = 0.72
	stove.add_child(stove_collider)
	var cast_iron := _make_stove_iron()
	var firebox_trim := cast_iron.duplicate() as StandardMaterial3D
	firebox_trim.albedo_color = Color(0.66, 0.56, 0.49)
	_add_rounded_box(stove, "StoveLeftSide", Vector3(0.34, 1.22, 1.08), Vector3(-0.53, 0.72, 0.0), 0.035, cast_iron)
	_add_rounded_box(stove, "StoveRightSide", Vector3(0.34, 1.22, 1.08), Vector3(0.53, 0.72, 0.0), 0.035, cast_iron)
	_add_box(stove, "StoveUpperShell", Vector3(1.4, 0.18, 1.12), Vector3(0.0, 1.35, 0.0), cast_iron)
	_add_box(stove, "StoveBottom", Vector3(1.4, 0.2, 1.12), Vector3(0.0, 0.13, 0.0), cast_iron)
	_add_box(stove, "StoveBack", Vector3(0.78, 0.96, 0.14), Vector3(0.0, 0.74, -0.48), cast_iron)
	_add_rounded_box(stove, "StoveTop", Vector3(1.58, 0.12, 1.3), Vector3(0.0, 1.42, 0.0), 0.037, cast_iron)
	for side in [-1.0, 1.0]:
		_add_rounded_box(stove, "FireboxJamb", Vector3(0.12, 0.66, 0.1), Vector3(side * 0.32, 0.78, 0.57), 0.025, firebox_trim)
		_add_round_detail(stove, "FireboxRivet", Vector3(side * 0.32, 1.04, 0.629), 0.023, 0.02, metal_material).rotation.x = PI / 2.0
	for trim_y in [0.5, 1.06]:
		_add_rounded_box(stove, "FireboxTrim", Vector3(0.65, 0.11, 0.1), Vector3(0.0, trim_y, 0.57), 0.023, firebox_trim)
	var stove_log_mesh := CylinderMesh.new()
	stove_log_mesh.top_radius = 0.065
	stove_log_mesh.bottom_radius = 0.065
	stove_log_mesh.height = 0.54
	stove_log_mesh.radial_segments = 8
	stove_log_mesh.material = wood_light
	for log_index in range(FIRE_LOG_COUNT):
		var fire_log := MeshInstance3D.new()
		fire_log.name = "FireLog_%d" % log_index
		fire_log.mesh = stove_log_mesh
		fire_log.position = Vector3(0.0, 0.61 + float(log_index) * 0.08, 0.43 - float(log_index % 2) * 0.08)
		fire_log.rotation.z = PI / 2.0 + float(log_index - 1) * 0.12
		fire_log.visible = false
		stove.add_child(fire_log)
	for side in [-1.0, 1.0]:
		var foot_x: float = float(side) * 0.48
		_add_box(stove, "StoveFoot", Vector3(0.16, 0.25, 0.16), Vector3(foot_x, 0.13, 0.35), metal_material)

	var glow_material := StandardMaterial3D.new()
	glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_material.albedo_texture = make_fire_texture()
	glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	glow_material.vertex_color_use_as_albedo = true
	var glow_mesh := QuadMesh.new()
	glow_mesh.size = Vector2(0.17, 0.26)
	glow_mesh.material = glow_material
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(0.15, 0.012, 0.075)
	drift.direction = Vector3.UP
	drift.spread = 13.0
	drift.initial_velocity_min = 0.32
	drift.initial_velocity_max = 0.55
	drift.gravity = Vector3.UP * 0.23
	drift.angle_min = -22.0
	drift.angle_max = 22.0
	drift.scale_min = 0.55
	drift.scale_max = 1.2
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.17, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color(1, 0.83, 0.5, 0.12), Color.WHITE, Color(1, 0.67, 0.3, 0.85), Color(0.8, 0.22, 0.04, 0.0)])
	var flame_colors := GradientTexture1D.new()
	flame_colors.gradient = gradient
	drift.color_ramp = flame_colors
	var fire_glow := GPUParticles3D.new()
	fire_glow.name = "FireGlow"
	fire_glow.amount = 25
	fire_glow.lifetime = 0.55
	fire_glow.preprocess = 0.4
	fire_glow.randomness = 0.5
	fire_glow.process_material = drift
	fire_glow.draw_pass_1 = glow_mesh
	fire_glow.position = Vector3(0.0, 0.69, 0.37)
	fire_glow.emitting = false
	fire_glow.visible = false
	stove.add_child(fire_glow)

	var fire_light := OmniLight3D.new()
	fire_light.name = "FireLight"
	fire_light.light_color = Color(1.0, 0.31, 0.09)
	fire_light.light_energy = 1.25
	fire_light.omni_range = 5.0
	fire_light.shadow_enabled = false
	fire_light.position = Vector3(0.0, 0.9, 0.9)
	fire_light.visible = false
	stove.add_child(fire_light)
	var fire_sound := AudioStreamPlayer3D.new()
	fire_sound.name = "FireSound"
	var fire_stream := FIRE_BURN_SOUND.duplicate() as AudioStreamMP3
	if fire_stream:
		fire_stream.loop = true
	fire_sound.stream = fire_stream if fire_stream else FIRE_BURN_SOUND
	fire_sound.volume_db = 5.0
	fire_sound.max_distance = 22.0
	fire_sound.unit_size = 9.0
	fire_sound.position = Vector3(0.0, 0.8, 0.8)
	stove.add_child(fire_sound)
	cabin.add_child(stove)

	var pipe_mesh := CylinderMesh.new()
	pipe_mesh.top_radius = 0.11
	pipe_mesh.bottom_radius = 0.11
	pipe_mesh.height = 4.05
	pipe_mesh.radial_segments = 10
	pipe_mesh.material = metal_material
	var vertical_pipe := MeshInstance3D.new()
	vertical_pipe.name = "StovePipe"
	vertical_pipe.mesh = pipe_mesh
	vertical_pipe.position = Vector3(-3.1, 3.45, -2.4)
	cabin.add_child(vertical_pipe)
	var pipe_elbow_mesh := CylinderMesh.new()
	pipe_elbow_mesh.top_radius = 0.11
	pipe_elbow_mesh.bottom_radius = 0.11
	pipe_elbow_mesh.height = 0.34
	pipe_elbow_mesh.radial_segments = 10
	pipe_elbow_mesh.material = metal_material
	var pipe_elbow := MeshInstance3D.new()
	pipe_elbow.name = "StovePipeElbow"
	pipe_elbow.mesh = pipe_elbow_mesh
	pipe_elbow.position = Vector3(-3.1, 1.57, -2.25)
	pipe_elbow.rotation.x = PI / 2.0
	cabin.add_child(pipe_elbow)
	_add_box(cabin, "Chimney", Vector3(0.76, 2.05, 0.76), Vector3(-3.1, 4.65, -2.4), stone_material)
	_add_box(cabin, "ChimneyCap", Vector3(0.94, 0.16, 0.94), Vector3(-3.1, 5.75, -2.4), snow_material)
	_create_chimney_smoke(cabin)

func _make_stove_iron() -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.074
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.33, 0.63, 1.0])
	colors.colors = PackedColorArray([Color("#2b2928"), Color("#504b47"), Color("#676660"), Color("#826956")])
	var worn_finish := NoiseTexture2D.new()
	worn_finish.width = 128
	worn_finish.height = 128
	worn_finish.noise = noise
	worn_finish.color_ramp = colors
	worn_finish.seamless = true
	var pitting := worn_finish.duplicate() as NoiseTexture2D
	pitting.color_ramp = null
	pitting.as_normal_map = true
	pitting.bump_strength = 2.2
	var iron := _make_material(Color.WHITE, 0.83)
	iron.albedo_texture = worn_finish
	iron.normal_texture = pitting
	iron.normal_enabled = true
	iron.normal_scale = 0.32
	iron.metallic = 0.38
	iron.uv1_triplanar = true
	iron.uv1_scale = Vector3.ONE * 1.8
	return iron

func _create_chimney_smoke(cabin: Node3D) -> void:
	var smoke_material := StandardMaterial3D.new()
	smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smoke_material.albedo_color = Color(0.2, 0.23, 0.28, 0.35)
	var smoke_quad := QuadMesh.new()
	smoke_quad.size = Vector2(0.72, 0.72)
	smoke_quad.material = smoke_material
	var smoke_process := ParticleProcessMaterial.new()
	smoke_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	smoke_process.emission_sphere_radius = 0.16
	smoke_process.direction = Vector3(0.0, 1.0, 0.0)
	smoke_process.spread = 12.0
	smoke_process.initial_velocity_min = 0.3
	smoke_process.initial_velocity_max = 0.65
	smoke_process.gravity = Vector3(0.0, 0.16, 0.0)
	smoke_process.scale_min = 0.55
	smoke_process.scale_max = 1.0
	var smoke := GPUParticles3D.new()
	smoke.name = "ChimneySmoke"
	smoke.position = Vector3(-3.1, 5.85, -2.4)
	smoke.amount = 100
	smoke.lifetime = 5.0
	smoke.process_material = smoke_process
	smoke.draw_pass_1 = smoke_quad
	smoke.visibility_aabb = AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 8.0, 6.0))
	smoke.emitting = false
	smoke.add_to_group("chimney_smoke")
	cabin.add_child(smoke)

# Place separate logs behind the house for one-at-a-time pickup.
func _create_woodpile() -> void:
	var pile := StaticBody3D.new()
	pile.name = "WoodPile"
	pile.position = Vector3(3.5, 0.0, -18.2)
	pile.add_to_group("interactable")
	pile.add_to_group("woodpile")
	var pile_shape := BoxShape3D.new()
	pile_shape.size = Vector3(1.04, 0.65, 0.72)
	var pile_collider := CollisionShape3D.new()
	pile_collider.shape = pile_shape
	pile_collider.position.y = 0.325
	pile.add_child(pile_collider)
	for rail_z in [-0.22, 0.22]:
		_add_rounded_box(pile, "LogRackRail", Vector3(0.91, 0.083, 0.086), Vector3(0.0, 0.048, rail_z), 0.017, log_dark)
		for post_x in [-0.41, 0.41]:
			_add_rounded_box(pile, "LogRackPost", Vector3(0.09, 0.52, 0.09), Vector3(post_x, 0.26, rail_z), 0.017, log_dark)
	var logs := Node3D.new()
	logs.name = "WoodLogs"
	pile.add_child(logs)
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.207
	log_mesh.bottom_radius = 0.218
	log_mesh.height = 1.04
	log_mesh.radial_segments = 14
	var log_positions: Array[Vector3] = [
		Vector3(-0.17, 0.16, -0.02), Vector3(0.0, 0.16, 0.04), Vector3(0.17, 0.16, -0.03),
		Vector3(-0.085, 0.30, 0.035), Vector3(0.085, 0.30, -0.02), Vector3(0.0, 0.44, 0.015),
	]
	var log_angles: Array[float] = [-0.025, 0.0, 0.025, -0.04, 0.035, 0.015]
	var endwood := _make_material(Color("#9c7147"), 0.96)
	var rings := _make_material(Color("#65422b"), 0.97)
	for index in range(log_positions.size()):
		var log_piece := MeshInstance3D.new()
		log_piece.name = "Log_%02d" % index
		log_piece.mesh = log_mesh
		log_piece.material_override = log_light if index % 2 == 0 else log_dark
		log_piece.position = log_positions[index]
		log_piece.rotation = Vector3(PI / 2.0, log_angles[index], 0.0)
		log_piece.scale = Vector3(0.36, 0.54, 0.36)
		for end in [-1.0, 1.0]:
			_add_round_detail(log_piece, "CutEnd", Vector3(0.0, end * 0.52, 0.0), 0.19, 0.01, endwood)
			for ring_radius in [0.062, 0.118, 0.169]:
				var growth_ring := TorusMesh.new()
				growth_ring.inner_radius = ring_radius - 0.004
				growth_ring.outer_radius = ring_radius
				growth_ring.rings = 18
				growth_ring.ring_segments = 5
				growth_ring.material = rings
				var ring := MeshInstance3D.new()
				ring.mesh = growth_ring
				ring.position.y = end * 0.527
				log_piece.add_child(ring)
		logs.add_child(log_piece)
	add_child(pile)

func _create_sister_scarf() -> void:
	var pine := StaticBody3D.new()
	pine.name = "ScarfPine"
	pine.position = Vector3(21.0, 0.0, 5.6)
	add_child(pine)
	_create_tree_meshes(pine, true)
	var branch_position := Vector3(0.0, 1.06, 0.46)
	_add_rounded_box(pine, "ScarfBranch", Vector3(0.08, 0.075, 0.88), branch_position, 0.025, wood_dark).rotation.x = -0.12
	sister_scarf = StaticBody3D.new()
	sister_scarf.name = "SisterScarf"
	sister_scarf.collision_mask = 0
	sister_scarf.add_to_group("interactable")
	sister_scarf.add_to_group("sister_scarf")
	var hitbox := CollisionShape3D.new()
	var scarf_shape := BoxShape3D.new()
	scarf_shape.size = Vector3(0.5, 0.20, 0.52)
	hitbox.shape = scarf_shape
	hitbox.position.z = 0.12
	sister_scarf.add_child(hitbox)
	pine.add_child(sister_scarf)
	sister_scarf.position = branch_position + Vector3(0.0, -0.075, 0.43)
	sister_scarf.rotation.x = PI * 0.5
	_add_scarf_meshes(sister_scarf)
	set_sister_scarf_pickup_enabled(false)

func _add_scarf_meshes(parent: Node3D) -> void:
	var red_wool := _make_material(Color("#c7283d"), 0.98)
	red_wool.emission_enabled = true
	red_wool.emission = Color("#891529")
	red_wool.emission_energy_multiplier = 0.22
	var dark_wool := red_wool.duplicate() as StandardMaterial3D
	dark_wool.albedo_color = Color("#941e31")
	_add_rounded_box(parent, "Fold", Vector3(0.40, 0.055, 0.16), Vector3.ZERO, 0.024, red_wool)
	_add_rounded_box(parent, "LongEnd", Vector3(0.15, 0.032, 0.30), Vector3(0.09, -0.025, 0.16), 0.014, red_wool).rotation.y = -0.12
	_add_rounded_box(parent, "ShortEnd", Vector3(0.14, 0.026, 0.23), Vector3(-0.075, -0.03, 0.12), 0.012, dark_wool).rotation.y = 0.13
	for fringe in range(6):
		var x := 0.035 + float(fringe) * 0.022
		_add_box(parent, "Fringe", Vector3(0.01, 0.017, 0.039), Vector3(x, -0.025, 0.322), red_wool)

func set_sister_scarf_pickup_enabled(enabled: bool) -> void:
	sister_scarf.collision_layer = 2 if enabled else 0

func hide_sister_scarf() -> void:
	set_sister_scarf_pickup_enabled(false)
	sister_scarf.hide()

func place_sister_scarf_by_stove(stove: Node3D) -> void:
	sister_scarf.reparent(stove, false)
	sister_scarf.position = Vector3(0.97, 0.17, 0.22)
	sister_scarf.rotation = Vector3(0.0, -0.2, 0.0)
	sister_scarf.collision_layer = 2
	sister_scarf.show()

func _create_outdoor_details() -> void:
	var path_material := _make_material(Color(0.43, 0.52, 0.59, 1.0), 0.98)
	var path_x: Array[float] = [0.0, 0.0, 0.15, 0.45, 0.9, 1.35, 1.85, 2.3, 2.7]
	for index in range(path_x.size()):
		var path_piece := _add_box(self, "PackedSnowPath", Vector3(1.75, 0.035, 2.15), Vector3(path_x[index], 0.02, -5.4 + float(index) * 1.85), path_material)
		path_piece.rotation.y = 0.06 if index % 2 == 0 else -0.04
	for index in range(6):
		var latrine_path := _add_box(self, "LatrinePath", Vector3(1.45, 0.035, 2.0), Vector3(-2.4 - float(index) * 1.2, 0.02, -4.7 + float(index) * 1.45), path_material)
		latrine_path.rotation.y = -0.45
	for segment_index in range(FIREWOOD_PATH_POINTS.size() - 1):
		var start: Vector3 = FIREWOOD_PATH_POINTS[segment_index]
		var end: Vector3 = FIREWOOD_PATH_POINTS[segment_index + 1]
		var delta := end - start
		var segment_length := Vector2(delta.x, delta.z).length()
		var path_piece := _add_box(self, "FirewoodTrailPath", Vector3(1.3, 0.035, segment_length + 0.55), (start + end) * 0.5 + Vector3.UP * 0.02, path_material)
		path_piece.rotation.y = atan2(delta.x, delta.z)
	for segment_index in range(LANTERN_PATH_POINTS.size() - 1):
		var lantern_start: Vector3 = LANTERN_PATH_POINTS[segment_index]
		var lantern_end: Vector3 = LANTERN_PATH_POINTS[segment_index + 1]
		var lantern_delta := lantern_end - lantern_start
		var lantern_segment_length := Vector2(lantern_delta.x, lantern_delta.z).length()
		var lantern_path_piece := _add_box(self, "LanternWoodsPath", Vector3(1.3, 0.035, lantern_segment_length + 0.55), (lantern_start + lantern_end) * 0.5 + Vector3.UP * 0.02, path_material)
		lantern_path_piece.rotation.y = atan2(lantern_delta.x, lantern_delta.z)
	_create_path_lantern()

	_add_snow_mound(Vector3(-10.0, 0.0, -3.0), Vector3(2.7, 0.72, 1.8))
	_add_snow_mound(Vector3(10.0, 0.0, -5.0), Vector3(2.5, 0.85, 2.0))
	_add_snow_mound(Vector3(-14.0, 0.0, 7.8), Vector3(3.3, 0.9, 2.4))
	_add_snow_mound(Vector3(12.0, 0.0, 6.0), Vector3(3.0, 0.72, 2.2))
	_add_snow_mound(Vector3(-2.8, 0.0, 11.5), Vector3(2.2, 0.6, 1.6))
	_add_snow_mound(Vector3(-16.0, 0.0, -11.0), Vector3(2.1, 0.65, 1.7))
	_add_snow_mound(Vector3(23.0, 0.0, -13.5), Vector3(2.3, 0.72, 1.8))
	_add_snow_mound(Vector3(12.0, 0.0, 15.0), Vector3(2.5, 0.75, 2.0))
	_add_snow_mound(Vector3(0.0, 0.0, 16.5), Vector3(2.1, 0.58, 1.6))
	_add_snowman(Vector3(1.35, 0.0, -6.05))
	_add_frozen_pond(Vector3(7.7, 0.0, 9.8))
	_add_outhouse(Vector3(-9.5, 0.0, 4.2))
	_create_shovel_pickup()
	_create_outhouse_snow()

func _create_path_lantern() -> void:
	var lantern := Node3D.new()
	lantern.name = "FirewoodPathLantern"
	lantern.position = Vector3(12.9, 0.0, -14.0)
	var iron_material := _make_material(Color(0.17, 0.14, 0.11, 1.0), 0.62)
	iron_material.metallic = 0.6
	var trim_material := _make_material(Color(0.27, 0.16, 0.08, 1.0), 0.48)
	trim_material.metallic = 0.65
	var glass_material := _make_material(Color(0.98, 0.57, 0.25, 1.0), 0.38)
	glass_material.emission_enabled = true
	glass_material.emission = Color(1.0, 0.39, 0.13, 1.0)
	glass_material.emission_energy_multiplier = 1.35

	_add_lantern_section(lantern, "Foot", Vector3(0.0, 0.15, 0.0), Vector3(0.105, 0.16, 0.3), iron_material, 12)
	_add_lantern_section(lantern, "Post", Vector3(0.0, 1.36, 0.0), Vector3(0.047, 0.07, 2.15), iron_material, 12)
	_add_lantern_section(lantern, "PostCollar", Vector3(0.0, 2.36, 0.0), Vector3(0.076, 0.076, 0.11), trim_material, 12)
	_add_box(lantern, "Arm", Vector3(0.54, 0.055, 0.065), Vector3(-0.25, 2.37, 0.0), iron_material)
	var brace := _add_box(lantern, "Brace", Vector3(0.39, 0.035, 0.041), Vector3(-0.17, 2.25, 0.0), iron_material)
	brace.rotation.z = -0.5

	var housing := Node3D.new()
	housing.name = "LampHousing"
	housing.position = Vector3(-0.5, 2.0, 0.0)
	lantern.add_child(housing)
	_add_lantern_section(housing, "Base", Vector3(0.0, -0.19, 0.0), Vector3(0.14, 0.08, 0.09), iron_material, 6)
	_add_lantern_section(housing, "AmberGlass", Vector3.ZERO, Vector3(0.16, 0.128, 0.3), glass_material, 6)
	_add_lantern_section(housing, "BottomRim", Vector3(0.0, -0.15, 0.0), Vector3(0.144, 0.144, 0.033), trim_material, 6)
	_add_lantern_section(housing, "TopRim", Vector3(0.0, 0.15, 0.0), Vector3(0.18, 0.18, 0.032), trim_material, 6)
	_add_lantern_section(housing, "Roof", Vector3(0.0, 0.222, 0.0), Vector3(0.068, 0.205, 0.12), iron_material, 6)
	_add_lantern_section(housing, "Hanger", Vector3(0.0, 0.323, 0.0), Vector3(0.034, 0.045, 0.11), trim_material, 12)
	for index in range(6):
		var angle := TAU * float(index) / 6.0
		var spoke := Vector3(sin(angle), 0.0, cos(angle))
		var lower := spoke * 0.13 + Vector3.DOWN * 0.15
		var upper := spoke * 0.164 + Vector3.UP * 0.15
		var rib := _add_box(housing, "FrameRib", Vector3(0.02, 0.02, lower.distance_to(upper)), (lower + upper) * 0.5, iron_material)
		rib.basis = Basis.looking_at(upper - lower)
	var lamp_light := OmniLight3D.new()
	lamp_light.name = "LampLight"
	lamp_light.light_color = Color(1.0, 0.63, 0.35)
	lamp_light.light_energy = 1.45
	lamp_light.omni_range = 6.5
	lamp_light.shadow_enabled = false
	lamp_light.position = Vector3(-0.5, 2.0, 0.0)
	lantern.add_child(lamp_light)
	add_child(lantern)

# The profile stores the top radius, bottom radius and height.
func _add_lantern_section(parent: Node3D, section_name: String, location: Vector3, profile: Vector3, material: StandardMaterial3D, sides: int) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = profile.x
	mesh.bottom_radius = profile.y
	mesh.height = profile.z
	mesh.radial_segments = sides
	mesh.rings = 0
	mesh.material = material
	var section := MeshInstance3D.new()
	section.name = section_name
	section.mesh = mesh
	section.position = location
	parent.add_child(section)

func _create_shovel_pickup() -> void:
	_add_box(self, "ShovelWallBoard", Vector3(0.72, 1.25, 0.12), Vector3(-1.86, 0.64, -7.28), wood_dark)
	var shovel := StaticBody3D.new()
	shovel.name = "ShovelPickup"
	shovel.position = Vector3(-1.86, 0.02, -7.2)
	shovel.add_to_group("interactable")
	shovel.add_to_group("shovel_pickup")
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.36, 1.2, 0.34)
	collider.shape = shape
	collider.position.y = 0.6
	shovel.add_child(collider)
	var shovel_model := make_shovel_model(true)
	shovel_model.name = "ShovelModel"
	shovel_model.position.y = 0.67
	shovel_model.rotation.z = -PI / 2.0
	shovel.add_child(shovel_model)
	add_child(shovel)
	var hook := WALL_HOOK_MODEL.instantiate() as Node3D
	hook.name = "ShovelWallHook"
	hook.position = Vector3(-1.86, 0.88, -7.18)
	hook.rotation.y = 0.0
	hook.scale = Vector3.ONE * 1.0
	add_child(hook)

func _create_outhouse_snow() -> void:
	outhouse_snow = StaticBody3D.new()
	outhouse_snow.name = "OuthouseSnow"
	outhouse_snow.position = Vector3(-9.5, 0.0, 5.1)
	outhouse_snow.collision_layer = 2
	outhouse_snow.collision_mask = 0
	outhouse_snow.add_to_group("interactable")
	outhouse_snow.add_to_group("outhouse_snow")
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, 1.7, 1.0)
	collider.shape = shape
	collider.position.y = 0.82
	outhouse_snow.add_child(collider)
	var drift := MeshInstance3D.new()
	drift.name = "SnowDrift"
	drift.mesh = _make_snow_drift(Vector3(0.83, 0.42, 0.54), 2.4)
	outhouse_snow_visual = drift
	outhouse_snow.add_child(drift)
	snow_scoop_player = AudioStreamPlayer3D.new()
	snow_scoop_player.name = "SnowShovelSound"
	snow_scoop_player.stream = SNOW_SHOVEL_SOUND
	snow_scoop_player.position = Vector3(0.0, 0.45, 0.0)
	snow_scoop_player.volume_db = -3.0
	snow_scoop_player.max_distance = 18.0
	snow_scoop_player.unit_size = 4.0
	add_child(outhouse_snow)
	add_child(snow_scoop_player)
	snow_scoop_player.global_position = outhouse_snow.global_position + Vector3(0.0, 0.45, 0.0)

func _add_snow_mound(location: Vector3, mound_scale: Vector3) -> void:
	var mound_body := StaticBody3D.new()
	mound_body.name = "SnowMound"
	mound_body.position = location
	mound_body.rotation.y = random.randf_range(-0.35, 0.35)
	var mound := MeshInstance3D.new()
	mound.name = "SnowMoundMesh"
	mound.mesh = _make_snow_drift(mound_scale, location.x * 0.83 + location.z)
	mound_body.add_child(mound)
	var collider := CollisionShape3D.new()
	collider.shape = mound.mesh.create_convex_shape()
	collider.position.y = -0.07
	mound_body.add_child(collider)
	add_child(mound_body)

func _make_snow_drift(size: Vector3, phase: float) -> ArrayMesh:
	# Uneven rings taper into the ground around an off-centre crest.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 7
	var segments := 24
	var crest := Vector2(-0.22 * size.x, 0.14 * size.z)
	surface.add_vertex(Vector3(crest.x, size.y, crest.y))
	for ring in range(1, rings + 1):
		var radius := float(ring) / float(rings)
		for segment in range(segments):
			var angle := TAU * float(segment) / float(segments)
			var edge := 1.0 + 0.15 * sin(angle * 3.0 + phase) + 0.075 * sin(angle * 5.0 - phase)
			var x := cos(angle) * radius * size.x * edge + crest.x * (1.0 - radius)
			var z := sin(angle) * radius * size.z * edge + crest.y * (1.0 - radius)
			var height := pow(1.0 - radius * radius, 1.35)
			var contour := sin(angle * 2.0 + phase) * 0.20 + cos(angle * 3.0 + radius * 5.0) * 0.11
			var y := (height * (1.0 + contour * radius * 2.0) * size.y) - 0.025 * radius
			surface.add_vertex(Vector3(x, y, z))
	for segment in range(segments):
		for index in [0, 1 + segment, 1 + (segment + 1) % segments]:
			surface.add_index(index)
	for ring in range(rings - 1):
		for segment in range(segments):
			var inner := 1 + ring * segments + segment
			var inner_next := 1 + ring * segments + (segment + 1) % segments
			for index in [inner, inner + segments, inner_next + segments, inner, inner_next + segments, inner_next]:
				surface.add_index(index)
	surface.generate_normals()
	surface.set_material(snow_material)
	return surface.commit()

func _add_snowman(location: Vector3) -> void:
	var snowman := StaticBody3D.new()
	snowman.name = "Snowman"
	snowman.position = location
	snowman.rotation.y = PI
	snowman.add_to_group("snowman")
	var body_shape := CapsuleShape3D.new()
	body_shape.radius = 0.65
	body_shape.height = 1.7
	var collider := CollisionShape3D.new()
	collider.shape = body_shape
	collider.position.y = 0.85
	snowman.add_child(collider)
	var snowman_model := SNOWMAN_MODEL.instantiate() as Node3D
	snowman_model.name = "SnowmanModel"
	snowman.add_child(snowman_model)
	add_child(snowman)
	var snowman_parts: Array[Node] = snowman_model.find_children("*", "", true, false)
	for model_part in snowman_parts:
		if str(model_part.name).to_lower().contains("eye"):
			model_part.queue_free()

func _add_frozen_pond(location: Vector3) -> void:
	var pond := StaticBody3D.new()
	pond.name = "FrozenPond"
	pond.add_to_group("interactable")
	pond.add_to_group("repair_pond")
	pond.position = location
	var pond_shape := CylinderShape3D.new()
	pond_shape.radius = 3.35
	pond_shape.height = 0.16
	var collider := CollisionShape3D.new()
	collider.shape = pond_shape
	pond.add_child(collider)
	var snow_bank := CylinderMesh.new()
	snow_bank.top_radius = 3.8
	snow_bank.bottom_radius = 3.8
	snow_bank.height = 0.16
	snow_bank.radial_segments = 12
	snow_bank.material = snow_material
	pond_snow_bank = MeshInstance3D.new()
	pond_snow_bank.mesh = snow_bank
	pond_snow_bank.position.y = -0.035
	pond.add_child(pond_snow_bank)
	var ice := CylinderMesh.new()
	ice.top_radius = 3.38
	ice.bottom_radius = 3.38
	ice.height = 0.08
	ice.radial_segments = 12
	ice.material = ice_material
	pond_ice = MeshInstance3D.new()
	pond_ice.mesh = ice
	pond_ice.position.y = 0.015
	pond.add_child(pond_ice)
	pond_opening = Node3D.new()
	pond.add_child(pond_opening)
	_build_broken_ice()
	pond_opening.hide()
	add_child(pond)
	drop_inventory_item("bucket", pond.to_global(Vector3(-2.44, 0.025, -3.14)), 0.28, true)

func show_pond_opening() -> void:
	pond_ice.hide()
	pond_snow_bank.hide()
	pond_opening.show()

func _build_broken_ice() -> void:
	var center := Vector2(-1.45, -1.9)
	var holes := PackedVector3Array()
	var edges := PackedVector3Array()
	var water_edge := PackedVector3Array()
	var dark_water := _make_material(Color("#152c3b"), 0.18)
	_add_round_detail(pond_opening, "Water", Vector3(center.x, 0.013, center.y), 0.71, 0.007, dark_water)
	var rim_material := _make_material(Color("#99becb"), 0.73)
	for i in range(24):
		var angle := float(i) * TAU / 24.0
		var direction := Vector2(cos(angle), sin(angle))
		var radius := 0.51 + 0.075 * sin(i * 2.48) + 0.045 * cos(i * 1.4)
		var rim := center + direction * radius
		holes.append(Vector3(rim.x, 0.075, rim.y))
		water_edge.append(Vector3(rim.x, 0.012, rim.y))
		var projection := direction.dot(center)
		var distance := -projection + sqrt(projection * projection + 3.38 * 3.38 - center.length_squared())
		var shore := center + direction * distance
		edges.append(Vector3(shore.x, 0.069, shore.y))
	var ice_sheet := SurfaceTool.new()
	ice_sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var broken_rim := SurfaceTool.new()
	broken_rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(holes.size()):
		var next := (i + 1) % holes.size()
		for vertex in [holes[i], edges[i], edges[next], holes[i], edges[next], holes[next]]:
			ice_sheet.add_vertex(vertex)
		for vertex in [holes[i], holes[next], water_edge[next], holes[i], water_edge[next], water_edge[i]]:
			broken_rim.add_vertex(vertex)
		if i % 3 == 0:
			var shard := _add_box(pond_opening, "IceShard", Vector3(0.12, 0.016, 0.058), holes[i].lerp(edges[i], 0.065), rim_material)
			shard.rotation = Vector3(0.13 * sin(i), i * 1.7, 0.26 * cos(i))
	var sheet := MeshInstance3D.new()
	ice_sheet.generate_normals()
	ice_sheet.set_material(ice_material)
	sheet.mesh = ice_sheet.commit()
	pond_opening.add_child(sheet)
	var rim := MeshInstance3D.new()
	broken_rim.generate_normals()
	rim_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	broken_rim.set_material(rim_material)
	rim.mesh = broken_rim.commit()
	pond_opening.add_child(rim)

func _add_outhouse(location: Vector3) -> void:
	var outhouse := Node3D.new()
	outhouse.name = "Outhouse"
	outhouse.position = location
	var outhouse_model := OUTHOUSE_MODEL.instantiate() as Node3D
	outhouse_model.name = "OuthouseModel"
	outhouse.add_child(outhouse_model)
	_remove_outhouse_panel(outhouse_model)
	var toilet := TOILET_MODEL.instantiate() as Node3D
	toilet.name = "OuthouseToilet"
	toilet.position = Vector3(0.0, 0.02, -0.1)
	toilet.scale = Vector3.ONE
	outhouse.add_child(toilet)
	_add_collision_box(outhouse, "OuthouseToiletCollision", Vector3(0.42, 0.78, 0.62), Vector3(0.0, 0.39, -0.1))
	var interior_light := OmniLight3D.new()
	interior_light.name = "OuthouseLight"
	interior_light.light_color = Color(0.82, 0.88, 1.0)
	interior_light.light_energy = 2.5
	interior_light.omni_range = 3.5
	interior_light.shadow_enabled = false
	interior_light.position = Vector3(0.0, 1.75, -0.32)
	outhouse.add_child(interior_light)
	_add_collision_box(outhouse, "OuthouseLeftWallCollision", Vector3(0.14, 2.25, 1.65), Vector3(-0.69, 1.12, -0.14))
	_add_collision_box(outhouse, "OuthouseRightWallCollision", Vector3(0.14, 2.25, 1.65), Vector3(0.69, 1.12, -0.14))
	_add_collision_box(outhouse, "OuthouseBackWallCollision", Vector3(1.42, 2.25, 0.14), Vector3(-0.02, 1.12, -0.9))
	_add_collision_box(outhouse, "OuthouseFrontLeftCollision", Vector3(0.14, 2.16, 0.14), Vector3(-0.5, 1.08, 0.62))
	_add_collision_box(outhouse, "OuthouseFrontRightCollision", Vector3(0.14, 2.16, 0.14), Vector3(0.47, 1.08, 0.62))
	_add_collision_box(outhouse, "OuthouseLintelCollision", Vector3(0.84, 0.2, 0.14), Vector3(-0.02, 2.05, 0.62))
	outhouse_door_pivot = outhouse_model.find_child("outhouse_door_l", true, false) as Node3D
	if outhouse_door_pivot:
		outhouse_door_pivot.name = "OuthouseDoorPivot"
		outhouse_door = StaticBody3D.new()
		outhouse_door.name = "OuthouseDoor"
		outhouse_door.add_to_group("interactable")
		outhouse_door.add_to_group("outhouse_door")
		var door_shape := BoxShape3D.new()
		door_shape.size = Vector3(0.7, 1.79, 0.07)
		var door_collider := CollisionShape3D.new()
		door_collider.shape = door_shape
		door_collider.position = Vector3(0.35, 0.9, -0.0275)
		outhouse_door.add_child(door_collider)
		outhouse_door_pivot.add_child(outhouse_door)
		outhouse_latch_body = StaticBody3D.new()
		outhouse_latch_body.name = "OuthouseLatch"
		outhouse_latch_body.collision_layer = 2
		outhouse_latch_body.add_to_group("interactable")
		outhouse_latch_body.add_to_group("outhouse_latch")
		outhouse_latch_body.position = Vector3(0.58, 1.0, 0.06)
		var latch_shape := BoxShape3D.new()
		latch_shape.size = Vector3(0.4, 0.5, 0.24)
		var latch_collider := CollisionShape3D.new()
		latch_collider.shape = latch_shape
		outhouse_latch_body.add_child(latch_collider)
		outhouse_latch_model = OUTHOUSE_LATCH_MODEL.instantiate() as Node3D
		outhouse_latch_model.position = Vector3(-0.12, -0.18, 0.02)
		outhouse_latch_model.scale = Vector3(0.58, 0.58, 0.58)
		outhouse_latch_body.add_child(outhouse_latch_model)
		outhouse_door_pivot.add_child(outhouse_latch_body)
		outhouse_creak_player = AudioStreamPlayer.new()
		outhouse_creak_player.name = "OuthouseDoorCreak"
		outhouse_creak_player.stream = DOOR_CREAK
		outhouse_creak_player.volume_db = 3.0
		outhouse.add_child(outhouse_creak_player)
	add_child(outhouse)

func _remove_outhouse_panel(model: Node3D) -> void:
	var body := model.find_child("outhouse_body", true, false) as MeshInstance3D
	if body and body.mesh:
		_open_outhouse_body(body)
	var frame := model.find_child("outhouse_frame", true, false) as MeshInstance3D
	if not frame or not frame.mesh:
		return
	var trim := ArrayMesh.new()
	for surface in range(frame.mesh.get_surface_count()):
		var material := frame.mesh.surface_get_material(surface)
		if material and material.resource_name == "outhouse_dark_x":
			continue
		trim.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, frame.mesh.surface_get_arrays(surface))
		trim.surface_set_material(trim.get_surface_count() - 1, material)
	frame.mesh = trim

func _open_outhouse_body(body: MeshInstance3D) -> void:
	var shell := ArrayMesh.new()
	for surface in range(body.mesh.get_surface_count()):
		var arrays := body.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		# The exterior model also closes the doorway with a quad in the main mesh.
		for index in range(0, indices.size(), 3):
			var a := indices[index]
			var b := indices[index + 1]
			var c := indices[index + 2]
			if is_equal_approx(vertices[a].z, 0.6) and is_equal_approx(vertices[b].z, 0.6) and is_equal_approx(vertices[c].z, 0.6):
				continue
			kept.append_array(PackedInt32Array([a, b, c]))
		arrays[Mesh.ARRAY_INDEX] = kept
		shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		shell.surface_set_material(surface, body.mesh.surface_get_material(surface))
	body.mesh = shell

func _add_round_detail(parent: Node3D, part_name: String, location: Vector3, radius: float, height: float, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	mesh.rings = 0
	mesh.material = material
	var detail := MeshInstance3D.new()
	detail.name = part_name
	detail.mesh = mesh
	detail.position = location
	parent.add_child(detail)
	return detail

func _add_rounded_box(parent: Node3D, part_name: String, size: Vector3, location: Vector3, radius: float, material: StandardMaterial3D) -> MeshInstance3D:
	# Round a box by projecting the corners of each face onto the bevel.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_size := size * 0.5
	var corner_centres := half_size - Vector3.ONE * radius
	var face_start := 0
	for normal: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var axis_u := Vector3.RIGHT if absf(normal.y) > 0.5 else normal.cross(Vector3.UP)
		var axis_v := axis_u.cross(normal)
		var face_centre := normal * normal.abs().dot(half_size)
		var u := axis_u.abs().dot(half_size)
		var v := axis_v.abs().dot(half_size)
		var u_breaks := PackedFloat32Array([-u, -u + radius * 0.35, -u + radius, u - radius, u - radius * 0.35, u])
		var v_breaks := PackedFloat32Array([-v, -v + radius * 0.35, -v + radius, v - radius, v - radius * 0.35, v])
		for value_v in v_breaks:
			for value_u in u_breaks:
				var point := face_centre + axis_u * value_u + axis_v * value_v
				var corner := point.clamp(-corner_centres, corner_centres)
				var rounded_normal := (point - corner).normalized()
				surface.set_normal(rounded_normal)
				surface.set_uv(Vector2(value_u / u, value_v / v) * 0.5 + Vector2.ONE * 0.5)
				surface.add_vertex(corner + rounded_normal * radius)
		for y in range(5):
			for x in range(5):
				var index := face_start + y * 6 + x
				for point_index in [index, index + 1, index + 7, index, index + 7, index + 6]:
					surface.add_index(point_index)
		face_start += 36
	surface.set_material(material)
	var detail := MeshInstance3D.new()
	detail.name = part_name
	detail.mesh = surface.commit()
	detail.position = location
	parent.add_child(detail)
	return detail

func _add_box(parent: Node3D, node_name: String, size: Vector3, location: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	instance.mesh = mesh
	instance.position = location
	parent.add_child(instance)
	return instance

func _add_static_box(parent: Node3D, node_name: String, size: Vector3, location: Vector3, material: StandardMaterial3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = location
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box_shape
	body.add_child(collider)
	_add_box(body, "Mesh", size, Vector3.ZERO, material)
	parent.add_child(body)
	return body

func _add_collision_box(parent: Node3D, node_name: String, size: Vector3, location: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = location
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box_shape
	body.add_child(collider)
	parent.add_child(body)
	return body

func _make_gable_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front_left := Vector3(-5.0, 3.4, 4.5)
	var front_right := Vector3(5.0, 3.4, 4.5)
	var front_peak := Vector3(0.0, 5.4, 4.5)
	var back_left := Vector3(-5.0, 3.4, -4.5)
	var back_right := Vector3(5.0, 3.4, -4.5)
	var back_peak := Vector3(0.0, 5.4, -4.5)
	_add_triangle(surface, front_left, front_right, front_peak)
	_add_triangle(surface, back_right, back_left, back_peak)
	_add_triangle(surface, front_left, back_peak, back_left)
	_add_triangle(surface, front_left, front_peak, back_peak)
	_add_triangle(surface, front_right, back_right, back_peak)
	_add_triangle(surface, front_right, back_peak, front_peak)
	surface.generate_normals()
	return surface.commit()

func _add_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
