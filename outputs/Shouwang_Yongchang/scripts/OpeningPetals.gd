extends Control

var elapsed := 0.0
var seeds := PackedVector4Array()
var petal := PackedVector2Array([
	Vector2(-0.92, -0.02), Vector2(-0.55, -0.42), Vector2(-0.06, -0.61),
	Vector2(0.48, -0.49), Vector2(0.82, -0.21), Vector2(0.69, 0.03),
	Vector2(0.84, 0.22), Vector2(0.54, 0.42), Vector2(-0.06, 0.48),
	Vector2(-0.53, 0.29)
])

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 76192
	for i in 48:
		seeds.append(Vector4(rng.randf(), rng.randf(), rng.randf(), rng.randf()))

func _process(delta: float) -> void:
	if is_visible_in_tree():
		elapsed += delta
		queue_redraw()

func _draw() -> void:
	for i in seeds.size():
		var seed := seeds[i]
		var phase := seed.w * TAU
		var speed := 0.016 + 0.035 * seed.z
		var y := fposmod(seed.y + elapsed * speed + 0.1, 1.2) - 0.1
		var x := fposmod(seed.x - elapsed * speed * 0.58 + 0.026 * sin(elapsed * 0.82 + phase), 1.12) - 0.06
		var at := Vector2(x, y) * size
		var opacity := 0.31 + 0.26 * sin(elapsed * (0.6 + seed.w) + phase)
		if i % 3 == 0:
			var width := 2.3 + 4.8 * seed.z
			var turn := 0.3 + 0.7 * absf(sin(elapsed * 0.82 + phase))
			draw_set_transform(at, phase + elapsed * (0.12 + 0.31 * seed.z), Vector2(width, width * turn))
			draw_colored_polygon(petal, Color(1.0, 0.65 + 0.17 * seed.w, 0.72, opacity))
			draw_line(Vector2(-0.78, -0.02), Vector2(0.50, -0.06), Color(1.0, 0.84, 0.83, opacity * 0.65), 0.09, true)
			draw_set_transform(Vector2.ZERO)
		else:
			var radius := 0.48 + seed.z * 0.95
			draw_circle(at, radius * 2.6, Color(1.0, 0.73, 0.51, opacity * 0.14), true, -1, true)
			draw_circle(at, radius, Color(1.0, 0.88, 0.70, opacity), true, -1, true)
