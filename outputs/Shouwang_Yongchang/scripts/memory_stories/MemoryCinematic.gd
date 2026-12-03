extends Control

signal finished
signal exited

const ART := "res://art/memory_stories/frames/"
const INK := Color("#362930")
const GOLD := Color("#c6a46e")
const IVORY := Color("#fdecda")
const WINE := Color("#703d47")

var rows: Array = []
var cursor := 0
var farthest := 0
var backdrop := TextureRect.new()
var art_tween: Tween
var speaker: Label
var subtitle: Label
var auto_button: Button
var recap := PanelContainer.new()
var recap_text := RichTextLabel.new()
var automatic := false
var remaining := 0.0
var face := SystemFont.new()

func _ready() -> void:
	clip_contents = true
	face.font_names = PackedStringArray(["KaiTi", "STKaiti", "Noto Serif CJK SC", "SimSun"])
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	var trim := Control.new()
	trim.mouse_filter = MOUSE_FILTER_IGNORE
	trim.draw.connect(draw_frame.bind(trim))
	add_child(trim)
	speaker = label(Vector2(121, 423), Vector2(163, 33), 24, IVORY)
	subtitle = label(Vector2(122, 482), Vector2(805, 82), 26, INK)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	make_button("↶  回顾", Vector2(922, 111), toggle_recap)
	auto_button = make_button("▸  自动", Vector2(922, 162), toggle_auto)
	make_button("»  跳过", Vector2(922, 213), skip_scene)
	make_button("〈", Vector2(27, 34), func(): exited.emit(), 51)
	make_button("⌄", Vector2(942, 521), advance, 43, true)
	build_recap()
	hide()

func start(lines: Array) -> void:
	rows = lines
	cursor = 0
	farthest = 0
	automatic = false
	auto_button.text = "▸  自动"
	recap.hide()
	show()
	show_line()

func show_line() -> void:
	var row: Array = rows[cursor]
	speaker.text = String(row[0]).get_slice("（", 0)
	subtitle.text = row[1]
	var path := ART + String(row[2]) + ".jpg"
	backdrop.texture = load(path) if ResourceLoader.exists(path) else preload("res://art/minigames/bg_study.jpg")
	if art_tween:
		art_tween.kill()
	backdrop.modulate = Color(0.83, 0.80, 0.81)
	art_tween = create_tween()
	art_tween.tween_property(backdrop, "modulate", Color.WHITE, 0.24)
	remaining = clampf(1.65 + subtitle.text.length() * 0.15, 2.5, 7.5)

func advance() -> void:
	if recap.visible:
		return
	if cursor + 1 == rows.size():
		finished.emit()
		return
	cursor += 1
	farthest = maxi(cursor, farthest)
	show_line()

func skip_scene() -> void:
	var scene: String = rows[cursor][3]
	for next in range(cursor + 1, rows.size()):
		if rows[next][3] != scene:
			cursor = next
			farthest = maxi(cursor, farthest)
			show_line()
			return
	finished.emit()

func toggle_auto() -> void:
	automatic = not automatic
	auto_button.text = "Ⅱ  暂停" if automatic else "▸  自动"

func toggle_recap() -> void:
	if recap.visible:
		recap.hide()
		return
	recap_text.clear()
	for i in range(farthest + 1):
		recap_text.push_color(Color("#eed1a5"))
		recap_text.add_text(rows[i][0] + "　")
		recap_text.pop()
		recap_text.add_text(rows[i][1] + "\n\n")
	recap.show()
	recap_text.scroll_to_line(0)

func _process(delta: float) -> void:
	if visible and automatic and not recap.visible:
		remaining -= delta
		if remaining <= 0.0:
			advance()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not recap.visible:
		accept_event()
		advance()

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ENTER, KEY_SPACE, KEY_RIGHT:
			advance()
		KEY_LEFT:
			if cursor > 0 and not recap.visible:
				cursor -= 1
				show_line()
		KEY_ESCAPE:
			if recap.visible:
				recap.hide()
			else:
				exited.emit()
		_:
			return
	get_viewport().set_input_as_handled()

func label(at: Vector2, extent: Vector2, points: int, ink: Color) -> Label:
	var item := Label.new()
	item.position = at
	item.size = extent
	item.mouse_filter = MOUSE_FILTER_IGNORE
	item.add_theme_font_override("font", face)
	item.add_theme_font_size_override("font_size", points)
	item.add_theme_color_override("font_color", ink)
	add_child(item)
	return item

func make_button(caption: String, at: Vector2, action: Callable, width := 122.0, arrow := false) -> Button:
	var item := Button.new()
	item.text = caption
	item.position = at
	item.size = Vector2(width, 33)
	item.add_theme_font_override("font", face)
	item.add_theme_font_size_override("font_size", 20)
	item.add_theme_color_override("font_color", WINE if arrow else IVORY)
	item.add_theme_color_override("font_hover_color", WINE if arrow else Color.WHITE)
	item.add_theme_stylebox_override("normal", tile(Color.TRANSPARENT if arrow else Color("#4b3038e0"), Color.TRANSPARENT if arrow else GOLD))
	item.add_theme_stylebox_override("hover", tile(Color("#fff5de80") if arrow else WINE, GOLD))
	item.add_theme_stylebox_override("pressed", tile(Color("#f7dbb680") if arrow else Color("#5b333d"), GOLD))
	item.add_theme_stylebox_override("focus", tile(Color.TRANSPARENT, Color("#ffde9e")))
	item.pressed.connect(action)
	add_child(item)
	return item

func tile(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	return box

func build_recap() -> void:
	recap.position = Vector2(185, 61)
	recap.size = Vector2(702, 347)
	recap.add_theme_stylebox_override("panel", tile(Color("#251c27f5"), GOLD))
	add_child(recap)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	recap.add_child(margin)
	margin.add_child(column)
	recap_text.size_flags_vertical = SIZE_EXPAND_FILL
	recap_text.add_theme_font_override("normal_font", face)
	recap_text.add_theme_font_size_override("normal_font_size", 20)
	recap_text.add_theme_color_override("default_color", IVORY)
	column.add_child(recap_text)
	var close := Button.new()
	close.text = "返回剧情"
	close.add_theme_font_override("font", face)
	close.pressed.connect(toggle_recap)
	column.add_child(close)

func draw_frame(canvas: Control) -> void:
	var paper := PackedVector2Array([Vector2(68, 451), Vector2(1009, 451), Vector2(1024, 465), Vector2(1024, 563), Vector2(1010, 579), Vector2(68, 579), Vector2(54, 563), Vector2(54, 466)])
	canvas.draw_colored_polygon(paper, Color("#f6e4e1f2"))
	var closed := paper.duplicate()
	closed.append(closed[0])
	canvas.draw_polyline(closed, GOLD, 3, true)
	canvas.draw_rect(Rect2(64, 458, 949, 115), Color("#c7a37e95"), false, 1)
	var plaque := PackedVector2Array([Vector2(86, 434), Vector2(100, 414), Vector2(280, 414), Vector2(299, 434), Vector2(280, 453), Vector2(100, 453)])
	canvas.draw_colored_polygon(plaque, WINE)
	plaque.append(plaque[0])
	canvas.draw_polyline(plaque, GOLD, 2, true)
	floret(canvas, Vector2(82, 445), 17, 0.5)
	floret(canvas, Vector2(66, 570), 13, 0.8)
	floret(canvas, Vector2(1010, 454), 14, -0.35)
	floret(canvas, Vector2(1015, 571), 9, 0.15)

func floret(canvas: Control, center: Vector2, radius: float, angle: float) -> void:
	var stem := PackedVector2Array()
	for i in range(6):
		var tip := Vector2.from_angle(angle + TAU * i / 6.0)
		var curve := center + tip * radius * 0.65
		var shade := Color("#c3929b") if i % 2 == 0 else Color("#eccacb")
		canvas.draw_circle(curve, radius * 0.55, shade, true, -1, true)
		stem = PackedVector2Array([center, curve, center + tip * radius * 1.32])
		canvas.draw_polyline(stem, Color("#ac785c99"), 1, true)
	canvas.draw_circle(center, radius * 0.27, Color("#a06667"), true, -1, true)
	canvas.draw_circle(center - Vector2(1, 1), radius * 0.16, GOLD, true, -1, true)
