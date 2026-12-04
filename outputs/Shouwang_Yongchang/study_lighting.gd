extends Node3D

const CONTACT := preload("res://study_contact_shadow.gdshader")
var contact := MeshInstance3D.new()
var contact_ink := ShaderMaterial.new()

func _ready() -> void:
	spot("Moon window | cool daylight", Vector3(2.74, 3.14, -3.48), Vector3(-0.15, 0.38, 0.74),
		Color("#e5eeff"), 3.42, 10.5, 44.0)
	spot("Bookshelf | bounced window light", Vector3(-3.24, 2.91, 0.47), Vector3(-4.81, 1.18, -2.83),
		Color("#f1f4f9"), 1.09, 7.6, 44.0)
	fill("Room | indirect fill", Vector3(-0.76, 2.43, 1.46), Color("#edf1f5"), 0.39, 6.2)
	fill("Door | reflected daylight", Vector3(7.06, 2.68, 1.51), Color("#eff2f9"), 0.39, 4.2)

	var patch := PlaneMesh.new()
	patch.size = Vector2(0.116, 0.106)
	contact.mesh = patch
	contact_ink.shader = CONTACT
	contact.material_override = contact_ink
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact.hide()
	add_child(contact)

func spot(label: String, at: Vector3, aim: Vector3, color: Color, energy: float, reach: float, cone: float) -> void:
	var light := SpotLight3D.new()
	light.name = label
	add_child(light)
	light.position = at
	light.look_at(aim)
	light.light_color = color
	light.light_energy = energy
	light.light_specular = 0.48
	light.spot_range = reach
	light.spot_angle = cone
	light.spot_attenuation = 1.14
	light.shadow_enabled = true
	light.shadow_bias = 0.054
	light.shadow_normal_bias = 0.16
	light.shadow_blur = 1.65

func fill(label: String, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.name = label
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.light_specular = 0.31
	light.omni_range = reach
	light.omni_attenuation = 1.55
	add_child(light)

func update_contact(feet: Vector3, surface: Dictionary) -> void:
	contact.visible = not surface.is_empty() and surface.normal.y >= 0.60
	if not contact.visible:
		return
	var rise := clampf((feet.y - surface.position.y) / 0.48, 0.0, 1.0)
	var up: Vector3 = surface.normal
	var right := Vector3.RIGHT.slide(up).normalized()
	var forward := right.cross(up).normalized()
	var basis := Basis(right, up, forward).scaled(Vector3.ONE * (1.0 + rise * 0.72))
	contact.global_transform = Transform3D(basis, surface.position + up * 0.0018)
	contact_ink.set_shader_parameter("strength", lerpf(0.38, 0.075, smoothstep(0.0, 1.0, rise)))
