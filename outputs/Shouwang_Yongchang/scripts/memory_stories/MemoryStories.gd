extends Control

signal exit_requested

const Dialogue := preload("res://scripts/memory_stories/MemoryDialogue.gd")
const Progress := preload("res://scripts/memory_stories/MemoryProgress.gd")
const Cinematic := preload("res://scripts/memory_stories/MemoryCinematic.gd")
const Atmosphere := preload("res://scripts/memory_stories/MemoryAtmosphere.gd")
const ART := "res://art/"
const STUDY := ART + "minigames/bg_study.jpg"
const STREET := ART + "minigames/bg_fort.jpg"
const BRIDGE_APPROVED_ART := ART + "memory_stories/bridge_approved.png"
# Coordinates on the approved bridge painting at 1080 × 608.
const BRIDGE_PRINT_HOTSPOTS := [
	Rect2(181, 507, 39, 24), Rect2(221, 505, 37, 24),
	Rect2(285, 500, 29, 21), Rect2(315, 497, 28, 21),
	Rect2(344, 492, 29, 20), Rect2(403, 490, 28, 20),
	Rect2(475, 483, 27, 19), Rect2(531, 480, 27, 19),
]
const BRIDGE_RETURN_HOTSPOT := Rect2(872, 19, 153, 42)
const LANTERN_ENTRY_ART := ART + "memory_stories/lantern_entry.jpg"
const LANTERN_ENTRY_HOTSPOT := Rect2(283, 463, 49, 30)
const PEACH_ENTRY_HOTSPOT := Rect2(289, 237, 99, 131)
const PEACH_COURTYARD_ART := ART + "memory_stories/peach_courtyard_branch.png"
const PEACH_BRANCH_HOTSPOT := Rect2(264, 473, 66, 26)
const PEACH_WINDOW_AND_ROOT_ART := ART + "memory_stories/peach_window_and_root.png"
const PEACH_ROOT_ART := ART + "memory_stories/peach_root_branch.png"
const PEACH_BOOK_ART := ART + "memory_stories/peach_stone_table_book.png"
const PEACH_WINDOW_HOTSPOT := Rect2(888, 294, 48, 27)
const PEACH_ROOT_HOTSPOT := Rect2(250, 429, 58, 33)
const PEACH_BOOK_HOTSPOT := Rect2(528, 326, 47, 25)
const LANTERN_IGNITION_ART := ART + "memory_stories/lantern_ignition.png"
const LANTERN_LIT_ART := ART + "memory_stories/lantern_lit.png"
const FIRE_STARTER_HOTSPOT := Rect2(468, 507, 20, 17)
const LANTERN_HUNT_ART := ART + "memory_stories/lantern_materials.jpg"
const LANTERN_MATERIALS := ["灯纸", "灯芯", "火折子"]
# Rectangles use viewport coordinates on the fixed 1080 × 608 hunt painting.
const LANTERN_HOTSPOTS := [
	Rect2(235, 294, 25, 23),
	Rect2(970, 482, 42, 25),
	Rect2(371, 545, 69, 33),
]
const SCENES := {
	"study": STUDY, "street": STREET,
	"eaves": ART + "memory_stories/rain_eaves.jpg", "bridge": ART + "memory_stories/stone_bridge.jpg",
	"courtyard": ART + "memory_stories/peach_courtyard.jpg", "book": ART + "memory_stories/pressed_petal.jpg",
	"flower_room": ART + "scene0.png", "study_spring": ART + "scene2.png", "gate": ART + "scene1.png",
}
const FALLBACK_SCENES := {"eaves": STREET, "bridge": STREET, "courtyard": ART + "scene1.png", "book": ART + "scene2.png"}
const STORIES := {
	"lantern": {
		"title": "灯下归人", "place": "微缩永昌街道", "object": "檐下旧灯笼",
		"arrival": "屋檐下倒着一盏旧灯笼。灯纸破了，灯芯也早已熄灭。请找到它。",
	},
	"peach": {
		"title": "最后一枝桃花", "place": "微缩庭院", "object": "庭中枯竹",
		"arrival": "庭中桃树已经枯去，枝上只剩几瓣干花。窗下似乎还有旧物。枯竹旁落着几片干花。",
	},
}
const FRAMING := {
	"wide": Vector3(1.0, 0.0, 0.0),
	"left": Vector3(1.13, 58.0, 10.0),
	"right": Vector3(1.16, -66.0, 12.0),
	"detail": Vector3(1.25, -110.0, -34.0),
	"close": Vector3(1.21, 88.0, 21.0),
}

var progress := Progress.new()
var story_id := ""
var collected: Array[int] = []
var background := TextureRect.new()
var previous_background := TextureRect.new()
var portrait := TextureRect.new()
var effects := Atmosphere.new()
var controls := Control.new()
var panel := Panel.new()
var chapter := Label.new()
var title := Label.new()
var copy := Label.new()
var folio := Label.new()
var font := SystemFont.new()
var art_cache: Dictionary = {}
var shot_tween: Tween
var batch: Array = []
var line_index := 0
var next_action: Callable
var echo := false
var cinematic := Cinematic.new()
var lantern_transition_timer := Timer.new()
var lantern_next_step := Callable()

func _ready() -> void:
	clip_contents = true
	font.font_names = PackedStringArray(["SimSun", "Noto Serif CJK SC", "Microsoft YaHei"])
	var stage := ColorRect.new()
	stage.color = Color("#141722")
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(background)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = MOUSE_FILTER_IGNORE
	background.size = Vector2(1080, 608)
	background.pivot_offset = background.size / 2.0
	add_child(previous_background)
	previous_background.expand_mode = background.expand_mode
	previous_background.stretch_mode = background.stretch_mode
	previous_background.mouse_filter = MOUSE_FILTER_IGNORE
	previous_background.size = background.size
	previous_background.hide()
	add_child(portrait)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(effects)
	effects.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	effects.mouse_filter = MOUSE_FILTER_IGNORE
	panel.position = Vector2(34, 444)
	panel.size = Vector2(1012, 140)
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", frame(Color("#171823ef")))
	add_child(panel)
	layout_label(chapter, Vector2(44, 25), Vector2(790, 31), 19, Color("#ffe4b1"))
	layout_label(title, Vector2(60, 463), Vector2(865, 34), 24, Color("#f6d395"))
	layout_label(copy, Vector2(60, 506), Vector2(790, 69), 22, Color("#fff2e2"))
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout_label(folio, Vector2(910, 467), Vector2(110, 20), 15, Color("#cab499"))
	folio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(controls)
	controls.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(cinematic)
	cinematic.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cinematic.finished.connect(finish_cinematic)
	cinematic.exited.connect(show_index)
	lantern_transition_timer.one_shot = true
	lantern_transition_timer.timeout.connect(finish_lantern_transition)
	add_child(lantern_transition_timer)
	show_index()

func layout_label(label: Label, at: Vector2, extent: Vector2, point_size: int, ink: Color) -> void:
	label.position = at
	label.size = extent
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", ink)
	label.add_theme_color_override("font_outline_color", Color("#151421"))
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)

func frame(tint: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = tint
	box.border_color = Color("#af8b5c")
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	box.shadow_color = Color(0.04, 0.03, 0.06, 0.5)
	box.shadow_size = 5
	return box

func button(caption: String, at: Vector2, action: Callable, width := 150.0) -> Button:
	var item := Button.new()
	item.text = caption
	item.position = at
	item.size = Vector2(width, 40)
	item.add_theme_font_override("font", font)
	item.add_theme_font_size_override("font_size", 17)
	item.add_theme_color_override("font_color", Color("#ffe4b2"))
	item.add_theme_color_override("font_disabled_color", Color("#c4b49b"))
	item.add_theme_stylebox_override("normal", frame(Color("#232331ed")))
	item.add_theme_stylebox_override("hover", frame(Color("#53404aeF")))
	item.add_theme_stylebox_override("pressed", frame(Color("#694e4a")))
	item.add_theme_stylebox_override("disabled", frame(Color("#22212fe4")))
	var focus := frame(Color.TRANSPARENT)
	focus.border_color = Color("#f2ce88")
	focus.set_border_width_all(2)
	item.add_theme_stylebox_override("focus", focus)
	item.pressed.connect(action)
	controls.add_child(item)
	return item

func clear_buttons() -> void:
	set_narration_visible(true)
	lantern_transition_timer.stop()
	lantern_next_step = Callable()
	previous_background.hide()
	for child in controls.get_children():
		controls.remove_child(child)
		child.queue_free()
	folio.text = ""
	layout_search_panel(false)

func layout_search_panel(hunting: bool) -> void:
	panel.position = Vector2(34, 63) if hunting else Vector2(34, 444)
	panel.size = Vector2(530, 112) if hunting else Vector2(1012, 140)
	title.position = Vector2(56, 77) if hunting else Vector2(60, 463)
	title.size.x = 395 if hunting else 865
	copy.position = Vector2(56, 109) if hunting else Vector2(60, 506)
	copy.size.x = 478 if hunting else 790
	folio.position = Vector2(424, 81) if hunting else Vector2(910, 467)

func show_index() -> void:
	cinematic.hide()
	clear_buttons()
	story_id = ""
	batch = []
	next_action = Callable()
	effects.set_rain(false)
	chapter.text = "守望 · 永昌"
	title.text = "卷中旧忆"
	var count := 0
	for id in Progress.FRAGMENTS:
		count += int(progress.owns(id))
	copy.text = "前往长街或庭院，寻回旧物中的往事。　记忆碎片 %d / 3" % count
	set_shot("study", "wide")
	button("永昌街道 · 灯下归人" + reward_marker("lantern"), Vector2(232, 281), start_story.bind("lantern"), 286)
	button("微缩庭院 · 最后一枝桃花" + reward_marker("peach"), Vector2(562, 281), start_story.bind("peach"), 286)
	if progress.all_collected():
		button("回到书房 · 三忆归卷", Vector2(422, 355), start_finale, 236)
	button("离开旧忆", Vector2(873, 523), leave)

func reward_marker(id: String) -> String:
	return "  ✓" if progress.owns(id) else ""

func leave() -> void:
	effects.set_rain(false)
	if exit_requested.get_connections().is_empty():
		get_tree().change_scene_to_file("res://BookWorld.tscn")
	else:
		exit_requested.emit()

func start_story(id: String) -> void:
	clear_buttons()
	story_id = id
	collected.clear()
	var story: Dictionary = STORIES[id]
	chapter.text = story.title
	title.text = story.place
	copy.text = story.arrival
	if id == "lantern":
		layout_search_panel(true)
		show_painted_background(LANTERN_ENTRY_ART)
		add_painted_hotspot(story.object, LANTERN_ENTRY_HOTSPOT, discover_old_lantern)
	else:
		layout_search_panel(true)
		show_painted_background(PEACH_COURTYARD_ART)
		add_painted_hotspot(story.object, PEACH_ENTRY_HOTSPOT, inspect_object)
	add_back_button()

func discover_old_lantern() -> void:
	clear_buttons()
	layout_search_panel(true)
	title.text = "找到了旧灯笼"
	copy.text = "灯纸破了，灯芯也早已熄灭。"
	add_back_button()
	lantern_next_step = inspect_object
	lantern_transition_timer.start(1.15)

func finish_lantern_transition() -> void:
	var next := lantern_next_step
	lantern_next_step = Callable()
	next.call()

func inspect_object() -> void:
	if story_id == "peach":
		play("前世 · 每逢春日", Dialogue.PEACH_PROLOGUE, func(): play("庭中枯枝", Dialogue.PEACH_INTRO, show_search))
	else:
		play("前世 · 雨夜的伞", Dialogue.LANTERN_PROLOGUE, show_search)

func show_search() -> void:
	if story_id == "lantern":
		show_lantern_search()
		return
	clear_buttons()
	layout_search_panel(true)
	var hints := ["花瓶里还留着一丝淡香。瓶底似乎压着什么。", "窗棂缝里似乎夹着一根桃花枝。", "枯树根旁露出一截褪色的桃花枝。", "石桌上的旧书似乎夹着一根桃花枝。"]
	var index := collected.size()
	title.text = "寻找桃花枝"
	match index:
		0:
			show_painted_background(PEACH_COURTYARD_ART)
			add_painted_hotspot("桃花枝", PEACH_BRANCH_HOTSPOT, collect.bind(index))
		1:
			show_painted_background(PEACH_WINDOW_AND_ROOT_ART)
			add_painted_hotspot("窗棂缝的桃花枝", PEACH_WINDOW_HOTSPOT, collect.bind(index))
		2:
			show_painted_background(PEACH_ROOT_ART)
			add_painted_hotspot("树根旁的桃花枝", PEACH_ROOT_HOTSPOT, collect.bind(index))
		3:
			show_painted_background(PEACH_BOOK_ART)
			add_painted_hotspot("旧书夹页的桃花枝", PEACH_BOOK_HOTSPOT, collect.bind(index))
	copy.text = hints[index]
	folio.text = "%d / %d" % [index, Dialogue.PEACH_YEARS.size()]
	add_back_button()

func show_lantern_search() -> void:
	clear_buttons()
	layout_search_panel(true)
	show_painted_background(LANTERN_HUNT_ART)
	chapter.text = "微缩永昌街道"
	title.text = "寻找修灯材料"
	var total := LANTERN_MATERIALS.size()
	folio.text = "%d / %d" % [collected.size(), total]
	var missing := PackedStringArray()
	for index in range(total):
		if index not in collected:
			missing.append(LANTERN_MATERIALS[index])
			add_painted_hotspot(LANTERN_MATERIALS[index], LANTERN_HOTSPOTS[index], collect.bind(index))
	var status := "还没找到：" + "、".join(missing)
	if missing.is_empty():
		status = "三样材料已集齐。"
		button("复原灯笼", Vector2(873, 523), repair_lantern)
	copy.text = status if collected.is_empty() else "找到了%s！\n%s" % [LANTERN_MATERIALS[collected.back()], status]
	add_back_button()

func show_painted_background(path: String, dissolve := false) -> void:
	if shot_tween:
		shot_tween.kill()
	if dissolve:
		previous_background.texture = background.texture
		previous_background.modulate = background.modulate
		previous_background.show()
		shot_tween = create_tween()
		shot_tween.tween_property(previous_background, "modulate:a", 0.0, 0.3)
		shot_tween.tween_callback(previous_background.hide)
	background.texture = texture(path, STREET)
	background.position = Vector2.ZERO
	background.scale = Vector2.ONE
	background.modulate = Color.WHITE
	portrait.hide()
	effects.show_detail("")

func add_painted_hotspot(label: String, area: Rect2, action: Callable) -> Button:
	var hotspot := Button.new()
	hotspot.name = label
	hotspot.position = area.position
	hotspot.size = area.size
	hotspot.flat = true
	hotspot.mouse_default_cursor_shape = CURSOR_ARROW
	for state in ["normal", "hover", "pressed", "disabled"]:
		hotspot.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	hotspot.add_theme_stylebox_override("focus", frame(Color.TRANSPARENT))
	hotspot.pressed.connect(action)
	controls.add_child(hotspot)
	return hotspot

func collect(index: int) -> void:
	if index in collected:
		return
	collected.append(index)
	if story_id == "lantern":
		show_search()
		return
	var headings := ["第一年 · 花房", "第二年 · 书房", "第三年 · 沈府门外", "旧书 · 最后一枝桃花"]
	var after := show_search if index < Dialogue.PEACH_YEARS.size() - 1 else play_ending
	play(headings[index], Dialogue.PEACH_YEARS[index], after, true)

func repair_lantern() -> void:
	clear_buttons()
	layout_search_panel(true)
	title.text = "灯笼已修复"
	copy.text = "灯纸覆好，灯芯也已装回。\n点击画中的火折子，点亮灯笼。"
	show_painted_background(LANTERN_IGNITION_ART, true)
	add_painted_hotspot("火折子", FIRE_STARTER_HOTSPOT, ignite_lantern)
	add_back_button()

func ignite_lantern() -> void:
	clear_buttons()
	layout_search_panel(true)
	title.text = "灯笼亮了"
	copy.text = "火苗攀上灯芯，照亮了雨中的石阶。"
	show_painted_background(LANTERN_LIT_ART, true)
	add_back_button()
	lantern_next_step = light_lantern
	lantern_transition_timer.start(1.1)

func light_lantern() -> void:
	effects.set_rain(true)
	play("旧灯复燃 · 雨夜影像", Dialogue.LANTERN_RAIN, show_bridge, true)

func set_narration_visible(show_narration: bool) -> void:
	for widget in [panel, chapter, title, copy, folio]:
		widget.visible = show_narration

func show_bridge() -> void:
	clear_buttons()
	show_painted_background(BRIDGE_APPROVED_ART)
	set_narration_visible(false)
	var follow := func(): play("桥边的灯", Dialogue.LANTERN_BRIDGE, show_street_end, true)
	for index in range(BRIDGE_PRINT_HOTSPOTS.size()):
		var hotspot := add_painted_hotspot("脚印%d" % (index + 1), BRIDGE_PRINT_HOTSPOTS[index], follow)
		hotspot.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		if index > 0:
			hotspot.focus_mode = FOCUS_NONE
	var back := add_painted_hotspot("返回卷中旧忆", BRIDGE_RETURN_HOTSPOT, show_index)
	back.mouse_default_cursor_shape = CURSOR_POINTING_HAND

func show_street_end() -> void:
	clear_buttons()
	title.text = "微缩永昌街道 · 长街"
	copy.text = "桥边的灯在水面摇曳。沿河走到长街尽头。"
	set_shot("street", "right", "", "trail")
	button("走到街尾", Vector2(798, 316), play_ending)
	add_back_button()

func play_ending() -> void:
	effects.set_rain(false)
	if story_id == "lantern":
		play("长街灯火", Dialogue.LANTERN_END, grant_fragment)
	else:
		play("枯枝生花", Dialogue.PEACH_END, grant_fragment)

func play(heading: String, lines: Array, after: Callable, is_echo := false) -> void:
	chapter.text = heading
	batch = lines
	next_action = after
	if lines[0].size() == 4:
		clear_buttons()
		portrait.hide()
		effects.show_detail("")
		cinematic.start(lines)
		return
	line_index = 0
	echo = is_echo
	show_line()

func show_line() -> void:
	clear_buttons()
	var line: Array = batch[line_index]
	title.text = line[0]
	copy.text = line[1]
	folio.text = "%02d / %02d" % [line_index + 1, batch.size()]
	var is_echo: bool = echo and line[0] != "沈知微"
	set_shot(line[2], line[3], line[4], line[5], is_echo)
	var advance_button := button("继续  ›", Vector2(873, 523), advance)
	advance_button.grab_focus()
	add_back_button()

func set_shot(scene: String, framing: String, actor := "", detail := "", is_echo := false) -> void:
	if shot_tween:
		shot_tween.kill()
	var shot: Vector3 = FRAMING[framing]
	background.texture = texture(SCENES[scene], FALLBACK_SCENES.get(scene, STUDY))
	background.position = Vector2(shot.y, shot.z)
	background.scale = Vector2.ONE * shot.x
	var lighting := Color("#a6a4bc") if is_echo else Color.WHITE
	background.modulate = lighting.darkened(0.23)
	portrait.visible = not actor.is_empty()
	if portrait.visible:
		var close := framing == "close"
		var actor_path := ART + actor + ("_face.png" if close else ".png")
		portrait.texture = texture(actor_path, ART + actor + ".png")
		portrait.size = Vector2(405, 422) if close else Vector2(328, 405)
		var horizontal := 645.0 if actor == "shen" else 136.0
		if framing == "right":
			horizontal -= 55.0
		elif framing == "left":
			horizontal += 63.0
		portrait.position = Vector2(horizontal, 37)
		portrait.modulate = Color(0.83, 0.82, 0.92, 0.70) if is_echo else Color.WHITE
		portrait.self_modulate.a = 0.0
	effects.show_detail(detail)
	shot_tween = create_tween().set_parallel()
	shot_tween.tween_property(background, "modulate", lighting, 0.32)
	shot_tween.tween_property(background, "scale", Vector2.ONE * (shot.x + 0.026), 5.0)
	if portrait.visible:
		shot_tween.tween_property(portrait, "self_modulate:a", 1.0, 0.32)

func texture(path: String, fallback: String) -> Texture2D:
	if not art_cache.has(path):
		art_cache[path] = load(path if ResourceLoader.exists(path) else fallback)
	return art_cache[path]

func advance() -> void:
	line_index += 1
	if line_index < batch.size():
		show_line()
	else:
		var after := next_action
		batch = []
		next_action = Callable()
		after.call()

func finish_cinematic() -> void:
	cinematic.hide()
	var after := next_action
	batch = []
	next_action = Callable()
	after.call()

func add_back_button() -> void:
	button("返回卷中旧忆", Vector2(873, 20), show_index)

func grant_fragment() -> void:
	clear_buttons()
	portrait.hide()
	title.text = Progress.FRAGMENTS[story_id]
	match progress.award(story_id):
		Progress.Award.OWNED:
			copy.text = "这枚记忆碎片已收录。"
		Progress.Award.NEW:
			copy.text = "获得记忆碎片「%s」。" % title.text
		Progress.Award.FAILED:
			copy.text = "未能写入存档，请重试。"
			button("重试保存", Vector2(873, 474), grant_fragment)
	if progress.all_collected():
		button("回到书房", Vector2(873, 474), start_finale)
	button("返回卷中旧忆", Vector2(873, 523), show_index)

func start_finale() -> void:
	if not progress.all_collected():
		return
	story_id = ""
	play("微缩书房 · 三忆归卷", Dialogue.FINALE, finish_finale)

func finish_finale() -> void:
	clear_buttons()
	chapter.text = "三忆归卷"
	title.text = "卷终"
	copy.text = ""
	background.modulate = Color("#333044")
	portrait.hide()
	effects.show_detail("embers")
	effects.play_chime()
	button("合卷", Vector2(873, 523), show_index).grab_focus()

func _unhandled_key_input(event: InputEvent) -> void:
	if cinematic.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if story_id.is_empty() and batch.is_empty():
			leave()
		else:
			show_index()
