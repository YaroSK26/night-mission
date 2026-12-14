extends CharacterBody3D

signal caught_player

const MODEL: PackedScene = preload("res://assets/models/characters/sister.glb")
const HEAD_BONE := "Bip01 Head_017"
const RUN_SPEED := 4.65
const CATCH_DISTANCE := 0.92
const CELL_SIZE := 0.4
const BODY_RADIUS := 0.24
const BODY_COLLISION_LAYER := 1 << 4
const INITIAL_ROUTE_AREA := Rect2i(-42, -60, 85, 88)
const FOREST_ROUTE_AREA := Rect2i(-108, -108, 217, 217)

var player: CharacterBody3D
var door: StaticBody3D
var chasing := false
var emerging := true
var reveal_time := 0.0
var animations: AnimationPlayer
var head_skeleton: Skeleton3D
var head_bone := -1
var grid := AStarGrid2D.new()
var blocked_cells: Dictionary[Vector2i, bool] = {}
var path := PackedVector2Array()
var path_index := 0
var repath_time := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = 1.38
	var collider := CollisionShape3D.new()
	collider.position.y = capsule.height * 0.5
	collider.shape = capsule
	add_child(collider)
	add_collision_exception_with(player)

	# Keep the player's blocker out of chase path tests and interaction rays.
	var player_blocker := StaticBody3D.new()
	player_blocker.name = "PlayerBlocker"
	player_blocker.collision_layer = 0
	player_blocker.collision_mask = 0
	player_blocker.add_child(collider.duplicate())
	add_child(player_blocker)
	player.collision_mask |= BODY_COLLISION_LAYER

	# The imported skeleton is small, offset from its origin, and faces +Z.
	var pivot := Node3D.new()
	pivot.rotation.y = PI
	add_child(pivot)
	var model := _make_model()
	pivot.add_child(model)
	animations = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	head_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	head_bone = head_skeleton.find_bone(HEAD_BONE)
	for clip in [&"idle", &"run"]:
		animations.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animations.play(&"idle")
	_face_player()
	_emerge_from_snow(pivot, player_blocker)

func _make_model() -> Node3D:
	var model := MODEL.instantiate() as Node3D
	model.scale = Vector3.ONE * 104.0
	model.position = Vector3(-3.745, 1.075, -0.775)
	for part in model.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).extra_cull_margin = 0.1
	return model

func play_jumpscare(blackout: ColorRect) -> void:
	# Render the face in its own world so nearby walls cannot cover it.
	var overlay := SubViewportContainer.new()
	overlay.name = "SisterJumpscare"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.stretch = true
	overlay.stretch_shrink = 2
	blackout.add_sibling(overlay)
	blackout.get_parent().move_child(overlay, blackout.get_index())
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	overlay.add_child(viewport)

	var model := _make_model()
	viewport.add_child(model)
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var head := skeleton.find_bone(HEAD_BONE)
	var attack := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	attack.play(&"attack", -1.0, 1.8)
	attack.advance(0.0)

	var camera := Camera3D.new()
	camera.near = 0.025
	camera.fov = 46.0
	var backdrop := Environment.new()
	backdrop.background_mode = Environment.BG_COLOR
	backdrop.background_color = Color("#070a10")
	backdrop.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	backdrop.ambient_light_color = Color("#72859f")
	backdrop.ambient_light_energy = 0.3
	camera.environment = backdrop
	viewport.add_child(camera)
	camera.make_current()

	var light := OmniLight3D.new()
	light.position = Vector3(-0.2, 0.17, 0.12)
	light.light_color = Color("#c5dbff")
	light.light_energy = 1.15
	light.omni_range = 1.8
	camera.add_child(light)

	var frame_face := func(distance: float) -> void:
		var face := skeleton.to_global(skeleton.get_bone_global_pose(head).origin) + Vector3.UP * 0.085
		camera.position = face + Vector3(0.055, 0.025, distance)
		camera.look_at(face)
	frame_face.call(0.68)
	var lunge := overlay.create_tween()
	lunge.tween_method(frame_face, 0.68, 0.41, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	lunge.tween_method(frame_face, 0.41, 0.44, 0.28)
	await lunge.finished
	overlay.hide()
	overlay.queue_free()

func _emerge_from_snow(pivot: Node3D, player_blocker: StaticBody3D) -> void:
	pivot.position.y = -1.72
	pivot.rotation.x = 0.28

	var snow := GPUParticles3D.new()
	snow.name = "DisturbedSnow"
	snow.position.y = 0.07
	snow.amount = 26
	snow.lifetime = 0.65
	snow.one_shot = true
	snow.explosiveness = 0.85
	snow.emitting = false
	var puffs := ParticleProcessMaterial.new()
	puffs.direction = Vector3.UP
	puffs.spread = 70.0
	puffs.initial_velocity_min = 0.6
	puffs.initial_velocity_max = 1.9
	puffs.gravity = Vector3.DOWN * 4.5
	puffs.scale_min = 0.35
	puffs.scale_max = 1.2
	snow.process_material = puffs
	var flake := SphereMesh.new()
	flake.radius = 0.031
	flake.height = 0.062
	flake.radial_segments = 5
	flake.rings = 3
	var powder := StandardMaterial3D.new()
	powder.albedo_color = Color(0.78, 0.82, 0.88)
	flake.material = powder
	snow.draw_pass_1 = flake
	add_child(snow)
	snow.emitting = true

	var rise := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	rise.tween_property(pivot, "position:y", 0.0, 0.9)
	rise.tween_property(pivot, "rotation:x", 0.0, 0.85)
	await rise.finished
	snow.queue_free()
	player_blocker.collision_layer = BODY_COLLISION_LAYER
	emerging = false

func _physics_process(delta: float) -> void:
	if not chasing or bool(player.get("is_dead_from_cold")):
		return
	var offset := player.global_position - global_position
	offset.y = 0.0
	if offset.length() <= CATCH_DISTANCE and _has_clear_sight():
		chasing = false
		velocity = Vector3.ZERO
		_face_player()
		animations.play(&"attack", 0.1)
		caught_player.emit()
		return

	var direct_route := not test_move(global_transform, offset)
	if not direct_route:
		repath_time -= delta
		if repath_time <= 0.0:
			_update_path()
			repath_time = 0.14
		while path_index < path.size():
			var point := path[path_index]
			var step := Vector3(point.x - global_position.x, 0.0, point.y - global_position.z)
			if step.length_squared() > 0.11 * 0.11:
				offset = step
				break
			path_index += 1
		if path_index >= path.size() and test_move(global_transform, offset.normalized() * 0.4):
			offset = Vector3.ZERO
	else:
		repath_time = 0.0
	var direction := offset.normalized()
	if direction.length_squared() > 0.0:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(delta * 14.0, 1.0))
	velocity = Vector3(direction.x * RUN_SPEED, velocity.y - 20.0 * delta, direction.z * RUN_SPEED)
	move_and_slide()

func start_chase() -> void:
	chasing = true
	animations.play(&"run", 0.16, 1.45)

func face_position() -> Vector3:
	if head_bone >= 0:
		return head_skeleton.to_global(head_skeleton.get_bone_global_pose(head_bone).origin)
	return global_position + Vector3.UP * 1.48

func _face_player() -> void:
	var direction := player.global_position - global_position
	rotation.y = atan2(-direction.x, -direction.z)

func _has_clear_sight() -> bool:
	var start := global_position + Vector3.UP * 0.95
	var end := Vector3(player.global_position.x, start.y, player.global_position.z)
	var query := PhysicsRayQueryParameters3D.create(start, end, 1, [get_rid(), player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _build_route_grid(area: Rect2i) -> void:
	# Leave the door out of the route grid. Its moving collider still blocks the creature.
	grid.region = area
	grid.cell_size = Vector2.ONE * CELL_SIZE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS + 0.045
	capsule.height = 1.08
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = capsule
	probe.collision_mask = 1
	probe.exclude = [get_rid(), player.get_rid(), door.get_rid()]
	var space := get_world_3d().direct_space_state
	for z in range(grid.region.position.y, grid.region.end.y):
		for x in range(grid.region.position.x, grid.region.end.x):
			var cell := Vector2i(x, z)
			if not blocked_cells.has(cell):
				var point := grid.get_point_position(cell)
				probe.transform.origin = Vector3(point.x, 0.8, point.y)
				blocked_cells[cell] = not space.intersect_shape(probe, 1).is_empty()
			if blocked_cells[cell]:
				grid.set_point_solid(cell)

func _update_path() -> void:
	var area := INITIAL_ROUTE_AREA if grid.region.size == Vector2i.ZERO else grid.region
	for location: Vector3 in [global_position, player.global_position]:
		var cell := Vector2i((Vector2(location.x, location.z) / CELL_SIZE).round())
		cell = cell.clamp(FOREST_ROUTE_AREA.position, FOREST_ROUTE_AREA.end - Vector2i.ONE)
		if not area.has_point(cell):
			area = area.merge(Rect2i(cell - Vector2i(12, 12), Vector2i(25, 25))).intersection(FOREST_ROUTE_AREA)
	if grid.region != area:
		_build_route_grid(area)
	var start := _nearest_open_cell(global_position)
	var goal := _nearest_open_cell(player.global_position)
	path = grid.get_point_path(start, goal, true)
	path_index = 0
	if path.size() > 1:
		var step := Vector3(path[1].x - global_position.x, 0.0, path[1].y - global_position.z)
		if not test_move(global_transform, step):
			path_index = 1

func _nearest_open_cell(location: Vector3) -> Vector2i:
	var cell := Vector2i((Vector2(location.x, location.z) / CELL_SIZE).round())
	cell = cell.clamp(grid.region.position, grid.region.end - Vector2i.ONE)
	if not grid.is_point_solid(cell):
		return cell
	var best := cell
	var closest := INF
	for z in range(-2, 3):
		for x in range(-2, 3):
			var candidate := cell + Vector2i(x, z)
			if not grid.region.has_point(candidate) or grid.is_point_solid(candidate):
				continue
			var distance := grid.get_point_position(candidate).distance_squared_to(Vector2(location.x, location.z))
			if distance < closest:
				closest = distance
				best = candidate
	return best
