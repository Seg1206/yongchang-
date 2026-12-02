extends Node3D

const RING_SHADER := preload("res://landing_light.gdshader")
var motes := CPUParticles3D.new()
var ring := MeshInstance3D.new()
var ring_material := ShaderMaterial.new()


func _ready() -> void:
	motes.emitting = false
	motes.amount = 61
	motes.lifetime = 1.16
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = .047
	motes.gravity = Vector3(.013,.045,0)
	motes.initial_velocity_min = .016
	motes.initial_velocity_max = .091
	motes.spread = 180
	motes.scale_amount_min = .43
	motes.scale_amount_max = 1.12
	var fading := Gradient.new()
	fading.offsets = PackedFloat32Array([0.0,.15,.60,1.0])
	fading.colors = PackedColorArray([Color("#ffc87a00"),Color("#ffd88fbb"),
		Color("#f9b28d86"),Color("#ffb56b00")])
	motes.color_ramp = fading
	var point := QuadMesh.new()
	point.size = Vector2(.0095,.0095)
	var glow := GradientTexture2D.new()
	glow.width = 48
	glow.height = 48
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1,.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0,.18,.48,1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE,Color("#fff2dcd5"),Color("#ffcc985a"),Color("#ffae6300")])
	var light := StandardMaterial3D.new()
	light.albedo_texture = glow
	light.vertex_color_use_as_albedo = true
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	point.material = light
	motes.mesh = point
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)

	var paper_flash := PlaneMesh.new()
	paper_flash.size = Vector2(.54,.54)
	ring.mesh = paper_flash
	ring_material.shader = RING_SHADER
	ring.material_override = ring_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.hide()
	add_child(ring)


func descend(at: Vector3, floor_point: Vector3, progress: float) -> void:
	motes.position = at + Vector3.UP*.032
	motes.emitting = progress > .035 and progress < .77
	var wave := clampf((progress-.714)/.286,0,1)
	ring.position = floor_point + Vector3.UP*.003
	ring.visible = wave > 0.0 and wave < 1.0
	ring_material.set_shader_parameter("progress", wave)


func reset() -> void:
	motes.emitting = false
	motes.restart()
	motes.emitting = false
	ring.hide()
