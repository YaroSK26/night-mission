extends GPUParticles3D

@export var snow_amount := 6000
@export var drift := 0.15
@export var fall_speed := 1.0

@onready var player: Node3D = get_parent().get_node("Player") as Node3D
@onready var world_dressing: Node = get_parent().get_node("WorldDressing")

func _ready() -> void:
	emitting = false
	amount = snow_amount
	lifetime = 6.0
	preprocess = 6.0
	local_coords = false
	visibility_aabb = AABB(Vector3(-17.0, -19.0, -17.0), Vector3(34.0, 30.0, 34.0))

	var particle_material := ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(15.0, 10.0, 15.0)
	particle_material.direction = Vector3(drift, -1.0, drift * 0.4).normalized()
	particle_material.spread = 4.0
	particle_material.initial_velocity_min = fall_speed
	particle_material.initial_velocity_max = fall_speed
	particle_material.gravity = Vector3.ZERO
	particle_material.scale_min = 0.7
	particle_material.scale_max = 1.35
	particle_material.angular_velocity_min = -25.0
	particle_material.angular_velocity_max = 25.0
	process_material = particle_material

	var flake_material := StandardMaterial3D.new()
	flake_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flake_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake_material.albedo_color = Color(0.8, 0.9, 1.0, 0.95)
	flake_material.albedo_texture = _make_snowflake_texture()
	flake_material.emission_enabled = true
	flake_material.emission = Color(0.4, 0.55, 0.8, 1.0)
	flake_material.emission_energy_multiplier = 0.5
	var flake_mesh := draw_pass_1 as QuadMesh
	flake_mesh.material = flake_material

	global_position = player.global_position + Vector3(0.0, 16.0, 0.0)
	global_rotation = Vector3.ZERO
	var outdoors := not bool(world_dressing.call("is_inside_cabin", player.global_position))
	visible = outdoors
	emitting = outdoors

# Keep snow above the player without turning with them.
func _process(_delta: float) -> void:
	global_position = player.global_position + Vector3(0.0, 16.0, 0.0)
	global_rotation = Vector3.ZERO
	var outdoors := not bool(world_dressing.call("is_inside_cabin", player.global_position))
	visible = outdoors
	emitting = outdoors

func _make_snowflake_texture() -> Texture2D:
	var image := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 1.0, 1.0, 0.0))
	for y in range(48):
		for x in range(48):
			var point := Vector2(float(x) - 23.5, float(y) - 23.5)
			var alpha := 0.0
			for arm in range(3):
				var angle := float(arm) * PI / 3.0
				var direction := Vector2(cos(angle), sin(angle))
				if abs(point.dot(direction)) < 19.0 and abs(point.cross(direction)) < 1.5:
					alpha = 1.0
			if point.length() < 3.0:
				alpha = 1.0
			var edge_fade: float = clampf((22.0 - point.length()) / 4.0, 0.0, 1.0)
			if alpha > 0.0:
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha * edge_fade))
	return ImageTexture.create_from_image(image)
