extends Control

signal finished
signal exited

const ART := "res://art/memory_stories/frames/"
const HD_ART := "res://art/memory_stories/frames_hd/"
const DialogueFrame := preload("res://scripts/DialogueFrame.gd")
const GOLD := Color("#c6a46e")
const IVORY := Color("#fdecda")
const WINE := Color("#703d47")

var rows: Array = []
var cursor := 0
var farthest := 0
var backdrop := TextureRect.new()
var outgoing := TextureRect.new()
var art_tween: Tween
var shot_path := ""
var speaker: Label
var subtitle: Label
var auto_button: Button
var auto_fill := ProgressBar.new()
var recap := PanelContainer.new()
var recap_text := RichTextLabel.new()
var automatic := false
var running := false
var remaining := 0.0
var reading_time := 0.0
var face := SystemFont.new()

func _ready() -> void:
	clip_contents = true
	face.font_names = PackedStringArray(["KaiTi", "STKaiti", "Noto Serif CJK SC", "SimSun"])
	for picture in [backdrop, outgoing]:
		add_child(picture)
		picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.mouse_filter = MOUSE_FILTER_IGNORE
	outgoing.hide()
	var panel := DialogueFrame.new()
	panel.mount(self)
	speaker = label(22, DialogueFrame.IVORY)
	panel.fit(speaker, DialogueFrame.NAME)
	panel.style_name(speaker)
	subtitle = label(24, DialogueFrame.INK)
	panel.fit(subtitle, DialogueFrame.TEXT)
	subtitle.add_theme_constant_override("line_spacing", 6)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	make_button("↶  回顾", Vector2(922, 111), toggle_recap)
	auto_button = make_button("▸  自动", Vector2(922, 162), toggle_auto)
	auto_button.name = "AutoDialogue"
	auto_button.tooltip_text = "自动播放对白，再点一次暂停"
	auto_button.add_child(auto_fill)
	auto_fill.position = Vector2(8, 29)
	auto_fill.size = Vector2(106, 2)
	auto_fill.max_value = 1.0
	auto_fill.step = 0.0
	auto_fill.show_percentage = false
	auto_fill.mouse_filter = MOUSE_FILTER_IGNORE
	auto_fill.add_theme_stylebox_override("background", tile(Color("#3c242c"), Color.TRANSPARENT))
	auto_fill.add_theme_stylebox_override("fill", tile(Color("#f9ca88"), Color.TRANSPARENT))
	auto_fill.hide()
	var skip := make_button("»  跳过", Vector2(922, 213), skip_scene)
	skip.name = "SkipDialogue"
	skip.tooltip_text = "跳过这段对白，进入下一段剧情或互动"
	make_button("〈", Vector2(27, 34), func(): exited.emit(), 51)
	panel.add_next(advance)
	build_recap()
	hide()

func start(lines: Array) -> void:
	rows = lines
	cursor = 0
	farthest = 0
	running = true
	shot_path = ""
	recap.hide()
	show()
	update_auto()
	show_line()

func show_line() -> void:
	var row: Array = rows[cursor]
	speaker.text = String(row[0]).get_slice("（", 0)
	subtitle.text = row[1]
	var shot := String(row[2])
	var path := shot
	if not shot.begins_with("res://"):
		path = HD_ART + shot + ".png"
		if not ResourceLoader.exists(path):
			path = ART + shot + ".jpg"
	if path != shot_path:
		change_shot(path)
	reading_time = clampf(1.15 + subtitle.text.length() * 0.073, 1.7, 5.3)
	remaining = reading_time
	auto_fill.value = 0

func change_shot(path: String) -> void:
	if art_tween:
		art_tween.kill()
	outgoing.hide()
	if not shot_path.is_empty():
		outgoing.texture = backdrop.texture
		outgoing.modulate.a = 1.0
		outgoing.show()
		art_tween = create_tween()
		art_tween.tween_property(outgoing, "modulate:a", 0.0, 0.22)
		art_tween.tween_callback(outgoing.hide)
	shot_path = path
	backdrop.texture = load(path) if ResourceLoader.exists(path) else preload("res://art/memory_stories/study_hd.png")

func advance() -> void:
	if not running or recap.visible:
		return
	if cursor + 1 == rows.size():
		complete_batch()
		return
	cursor += 1
	farthest = maxi(cursor, farthest)
	show_line()

func skip_scene() -> void:
	if running:
		complete_batch()

func complete_batch() -> void:
	running = false
	# Clear the view before the signal can synchronously open the next beat.
	hide()
	finished.emit()

func toggle_auto() -> void:
	automatic = not automatic
	if automatic:
		reading_time = clampf(remaining, 0.65, 1.15)
		remaining = reading_time
	update_auto()

func reset_auto() -> void:
	automatic = false
	update_auto()

func update_auto() -> void:
	auto_button.text = "Ⅱ  暂停" if automatic else "▸  自动"
	auto_fill.visible = automatic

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
	if visible and running and automatic and not recap.visible:
		remaining -= delta
		auto_fill.value = 1.0 - remaining / reading_time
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

func label(points: int, ink: Color) -> Label:
	var item := Label.new()
	item.mouse_filter = MOUSE_FILTER_IGNORE
	item.add_theme_font_override("font", face)
	item.add_theme_font_size_override("font_size", points)
	item.add_theme_color_override("font_color", ink)
	return item

func make_button(caption: String, at: Vector2, action: Callable, width := 122.0) -> Button:
	var item := Button.new()
	item.text = caption
	item.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	item.position = at
	item.size = Vector2(width, 33)
	item.add_theme_font_override("font", face)
	item.add_theme_font_size_override("font_size", 20)
	item.add_theme_color_override("font_color", IVORY)
	item.add_theme_color_override("font_hover_color", Color.WHITE)
	item.add_theme_stylebox_override("normal", tile(Color("#4b3038e0"), GOLD))
	item.add_theme_stylebox_override("hover", tile(WINE, GOLD))
	item.add_theme_stylebox_override("pressed", tile(Color("#5b333d"), GOLD))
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
