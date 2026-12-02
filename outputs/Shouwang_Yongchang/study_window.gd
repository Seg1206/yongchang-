extends Node3D

const VIEW_POSITION := Vector3(2.75, 2.66, .21)
const VIEW_TARGET := Vector3(2.75, 2.49, -10.0)
const ART_CENTER := Vector3(2.11, 2.19, -16.0)
const ART_SIZE := Vector2(16.35, 10.90)
const SHORE_V := .635
const ART := preload("res://models/window/yongchang_dusk.png")
const SCENERY_SHADER := preload("res://models/window/dusk_river.gdshader")
const BOUGHS := preload("res://models/window/peach_boughs.glb")
const PETAL_COUNT := 34
const PETAL_SHADER := preload("res://models/window/peach_petal.gdshader")
const BARK_SHADER := preload("res://models/window/peach_bark.gdshader")
const PETAL_COLORS := {
	"Yongchang peach | dusty rose": [Color("#ad506d"), Color("#f6adbd")],
	"Yongchang peach | sunset pink": [Color("#c86885"), Color("#ffd0c7")],
	"Yongchang peach | ivory": [Color("#cb838e"), Color("#ffe4c8")],
}

var petals: MultiMesh
var drifting := PackedVector3Array()
var elapsed := 0.0


func _ready() -> void:
	_build_far_bank()
	_build_river()
	var branches := BOUGHS.instantiate()
	add_child(branches)
	_surface_boughs(branches)

	var spill := SpotLight3D.new()
	add_child(spill)
	spill.position = Vector3(2.6, 3.45, -5.1)
	spill.look_at(Vector3(2.43, 1.08, -.85))
	spill.light_color = Color("#e8edf5")
	spill.light_energy = .44
	spill.spot_range = 6.2
	spill.spot_angle = 35.0
	spill.spot_attenuation = 1.4
	_build_petals()


static func bough_material(material_name: String) -> ShaderMaterial:
	if PETAL_COLORS.has(material_name):
		var petals_material := ShaderMaterial.new()
		petals_material.shader = PETAL_SHADER
		petals_material.set_shader_parameter("blush", PETAL_COLORS[material_name][0])
		petals_material.set_shader_parameter("tip", PETAL_COLORS[material_name][1])
		return petals_material
	if material_name == "Rosewood bark":
		var bark_material := ShaderMaterial.new()
		bark_material.shader = BARK_SHADER
		return bark_material
	return null


func _surface_boughs(branches: Node3D) -> void:
	for part in branches.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(i) as StandardMaterial3D
			if not material:
				continue
			var override := bough_material(material.resource_name)
			if override:
				part.set_surface_override_material(i, override)
			else:
				material.cull_mode = BaseMaterial3D.CULL_DISABLED


func _scenery_material(is_water: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SCENERY_SHADER
	material.set_shader_parameter("view_art", ART)
	material.set_shader_parameter("water_surface", is_water)
	material.set_shader_parameter("viewing_origin", VIEW_POSITION)
	material.set_shader_parameter("art_center", ART_CENTER)
	material.set_shader_parameter("art_size", ART_SIZE)
	material.set_shader_parameter("shore_v", SHORE_V)
	return material


func _build_far_bank() -> void:
	# Project the distant art onto a shallow relief, moving the bridge and
	# castle closer than the hills so they shift subtly with the camera.
	const COLUMNS := 118
	const ROWS := 41
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(ROWS + 1):
		for column in range(COLUMNS + 1):
			var u := lerpf(-1.1, 2.1, float(column) / COLUMNS)
			var v := lerpf(-.28, .646, float(row) / ROWS)
			var flat := ART_CENTER + Vector3((u - .5) * ART_SIZE.x, (.5 - v) * ART_SIZE.y, 0)
			var gate := smoothstep(.58, .67, u) * (1.0 - smoothstep(.84, .94, u))
			gate *= smoothstep(.25, .36, v) * (1.0 - smoothstep(.60, SHORE_V, v))
			var bridge := smoothstep(.21, .29, u) * (1.0 - smoothstep(.53, .60, u))
			bridge *= smoothstep(.51, .56, v) * (1.0 - smoothstep(.61, SHORE_V, v))
			var relief := maxf(gate * 1.1, bridge * .72)
			surface.set_uv(Vector2(u, v))
			surface.add_vertex(VIEW_POSITION.lerp(flat, 1.0 - relief / (VIEW_POSITION.z - ART_CENTER.z)))
	for row in ROWS:
		for column in COLUMNS:
			var i := row * (COLUMNS + 1) + column
			for index in [i, i + 1, i + COLUMNS + 1, i + 1, i + COLUMNS + 2, i + COLUMNS + 1]:
				surface.add_index(index)
	surface.generate_normals()
	var backdrop := MeshInstance3D.new()
	backdrop.name = "DistantBank"
	backdrop.mesh = surface.commit()
	backdrop.material_override = _scenery_material(false)
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(backdrop)


func _build_river() -> void:
	var water := MeshInstance3D.new()
	water.name = "RiverSurface"
	var plane := PlaneMesh.new()
	plane.size = Vector2(56.0, 12.04)
	water.mesh = plane
	water.position = Vector3(ART_CENTER.x, ART_CENTER.y + (.5 - SHORE_V) * ART_SIZE.y, -10)
	water.material_override = _scenery_material(true)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


func _build_petals() -> void:
	var petal := SurfaceTool.new()
	petal.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in [Vector3(0,-.60,0), Vector3(-.40,.01,.11), Vector3(-.29,.52,0), Vector3(0,.40,.05),
			Vector3(.32,.51,0), Vector3(.39,-.03,.10), Vector3(0,0,.18)]:
		petal.add_vertex(point)
	for i in 6:
		petal.add_index(i)
		petal.add_index((i + 1) % 6)
		petal.add_index(6)
	petal.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	petal.set_material(material)
	petals = MultiMesh.new()
	petals.transform_format = MultiMesh.TRANSFORM_3D
	petals.use_colors = true
	petals.mesh = petal.commit()
	petals.instance_count = PETAL_COUNT
	var breeze := MultiMeshInstance3D.new()
	breeze.name = "FloatingPeachPetals"
	breeze.multimesh = petals
	breeze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	breeze.custom_aabb = AABB(Vector3(-1,.04,-12.6), Vector3(9.3,5.9,8.4))
	add_child(breeze)
	var random := RandomNumberGenerator.new()
	random.seed = 754
	for i in PETAL_COUNT:
		drifting.append(Vector3(random.randf(), random.randf_range(-11.0,-4.33), random.randf()))
		petals.set_instance_color(i, Color("#e09ab4").lerp(Color("#ffd7bf"), random.randf()))
	_process(0)


func _process(delta: float) -> void:
	elapsed += delta
	for i in PETAL_COUNT:
		var seed := drifting[i]
		var fall := fposmod(seed.x + elapsed * (.038 + seed.z * .021), 1.0)
		var drift := fposmod(seed.z + elapsed * .022, 1.0)
		var at := Vector3(lerpf(-.85, 7.1, drift) + .26*sin(elapsed*.55+i),
			lerpf(.24, 5.3, 1.0 - fall), seed.y + sin(elapsed*.62+i)*.17)
		var basis := Basis.from_euler(Vector3(elapsed*1.45+i, elapsed*.69+i, elapsed*.85+i))
		basis = basis.scaled(Vector3.ONE * lerpf(.047, .091, seed.z))
		petals.set_instance_transform(i, Transform3D(basis, at))
