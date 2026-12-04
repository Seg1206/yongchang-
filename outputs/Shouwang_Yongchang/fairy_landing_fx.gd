extends Node3D

const RING_SHADER := preload("res://landing_light.gdshader")
const RIBBON_SHADER := preload("res://fairy_air_ribbon.gdshader")
const PETAL_COLOR := preload("res://models/study_detail/study_blossom_petal.png")
const ORBIT_PETALS := 9
var motes := CPUParticles3D.new()
var trail := CPUParticles3D.new()
var petals := CPUParticles3D.new()
var petal_halo := MultiMeshInstance3D.new()
var ring := MeshInstance3D.new()
var orbit := MeshInstance3D.new()
var hands := Sprite3D.new()
var ring_material := ShaderMaterial.new()
var orbit_material := ShaderMaterial.new()
var ring_age := 2.0
var orbit_energy := 0.0
var orbit_target := 0.0
var descent_bloom := false
var elapsed := 0.0

func _ready() -> void:
	var petal := build_petal()
	configure_emitter(trail, petal, 46, 1.55, 0.044, Vector3(0.018, -0.076, 0.012))
	trail.direction = Vector3.DOWN
	trail.spread = 54
	trail.initial_velocity_min = 0.048
	trail.initial_velocity_max = 0.142
	configure_emitter(petals, petal, 30, 1.25, 0.044, Vector3(0.025, -0.105, -0.019))
	petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	petals.emission_ring_axis = Vector3.UP
	petals.emission_ring_height = 0.008
	petals.emission_ring_radius = 0.089
	petals.emission_ring_inner_radius = 0.064
	petals.spread = 84
	petals.direction = Vector3.UP
	petals.initial_velocity_min = 0.055
	petals.initial_velocity_max = 0.14
	petals.one_shot = true
	petals.explosiveness = 0.78
	for emitter in [trail, petals]:
		emitter.angle_min = -180
		emitter.angle_max = 180
		emitter.angular_velocity_min = -175
		emitter.angular_velocity_max = 175
		emitter.color_initial_ramp = colors([Color("#ffd9ca"), Color("#e78aa9"), Color("#fff0db")])
		emitter.color_ramp = colors([Color("#ffffff00"), Color("#ffffffd4"), Color("#ffffff00")])
		emitter.scale_amount_min = 0.39
		emitter.scale_amount_max = 1.03
	build_petal_halo()

	var light := StandardMaterial3D.new()
	var glow := gradient_glow()
	light.albedo_texture = glow
	light.vertex_color_use_as_albedo = true
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var point := QuadMesh.new()
	point.size = Vector2.ONE * 0.0065
	point.material = light
	configure_emitter(motes, point, 34, 1.05, 0.038, Vector3(-0.014, 0.035, 0.0))
	motes.direction = Vector3.UP
	motes.spread = 160
	motes.initial_velocity_min = 0.025
	motes.initial_velocity_max = 0.094
	motes.color_ramp = colors([Color("#ffe2a600"), Color("#ffd49cbf"), Color("#ffe1bb00")])

	configure_ring(ring, ring_material, RING_SHADER, 0.235)
	configure_ring(orbit, orbit_material, RIBBON_SHADER, 0.195)
	hands.texture = glow
	hands.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hands.shaded = false
	hands.pixel_size = 0.00036
	hands.modulate = Color("#ffd4a7")
	hands.hide()
	add_child(hands)

func configure_emitter(emitter: CPUParticles3D, mesh: Mesh, count: int, lifetime: float, radius: float, gravity: Vector3) -> void:
	emitter.emitting = false
	emitter.amount = count
	emitter.lifetime = lifetime
	emitter.local_coords = false
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emitter.emission_sphere_radius = radius
	emitter.gravity = gravity
	emitter.scale_amount_min = 0.45
	emitter.scale_amount_max = 1.17
	emitter.color_ramp = colors([Color("#ffffff00"), Color.WHITE, Color("#ffffff00")])
	emitter.mesh = mesh
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(emitter)

func build_petal(billboard := true) -> Mesh:
	var shape := PackedVector2Array([
		Vector2(-0.12, -0.49), Vector2(-0.38, -0.27), Vector2(-0.49, 0.07),
		Vector2(-0.39, 0.38), Vector2(-0.18, 0.52), Vector2(0.02, 0.42),
		Vector2(0.20, 0.55), Vector2(0.40, 0.36), Vector2(0.44, 0.05),
		Vector2(0.31, -0.26), Vector2(0.08, -0.46)
	])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in shape.size():
		var edge := shape[i]
		var next := shape[(i + 1) % shape.size()]
		for point: Vector2 in [Vector2.ZERO, next, edge]:
			surface.set_uv(Vector2(0.5 + point.x, 0.5 - point.y))
			surface.add_vertex(Vector3(point.x * 0.0091, point.y * 0.0108, (point.x * point.x - point.y * point.y) * 0.004))
	surface.generate_normals()
	var material := StandardMaterial3D.new()
	material.albedo_texture = PETAL_COLOR
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	surface.set_material(material)
	return surface.commit()

func colors(stops: Array[Color]) -> Gradient:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray(stops)
	gradient.offsets = PackedFloat32Array([0.0, 0.22, 1.0])
	return gradient

func gradient_glow() -> GradientTexture2D:
	var glow := GradientTexture2D.new()
	glow.width = 64
	glow.height = 64
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.gradient = colors([Color("#fffbe7"), Color("#ffdfa9a3"), Color("#ffac6500")])
	return glow

func configure_ring(mesh_node: MeshInstance3D, material: ShaderMaterial, shader: Shader, width: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * width
	mesh_node.mesh = plane
	material.shader = shader
	mesh_node.material_override = material
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_node.hide()
	add_child(mesh_node)

func build_petal_halo() -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = build_petal(false)
	batch.instance_count = ORBIT_PETALS
	petal_halo.multimesh = batch
	petal_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	petal_halo.hide()
	add_child(petal_halo)

func _process(delta: float) -> void:
	elapsed += delta
	ring_age += delta
	var wave := ring_age / 1.02
	ring.visible = wave < 1.0
	if ring.visible:
		ring_material.set_shader_parameter("progress", clampf(wave, 0.0, 1.0))
	orbit_energy = lerpf(orbit_energy, orbit_target, 1.0 - exp(-delta * 10.0))
	orbit.visible = orbit_energy > 0.014
	if orbit.visible:
		orbit_material.set_shader_parameter("intensity", orbit_energy)
		animate_petal_halo()
	petal_halo.visible = orbit.visible

func animate_petal_halo() -> void:
	petal_halo.position = orbit.position
	var batch := petal_halo.multimesh
	for i in ORBIT_PETALS:
		var turn := TAU * float(i) / ORBIT_PETALS - elapsed * (2.28 + i * 0.051)
		var float_height := sin(elapsed * 3.9 + i * 1.7)
		var radius := 0.061 + 0.013 * cos(elapsed * 2.4 + i * 1.8)
		var point := Vector3(cos(turn) * radius, float_height * 0.029 - 0.006, sin(turn) * radius)
		var rotation := Vector3(0.68 * float_height, -turn + 0.6, 0.79 * sin(turn + elapsed))
		var scale := 0.44 + fposmod(i * 0.618, 1.0) * 0.35
		batch.set_instance_transform(i, Transform3D(Basis.from_euler(rotation).scaled(Vector3.ONE * scale), point))
		var tint := Color("#ffc9c9").lerp(Color("#fff1d7"), fposmod(i * 0.381, 1.0))
		tint.a = clampf(orbit_energy * 1.24, 0.0, 0.8) * (0.74 + 0.22 * float_height)
		batch.set_instance_color(i, tint)

func descend(at: Vector3, floor_point: Vector3, palms: Vector3, progress: float) -> void:
	motes.position = at + Vector3.UP * 0.038
	motes.emitting = progress > 0.10 and progress < 0.79
	trail.position = at + Vector3.UP * 0.025
	trail.direction = Vector3(0.35, 0.74, 0.19).normalized()
	trail.emitting = progress > 0.32 and progress < 0.84
	if progress >= 0.74 and not descent_bloom:
		descent_bloom = true
		release(floor_point)
	var gathered := smoothstep(0.07, 0.26, progress) * (1.0 - smoothstep(0.33, 0.56, progress))
	var rising_hand := smoothstep(0.85, 0.925, progress) * (1.0 - smoothstep(0.93, 0.99, progress))
	set_hand_glow(at, palms, maxf(gathered, rising_hand * 0.35))
	orbit_target = 0.79 * smoothstep(0.25, 0.46, progress) * (1.0 - smoothstep(0.72, 0.94, progress))
	orbit.position = at + Vector3.UP * 0.028
	orbit.rotation = Vector3(0.15, 0, 0.15)

func fly(at: Vector3, palms: Vector3, velocity: Vector3, age: float, release_time: float) -> void:
	var lift := smoothstep(release_time * 0.38, release_time, age)
	var gather := lift * (1.0 - smoothstep(release_time, release_time + 0.29, age))
	set_hand_glow(at, palms, gather)
	var rise := Vector3(-velocity.x * 2.2, -0.55, -velocity.z * 2.2)
	trail.direction = rise.normalized()
	trail.position = at + Vector3(-velocity.x * 0.10, 0.027, -velocity.z * 0.10)
	trail.emitting = age >= release_time
	motes.position = at + Vector3.UP * 0.039
	motes.emitting = age > release_time * 0.7
	orbit.position = at + Vector3.UP * 0.032
	orbit.rotation = Vector3(0.18 + 0.7 * velocity.z, 0, -0.19 + 0.7 * velocity.x)
	orbit_target = lerpf(0.87, 0.47, smoothstep(release_time + 0.15, 1.1, age)) * lift

func set_hand_glow(at: Vector3, palms: Vector3, strength: float) -> void:
	hands.visible = strength > 0.025
	hands.position = palms if palms.distance_squared_to(at) < 0.013 else at + Vector3.UP * 0.044
	hands.scale = Vector3.ONE * lerpf(0.55, 1.22, strength)
	hands.modulate.a = strength * 0.92

func release(floor_point: Vector3) -> void:
	ring.position = floor_point + Vector3.UP * 0.004
	ring_age = 0.0
	petals.position = floor_point + Vector3.UP * 0.013
	petals.restart()
	petals.emitting = true

func settle() -> void:
	motes.emitting = false
	trail.emitting = false
	orbit_target = 0.0
	hands.hide()

func reset() -> void:
	settle()
	trail.restart()
	trail.emitting = false
	petals.restart()
	petals.emitting = false
	motes.restart()
	motes.emitting = false
	ring_age = 2.0
	orbit_energy = 0.0
	ring.hide()
	orbit.hide()
	petal_halo.hide()
	descent_bloom = false
