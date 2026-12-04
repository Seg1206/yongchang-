extends Node3D

const Bounds := preload("res://study_boundary.gd")
const GLYPH := preload("res://study_guide_glow.gdshader")
const RIPPLE := preload("res://landing_light.gdshader")
const FLIGHT := 2.14
const CYCLE := 3.50
const ANGLES := [0.0, .45, -.45, .88, -.88, 1.35, -1.35, 1.82, -1.82]

var glyph := MeshInstance3D.new()
var motes := CPUParticles3D.new()
var glow := ShaderMaterial.new()
var halo := MeshInstance3D.new()
var wave := ShaderMaterial.new()
var start := Vector3.ZERO
var finish := Vector3.ZERO
var control := Vector3.ZERO
var viewer_origin := Vector3.ZERO
var target_index := -1
var age := CYCLE
var pass_index := 0
var lotus := false
var intensity := 0.0
var floor_height := INF

func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(.101,.101)
	glow.shader = GLYPH
	glyph.mesh = quad
	glyph.material_override = glow
	glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glyph)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE*.23
	wave.shader = RIPPLE
	halo.mesh = plane
	halo.material_override = wave
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.hide()
	add_child(halo)
	make_trail()
	hide()

func stop() -> void:
	if visible:
		hide()
		motes.emitting = false
		target_index = -1
		intensity = 0.0

func steer(delta: float, feet: Vector3, goal: Vector3, index: int) -> void:
	var moved := feet.distance_to(viewer_origin)
	if target_index != index or age >= CYCLE or moved > .50:
		target_index = index
		plan_leg(feet, goal)
		show()
	age += delta
	var progress := clampf(age / FLIGHT, 0.0, 1.0)
	var drift := smoothstep(0.0,1.0,progress)
	var from := start.lerp(control,drift)
	var to := control.lerp(finish,drift)
	global_position = from.lerp(to,drift)
	var cross := smoothstep(FLIGHT-.34,FLIGHT+.20,age)
	lotus = cross > .52
	intensity = smoothstep(0.0,.29,age)*(1.0-smoothstep(CYCLE-.42,CYCLE,age))
	glow.set_shader_parameter("flower", cross)
	glow.set_shader_parameter("strength", intensity)
	motes.emitting = age > .1 and age < FLIGHT
	halo.visible = lotus and is_finite(floor_height)
	if halo.visible:
		halo.global_position = Vector3(global_position.x,floor_height+.005,global_position.z)
		wave.set_shader_parameter("progress",clampf((age-FLIGHT+.10)/.96,0,1))

func plan_leg(feet: Vector3, goal: Vector3) -> void:
	age = 0.0
	floor_height = INF
	viewer_origin = feet
	pass_index += 1
	var toward := Vector3(goal.x-feet.x,0,goal.z-feet.z)
	var distance := toward.length()
	toward = toward/distance if distance > .025 else Vector3.FORWARD
	var height := goal.y-feet.y
	var rise := clampf(height*.45,-.16,.26)
	var span := clampf(distance*.48,.15,.59)
	var side := -1.0 if pass_index%2 == 0 else 1.0
	var best := -INF
	start = bounded(feet + Vector3.UP*.09)
	finish = start
	for lift in [.075,.15,.255]:
		var eye := bounded(feet + Vector3.UP*float(lift))
		for angle: float in ANGLES:
			var direction := toward.rotated(Vector3.UP,angle*side)
			var dest := bounded(eye + direction*span + Vector3.UP*rise)
			var available := clear_endpoint(eye,dest)
			var offset := available-eye
			var score := offset.length() + offset.dot(toward)*.52 - float(lift)*.58
			if score > best:
				best = score
				start = eye
				finish = available
	if distance < .30 and absf(height) < .18:
		finish = clear_endpoint(start,bounded(goal+Vector3.UP*.084))
	var down := probe(finish+Vector3.UP*.03,finish-Vector3.UP*.29)
	if not down.is_empty() and down.normal.y > .68 and finish.y-down.position.y < .21:
		var settled := bounded(down.position+Vector3.UP*.049)
		if probe(start,settled).is_empty():
			finish = settled
			floor_height = down.position.y
	var direction := start.direction_to(finish)
	var curve := direction.cross(Vector3.UP)*(.040*side) + Vector3.UP*.055
	control = clear_endpoint(start.lerp(finish,.5),bounded(start.lerp(finish,.5)+curve))
	if not probe(start,control).is_empty() or not probe(control,finish).is_empty():
		control = start.lerp(finish,.5)
	motes.emitting = false
	motes.restart()

func bounded(point: Vector3) -> Vector3:
	var inset := Vector3(.047,.052,.047)
	return point.clamp(Bounds.MINIMUM+inset,Bounds.MAXIMUM-inset)

func clear_endpoint(origin: Vector3, desired: Vector3) -> Vector3:
	var hit := probe(origin,desired)
	if hit.is_empty():
		return desired
	return hit.position.move_toward(origin,.034)

func probe(origin: Vector3, dest: Vector3) -> Dictionary:
	if origin.is_equal_approx(dest):
		return {}
	var query := PhysicsRayQueryParameters3D.create(origin,dest,5)
	query.hit_back_faces = true
	return get_world_3d().direct_space_state.intersect_ray(query)

func make_trail() -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color("#fff1bdd4"),Color("#ffc37b7a"),Color("#fac27e00")])
	grad.offsets = PackedFloat32Array([0.0,.30,1.0])
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var sparkle := SphereMesh.new()
	sparkle.radius = .00125
	sparkle.height = .0025
	sparkle.radial_segments = 8
	sparkle.rings = 4
	sparkle.material = material
	motes.mesh = sparkle
	motes.amount = 50
	motes.lifetime = 1.02
	motes.spread = 135.0
	motes.gravity = Vector3(0,-.045,0)
	motes.initial_velocity_min = .01
	motes.initial_velocity_max = .047
	motes.scale_amount_min = .37
	motes.scale_amount_max = 1.16
	motes.color_ramp = grad
	motes.local_coords = false
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.emitting = false
	add_child(motes)
