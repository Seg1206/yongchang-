extends Control

signal finished

const WINDOW := preload("res://art/opening/memory_window.png")
const Petals := preload("res://scripts/OpeningPetals.gd")
const GOLD := Color("#e7c49e")
const IVORY := Color("#ffeed8")
const PAGES := [
	{
		"title": "书阁初见",
		"line": "那年春天，沈知微在沈家藏书阁遇见了顾清辞。她只当是偶然，他却在她从书页间抬眼的那一刻，便动了心。",
		"art": preload("res://art/story/hd/5.png"),
	},
	{
		"title": "灯下知心",
		"line": "后来他们共读到灯尽，也约过春日去城外看潮。她渐渐喜欢上了他，却不知道，自己那些随口提过的小事，他一件件都记着。",
		"art": preload("res://art/story/hd/8.png"),
	},
	{
		"title": "沈氏家印",
		"line": "沈家要定下继承人。陆家愿助她守住祖业，族中也肯将家印交给她，条件是沈陆两家结亲。知微应下婚事，亲手接过那方印。",
		"art": preload("res://art/opening/prologue/house_seal.png"),
	},
	{
		"title": "红烛旧梦",
		"line": "红烛燃起，她嫁给了陆怀瑾。行礼时，满堂都在贺沈陆两家。她隔着红纱望向门外，找了许久，仍没有看见顾清辞。",
		"art": preload("res://art/story/hd/4.png"),
	},
	{
		"title": "城门别影",
		"line": "顾清辞在她成婚那日出了永昌。那夜喜烛燃尽，泪湿了她半幅衣袖。后来她守住了沈家，却再没等到他的消息。",
		"art": preload("res://art/opening/prologue/city_departure.png"),
	},
	{
		"title": "书页重生",
		"line": "一夜春雨，她伏在旧卷上，再睁眼时，竟已重活一世。墨迹在脚下蜿蜒，翻起的纸页高过发顶。她成了书中的小精灵。",
		"art": preload("res://art/opening/prologue/paper_rebirth.png"),
	},
	{
		"title": "拾回旧忆",
		"line": "书房还是旧日的模样，案边却再没有顾清辞。若能拾回那些散落的记忆，她或许还能知道，他走前有什么没说完。",
		"task": "卷中指引　循星光寻访旧物",
		"art": preload("res://art/opening/prologue/study_echo.png"),
	},
]

var title_font := SystemFont.new()
var body_font := SystemFont.new()
var scene_order := [0, 1, 2, 3, 4, 5, 6]
var elapsed := 0.0
var scroll := 0.0
var page := 0
var page_age := 0.0
var hold_time := 0.0
var automatic := true
var running := false
var heading := Label.new()
var paragraph := Label.new()
var task := Label.new()
var folio := Label.new()
var previous_button: Button
var next_button: Button
var playback_button: Button
var skip_button: Button
var lettering: Tween

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	title_font.font_names = PackedStringArray(["STXingkai", "KaiTi", "SimSun"])
	body_font.font_names = PackedStringArray(["KaiTi", "SimSun", "Microsoft YaHei"])
	var background := TextureRect.new()
	background.texture = WINDOW
	background.show_behind_parent = true
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.modulate = Color("#77758c")
	background.mouse_filter = MOUSE_FILTER_IGNORE
	place(background, Rect2(0, 0, 1, 1))
	var petals := Petals.new()
	petals.modulate.a = .53
	place(petals, Rect2(0, 0, 1, 1))
	var eyebrow := Label.new()
	eyebrow.text = "前情提要　·　往昔"
	put_label(eyebrow, Rect2(.079, .222, .36, .05), body_font, 17, GOLD)
	put_label(heading, Rect2(.075, .282, .37, .114), title_font, 52, IVORY)
	put_label(paragraph, Rect2(.079, .453, .355, .233), body_font, 23, IVORY)
	paragraph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	paragraph.add_theme_constant_override("line_spacing", 9)
	put_label(task, Rect2(.079, .730, .35, .05), body_font, 18, GOLD)
	put_label(folio, Rect2(.079, .812, .23, .058), body_font, 15, GOLD)
	previous_button = make_button("上一幕", Rect2(.079, .883, .092, .060), func(): select_page(page-1))
	previous_button.name = "PreviousMemory"
	next_button = make_button("下一幕 ›", Rect2(.179, .883, .126, .060), advance)
	next_button.name = "NextMemory"
	playback_button = make_button("Ⅱ 暂停", Rect2(.313, .883, .104, .060), toggle_playback)
	playback_button.name = "PauseMemory"
	skip_button = make_button("跳过前情  ›", Rect2(.848, .039, .112, .058), finish)
	skip_button.name = "SkipPrologue"
	skip_button.tooltip_text = "Esc 也可跳过前情"

func restart() -> void:
	elapsed = 0.0
	scroll = 0.0
	page = 0
	automatic = true
	running = true
	update_playback_button()
	load_page()
	queue_redraw()

func select_page(index: int) -> void:
	if not running or index < 0 or index >= PAGES.size() or index == page:
		return
	page = index
	load_page()

func advance() -> void:
	if not running:
		return
	if page == PAGES.size() - 1:
		finish()
	else:
		select_page(page + 1)

func finish() -> void:
	if running:
		running = false
		finished.emit()

func toggle_playback() -> void:
	if running:
		automatic = not automatic
		update_playback_button()

func update_playback_button() -> void:
	playback_button.text = "Ⅱ 暂停" if automatic else "▸ 自动"
	playback_button.tooltip_text = "暂停自动翻页" if automatic else "恢复自动翻页"

func load_page() -> void:
	var shot: Dictionary = PAGES[page]
	page_age = 0.0
	hold_time = maxf(6.8, 3.7 + String(shot.line).length() * .092)
	if shot.has("task"):
		hold_time += 1.4
	heading.text = shot.title
	paragraph.text = shot.line
	task.text = shot.get("task", "")
	folio.text = "%02d / %02d" % [page+1, PAGES.size()]
	previous_button.disabled = page == 0
	next_button.text = "进入书房 ›" if page == PAGES.size()-1 else "下一幕 ›"
	if lettering:
		lettering.kill()
	lettering = create_tween().set_parallel()
	for label in [heading, paragraph, task]:
		label.modulate.a = .0
		lettering.tween_property(label, "modulate:a", 1.0, .48).set_delay(.10 if label == heading else .24)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed += delta
	scroll = lerpf(scroll, float(page), 1.0 - exp(-delta * 7.5))
	if running and automatic:
		page_age += delta
		if page_age >= hold_time:
			advance()
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		advance()

func place(item: Control, bounds: Rect2) -> void:
	add_child(item)
	item.anchor_left = bounds.position.x
	item.anchor_top = bounds.position.y
	item.anchor_right = bounds.end.x
	item.anchor_bottom = bounds.end.y

func put_label(item: Label, bounds: Rect2, face: Font, points: int, ink: Color) -> void:
	item.mouse_filter = MOUSE_FILTER_IGNORE
	item.add_theme_font_override("font", face)
	item.add_theme_font_size_override("font_size", points)
	item.add_theme_color_override("font_color", ink)
	place(item, bounds)

func make_button(caption: String, bounds: Rect2, action: Callable) -> Button:
	var item := Button.new()
	item.text = caption
	item.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	item.add_theme_font_override("font", body_font)
	item.add_theme_font_size_override("font_size", 16)
	item.add_theme_color_override("font_color", IVORY)
	item.add_theme_color_override("font_disabled_color", Color("#b5a09477"))
	item.add_theme_stylebox_override("normal", button_skin(Color("#231b29ce"), Color(GOLD,.55)))
	item.add_theme_stylebox_override("hover", button_skin(Color("#51404ae8"), GOLD))
	item.add_theme_stylebox_override("pressed", button_skin(Color("#62444c"), GOLD))
	item.add_theme_stylebox_override("disabled", button_skin(Color("#19162173"), Color(GOLD,.18)))
	item.add_theme_stylebox_override("focus", button_skin(Color.TRANSPARENT, IVORY))
	item.pressed.connect(action)
	place(item, bounds)
	return item

func button_skin(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style

func _draw() -> void:
	var reveal := smoothstep(0.0, .85, elapsed)
	draw_polygon(PackedVector2Array([
		Vector2.ZERO, Vector2(size.x*.64, 0), Vector2(size.x*.64, size.y), Vector2(0, size.y)
	]), PackedColorArray([Color("#0d101be4"), Color("#14112100"), Color("#14112100"), Color("#0d101bea")]))
	scene_order.sort_custom(func(a: int, b: int) -> bool: return absf(a-scroll) > absf(b-scroll))
	for index: int in scene_order:
		var offset := index-scroll
		if absf(offset) < 1.65:
			draw_memory(index, offset, reveal)
	var ruler := size * Vector2(.079, .410)
	draw_line(ruler, ruler+Vector2(size.x*.305, 0), Color(GOLD, .34*reveal), 1, true)
	draw_diamond(ruler+Vector2(size.x*.310, 0), 2.8, Color(GOLD,.82*reveal))
	draw_progress(reveal)

func draw_memory(index: int, offset: float, reveal: float) -> void:
	var focus := exp(-absf(offset) * 1.72)
	var depth := lerpf(.72, 1.0, focus)
	var width := size.x * .482 * depth
	var extent := Vector2(width, width*.5625)
	var center := size * Vector2(.694, .473 + offset*.429)
	center.x += size.x * (absf(offset)*.06 + (1.0-reveal)*.068)
	var angle := lerpf(-.089, -.013, focus)
	var rect := Rect2(-extent*.5, extent)
	draw_set_transform(center, angle)
	draw_rect(rect.grow(13), Color(0.035, 0.027, 0.048, .28*reveal))
	draw_rect(rect.grow(5), Color(0.058, 0.039, 0.062, .84*reveal))
	var shade := Color(.48,.49,.63).lerp(Color.WHITE, focus)
	shade.a = reveal * lerpf(.46,1.0,focus)
	var shot: Texture2D = PAGES[index].art
	var dimensions := shot.get_size()
	var cover := maxf(extent.x/dimensions.x, extent.y/dimensions.y)
	var crop := extent/cover * .974
	var margin := dimensions-crop
	var drift := Vector2(.5+.32*sin(elapsed*.36+index*.7), .5+.27*cos(elapsed*.34+index))
	draw_texture_rect_region(shot, rect, Rect2(margin*drift, crop), shade)
	var glint := Color(GOLD, reveal*(.26+.67*focus))
	draw_rect(rect.grow(5), Color(GOLD, reveal*focus*.13), false, 1, true)
	draw_rect(rect.grow(2), glint, false, 1.2, true)
	for direction: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
		var corner := direction * (extent*.5 + Vector2(5,5))
		draw_polyline(PackedVector2Array([
			corner-Vector2(direction.x*13,0), corner, corner-Vector2(0,direction.y*13)
		]), glint, 1.45, true)
	draw_set_transform(Vector2.ZERO)

func draw_progress(reveal: float) -> void:
	var start := size*Vector2(.160, .830)
	var step := size.x*.024
	for i in PAGES.size():
		var focus := exp(-2.7*absf(i-scroll))
		draw_diamond(start+Vector2(i*step,0), 2.2+focus*1.5, Color(GOLD, reveal*(.28+.72*focus)))
	var width := step*(PAGES.size()-1)
	var line := start+Vector2(0,9)
	draw_line(line, line+Vector2(width,0), Color(GOLD,.14*reveal), 1, true)
	draw_line(line, line+Vector2(width*clampf(page_age/maxf(hold_time,1.0),0,1),0), Color(GOLD,.55*reveal), 1, true)

func draw_diamond(point: Vector2, radius: float, tone: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		point+Vector2.UP*radius, point+Vector2.RIGHT*radius,
		point+Vector2.DOWN*radius, point+Vector2.LEFT*radius
	]), tone)
