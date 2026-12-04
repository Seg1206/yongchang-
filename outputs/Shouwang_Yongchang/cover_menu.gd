extends Control

signal chosen(action: String)

const ButtonSkin := preload("res://scripts/OpeningMenuButton.gd")
const Gate := preload("res://scripts/OpeningGate.gd")
const Petals := preload("res://scripts/OpeningPetals.gd")
const LANDSCAPE := preload("res://art/opening/moon_river.png")
const TITLE := preload("res://art/opening/old_dreams_title.png")
const ART_SHADER := preload("res://scripts/opening_water.gdshader")
const OPTIONS := ["SFX", "Volume", "FPS", "Screen"]
const FRAME_RATES := [30, 60, 120]
const SETTINGS_FILE := "user://opening_settings.cfg"
const SAVE_FILE := "user://fairy_book.cfg"

var menu := VBoxContainer.new()
var settings := VBoxContainer.new()
var chapters := VBoxContainer.new()
var heading := TextureRect.new()
var material_art := ShaderMaterial.new()
var serif := SystemFont.new()
var values := [50, 50, 1, 1]
var tracks: Array[HSlider] = []
var labels: Array[Label] = []
var available_resume: Button
var start_button: Button
var busy := false
var softness := 0.0
var config := ConfigFile.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	serif.font_names = PackedStringArray(["KaiTi", "STKaiti", "SimSun", "Microsoft YaHei"])
	var illustration := TextureRect.new()
	illustration.texture = LANDSCAPE
	illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	illustration.mouse_filter = MOUSE_FILTER_IGNORE
	material_art.shader = ART_SHADER
	illustration.material = material_art
	place(illustration, Rect2(0, 0, 1, 1))
	place(Petals.new(), Rect2(0, 0, 1, 1))
	heading.texture = TITLE
	heading.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	heading.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.mouse_filter = MOUSE_FILTER_IGNORE
	place(heading, Rect2(0.496, 0.095, 0.452, 0.277))
	build_menu()
	build_chapters()
	build_settings()
	visibility_changed.connect(refresh_focus)
	refresh_focus()
	heading.modulate.a = 0.0
	var reveal := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	reveal.tween_property(heading, "modulate:a", 1.0, 0.92).set_delay(0.10)
	for item in menu.get_children():
		item.modulate.a = 0.0
		reveal.tween_property(item, "modulate:a", 1.0, 0.47).set_delay(0.46 + 0.075 * item.get_index())

func place(control: Control, area: Rect2) -> void:
	add_child(control)
	control.anchor_left = area.position.x
	control.anchor_top = area.position.y
	control.anchor_right = area.end.x
	control.anchor_bottom = area.end.y

func text_label(parent: Control, caption: String, points: int, ink := Color("#f5d3b1")) -> Label:
	var item := Label.new()
	item.text = caption
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.add_theme_font_override("font", serif)
	item.add_theme_font_size_override("font_size", points)
	item.add_theme_color_override("font_color", ink)
	parent.add_child(item)
	return item

func button(parent: Control, caption: String, action: Callable, points := 22) -> Button:
	var item := ButtonSkin.new()
	item.text = caption
	item.add_theme_font_override("font", serif)
	item.add_theme_font_size_override("font_size", points)
	item.pressed.connect(action)
	parent.add_child(item)
	return item

func build_menu() -> void:
	place(menu, Rect2(0.632, 0.389, 0.181, 0.389))
	menu.add_theme_constant_override("separation", 10)
	start_button = button(menu, "开 始 游 戏", select.bind("开始游戏"))
	available_resume = button(menu, "继 续 故 事", select.bind("继续故事"))
	button(menu, "章 节 选 择", select.bind("章节选择"))
	button(menu, "设 置", select.bind("设置"))
	button(menu, "离 开", select.bind("离开"))

func build_chapters() -> void:
	place(chapters, Rect2(0.622, 0.417, 0.203, 0.32))
	chapters.add_theme_constant_override("separation", 12)
	var entry := button(chapters, "第一章 · 往昔", begin.bind("开始游戏"), 23)
	entry.tooltip_text = "重看开篇回忆"
	text_label(chapters, "有些温柔，便已刻进了往昔。", 16, Color("#dab6a0"))
	button(chapters, "返回主菜单", back_to_menu.bind(chapters), 17)
	chapters.hide()

func build_settings() -> void:
	place(settings, Rect2(0.582, 0.377, 0.28, 0.441))
	settings.add_theme_constant_override("separation", 9)
	button(settings, "返回主菜单", back_to_menu.bind(settings), 17)
	config.load(SETTINGS_FILE)
	for i in OPTIONS.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		settings.add_child(row)
		text_label(row, OPTIONS[i], 15).custom_minimum_size.x = 54
		add_step(row, "‹", i, -1)
		var slider := HSlider.new()
		slider.name = "Track"
		slider.max_value = 100 if i < 2 else (2 if i == 2 else 1)
		slider.step = 5 if i < 2 else 1
		slider.value = clampi(int(config.get_value("display", str(i), values[i])), 0, int(slider.max_value))
		slider.size_flags_horizontal = SIZE_EXPAND_FILL
		slider.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(slider)
		tracks.append(slider)
		labels.append(text_label(row, "", 14))
		labels[i].custom_minimum_size.x = 57
		add_step(row, "›", i, 1)
		apply_value(slider.value, i)
		slider.value_changed.connect(apply_value.bind(i))
	button(settings, "确认并开始", begin.bind("开始游戏"), 17)
	settings.hide()

func add_step(row: HBoxContainer, caption: String, index: int, direction: int) -> void:
	var step := Button.new()
	step.text = caption
	step.flat = true
	step.pressed.connect(func(): tracks[index].value += direction * tracks[index].step)
	row.add_child(step)

func apply_value(value: float, index: int) -> void:
	var v := int(value)
	values[index] = v
	match index:
		0, 1:
			var bus := 0
			if index == 0:
				bus = AudioServer.get_bus_index("SFX")
				if bus == -1:
					AudioServer.add_bus()
					bus = AudioServer.bus_count - 1
					AudioServer.set_bus_name(bus, "SFX")
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.0001, v / 100.0)))
			labels[index].text = str(v)
		2:
			Engine.max_fps = FRAME_RATES[v]
			labels[index].text = "%d FPS" % FRAME_RATES[v]
		3:
			labels[index].text = ["Window", "Full"][v]
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED)
	config.set_value("display", str(index), v)

func refresh_focus() -> void:
	if is_visible_in_tree() and menu.visible and not busy:
		available_resume.disabled = not FileAccess.file_exists(SAVE_FILE)
		start_button.grab_focus()

func back_to_menu(old: Control) -> void:
	if old == settings:
		config.save(SETTINGS_FILE)
	swap(old, menu)

func set_softness(value: float) -> void:
	softness = value
	material_art.set_shader_parameter("softness", value)

func swap(old: Control, next: Control) -> void:
	if busy:
		return
	busy = true
	var closing := create_tween().set_parallel()
	closing.tween_property(old, "modulate:a", 0.0, 0.22)
	closing.tween_method(set_softness, softness, 0.0 if next == menu else 0.85, 0.36)
	await closing.finished
	old.hide()
	next.modulate.a = 0.0
	next.show()
	await create_tween().tween_property(next, "modulate:a", 1.0, 0.34).finished
	busy = false
	(next.get_child(0) as Control).grab_focus()

func select(action: String) -> void:
	if busy:
		return
	match action:
		"设置":
			swap(menu, settings)
		"章节选择":
			swap(menu, chapters)
		"离开":
			chosen.emit(action)
		_:
			begin(action)

func begin(action: String) -> void:
	if busy:
		return
	busy = true
	config.save(SETTINGS_FILE)
	var old: Control = settings if settings.visible else (chapters if chapters.visible else menu)
	var soften := create_tween().set_parallel()
	soften.tween_property(old, "modulate:a", 0.0, 0.54)
	soften.tween_property(heading, "modulate:a", 0.0, 0.68)
	soften.tween_method(set_softness, softness, 1.0, 0.72)
	var gate := Gate.new()
	gate.caption = "续卷" if action == "继续故事" else "往昔"
	get_parent().add_child(gate)
	await gate.sweep(func(): chosen.emit(action))
	old.modulate.a = 1.0
	settings.hide()
	chapters.hide()
	menu.show()
	heading.modulate.a = 1.0
	set_softness(0.0)
	busy = false
	refresh_focus()

func _unhandled_key_input(event: InputEvent) -> void:
	if busy or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE and not menu.visible:
		back_to_menu(settings if settings.visible else chapters)
		get_viewport().set_input_as_handled()
