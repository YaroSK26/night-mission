extends Node3D

const FATHER_MODEL: PackedScene = preload("res://assets/models/characters/father.glb")
const SHOVEL_SOUND: AudioStream = preload("res://audio/sfx/snow_scoop.wav")
const DRAG_SOUND: AudioStreamMP3 = preload("res://audio/sfx/snow_scraping.mp3")
const FATHER_LOCATION := Vector3(17.6, 0.0, -29.0)
const BODY_PLACE := Vector3(-3.7, 0.0, 8.1)
const GRAVE_PLACE := Vector3(-5.65, 0.0, 8.1)
const SCOOPS := 3

var father: StaticBody3D
var snow: StaticBody3D
var placement: StaticBody3D
var grave: StaticBody3D
var disturbed_snow: MeshInstance3D
var grave_fill: MeshInstance3D
var ground_surface: MeshInstance3D
var cut_ground: Node3D
var snow_cover: MeshInstance3D
var snow_stages: Array[Mesh] = []
var shovel_audio: AudioStreamPlayer3D
var drag_audio: AudioStreamPlayer3D
var previous_drag_position := Vector3.ZERO
var world_dressing: Node3D
var cross_pickup: StaticBody3D
var grave_cross: Node3D

func setup(world: Node3D) -> void:
	world_dressing = world
	father = _target(&"father_body", FATHER_LOCATION, Vector3(1.02, 0.45, 1.86))
	var model := FATHER_MODEL.instantiate() as Node3D
	father.add_child(model)
	# Centre the imported mesh on the pickup collider.
	var mesh := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var bounds := father.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
	var center := bounds.get_center()
	model.position -= Vector3(center.x, bounds.position.y, center.z)

	snow = _target(&"father_snow", FATHER_LOCATION, Vector3(2.05, 0.92, 2.55))
	snow_cover = MeshInstance3D.new()
	snow_stages.append(world.call("_make_snow_drift", Vector3(1.2, 0.87, 1.5), 2.9))
	snow_stages.append(world.call("_make_snow_drift", Vector3(0.98, 0.53, 1.35), 1.4))
	snow_stages.append(world.call("_make_snow_drift", Vector3(0.58, 0.24, 1.07), 4.1))
	snow_cover.mesh = snow_stages[0]
	snow.add_child(snow_cover)

	placement = _target(&"father_placement", BODY_PLACE, Vector3(1.05, 0.17, 2.04))
	_add_marker(placement, Color("#e4c985"))
	grave = _target(&"father_grave", GRAVE_PLACE, Vector3(1.25, 0.18, 2.13))
	_add_marker(grave, Color("#e4c985"))
	disturbed_snow = _box(Vector3(1.24, 0.1, 2.12), Vector3.ZERO, Color("#433633"))
	grave.add_child(disturbed_snow)
	ground_surface = world.get_parent().get_node("Ground/MeshInstance3D") as MeshInstance3D
	_build_grave_opening()
	grave_fill = MeshInstance3D.new()
	grave_fill.mesh = world.call("_make_snow_drift", Vector3(0.64, 0.45, 1.13), 0.9)
	grave.add_child(grave_fill)
	var wall_cross := world.find_child("WallCrossVertical", true, false) as Node3D
	var cross_base := to_local(wall_cross.global_position + Vector3(0.0, -0.625, 0.10))
	cross_pickup = _target(&"grave_cross_pickup", cross_base, Vector3(0.94, 1.25, 0.20))
	grave_cross = Node3D.new()
	grave_cross.position = GRAVE_PLACE + Vector3(0.0, 0.0, -0.86)
	add_child(grave_cross)
	var cross_bar := world.find_child("WallCrossHorizontal", true, false) as MeshInstance3D
	for wall_piece: MeshInstance3D in [wall_cross, cross_bar]:
		var placed_piece := MeshInstance3D.new()
		placed_piece.mesh = wall_piece.mesh
		placed_piece.position.y = wall_piece.global_position.y - wall_cross.global_position.y + 0.65
		grave_cross.add_child(placed_piece)
	grave_cross.hide()

	shovel_audio = AudioStreamPlayer3D.new()
	shovel_audio.stream = SHOVEL_SOUND
	shovel_audio.bus = "Effects"
	add_child(shovel_audio)
	drag_audio = AudioStreamPlayer3D.new()
	var drag_loop := DRAG_SOUND.duplicate() as AudioStreamMP3
	drag_loop.loop = true
	drag_audio.stream = drag_loop
	drag_audio.volume_db = -17.0
	drag_audio.bus = "Effects"
	father.add_child(drag_audio)

func show_buried(scoops: int) -> void:
	_activate(father, false)
	father.visible = scoops >= 2
	_activate(snow, true)
	snow_cover.mesh = snow_stages[clampi(scoops, 0, snow_stages.size() - 1)]
	snow_cover.position.x = scoops * 0.20
	snow_cover.position.z = scoops * 0.15

func scoop_snow(scoops: int, from: Vector3) -> void:
	var scoop_point := snow_cover.global_position + Vector3.UP * 0.22
	play_shovel(scoop_point)
	var powder := GPUParticles3D.new()
	powder.amount = 30
	powder.lifetime = 0.58
	powder.explosiveness = 0.9
	powder.one_shot = true
	powder.emitting = false
	var motion := ParticleProcessMaterial.new()
	var away := scoop_point - from
	away.y = 0.0
	motion.direction = (away.normalized() + Vector3.UP).normalized()
	motion.spread = 32.0
	motion.initial_velocity_min = 0.65
	motion.initial_velocity_max = 2.0
	motion.gravity = Vector3.DOWN * 5.0
	motion.scale_min = 0.24
	motion.scale_max = 1.0
	powder.process_material = motion
	var clump := BoxMesh.new()
	clump.size = Vector3(0.07, 0.042, 0.059)
	var color := StandardMaterial3D.new()
	color.albedo_color = Color("#dce8f1")
	clump.material = color
	powder.draw_pass_1 = clump
	add_child(powder)
	powder.global_position = scoop_point
	powder.finished.connect(powder.queue_free)
	powder.emitting = true
	if scoops >= SCOOPS:
		show_uncovered()
	else:
		show_buried(scoops)

func show_uncovered() -> void:
	_activate(snow, false)
	_activate(father, true)

func start_dragging() -> void:
	_activate(snow, false)
	_activate(father, false)
	father.show()
	_activate(placement, true)
	previous_drag_position = father.global_position

func follow_player(player: CharacterBody3D) -> void:
	var behind := player.global_basis.z * 1.25
	var trail := player.global_position + behind
	var next_position := Vector3(trail.x, 0.0, trail.z)
	next_position.y = float(world_dressing.call("get_drop_surface_height", next_position)) + 0.008
	var moving := Vector2(player.get_real_velocity().x, player.get_real_velocity().z).length_squared() > 0.035
	if moving and next_position.distance_squared_to(previous_drag_position) > 0.00001:
		if not drag_audio.playing:
			drag_audio.play()
	else:
		drag_audio.stop()
	father.global_position = next_position
	previous_drag_position = next_position
	father.rotation.y = player.rotation.y

func show_grave(scoops: int) -> void:
	drag_audio.stop()
	_activate(snow, false)
	_activate(placement, false)
	_activate(father, false)
	father.show()
	father.position = BODY_PLACE
	father.rotation.y = 0.0
	_activate(grave, true)
	disturbed_snow.visible = scoops > 0
	disturbed_snow.position.y = -0.36 * scoops
	ground_surface.visible = scoops == 0
	cut_ground.visible = scoops > 0
	grave_fill.hide()

func fill_grave() -> void:
	grave.collision_layer = 0
	grave.get_node("Marker").hide()
	disturbed_snow.hide()
	grave_fill.show()
	ground_surface.show()
	cut_ground.hide()

func show_cross_pickup(enabled: bool) -> void:
	_activate(cross_pickup, enabled)

func lay_father_in_grave() -> void:
	father.show()
	father.global_position = grave.global_position - Vector3.UP * 1.0

func show_trapped_in_grave() -> void:
	show_grave(SCOOPS)
	grave.collision_layer = 0
	grave.get_node("Marker").hide()
	grave_fill.show()

func finish_burial() -> void:
	fill_grave()
	_activate(father, false)
	grave_cross.show()
	show_cross_pickup(false)

func _build_grave_opening() -> void:
	cut_ground = Node3D.new()
	add_child(cut_ground)
	var bounds := ground_surface.global_transform * ground_surface.get_aabb()
	var hole := Rect2(Vector2(GRAVE_PLACE.x - 0.62, GRAVE_PLACE.z - 1.06), Vector2(1.24, 2.12))
	var map := Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))
	var material := ground_surface.get_active_material(0)
	for area in [
		Rect2(map.position, Vector2(hole.position.x - map.position.x, map.size.y)),
		Rect2(Vector2(hole.end.x, map.position.y), Vector2(map.end.x - hole.end.x, map.size.y)),
		Rect2(Vector2(hole.position.x, map.position.y), Vector2(hole.size.x, hole.position.y - map.position.y)),
		Rect2(Vector2(hole.position.x, hole.end.y), Vector2(hole.size.x, map.end.y - hole.end.y))
	]:
		var center: Vector2 = area.get_center()
		var piece := _box(Vector3(area.size.x, bounds.size.y, area.size.y), Vector3(center.x, bounds.get_center().y, center.y), Color.WHITE)
		piece.material_override = material
		cut_ground.add_child(piece)
	for side in [-1.0, 1.0]:
		cut_ground.add_child(_box(Vector3(0.055, 1.12, 2.12), GRAVE_PLACE + Vector3(side * 0.604, -0.56, 0.0), Color("#51433b")))
		cut_ground.add_child(_box(Vector3(1.24, 1.12, 0.055), GRAVE_PLACE + Vector3(0.0, -0.56, side * 1.044), Color("#51433b")))
	cut_ground.hide()

func play_shovel(location: Vector3, quiet: bool = false) -> void:
	shovel_audio.global_position = location
	shovel_audio.volume_db = -12.0 if quiet else 0.0
	shovel_audio.play()

func _target(group: StringName, location: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.add_to_group(group)
	body.add_to_group("interactable")
	body.position = location
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.position.y = size.y * 0.5
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	_activate(body, false)
	return body

func _activate(body: StaticBody3D, active: bool) -> void:
	body.visible = active
	body.collision_layer = 2 if active else 0

func _add_marker(body: StaticBody3D, color: Color) -> void:
	var marker := Node3D.new()
	marker.name = "Marker"
	body.add_child(marker)
	for side in [-1.0, 1.0]:
		marker.add_child(_box(Vector3(0.035, 0.019, 2.06), Vector3(side * 0.54, 0.064, 0.0), color, true))
		marker.add_child(_box(Vector3(1.1, 0.019, 0.035), Vector3(0.0, 0.064, side * 1.03), color, true))
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = 2.4
	light.light_energy = 0.6
	light.position.y = 0.32
	marker.add_child(light)

func _box(size: Vector3, location: Vector3, color: Color, glowing: bool = false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glowing:
		material.emission_enabled = true
		material.emission = color
	shape.material = material
	part.mesh = shape
	part.position = location
	return part
