extends Control
class_name MemoryLantern

## 04 · 翻牌记忆（灯笼触发）—— 灯下旧事、顾清辞的默默付出
##
## 4 × 4 共 16 张卡牌、8 对记忆物件。点开两张，图案相同则配对成功并保持正面；
## 不同则短暂停留后翻回。记录步数、已匹配数量与完成状态。
## 通关后发出 game_finished("memory_lantern", true)。

signal game_finished(game_id: String, success: bool)
signal game_exited(game_id: String)

const GAME_ID := "memory_lantern"
const ROWS := 4
const COLS := 4
const PAIR_COUNT := 8
const CARD_COUNT := ROWS * COLS

## 卡面尺寸与间距（整体 318 × 398，适配 1080 × 608 的项目窗口）
const CARD_SIZE := Vector2(68.0, 86.0)
const CARD_GAP := 9

## 不匹配时翻回的停留时间
const FLIP_BACK_DELAY := 0.75
## 最后一对配对成功到上报通关的停顿，让玩家看清结果
const WIN_DELAY := 0.45
## 单张卡翻转动画时长
const FLIP_TIME := 0.14

## 八种记忆物件（配八种墨彩，图案本身也是矢量的，不依赖字体认牌）
## 注意：卡背画的是灯笼，所以图案里不再放灯笼，避免正面与背面混淆
## 色值统一压过一档饱和度，落在「淡彩工笔」的调子上，
## 免得在藕粉天光里显得像贴上去的色块
const SYMBOLS := ["桃花", "书签", "玉佩", "古书", "竹简", "折扇", "茶盏", "铜钱"]
const TINTS := [
	Color("#bf7b86"), ## 桃花：藕粉
	Color("#b1884e"), ## 书签：藤黄
	Color("#6d9a8c"), ## 玉佩：青瓷
	Color("#8f6a55"), ## 古书：檀褐
	Color("#7d9268"), ## 竹简：苔绿
	Color("#5f7c93"), ## 折扇：黛青
	Color("#a98a52"), ## 茶盏：缃色
	Color("#9c7a4c"), ## 铜钱：古铜
]

## 牌面：正面是受光的绢，背面是夜色绢
const CARD_FRONT := Color("#fbf1ea")
const CARD_BACK := Color("#392c40")

## 牌堆：每个格子存图案编号
var cards: Array[int] = []
## 当前正面朝上的格子
var face_up: Array[bool] = []
## 已配对成功的格子
var matched: Array[bool] = []

## 统计
var moves := 0
var matched_pairs := 0
var elapsed := 0.0

## 状态
var game_active := false
var completed := false
var busy := false
var paused := false

var _picked: Array[int] = []
var _epoch := 0
var _rng := RandomNumberGenerator.new()
var _views: Array = []
var _font: Font

## 音效与结算面板（共用组件）
var sfx: MinigameSfx
var result_panel: MinigameResultPanel
## 本次会话是否通关过：重开后仍保留，避免手滑重玩把进度弄丢
var _ever_won := false

var hud_moves: Label
var hud_pairs: Label
var hud_time: Label
var status_label: Label
var grid: GridContainer


func _ready() -> void:
	_rng.randomize()
	_build_ui()
	start_game()


func get_game_id() -> String:
	return GAME_ID


# ---------------------------------------------------------------- 生命周期

func start_game() -> void:
	_epoch += 1
	completed = false
	game_active = true
	busy = false
	paused = false
	moves = 0
	matched_pairs = 0
	elapsed = 0.0
	_picked.clear()

	face_up.clear()
	matched.clear()
	for _i in range(CARD_COUNT):
		face_up.append(false)
		matched.append(false)

	_generate_deck()
	_refresh_views()
	_update_hud()
	_reset_status()
	set_process(true)


func pause_game() -> void:
	paused = true
	set_process(false)


func resume_game() -> void:
	paused = false
	set_process(game_active and not completed)


func exit_game() -> void:
	if result_panel != null and result_panel.is_showing():
		_on_result_exit()
		return
	game_active = false
	_epoch += 1
	set_process(false)
	if result_panel != null:
		result_panel.dismiss()
	# 本次会话赢过就直接按通关上报，否则算放弃
	if _ever_won:
		emit_signal("game_finished", GAME_ID, true)
	else:
		emit_signal("game_exited", GAME_ID)


func _process(delta: float) -> void:
	if not game_active or completed or paused:
		return
	elapsed += delta
	_update_time_label()


func _input(event: InputEvent) -> void:
	if not game_active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				accept_event()
				exit_game()
			KEY_R:
				accept_event()
				start_game()


# ---------------------------------------------------------------- 牌局逻辑

## 生成一副牌：8 种图案各两张，洗匀后铺进 4 × 4
func _generate_deck() -> void:
	var pool: Array[int] = []
	for symbol in range(PAIR_COUNT):
		pool.append(symbol)
		pool.append(symbol)
	# Fisher–Yates
	for i in range(pool.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	cards = pool


## 点开一格
func reveal(index: int) -> void:
	if not game_active or completed or busy:
		return
	if index < 0 or index >= cards.size():
		return
	if matched[index] or face_up[index]:
		return

	face_up[index] = true
	_picked.append(index)
	_play("flip")
	_refresh_views()

	if _picked.size() < 2:
		return

	moves += 1
	var a := _picked[0]
	var b := _picked[1]

	if cards[a] == cards[b]:
		_accept_pair(a, b)
	else:
		await _reject_pair(a, b)

	_update_hud()


func _accept_pair(a: int, b: int) -> void:
	matched[a] = true
	matched[b] = true
	matched_pairs += 1
	_picked.clear()
	_play("match")
	_refresh_views()
	_check_win()


func _reject_pair(a: int, b: int) -> void:
	busy = true
	_play("error")
	var epoch := _epoch
	await get_tree().create_timer(FLIP_BACK_DELAY).timeout
	if epoch != _epoch or not game_active:
		return
	face_up[a] = false
	face_up[b] = false
	_picked.clear()
	busy = false
	_refresh_views()


func _check_win() -> void:
	if matched_pairs < PAIR_COUNT or completed:
		return
	completed = true
	game_active = false
	_ever_won = true
	set_process(false)
	_update_hud()
	_show_status("八段旧事都记起来了", MinigameUI.CINNABAR)
	_play("win")
	var epoch := _epoch
	await get_tree().create_timer(WIN_DELAY).timeout
	if epoch != _epoch:
		return
	_show_result()


## 结算面板：管理器收到 game_finished 后 0.9 秒就自动收起，
## 所以信号留到玩家点按钮时再发，面板才能真正可操作。
func _show_result() -> void:
	if result_panel == null:
		emit_signal("game_finished", GAME_ID, true)
		return

	var stats := [
		["步数", str(moves)],
		["配对", "%d / %d" % [matched_pairs, PAIR_COUNT]],
		["失误", str(mistakes())],
		["用时", MinigameUI.format_time(elapsed)],
	]
	result_panel.present(
		"灯下的旧事都想起来了",
		"八件旧物各归其位，她一直替你留着",
		true,
		stats,
		"再来一局",
		"收下这段记忆",
		"exit"
	)


func _on_result_retry() -> void:
	start_game()


func _on_result_exit() -> void:
	game_active = false
	_epoch += 1
	set_process(false)
	if result_panel != null:
		result_panel.dismiss()
	if _ever_won:
		emit_signal("game_finished", GAME_ID, true)
	else:
		emit_signal("game_exited", GAME_ID)


func _play(sound: String, extra_db: float = 0.0) -> void:
	if sfx != null:
		sfx.play(sound, extra_db)


## 剩余对数
func pairs_left() -> int:
	return PAIR_COUNT - matched_pairs


## 已经翻错的次数（步数 - 成功次数）
func mistakes() -> int:
	return maxi(0, moves - matched_pairs)


# ---------------------------------------------------------------- 界面

func _build_ui() -> void:
	# 摊开的绢面：中心有灯下暖光，和过场插画里那间书房是一套光
	var bg := SilkBackground.new()
	bg.style = SilkBackground.Style.BOOK
	add_child(bg)

	_font = MinigameUI.font()

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)

	var title := _make_label("灯下旧事", 24, MinigameUI.INK)
	title.add_theme_font_override("font", MinigameUI.serif_font())
	column.add_child(title)

	column.add_child(_build_hud())

	grid = GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", CARD_GAP)
	grid.add_theme_constant_override("v_separation", CARD_GAP)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(grid)

	_views.clear()
	for i in range(CARD_COUNT):
		var view := CardView.new()
		view.index = i
		view.font = _font
		view.on_press = reveal
		grid.add_child(view)
		_views.append(view)

	status_label = _make_label(" ", SharedUI.FONT_SMALL, MinigameUI.INK_FAINT)
	column.add_child(status_label)
	_reset_status()

	column.add_child(_build_buttons())

	# 音效与结算面板：最后添加，保证面板盖在所有内容之上
	sfx = MinigameSfx.new()
	add_child(sfx)

	result_panel = MinigameResultPanel.new()
	result_panel.retry_pressed.connect(_on_result_retry)
	result_panel.exit_pressed.connect(_on_result_exit)
	add_child(result_panel)


func _build_hud() -> Control:
	var panel := MinigameUI.make_ink_panel()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(row)

	hud_moves = _make_stat(row, "步数")
	hud_pairs = _make_stat(row, "配对")
	hud_time = _make_stat(row, "用时")
	return panel


func _make_stat(parent: Node, text: String) -> Label:
	var label := _make_label("%s 0" % text, SharedUI.FONT_BODY, MinigameUI.CREAM)
	label.custom_minimum_size = Vector2(96, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _build_buttons() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER

	var restart := MinigameUI.make_paper_button("重新开始", SharedUI.FONT_BODY)
	restart.pressed.connect(start_game)
	row.add_child(restart)

	var leave := MinigameUI.make_paper_button("离开", SharedUI.FONT_BODY, MinigameUI.CINNABAR)
	leave.pressed.connect(exit_game)
	row.add_child(leave)

	return row


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(label, font_size)
	return label


func _apply_font(control: Control, font_size: int) -> void:
	if _font == null:
		return
	control.add_theme_font_override("font", _font)
	control.add_theme_font_size_override("font_size", font_size)


func _update_hud() -> void:
	if hud_moves:
		hud_moves.text = "步数 %d" % moves
	if hud_pairs:
		hud_pairs.text = "配对 %d/%d" % [matched_pairs, PAIR_COUNT]
	_update_time_label()


func _update_time_label() -> void:
	if hud_time == null:
		return
	var total := int(elapsed)
	hud_time.text = "用时 %02d:%02d" % [total / 60, total % 60]


func _show_status(text: String, color: Color) -> void:
	if status_label == null:
		return
	status_label.text = text
	status_label.add_theme_color_override("font_color", color)


## 底部常驻的操作提示
func _reset_status() -> void:
	if status_label == null:
		return
	status_label.text = "点开两张相同的物件 · R 重来 · Esc 离开"
	status_label.add_theme_color_override("font_color", MinigameUI.INK_FAINT)


func _refresh_views() -> void:
	for view in _views:
		var idx: int = view.index
		view.symbol = cards[idx] if idx < cards.size() else 0
		view.done = matched[idx]
		view.set_face(face_up[idx], true)
		view.queue_redraw()


# ---------------------------------------------------------------- 卡牌绘制

## 单张卡牌。自己处理点击与绘制，外层只管状态。
class CardView extends Control:
	var index := 0
	var symbol := 0
	var up := false
	var done := false
	var hovered := false
	var font: Font
	var on_press: Callable
	## 0 → 1 的翻转进度，用来做横向压扁动画
	var flip_t := 1.0

	func _ready() -> void:
		custom_minimum_size = MemoryLantern.CARD_SIZE
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(_on_hover.bind(true))
		mouse_exited.connect(_on_hover.bind(false))

	func _on_hover(state: bool) -> void:
		hovered = state
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if on_press.is_valid():
				on_press.call(index)
			accept_event()

	## 外部改状态时调用；animate 为 true 则播一次翻转动画
	func set_face(new_up: bool, animate: bool) -> void:
		var changed := new_up != up
		up = new_up
		if changed and animate:
			flip_t = 0.0
			var tw := create_tween()
			tw.tween_method(_set_flip, 0.0, 1.0, MemoryLantern.FLIP_TIME)
		else:
			flip_t = 1.0
			queue_redraw()

	func _set_flip(value: float) -> void:
		flip_t = value
		queue_redraw()

	func _draw() -> void:
		var tint: Color = MemoryLantern.TINTS[symbol % MemoryLantern.TINTS.size()]
		var squeeze := absf(1.0 - 2.0 * flip_t)
		var sx := maxf(squeeze, 0.06)
		var full := Rect2(Vector2.ZERO, size)
		var rect := Rect2(
			Vector2(full.position.x + full.size.x * (1.0 - sx) * 0.5, full.position.y),
			Vector2(full.size.x * sx, full.size.y)
		)

		# 牌面：正面是受光的绢，背面是夜色绢，翻开的瞬间有明显提亮
		var bg: Color
		var border: Color
		if done:
			bg = CARD_FRONT.lerp(tint, 0.12)
			border = MinigameUI.JADE.darkened(0.10)
		elif up:
			bg = CARD_FRONT
			border = tint.lerp(MinigameUI.INK, 0.18)
		else:
			bg = CARD_BACK
			border = MinigameUI.GOLD if hovered else Color(MinigameUI.GOLD.r, MinigameUI.GOLD.g, MinigameUI.GOLD.b, 0.55)
		if hovered and not up:
			bg = bg.lightened(0.08)

		_draw_card_base(rect, bg, border)

		# 压扁过度时省掉内部细节，避免糊成一团
		if sx < 0.35:
			return

		var center := rect.get_center()
		if up:
			_draw_front(rect, tint, center, sx)
		else:
			_draw_back(rect, center)


	func _draw_card_base(rect: Rect2, bg: Color, border: Color) -> void:
		# 一层很淡的投影，让牌从绢面上「浮」起来
		var shadow := StyleBoxFlat.new()
		shadow.bg_color = Color(0.24, 0.15, 0.26, 0.18)
		shadow.set_corner_radius_all(4)
		draw_style_box(shadow, Rect2(rect.position + Vector2(1.5, 2.5), rect.size))

		var box := StyleBoxFlat.new()
		box.bg_color = bg
		box.border_color = border
		box.set_border_width_all(2)
		box.set_corner_radius_all(3)
		draw_style_box(box, rect)

		# 内框：一圈墨线，像纸牌压出来的边
		var inner := rect.grow(-5.0)
		if inner.size.x > 6.0 and inner.size.y > 6.0:
			var line := StyleBoxFlat.new()
			line.draw_center = false
			line.border_color = Color(border.r, border.g, border.b, 0.55)
			line.set_border_width_all(1)
			line.set_corner_radius_all(2)
			draw_style_box(line, inner)


	## 背面：夜色绢上的一盏暖灯，是这套牌唯一的暖光
	func _draw_back(rect: Rect2, center: Vector2) -> void:
		var gold := MinigameUI.GOLD
		var w := rect.size.x * 0.58
		var h := rect.size.y * 0.46
		var top := center.y - h * 0.5
		var bottom := center.y + h * 0.5

		# 灯火的光晕：落在夜色绢面上，这盏灯才是「亮着的」
		for i in range(18):
			var t := 1.0 - float(i) / 18.0
			draw_circle(center, rect.size.x * 0.78 * t, Color(1.0, 0.70, 0.34, 0.036))

		# 提绳与挂环
		var hook_y := rect.position.y + 4.5
		draw_line(
			Vector2(center.x, hook_y),
			Vector2(center.x, top - rect.size.y * 0.10),
			Color(gold.r, gold.g, gold.b, 0.45),
			1.0
		)
		draw_circle(Vector2(center.x, hook_y + 1.8), 1.7, Color(gold.r, gold.g, gold.b, 0.55))

		# 灯身：鼓腹轮廓 + 竖向受光（上亮下暗），一层就够，叠第二层会出横纹
		var steps := 40
		var lit := Color(1.0, 0.91, 0.72)
		var deep := Color(0.78, 0.50, 0.26)
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			pts.append(Vector2(center.x - w * 0.5 * _barrel_half(t), top + h * t))
			cols.append(lit.lerp(deep, t))
		for i in range(steps, -1, -1):
			var t := float(i) / float(steps)
			pts.append(Vector2(center.x + w * 0.5 * _barrel_half(t), top + h * t))
			cols.append(lit.lerp(deep, t))
		draw_polygon(pts, cols)

		# 轮廓：细金线，开启抗锯齿，鼓腹才不会出现折角
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color(gold.r, gold.g, gold.b, 0.85), 1.2, true)

		# 骨架：顺着鼓腹走的两道弧，压在灯身上是暗线
		for ratio: float in [-0.54, 0.54]:
			var rib := PackedVector2Array()
			for i in range(13):
				var t := float(i) / 12.0
				rib.append(Vector2(center.x + w * 0.5 * _barrel_half(t) * ratio, top + h * t))
			draw_polyline(rib, Color(0.52, 0.33, 0.16, 0.44), 1.0, true)

		# 灯头 / 灯脚的梯形压边
		_draw_cap(Vector2(center.x, top), w * 0.90, 5.0, gold)
		_draw_cap(Vector2(center.x, bottom), w * 0.90, 5.0, gold)

		# 流苏：一个结 + 三根散穗
		var tassel_y := bottom + 5.0
		var tassel_len := rect.size.y * 0.085
		draw_line(
			Vector2(center.x, tassel_y),
			Vector2(center.x, tassel_y + tassel_len),
			Color(gold.r, gold.g, gold.b, 0.60),
			1.2
		)
		draw_circle(Vector2(center.x, tassel_y + tassel_len * 0.45), 1.5, Color(gold.r, gold.g, gold.b, 0.70))
		for k: int in [-1, 0, 1]:
			draw_line(
				Vector2(center.x, tassel_y + tassel_len * 0.95),
				Vector2(center.x + float(k) * 3.2, tassel_y + tassel_len * 2.2),
				Color(gold.r, gold.g, gold.b, 0.45),
				1.0,
				true
			)

	## 鼓腹的半宽系数：t 为 0..1 的纵向位置，中间最宽
	func _barrel_half(t: float) -> float:
		return 0.56 + 0.44 * sin(PI * t)

	## 灯头 / 灯脚的梯形压边
	func _draw_cap(at: Vector2, w: float, h: float, gold: Color) -> void:
		var pts := PackedVector2Array([
			Vector2(at.x - w * 0.5, at.y - h * 0.5),
			Vector2(at.x + w * 0.5, at.y - h * 0.5),
			Vector2(at.x + w * 0.36, at.y + h * 0.5),
			Vector2(at.x - w * 0.36, at.y + h * 0.5),
		])
		draw_colored_polygon(pts, Color(gold.r, gold.g, gold.b, 0.85))


	## 正面：淡彩圆 + 墨彩图案 + 名称
	func _draw_front(rect: Rect2, tint: Color, center: Vector2, sx: float) -> void:
		var bg := CARD_FRONT
		if done:
			bg = CARD_FRONT.lerp(tint, 0.12)
		var icon_center := center + Vector2(0, -rect.size.y * 0.08)
		var radius := rect.size.x * 0.34
		draw_circle(icon_center, radius, Color(tint.r, tint.g, tint.b, 0.16))
		draw_arc(icon_center, radius, 0.0, TAU, 32, Color(tint.r, tint.g, tint.b, 0.34), 1.0, true)
		MemoryLantern.draw_symbol(self, symbol, icon_center, radius * 0.92, tint, bg)

		if font != null and sx > 0.75:
			var text: String = MemoryLantern.SYMBOLS[symbol % MemoryLantern.SYMBOLS.size()]
			var width := rect.size.x
			draw_string(
				font,
				Vector2(rect.position.x, rect.end.y - 12.0),
				text,
				HORIZONTAL_ALIGNMENT_CENTER,
				width,
				13,
				MinigameUI.INK
			)


# ---------------------------------------------------------------- 图案矢量绘制

## 把八种记忆物件画成图形，不依赖字体也能认牌
## void_color 用于"挖空"（玉佩中心、铜钱方孔），穿成卡面底色
static func draw_symbol(canvas: CanvasItem, symbol: int, center: Vector2, radius: float, color: Color, void_color: Color = MinigameUI.PAPER_WARM) -> void:
	match symbol % 8:
		0:
			_draw_peach(canvas, center, radius, color)
		1:
			_draw_bookmark(canvas, center, radius, color)
		2:
			_draw_jade(canvas, center, radius, color, void_color)
		3:
			_draw_book(canvas, center, radius, color)
		4:
			_draw_bamboo(canvas, center, radius, color)
		5:
			_draw_fan(canvas, center, radius, color)
		6:
			_draw_cup(canvas, center, radius, color)
		7:
			_draw_coin(canvas, center, radius, color, void_color)


## 桃花：五瓣 + 花心
static func _draw_peach(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	for i in range(5):
		var angle := -PI * 0.5 + TAU * float(i) / 5.0
		var petal := center + Vector2(cos(angle), sin(angle)) * r * 0.52
		canvas.draw_circle(petal, r * 0.42, Color(color.r, color.g, color.b, 0.85))
	canvas.draw_circle(center, r * 0.20, MinigameUI.GOLD)


## 书签：长方形 + 底部 V 形缺口
static func _draw_bookmark(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var w := r * 0.62
	var h := r * 1.30
	var top := center - Vector2(w * 0.5, h * 0.5)
	var pts := PackedVector2Array([
		top,
		top + Vector2(w, 0),
		top + Vector2(w, h),
		top + Vector2(w * 0.5, h - r * 0.34),
		top + Vector2(0, h),
	])
	canvas.draw_colored_polygon(pts, color)
	canvas.draw_line(top + Vector2(w * 0.5, 0), top + Vector2(w * 0.5, h * 0.62), Color(0, 0, 0, 0.22), 1.0)


## 玉佩：实心玉璧（圆孔）+ 穗子——实心玉盘，与空心铜钱区分
static func _draw_jade(canvas: CanvasItem, center: Vector2, r: float, color: Color, void_color: Color) -> void:
	var disc_center := center - Vector2(0, r * 0.16)
	canvas.draw_circle(disc_center, r * 0.74, color)
	canvas.draw_circle(disc_center, r * 0.24, void_color)
	canvas.draw_arc(disc_center, r * 0.74, 0.0, TAU, 28, color.lightened(0.30), maxf(1.0, r * 0.08))
	canvas.draw_line(
		disc_center + Vector2(0, r * 0.76),
		disc_center + Vector2(0, r * 1.30),
		color.darkened(0.10),
		maxf(1.5, r * 0.11)
	)


## 古书：函套 + 书脊线
static func _draw_book(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var w := r * 1.26
	var h := r * 1.02
	var rect := Rect2(center - Vector2(w, h) * 0.5, Vector2(w, h))
	canvas.draw_rect(rect, color, true)
	canvas.draw_rect(rect, Color(0, 0, 0, 0.28), false, 1.0)
	var spine := w * 0.22
	canvas.draw_rect(Rect2(rect.position, Vector2(spine, h)), Color(0, 0, 0, 0.30), true)
	for i in range(2):
		var y := rect.position.y + h * (0.34 + 0.26 * float(i))
		canvas.draw_line(Vector2(rect.position.x + spine + 2.0, y), Vector2(rect.end.x - 3.0, y), Color(0, 0, 0, 0.24), 1.5)


## 竹简：几根并排竹片 + 两道编绳
static func _draw_bamboo(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var slips := 4
	var slip_w := r * 0.26
	var gap := r * 0.07
	var total := float(slips) * slip_w + float(slips - 1) * gap
	var height := r * 1.46
	var left := center.x - total * 0.5
	var top := center.y - height * 0.5
	for i in range(slips):
		var x := left + float(i) * (slip_w + gap)
		var rect := Rect2(x, top, slip_w, height)
		var box := StyleBoxFlat.new()
		box.bg_color = color
		box.set_corner_radius_all(int(slip_w * 0.42))
		canvas.draw_style_box(box, rect)
		canvas.draw_line(Vector2(x + slip_w * 0.5, top + 2.0), Vector2(x + slip_w * 0.5, top + height - 2.0), Color(0, 0, 0, 0.16), 1.0)
	for i in range(2):
		var y := top + height * (0.26 + 0.48 * float(i))
		canvas.draw_line(Vector2(left - 1.5, y), Vector2(left + total + 1.5, y), color.darkened(0.45), 2.0)


## 折扇：扇形 + 扇骨
static func _draw_fan(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var pivot := center + Vector2(0, r * 0.62)
	var radius := r * 1.18
	var start := -PI * 0.78
	var end := -PI * 0.22
	var pts := PackedVector2Array([pivot])
	var steps := 12
	for i in range(steps + 1):
		var a := lerpf(start, end, float(i) / float(steps))
		pts.append(pivot + Vector2(cos(a), sin(a)) * radius)
	canvas.draw_colored_polygon(pts, Color(color.r, color.g, color.b, 0.9))
	for i in range(3):
		var a := lerpf(start, end, 0.16 + 0.34 * float(i))
		canvas.draw_line(pivot, pivot + Vector2(cos(a), sin(a)) * radius, Color(0, 0, 0, 0.22), 1.0)


## 茶盏：杯身 + 托 + 热气
static func _draw_cup(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var top_y := center.y - r * 0.36
	var bottom_y := center.y + r * 0.34
	var top_w := r * 0.94
	var bottom_w := r * 0.62
	var pts := PackedVector2Array([
		Vector2(center.x - top_w, top_y),
		Vector2(center.x + top_w, top_y),
		Vector2(center.x + bottom_w, bottom_y),
		Vector2(center.x - bottom_w, bottom_y),
	])
	canvas.draw_colored_polygon(pts, color)
	canvas.draw_line(Vector2(center.x - top_w * 1.16, bottom_y + r * 0.16), Vector2(center.x + top_w * 1.16, bottom_y + r * 0.16), color.darkened(0.2), maxf(1.5, r * 0.10))
	for i in range(2):
		var x := center.x + (-0.34 if i == 0 else 0.30) * r
		canvas.draw_arc(Vector2(x, top_y - r * 0.30), r * 0.18, PI * 0.15, PI * 0.85, 8, Color(color.r, color.g, color.b, 0.55), 1.5)


## 铜钱：空心圆环 + 方孔——空心轮廓，与实心玉佩区分
static func _draw_coin(canvas: CanvasItem, center: Vector2, r: float, color: Color, void_color: Color) -> void:
	canvas.draw_arc(center, r * 0.80, 0.0, TAU, 32, color, maxf(2.0, r * 0.22))
	var hole := r * 0.28
	canvas.draw_rect(Rect2(center - Vector2(hole, hole), Vector2(hole * 2.0, hole * 2.0)), void_color, true)
	canvas.draw_rect(Rect2(center - Vector2(hole, hole), Vector2(hole * 2.0, hole * 2.0)), color.darkened(0.20), false, 1.5)
