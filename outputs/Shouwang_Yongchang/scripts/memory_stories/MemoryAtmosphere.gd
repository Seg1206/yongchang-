extends Control

const GOLD := Color("#ffcc83")
const PETAL := Color("#f6b4c7")
const BRANCH := Color("#71535d")
const RATE := 16000
# Positions on the unscaled 1080 × 608 street painting, from the wet road to the bridge deck.
const BRIDGE_FOOTSTEPS := [
	Vector2(218, 535), Vector2(265, 514), Vector2(312, 519),
	Vector2(357, 504), Vector2(400, 506), Vector2(438, 494),
	Vector2(474, 498), Vector2(506, 487), Vector2(535, 488),
	Vector2(559, 477), Vector2(582, 464), Vector2(606, 451),
	Vector2(630, 437), Vector2(653, 426), Vector2(676, 419),
	Vector2(697, 412), Vector2(716, 416), Vector2(736, 414),
]
const FOOTSTEP_FOREFOOT := [
	Vector2(-2.5, -12), Vector2(1.5, -12.5), Vector2(4.5, -10.5),
	Vector2(5.5, -7), Vector2(4.5, -3.5), Vector2(2.5, -1),
	Vector2(1, 2), Vector2(-2.5, 2.5), Vector2(-4, 0),
	Vector2(-4.2, -4), Vector2(-4.8, -8), Vector2(-4, -11),
]
const FOOTSTEP_HEEL := [
	Vector2(-2.5, 4.5), Vector2(1, 4.2), Vector2(2.7, 6),
	Vector2(2.8, 9), Vector2(1.5, 11), Vector2(-1.3, 11.5),
	Vector2(-3.3, 10), Vector2(-3.9, 7),
]

var detail := ""
var elapsed := 0.0
var lifetime := 0.0
var rain := AudioStreamPlayer.new()
var chime := AudioStreamPlayer.new()

func _ready() -> void:
	add_child(rain)
	add_child(chime)
	rain.volume_db = -23
	chime.volume_db = -10

func show_detail(subject: String) -> void:
	detail = subject
	elapsed = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	lifetime += delta
	elapsed += delta
	if not detail.is_empty():
		queue_redraw()

func _draw() -> void:
	match detail:
		"rain", "umbrella":
			draw_rain()
			if detail == "umbrella":
				draw_umbrella(Vector2(559, 305))
		"lantern":
			draw_lantern(Vector2(543, 251), 1.0)
		"bridge_footsteps":
			draw_bridge_footsteps()
		"trail", "lights", "golden_road":
			draw_trail()
		"branch", "bloom":
			draw_tree(detail == "bloom")
			if detail == "bloom":
				draw_petals(33)
		"flower", "petals", "petal":
			if detail == "flower":
				draw_sprig(Vector2(557, 296), 1.0)
			elif detail == "petal":
				draw_petal(Vector2(535, 316), 17.0, 0.3, 0.88)
			draw_petals(13)
		"relics", "embers":
			if detail == "relics":
				draw_relics()
			draw_embers()

func draw_rain() -> void:
	for i in range(78):
		var point := Vector2(fposmod(i * 89.3 - lifetime * 65, size.x), fposmod(i * 43.1 + lifetime * 310, size.y))
		draw_line(point, point + Vector2(-7, 19), Color(0.80, 0.85, 1.0, 0.24), 1.0, true)

func draw_umbrella(center: Vector2) -> void:
	var shade := Color("#b28a6a")
	var outline := Color("#5f4d48")
	draw_colored_polygon(PackedVector2Array([center + Vector2(-54, 2), center + Vector2(-27, -19), center + Vector2(5, -28), center + Vector2(35, -18), center + Vector2(53, 2)]), shade)
	draw_line(center + Vector2(5, -28), center + Vector2(5, 48), outline, 2.5, true)
	for x in [-33, -12, 25, 44]:
		draw_line(center + Vector2(5, -26), center + Vector2(x, 0), outline.lightened(0.18), 1.0, true)

func draw_lantern(center: Vector2, scale_factor: float) -> void:
	var alpha := 0.73 + 0.14 * sin(lifetime * 3.0)
	for radius in [70.0, 50.0, 32.0]:
		draw_circle(center, radius * scale_factor, Color(GOLD, 0.055 * alpha), true, -1.0, true)
	var body := Rect2(center - Vector2(19, 25) * scale_factor, Vector2(38, 48) * scale_factor)
	draw_rect(body, Color("#a25138"))
	draw_rect(body.grow(-3.0 * scale_factor), Color(GOLD, alpha))
	for x in [-13.0, -6.0, 6.0, 13.0]:
		draw_line(center + Vector2(x, -22) * scale_factor, center + Vector2(x, 20) * scale_factor, Color("#a06043"), 1.0, true)
	draw_line(center + Vector2(0, 23) * scale_factor, center + Vector2(0, 36) * scale_factor, Color("#cb9c6c"), 2.0, true)

func draw_bridge_footsteps() -> void:
	var forefoot := PackedVector2Array(FOOTSTEP_FOREFOOT)
	var heel := PackedVector2Array(FOOTSTEP_HEEL)
	var last := BRIDGE_FOOTSTEPS.size() - 1
	for index in range(BRIDGE_FOOTSTEPS.size()):
		var progress := float(index) / last
		var alpha := smoothstep(progress * 0.9, progress * 0.9 + 0.28, elapsed)
		alpha *= 0.78 + 0.14 * sin(lifetime * 2.6 - index * 0.45)
		var before: Vector2 = BRIDGE_FOOTSTEPS[maxi(index - 1, 0)]
		var after: Vector2 = BRIDGE_FOOTSTEPS[mini(index + 1, last)]
		var angle := (after - before).angle() + PI * 0.5
		var size_factor := lerpf(1.0, 0.52, progress)
		var side := 1.0 if index % 2 == 0 else -1.0
		var transform := Transform2D(angle, Vector2(side, 1.0) * size_factor, 0.0, BRIDGE_FOOTSTEPS[index])
		# Foreshorten the sole and its glow against the plane of the stone.
		transform.x.y *= 0.62
		transform.y.y *= 0.62
		draw_set_transform_matrix(transform)
		draw_circle(Vector2.ZERO, 16.0, Color(GOLD, alpha * 0.10), true, -1.0, true)
		draw_circle(Vector2.ZERO, 11.0, Color(GOLD, alpha * 0.14), true, -1.0, true)
		draw_colored_polygon(forefoot, Color("#ffda9a", alpha))
		draw_colored_polygon(heel, Color("#ffda9a", alpha))
		draw_line(Vector2(-2, -8), Vector2(2, -7), Color("#fff3ce", alpha * 0.73), 1.4, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func draw_trail() -> void:
	var road := detail == "golden_road"
	var lit_street := detail == "lights"
	for i in range(18):
		var progress := i / 17.0
		var point := Vector2(250 + progress * 645.0, 388 - sin(progress * PI * 0.85) * 122.0)
		if road:
			point = Vector2(468 + progress * 237.0, 402 - progress * 279.0 + sin(progress * TAU) * 26.0)
		var reveal := smoothstep(progress * 0.85, progress * 0.85 + 0.3, elapsed)
		var alpha := reveal * (0.64 + 0.31 * sin(lifetime * 3.1 - i * 0.6))
		draw_circle(point, 12.0, Color(GOLD, alpha * 0.18), true, -1.0, true)
		draw_circle(point, 3.0, Color(GOLD, alpha), true, -1.0, true)
		if lit_street and i % 4 == 0 and reveal > 0.88:
			draw_lantern(point + Vector2(0, -65 - i * 2), 0.47)

func draw_tree(is_blooming: bool) -> void:
	# The intact courtyard plate supplies its own trunk and branches.
	if not is_blooming:
		return
	var buds := [
		Vector2(430, 198), Vector2(391, 175), Vector2(470, 165), Vector2(479, 130),
		Vector2(509, 219), Vector2(550, 147), Vector2(586, 138), Vector2(609, 177),
		Vector2(628, 203), Vector2(664, 164), Vector2(694, 151), Vector2(561, 200),
	]
	for i in range(buds.size()):
		var growth := smoothstep(i * 0.06, i * 0.06 + 0.65, elapsed)
		draw_blossom(buds[i], (10.0 + i % 4 * 2.0) * growth, growth)

func draw_sprig(center: Vector2, scale_factor: float) -> void:
	var base := center + Vector2(-50, 34) * scale_factor
	var tip := center + Vector2(55, -48) * scale_factor
	draw_line(base, tip, BRANCH, 3.0 * scale_factor, true)
	for i in range(5):
		var joint := base.lerp(tip, 0.23 + i * 0.17)
		var blossom := joint + Vector2(13 * (1 if i % 2 else -1), -18) * scale_factor
		draw_line(joint, blossom, BRANCH, 1.5 * scale_factor, true)
		draw_blossom(blossom, 9.0 * scale_factor, 1.0)

func draw_blossom(point: Vector2, radius: float, alpha: float) -> void:
	for i in range(5):
		var offset := Vector2.from_angle(TAU * i / 5.0) * radius * 0.62
		draw_circle(point + offset, radius * 0.60, Color(PETAL, alpha * 0.85), true, -1.0, true)
	draw_circle(point, radius * 0.30, Color(GOLD, alpha), true, -1.0, true)

func draw_petals(count: int) -> void:
	for i in range(count):
		var x := fposmod(i * 91.4 + lifetime * 18 + sin(lifetime * 1.9 + i) * 28, size.x)
		var y := fposmod(i * 74.7 + lifetime * (24 + i % 5), size.y)
		draw_petal(Vector2(x, y), 3.0 + i % 4, lifetime * 0.7 + i, 0.63)

func draw_petal(point: Vector2, radius: float, angle: float, alpha: float) -> void:
	var rim := PackedVector2Array()
	for index in range(14):
		var theta := TAU * index / 14.0
		var offset := Vector2(cos(theta) * radius, sin(theta) * radius * 0.54)
		rim.append(point + offset.rotated(angle))
	draw_colored_polygon(rim, Color(PETAL, alpha))

func draw_relics() -> void:
	var bob := sin(lifetime * 2.2) * 7.0
	var letter := Rect2(Vector2(370, 233 + bob), Vector2(62, 38))
	draw_rect(letter, Color("#e4c99c"))
	draw_polyline(PackedVector2Array([letter.position, letter.get_center(), Vector2(letter.end.x, letter.position.y)]), Color("#a17b58"), 1.0, true)
	draw_lantern(Vector2(522, 244 - bob), 0.82)
	draw_petal(Vector2(654, 243 + bob), 20.0, 0.58, 0.94)

func draw_embers() -> void:
	var reveal := smoothstep(0.0, 1.3, elapsed)
	for i in range(36):
		var point := Vector2(385 + fposmod(i * 37.9, 340.0), 356 - fposmod(i * 25.3 + lifetime * 37, 234.0))
		var scale_factor := 0.44 + 0.4 * sin(lifetime * 2.4 + i)
		draw_circle(point, 2.5 + i % 3, Color(GOLD, reveal * scale_factor), true, -1.0, true)

func set_rain(active: bool) -> void:
	if not active:
		rain.stop()
		return
	if rain.stream == null:
		var samples := PackedByteArray()
		samples.resize(RATE * 4)
		var rng := RandomNumberGenerator.new()
		rng.seed = 273
		var wash := 0.0
		for i in range(RATE * 2):
			var noise := rng.randf_range(-1.0, 1.0)
			wash = lerpf(wash, noise, 0.19)
			samples.encode_s16(i * 2, int((wash * 0.50 + noise * 0.08) * 14000.0))
		var stream := make_stream(samples)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = RATE * 2
		rain.stream = stream
	if not rain.playing:
		rain.play()

func play_chime() -> void:
	if chime.stream == null:
		var samples := PackedByteArray()
		samples.resize(RATE * 4)
		for i in range(RATE * 2):
			var time := float(i) / RATE
			var wave := sin(TAU * 989.0 * time) * 0.62 + sin(TAU * 1481.0 * time) * 0.23 + sin(TAU * 1979.0 * time) * 0.12
			var envelope := minf(time * 95.0, 1.0) * exp(-3.8 * time)
			samples.encode_s16(i * 2, int(wave * envelope * 22000.0))
		chime.stream = make_stream(samples)
	chime.play()

func make_stream(samples: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = samples
	return stream
