extends Control

const GATE_SHADER := preload("res://scripts/opening_gate.gdshader")
const LETTERING := "Y O N G C H A N G   ·   T H E   O L D   D R E A M   ·   "

var phase := 0.0
var caption := "往昔"
var face := SystemFont.new()
var shading := ShaderMaterial.new()
var inscription := Control.new()

func _ready() -> void:
	z_index = 30
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	face.font_names = PackedStringArray(["STXingkai", "KaiTi", "SimSun"])
	var light := ColorRect.new()
	light.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(light)
	light.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shading.shader = GATE_SHADER
	light.material = shading
	add_child(inscription)
	inscription.mouse_filter = MOUSE_FILTER_IGNORE
	inscription.draw.connect(draw_inscription)

func sweep(crossing: Callable) -> void:
	var tween := create_tween()
	tween.tween_method(set_phase, 0.0, 0.71, 1.91)
	tween.tween_callback(crossing)
	tween.tween_method(set_phase, 0.71, 1.0, 0.79)
	await tween.finished
	queue_free()

func set_phase(value: float) -> void:
	phase = value
	shading.set_shader_parameter("progress", phase)
	inscription.queue_redraw()

func draw_inscription() -> void:
	var show_title := smoothstep(0.32, 0.53, phase) * (1.0 - smoothstep(0.66, 0.91, phase))
	var oval := smoothstep(0.12, 0.32, phase) * (1.0 - smoothstep(0.69, 0.96, phase))
	var center := size * Vector2(0.5, 0.47)
	var radius := size.y * lerpf(0.13, 0.318, smoothstep(0.10, 0.76, phase))
	var roman := ThemeDB.fallback_font
	for i in LETTERING.length():
		var angle := i * TAU / LETTERING.length() + phase * 1.16
		var where := center + Vector2.from_angle(angle) * radius
		inscription.draw_set_transform(where, angle + PI * 0.5)
		inscription.draw_string(roman, Vector2.ZERO, LETTERING[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10,
			Color(0.95, 0.84, 0.70, oval * (0.36 + 0.29 * cos(angle))))
	inscription.draw_set_transform(Vector2.ZERO)
	var tint := Color(1.0, 0.89, 0.72, show_title)
	var unfold := 45 + 12 * smoothstep(0.43, 0.74, phase)
	for i in 2:
		var x := center.x + (-unfold if i == 0 else unfold) - 28.0
		inscription.draw_string(face, Vector2(x, center.y + 16), caption[i], HORIZONTAL_ALIGNMENT_CENTER, 56, 48, tint)
	inscription.draw_string(roman, center + Vector2(-150, 55), "A   M E M O R Y   R E T U R N S", HORIZONTAL_ALIGNMENT_CENTER,
		300, 12, Color(0.91, 0.77, 0.62, show_title * 0.87))
