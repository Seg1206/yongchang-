extends Control

signal completed

const Letter := preload("res://scripts/memory_stories/MemoryLetter.gd")
const LETTERS := 0
const TRACES := 1
const COUNT := 4
const CREAM := Color("#f4dfbc")
const MUTED := Color("#ceb69a")
const GOLD := Color("#d6ac72")
const HINTS := [
	"先把「灯蜡」和「夹页墨印」当作两个紧邻的位置，蜡痕在前。",
	"「寻书」与「邀约」挨着写。结合「寻书」未淋雨，推敲这两封的前后。",
	"判断未寄的原因时，找一条他实际做过的事，再找一句能解释他顾虑的话。",
]

var rows := [[-1, -1, -1, -1], [-1, -1, -1, -1]]
var slot_buttons := [[], []]
var tray_buttons := [[], []]
var clue_buttons: Array[Button] = []
var pinned: Array[int] = []
var selection := Vector2i(-1, -1)
var viewing_clue := 0
var hint_index := 0
var solved := false
var face := SystemFont.new()
var reason := OptionButton.new()
var card_preview: Label
var clue_page: Label
var evidence_count: Label
var pin_button: Button
var status: Label
var submit_button: Button
var plain_skin: StyleBoxFlat
var lit_skin: StyleBoxFlat
var empty_skin: StyleBoxFlat
var panel_skin: StyleBoxFlat

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	face.font_names = PackedStringArray(["KaiTi", "STKaiti", "SimSun", "Microsoft YaHei"])
	plain_skin = plank(Color("#382731"), Color("#8e694d"))
	lit_skin = plank(Color("#68483d"), Color("#e9b980"))
	empty_skin = plank(Color("#241c25"), Color("#674c42"))
	panel_skin = plank(Color("#201820f7"), Color("#d8ad74"))
	panel_skin.shadow_size = 7
	panel_skin.shadow_color = Color("#140e13aa")
	build_timeline()
	build_casebook()
	select_clue(0)
	render_board()

func _draw() -> void:
	if not panel_skin:
		return
	draw_style_box(panel_skin, Rect2(Vector2.ONE, size - Vector2(2, 2)))
	draw_rect(Rect2(Vector2(8, 8), size - Vector2(16, 16)), Color("#a579495e"), false, 1, true)
	draw_rect(Rect2(584, 13, size.x - 598, size.y - 26), Color("#38273078"))
	draw_line(Vector2(580, 14), Vector2(580, size.y - 14), Color("#bd8b595f"), 1, true)
	for corner in [Vector2(8, 8), Vector2(size.x - 8, 8), Vector2(8, size.y - 8), size - Vector2(8, 8)]:
		var sx := 1.0 if corner.x < size.x * 0.5 else -1.0
		var sy := 1.0 if corner.y < size.y * 0.5 else -1.0
		draw_polyline(PackedVector2Array([corner + Vector2(sx * 21, 0), corner,
			corner + Vector2(0, sy * 21)]), GOLD, 1.6, true)

func build_timeline() -> void:
	label_at("写信先后", Rect2(21, 12, 270, 26), 21, GOLD)
	label_at("由早到晚", Rect2(455, 15, 105, 22), 15, MUTED)
	label_at("信笺", Rect2(22, 63, 62, 24), 16, MUTED)
	label_at("痕迹", Rect2(22, 101, 62, 24), 16, MUTED)
	label_at("选信笺", Rect2(22, 153, 68, 24), 16, MUTED)
	label_at("选痕迹", Rect2(22, 190, 68, 24), 16, MUTED)
	var stages := ["最早", "第二", "第三", "最晚"]
	for column in COUNT:
		var x := 88.0 + column * 120.0
		var heading := label_at(stages[column], Rect2(x, 37, 110, 18), 14, MUTED)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for kind in [LETTERS, TRACES]:
		for index in COUNT:
			var x := 88.0 + index * 120.0
			var slot := button_at("", Rect2(x, 58 + kind * 38, 110, 32), place_card.bind(kind, index), 16)
			slot_buttons[kind].append(slot)
		var shuffled: Array = [2, 0, 3, 1] if kind == LETTERS else [3, 1, 0, 2]
		for column in COUNT:
			var index: int = shuffled[column]
			var item := button_at(card_name(kind, index), Rect2(88 + column * 120, 148 + kind * 37, 110, 30),
				select_card.bind(kind, index), 16)
			item.set_meta("card_index", index)
			item.mouse_entered.connect(preview_card.bind(kind, index))
			item.focus_entered.connect(preview_card.bind(kind, index))
			tray_buttons[kind].append(item)
	card_preview = label_at("查看信笺原文和纸面痕迹，再对照右侧的记录。", Rect2(23, 229, 530, 62), 17, CREAM)
	label_at("未寄缘由", Rect2(22, 306, 71, 26), 16, GOLD)
	reason.position = Vector2(97, 304)
	reason.size = Vector2(336, 31)
	style_button(reason, 16)
	reason.add_item("选择你的判断")
	for cause in Letter.CAUSES:
		reason.add_item(cause)
	reason.set_item_disabled(0, true)
	reason.select(0)
	reason.get_popup().add_theme_stylebox_override("panel", panel_skin)
	reason.get_popup().add_theme_font_override("font", face)
	reason.get_popup().add_theme_font_size_override("font_size", 17)
	reason.get_popup().add_theme_color_override("font_color", CREAM)
	reason.item_selected.connect(func(_index: int): status.text = "")
	add_child(reason)
	button_at("重排", Rect2(451, 304, 100, 31), reset_board, 16)

func build_casebook() -> void:
	label_at("书房物证", Rect2(596, 12, 190, 26), 20, GOLD)
	evidence_count = label_at("", Rect2(818, 16, 133, 22), 15, MUTED)
	evidence_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in Letter.CLUES.size():
		var clue: Dictionary = Letter.CLUES[i]
		var at := Vector2(596 + (i % 4) * 92, 45 + floori(i / 4.0) * 35)
		clue_buttons.append(button_at(clue.name, Rect2(at, Vector2(86, 29)), select_clue.bind(i), 15))
	clue_page = label_at("", Rect2(600, 124, 351, 82), 17, CREAM)
	pin_button = button_at("标为依据", Rect2(597, 212, 141, 29), toggle_evidence, 16)
	status = label_at("找出能说明未寄缘由的两条依据。", Rect2(599, 251, 354, 50), 16, MUTED)
	button_at("提示", Rect2(596, 304, 100, 31), show_hint, 16)
	submit_button = button_at("确认推理", Rect2(713, 304, 242, 31), submit, 17)
	submit_button.add_theme_stylebox_override("normal", lit_skin)

func card_name(kind: int, index: int) -> String:
	return Letter.LETTER_NAMES[index] if kind == LETTERS else Letter.TRACE_NAMES[index]

func preview_card(kind: int, index: int) -> void:
	var content: String = Letter.NOTES[index][0][1] if kind == LETTERS else Letter.TRACE_DETAILS[index]
	card_preview.text = "「%s」　%s" % [card_name(kind, index), content]

func select_card(kind: int, index: int) -> void:
	if solved:
		return
	selection = Vector2i(kind, index)
	preview_card(kind, index)
	render_board()

func place_card(kind: int, column: int) -> void:
	if solved:
		return
	var row: Array = rows[kind]
	if selection.x < 0:
		if row[column] >= 0:
			select_card(kind, row[column])
		else:
			status.text = "先在下方点选一张%s，再放入这一格。" % ("信笺" if kind == LETTERS else "痕迹")
		return
	if selection.x != kind:
		status.text = "信笺放在上行，纸面痕迹放在下行。"
		return
	var source := row.find(selection.y)
	var occupant: int = row[column]
	if source == column:
		row[column] = -1
	else:
		row[column] = selection.y
		if source >= 0:
			row[source] = occupant
	selection = Vector2i(-1, -1)
	status.text = ""
	render_board()

func select_clue(index: int) -> void:
	viewing_clue = index
	clue_page.text = Letter.CLUES[index].quote
	for i in clue_buttons.size():
		clue_buttons[i].text = ("◆ " if i in pinned else "") + Letter.CLUES[i].name
		clue_buttons[i].add_theme_stylebox_override("normal", lit_skin if i == index else plain_skin)
	pin_button.text = "取消这条依据" if index in pinned else "标为依据"
	evidence_count.text = "依据　%d / 2" % pinned.size()

func toggle_evidence() -> void:
	if solved:
		return
	if viewing_clue in pinned:
		pinned.erase(viewing_clue)
	elif pinned.size() < 2:
		pinned.append(viewing_clue)
	else:
		status.text = "已标好两条。先取消一条，再更换依据。"
		return
	status.text = ""
	select_clue(viewing_clue)

func reset_board() -> void:
	if solved:
		return
	for row: Array in rows:
		row.fill(-1)
	pinned.clear()
	selection = Vector2i(-1, -1)
	hint_index = 0
	reason.select(0)
	status.text = "可以重新核对每封信的顺序和痕迹。"
	card_preview.text = "查看信笺原文和纸面痕迹，再对照右侧的记录。"
	render_board()
	select_clue(0)

func show_hint() -> void:
	if solved:
		return
	status.text = HINTS[hint_index]
	hint_index = (hint_index + 1) % HINTS.size()

func render_board() -> void:
	for kind in [LETTERS, TRACES]:
		for column in COUNT:
			var slot: Button = slot_buttons[kind][column]
			var index: int = rows[kind][column]
			slot.text = card_name(kind, index) if index >= 0 else "＋"
			var skin := lit_skin if index >= 0 and selection == Vector2i(kind, index) else (plain_skin if index >= 0 else empty_skin)
			slot.add_theme_stylebox_override("normal", skin)
		for item: Button in tray_buttons[kind]:
			var index: int = item.get_meta("card_index")
			item.add_theme_stylebox_override("normal", lit_skin if selection == Vector2i(kind, index) else plain_skin)
			item.add_theme_color_override("font_color", MUTED if index in rows[kind] else CREAM)

func first_conflict() -> int:
	var positions := PackedInt32Array()
	positions.resize(COUNT * 2)
	for column in COUNT:
		positions[rows[LETTERS][column]] = column
		positions[COUNT + rows[TRACES][column]] = column
	for index in Letter.CLUES.size():
		var clue: Dictionary = Letter.CLUES[index]
		var left := positions[clue.left]
		var right := positions[clue.right]
		var matches := false
		match clue.relation:
			Letter.Relation.BEFORE: matches = left < right
			Letter.Relation.THEN: matches = left + 1 == right
			Letter.Relation.NEIGHBORS: matches = absi(left - right) == 1
			Letter.Relation.SEPARATE: matches = left != right
		if not matches:
			return index
	return -1

func submit() -> void:
	if solved:
		return
	if -1 in rows[LETTERS] or -1 in rows[TRACES]:
		status.text = "先将四封信和四条纸面痕迹都放好。"
		return
	var conflict := first_conflict()
	if conflict >= 0:
		select_clue(conflict)
		status.text = "顺序和「%s」对不上。再看看这条记录。" % Letter.CLUES[conflict].name
		return
	if reason.selected == 0 or pinned.size() != 2:
		status.text = "顺序理清了。还需要选出未寄缘由，并标记两条依据。"
		return
	if reason.selected != Letter.CAUSE + 1 or not (Letter.EVIDENCE[0] in pinned and Letter.EVIDENCE[1] in pinned):
		status.text = "这些依据还不足以支撑判断。想想他做过什么，又顾虑什么。"
		return
	solved = true
	submit_button.disabled = true
	reason.disabled = true
	status.text = "信笺和证据都对上了。"
	await get_tree().create_timer(0.48).timeout
	completed.emit()

func label_at(text: String, area: Rect2, points: int, ink: Color) -> Label:
	var item := Label.new()
	item.position = area.position
	item.size = area.size
	item.text = text
	item.mouse_filter = MOUSE_FILTER_IGNORE
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_override("font", face)
	item.add_theme_font_size_override("font_size", points)
	item.add_theme_color_override("font_color", ink)
	item.add_theme_constant_override("line_spacing", 4)
	add_child(item)
	return item

func button_at(text: String, area: Rect2, callback: Callable, points: int) -> Button:
	var item := Button.new()
	item.position = area.position
	item.size = area.size
	item.text = text
	item.pressed.connect(callback)
	style_button(item, points)
	add_child(item)
	return item

func style_button(item: Button, points: int) -> void:
	item.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	item.add_theme_font_override("font", face)
	item.add_theme_font_size_override("font_size", points)
	item.add_theme_color_override("font_color", CREAM)
	item.add_theme_color_override("font_hover_color", Color("#fff4dd"))
	item.add_theme_color_override("font_pressed_color", CREAM)
	item.add_theme_color_override("font_focus_color", CREAM)
	item.add_theme_stylebox_override("normal", plain_skin)
	item.add_theme_stylebox_override("hover", lit_skin)
	item.add_theme_stylebox_override("pressed", lit_skin)
	item.add_theme_stylebox_override("focus", plank(Color.TRANSPARENT, GOLD))

func plank(fill: Color, edge: Color) -> StyleBoxFlat:
	var styled := StyleBoxFlat.new()
	styled.bg_color = fill
	styled.border_color = edge
	styled.set_border_width_all(1)
	styled.set_corner_radius_all(4)
	return styled
