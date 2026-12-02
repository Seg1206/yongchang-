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

## 卡面尺寸与间距（4 × 4 共 323 × 395，适配 1080 × 608 的项目窗口）
const CARD_SIZE := Vector2(74.0, 92.0)
const CARD_GAP := 9

## 不匹配时翻回的停留时间（含轻晃）
const FLIP_BACK_DELAY := 0.78
## 最后一对配对成功到通关演出的停顿
const WIN_DELAY := 0.45
## 单张卡翻转动画时长：放大 → 翻转 → 复原
const FLIP_TIME := 0.33
## 通关演出总时长
const VICTORY_TIME := 3.0
## 顶部数据条宽度
const HUD_WIDTH := 396.0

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

## 牌面：正面是宣纸，背面是暮紫绢
const CARD_FRONT := Color("#F5E9D6")
const CARD_BACK := Color("#3B3352")
const CARD_BACK_DEEP := Color("#241E33")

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
var bgm: MinigameBgm
var result_panel: MinigameResultPanel
## 本次会话是否通关过：重开后仍保留，避免手滑重玩把进度弄丢
var _ever_won := false

var stat_moves: StatDisplay
var stat_pairs: StatDisplay
var stat_time: StatDisplay
var status_label: Label
var grid: GridContainer

## 界面分层（由下到上）：背景 → 压暗层 → 内容 → 火花 → 题句
var ui_root: Control
var hint_label: Label
var action_row: Control
var dim: VictoryDim
var spark: SparkLayer
var vtext: VictoryText
var back_button: AncientButton

## 通关演出进度，< 0 表示没在演出
var _victory_t := -1.0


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
	_victory_t = -1.0

	if dim != null:
		dim.progress = 0.0
		dim.visible = false
	if vtext != null:
		vtext.visible = false
		vtext.progress = 0.0
	if spark != null:
		spark.clear()
	if status_label != null:
		status_label.modulate = Color(1, 1, 1, 1)

	face_up.clear()
	matched.clear()
	for _i in range(CARD_COUNT):
		face_up.append(false)
		matched.append(false)

	_generate_deck()
	_refresh_views(false)
	_update_hud()
	_reset_status()
	_deal_animation()
	set_process(true)
	if bgm != null:
		bgm.open("memory")


func pause_game() -> void:
	paused = true
	set_process(false)
	if bgm != null:
		bgm.duck(true)


func resume_game() -> void:
	paused = false
	set_process(game_active and not completed)
	if bgm != null:
		bgm.duck(false)


func exit_game() -> void:
	if result_panel != null and result_panel.is_showing():
		_on_result_exit()
		return
	game_active = false
	_epoch += 1
	set_process(false)
	if bgm != null:
		bgm.close()
	if result_panel != null:
		result_panel.dismiss()
	# 本次会话赢过就直接按通关上报，否则算放弃
	if _ever_won:
		emit_signal("game_finished", GAME_ID, true)
	else:
		emit_signal("game_exited", GAME_ID)


## 被管理器 queue_free 时兜底，别让曲子留在管理器上继续响
func _exit_tree() -> void:
	if bgm != null and not bgm.is_closing():
		bgm.close()


func _process(delta: float) -> void:
	if _victory_t >= 0.0:
		if _victory_t < 1.0:
			_victory_t = minf(1.0, _victory_t + delta / VICTORY_TIME)
			if dim != null:
				dim.progress = _victory_t
			if vtext != null:
				vtext.progress = _victory_t
			if _victory_t >= 1.0:
				_finish_victory()
		return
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

	# 配对成功的四处小动作：边缘金光（卡牌自己做）、上浮、光点连线、花瓣散开
	if spark != null:
		var ca := _card_center(a)
		var cb := _card_center(b)
		spark.burst(ca, 6, AncientTheme.LAMP, 24.0)
		spark.burst(cb, 6, AncientTheme.LAMP, 24.0)
		spark.link(ca, cb, 6)
		spark.petals(ca.lerp(cb, 0.5), 8, AncientTheme.BLUSH)

	_check_win()


func _reject_pair(a: int, b: int) -> void:
	busy = true
	_play("error")
	var epoch := _epoch
	# 先晃一晃，红边微光慢慢暗下去，再翻回背面（不震屏）
	for idx: int in [a, b]:
		if idx >= 0 and idx < _views.size():
			_views[idx].reject()
	await get_tree().create_timer(FLIP_BACK_DELAY).timeout
	if epoch != _epoch or not game_active:
		return
	face_up[a] = false
	face_up[b] = false
	_picked.clear()
	_refresh_views()
	busy = false


func _check_win() -> void:
	if matched_pairs < PAIR_COUNT or completed:
		return
	completed = true
	game_active = false
	_ever_won = true
	_update_hud()
	_show_status("八段旧事都记起来了", AncientTheme.LAMP)
	_play("win")
	var epoch := _epoch
	await get_tree().create_timer(WIN_DELAY).timeout
	if epoch != _epoch:
		return
	_start_victory()


## 通关演出：背景暗下，卡牌依次点亮，光点向中间汇聚，最后浮出题句
func _start_victory() -> void:
	_victory_t = 0.0
	if bgm != null:
		bgm.duck(true)
	if dim != null:
		dim.visible = true
		dim.progress = 0.0
	if vtext != null:
		vtext.visible = true
		vtext.progress = 0.0

	for i in range(_views.size()):
		var view: Control = _views[i]
		var tw := create_tween()
		tw.tween_interval(0.05 + 0.055 * float(i))
		tw.tween_method(Callable(view, "_set_lit"), 0.0, 1.0, 0.45)

	if spark != null:
		spark.converge(_stage_center(), 40)

	# 旧物慢慢退到暗处，只留一句话
	if ui_root != null:
		var fade := create_tween()
		fade.tween_interval(VICTORY_TIME * 0.46)
		fade.tween_property(ui_root, "modulate:a", 0.14, VICTORY_TIME * 0.24)


func _finish_victory() -> void:
	_victory_t = -1.0
	if dim != null:
		dim.visible = false
	if vtext != null:
		vtext.visible = false
	if spark != null:
		spark.clear()
	if ui_root != null:
		ui_root.modulate = Color(1, 1, 1, 1)
	_show_result()


## 舞台中心（全屏坐标系），通关演出的汇聚点
func _stage_center() -> Vector2:
	var vp := get_viewport_rect().size
	return Vector2(vp.x * 0.5, vp.y * 0.46)


## 某张牌在全屏坐标系里的中心点
func _card_center(index: int) -> Vector2:
	if index < 0 or index >= _views.size():
		return _stage_center()
	var view: Control = _views[index]
	var p := view.get_global_rect().get_center()
	if spark != null:
		p = spark.get_global_transform().affine_inverse() * p
	return p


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
	if bgm != null:
		bgm.close()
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
	# 深夜书房：左侧雕花木窗与暖灯，右侧月洞窗外的江南灯火
	add_child(StudyScene.new())

	var petals := AmbientParticles.new()
	petals.kind = AmbientParticles.Kind.DUST
	petals.area = Rect2(Vector2.ZERO, Vector2(1080, 608))
	petals.density = 0.5
	petals.tint = AncientTheme.LAMP
	add_child(petals)

	# 压暗层：在背景之上、内容之下，通关时才现身
	dim = VictoryDim.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = false
	add_child(dim)

	_font = AncientTheme.body_font()

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	ui_root = center

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)

	var title := GameTitle.new()
	title.text = "灯下旧事"
	title.font_size = 23
	title.spacing = 6.0
	title.ornament_length = 96.0
	title.custom_minimum_size = Vector2(0, 42)
	column.add_child(title)

	column.add_child(_build_hud())

	# 数据条与牌阵之间留一道呼吸，否则牌沿会顶在条子的下边框上
	var hud_gap := Control.new()
	hud_gap.custom_minimum_size = Vector2(0, 7)
	hud_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(hud_gap)

	grid = GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", CARD_GAP)
	grid.add_theme_constant_override("v_separation", CARD_GAP)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# 竖向也居中不撑满，否则行距会被容器拉伸得一行比一行宽
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_child(grid)

	_views.clear()
	for i in range(CARD_COUNT):
		var view := CardView.new()
		view.index = i
		view.font = _font
		view.on_press = reveal
		grid.add_child(view)
		_views.append(view)

	hint_label = _make_label(" ", AncientTheme.F_HINT + 1, AncientTheme.TEXT_SOFT)
	hint_label.custom_minimum_size = Vector2(0, 15)
	status_label = hint_label
	column.add_child(hint_label)
	_reset_status()

	action_row = _build_buttons()
	column.add_child(action_row)

	# 右上返回：独立于居中列，钉在屏幕角上
	back_button = AncientButton.new()
	back_button.text = "返 回"
	back_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	back_button.offset_left = -102.0
	back_button.offset_top = 16.0
	back_button.offset_right = -18.0
	back_button.offset_bottom = 48.0
	back_button.pressed.connect(exit_game)
	add_child(back_button)

	# 火花层与题句层压在最上面
	spark = SparkLayer.new()
	spark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(spark)

	vtext = VictoryText.new()
	vtext.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vtext.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vtext.visible = false
	add_child(vtext)

	# 音效、背景乐与结算面板：最后添加，保证面板盖在所有内容之上
	sfx = MinigameSfx.new()
	add_child(sfx)

	bgm = MinigameBgm.attach(self)

	result_panel = MinigameResultPanel.new()
	result_panel.retry_pressed.connect(_on_result_retry)
	result_panel.exit_pressed.connect(_on_result_exit)
	add_child(result_panel)


func _build_hud() -> Control:
	var panel := AncientPanel.new()
	panel.cut = 7.0
	panel.header_h = 0.0
	panel.pad = Vector4(10.0, 6.0, 10.0, 6.0)
	panel.custom_minimum_size = Vector2(HUD_WIDTH, 38)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	panel.body.add_child(row)

	stat_moves = _make_stat(row, "步数", StatDisplay.Kind.NONE)
	stat_pairs = _make_stat(row, "配对", StatDisplay.Kind.NONE)
	stat_time = _make_stat(row, "用时", StatDisplay.Kind.NONE)
	return panel


## 三项数据共用宽度，靠 StatDisplay 自绘标签与数值
func _make_stat(parent: Node, text: String, kind: StatDisplay.Kind) -> StatDisplay:
	var stat := StatDisplay.new()
	stat.label = text
	stat.kind = kind
	stat.compact = true
	stat.show_bar = false
	# 条子只有 38px 高，上下两行会撞，改单行「标签 数值」
	stat.inline = true
	stat.custom_minimum_size = Vector2((HUD_WIDTH - 26.0) / 3.0, 26)
	stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(stat)
	return stat


func _build_buttons() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER

	var restart := AncientButton.new()
	restart.text = "重 新 开 始"
	restart.custom_minimum_size = Vector2(120, 32)
	restart.pressed.connect(start_game)
	row.add_child(restart)

	var leave := AncientButton.new()
	leave.text = "收 起 灯"
	leave.accent = AncientTheme.ROUGE
	leave.custom_minimum_size = Vector2(120, 32)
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
	if stat_moves != null:
		stat_moves.value = str(moves)
	if stat_pairs != null:
		stat_pairs.value = "%d / %d" % [matched_pairs, PAIR_COUNT]
	_update_time_label()


func _update_time_label() -> void:
	if stat_time == null:
		return
	stat_time.value = AncientTheme.format_time(elapsed)


func _show_status(text: String, color: Color) -> void:
	if status_label == null:
		return
	status_label.text = text
	status_label.add_theme_color_override("font_color", color)


## 底部常驻的操作提示
func _reset_status() -> void:
	if status_label == null:
		return
	status_label.text = "点开两张相同的旧物 · R 重来 · Esc 离开"
	status_label.add_theme_color_override("font_color", AncientTheme.TEXT_SOFT)


## 开局：卡牌依次落下，像被人一张张摆到桌上
func _deal_animation() -> void:
	for i in range(_views.size()):
		var view: Control = _views[i]
		view.lit = 0.0
		view.glow = 0.0
		view.lift = 0.0
		view.shake = 0.0
		view.flip = 1.0
		view.appear = 0.0
		view.queue_redraw()
		var tw := create_tween()
		tw.tween_interval(0.02 * float(i))
		tw.tween_method(Callable(view, "_set_appear"), 0.0, 1.0, 0.26)


func _refresh_views(animate: bool = true) -> void:
	for view in _views:
		var idx: int = view.index
		view.symbol = cards[idx] if idx < cards.size() else 0
		view.done = matched[idx]
		view.set_face(face_up[idx], animate)
		view.queue_redraw()


# ---------------------------------------------------------------- 卡牌绘制

## 单张卡牌：翻面、晃动、上浮、点亮全部自己处理，外层只改状态
class CardView extends Control:
	const PAPER := Color("#F5E9D6")
	const GOLD := Color("#D9B782")
	const LAMP := Color("#FFD79A")

	var index := 0
	var symbol := 0
	var up := false
	var done := false:
		set(value):
			if done == value:
				return
			done = value
			if value:
				on_matched()
			else:
				lift = 0.0
				glow = 0.0
				queue_redraw()
	var hovered := false
	var font: Font
	var on_press: Callable

	## 翻转进度 0 → 1，1 为静止；到 0.5 时才换面
	var flip := 1.0
	## 配对成功的上浮与边光
	var lift := 0.0
	var glow := 0.0
	## 配对失败的轻晃相位
	var shake := 0.0
	## 通关演出：逐张点亮
	var lit := 0.0
	## 入场
	var appear := 1.0

	var _pending_up := false
	var _flip_tween: Tween
	var _fx_tween: Tween
	var _shake_tween: Tween
	var _lit_tween: Tween
	var _appear_tween: Tween

	func _ready() -> void:
		custom_minimum_size = MemoryLantern.CARD_SIZE
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(_on_hover.bind(true))
		mouse_exited.connect(_on_hover.bind(false))

	func _on_hover(state: bool) -> void:
		if hovered == state:
			return
		hovered = state
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if on_press.is_valid():
				on_press.call(index)
			accept_event()

	## 外部改状态时调用；animate 为 true 则播一次完整翻转
	func set_face(new_up: bool, animate: bool) -> void:
		if new_up == up:
			return
		# 已在翻往同一个面，不要重启动画
		if _flip_tween != null and _flip_tween.is_valid() and _pending_up == new_up:
			return
		if not animate:
			up = new_up
			flip = 1.0
			queue_redraw()
			return
		_pending_up = new_up
		flip = 0.0
		if _flip_tween != null and _flip_tween.is_valid():
			_flip_tween.kill()
		_flip_tween = create_tween()
		_flip_tween.tween_method(_set_flip, 0.0, 1.0, MemoryLantern.FLIP_TIME)

	func _set_flip(value: float) -> void:
		flip = value
		# 翻到中间那一刻换面，正面与背面才接得上
		if value >= 0.5 and up != _pending_up:
			up = _pending_up
			if up and not done:
				_play_paper()
		queue_redraw()

	## 翻到正面时的一点纸声（借共用的音效播放器）
	func _play_paper() -> void:
		var host := get_parent()
		while host != null and not host.has_method("_play"):
			host = host.get_parent()
		if host != null:
			host.call("_play", "flip", -6.0)

	func _set_lit(value: float) -> void:
		lit = value
		queue_redraw()

	func _set_appear(value: float) -> void:
		appear = value
		modulate.a = clampf(value * 1.15, 0.0, 1.0)
		queue_redraw()

	## 配对成功：上浮 + 边光亮起 + 一点余辉
	func on_matched() -> void:
		if _fx_tween != null and _fx_tween.is_valid():
			_fx_tween.kill()
		_fx_tween = create_tween()
		_fx_tween.set_parallel(true)
		_fx_tween.tween_method(_set_lift, lift, 1.0, 0.22)
		_fx_tween.tween_method(_set_glow, glow, 1.0, 0.20)
		_fx_tween.chain().tween_method(_set_glow, 1.0, 0.55, 0.55)

	func _set_lift(v: float) -> void:
		lift = v
		queue_redraw()

	func _set_glow(v: float) -> void:
		glow = v
		queue_redraw()

	## 配对失败：左右轻晃，边上一圈低饱和红，不震屏
	func reject() -> void:
		if _shake_tween != null and _shake_tween.is_valid():
			_shake_tween.kill()
		shake = 0.0
		_set_glow(0.0)
		_shake_tween = create_tween()
		_shake_tween.tween_method(_set_shake, 0.0, 1.0, 0.34)

	func _set_shake(v: float) -> void:
		shake = v
		queue_redraw()

	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return

		# 横向压扁：0 与 1 时都是满宽，中间归零
		var sx := maxf(0.03, absf(cos(PI * flip)))
		# 翻牌时整体放大到 1.04，悬停再多一点点
		var grow := (1.0 + 0.04 * sin(PI * flip)) * lerpf(0.88, 1.0, clampf(appear, 0.0, 1.0))
		if hovered and not done and flip >= 1.0:
			grow += 0.022

		var off := Vector2(0.0, -3.2 * lift)
		if shake > 0.0:
			off.x += sin(shake * PI * 6.0) * 3.4 * (1.0 - shake)

		draw_set_transform(size * 0.5 + off, 0.0, Vector2(sx * grow, grow))
		var rect := Rect2(-size.x * 0.5, -size.y * 0.5, size.x, size.y)
		if up:
			_draw_front(rect)
		else:
			_draw_back(rect)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# ------------------------------------------------------------ 背面

	## 背面：暮紫绢底 + 双层香槟金边 + 四角花纹 + 中央宫灯
	func _draw_back(rect: Rect2) -> void:
		# 投影
		var shadow := StyleBoxFlat.new()
		shadow.bg_color = Color(0.03, 0.02, 0.06, 0.42)
		shadow.set_corner_radius_all(3)
		draw_style_box(shadow, Rect2(rect.position + Vector2(0.0, 2.2), rect.size))

		# 底板
		var base := StyleBoxFlat.new()
		base.bg_color = MemoryLantern.CARD_BACK
		base.border_color = Color(0.05, 0.04, 0.08, 0.75)
		base.set_border_width_all(1)
		base.set_corner_radius_all(3)
		draw_style_box(base, rect)

		# 竖向光影：上缘受光、下缘沉下去
		var inner := rect.grow(-2.0)
		AncientDecor.vgrad(self, inner, Color(0.36, 0.31, 0.48, 0.60), Color(0.08, 0.06, 0.13, 0.72))
		# 中央一团极淡的暖光，是灯照在绢上的余晖
		AncientDecor.soft_glow(self, Vector2(0.0, rect.size.y * 0.04), rect.size.x * 0.62, AncientTheme.LAMP, 10, 0.012)

		# 绢纹：横一层竖一层，破掉整块纯色
		var y := inner.position.y + 2.0
		while y < inner.end.y - 1.0:
			draw_line(Vector2(inner.position.x + 1.0, y), Vector2(inner.end.x - 1.0, y), Color(1.0, 0.92, 0.82, 0.030), 1.0)
			y += 3.0
		var x := inner.position.x + 3.0
		while x < inner.end.x - 1.0:
			draw_line(Vector2(x, inner.position.y + 1.0), Vector2(x, inner.end.y - 1.0), Color(1.0, 0.92, 0.82, 0.020), 1.0)
			x += 4.0

		# 四边压暗，牌面才有厚度
		AncientDecor.vgrad(self, Rect2(inner.position.x, inner.position.y, inner.size.x, 9.0),
			Color(0.04, 0.03, 0.07, 0.42), Color(0, 0, 0, 0))
		AncientDecor.vgrad(self, Rect2(inner.position.x, inner.end.y - 9.0, inner.size.x, 9.0),
			Color(0, 0, 0, 0), Color(0.03, 0.02, 0.05, 0.42))

		# 双层香槟金边
		var out_line := rect.grow(-2.5)
		draw_rect(out_line, AncientTheme.alpha(GOLD, 0.92 if hovered else 0.78), false, 1.3)
		draw_rect(out_line.grow(-1.0), AncientTheme.alpha(GOLD, 0.24), false, 0.8)
		var in_line := rect.grow(-6.0)
		draw_rect(in_line, AncientTheme.alpha(GOLD, 0.46), false, 1.0)

		# 四角：一小段回纹，卡小，用两折就够
		var c := AncientTheme.alpha(GOLD, 0.52)
		var t := 7.0
		AncientDecor.fret_corner(self, Vector2(out_line.position.x, out_line.position.y), t, Vector2(1, 1), c, 0.9)
		AncientDecor.fret_corner(self, Vector2(out_line.end.x, out_line.position.y), t, Vector2(-1, 1), c, 0.9)
		AncientDecor.fret_corner(self, Vector2(out_line.end.x, out_line.end.y), t, Vector2(-1, -1), c, 0.9)
		AncientDecor.fret_corner(self, Vector2(out_line.position.x, out_line.end.y), t, Vector2(1, -1), c, 0.9)

		# 中央宫灯
		_draw_lantern(Vector2(0.0, -2.0), rect.size.x * 0.24)

		# 底部一线金，像牌脚的包边
		draw_line(
			Vector2(rect.position.x + 6.0, rect.end.y - 4.0),
			Vector2(rect.end.x - 6.0, rect.end.y - 4.0),
			AncientTheme.alpha(GOLD, 0.34),
			1.0
		)

	## 卡背中央的宫灯：纸面 + 骨架 + 内光源 + 光晕 + 流苏
	func _draw_lantern(center: Vector2, r: float) -> void:
		var warm := AncientTheme.LAMP
		# 光晕：灯周围一圈暖，最外几乎看不见
		AncientDecor.soft_glow(self, center, r * 2.4, warm, 14, 0.014)

		var w := r * 1.42
		var h := r * 1.80
		var top := center.y - h * 0.5

		# 提绳与挂钩
		draw_line(Vector2(center.x, top - r * 0.58), Vector2(center.x, top - r * 0.06), AncientTheme.alpha(GOLD, 0.55), 0.9, true)
		draw_arc(Vector2(center.x, top - r * 0.66), r * 0.12, 0.0, TAU, 10, AncientTheme.alpha(GOLD, 0.62), 0.8, true)

		# 灯身：上下收、中间鼓，竖向由米白过渡到暖橙
		var steps := 18
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var lit_col := Color(1.0, 0.95, 0.80)
		var deep := Color(0.92, 0.58, 0.28)
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			pts.append(Vector2(center.x - w * 0.5 * (0.68 + 0.32 * sin(PI * t)), top + h * t))
			cols.append(lit_col.lerp(deep, t * 0.92))
		for i in range(steps, -1, -1):
			var t := float(i) / float(steps)
			pts.append(Vector2(center.x + w * 0.5 * (0.68 + 0.32 * sin(PI * t)), top + h * t))
			cols.append(lit_col.lerp(deep, t * 0.92))
		draw_polygon(pts, cols)

		# 纸纤维：几道极淡的横线，灯才不像一块塑料
		var y := top + 2.0
		while y < top + h - 1.5:
			var t2 := clampf((y - top) / h, 0.0, 1.0)
			var half := w * 0.5 * (0.68 + 0.32 * sin(PI * t2)) - 1.5
			if half > 1.0:
				draw_line(Vector2(center.x - half, y), Vector2(center.x + half, y), Color(0.52, 0.26, 0.10, 0.05), 1.0)
			y += 2.3

		# 骨架：三道竖弧
		for ratio: float in [-0.60, 0.0, 0.60]:
			var rib := PackedVector2Array()
			for i in range(13):
				var t3 := float(i) / 12.0
				rib.append(Vector2(center.x + w * 0.5 * (0.68 + 0.32 * sin(PI * t3)) * ratio, top + h * t3))
			draw_polyline(rib, Color(0.46, 0.24, 0.10, 0.26), 0.9, true)

		# 内光源：灯心一点更亮
		AncientDecor.soft_glow(self, center + Vector2(0.0, h * 0.04), r * 0.42, Color(1.0, 0.99, 0.88), 8, 0.045)

		# 上下压边
		_lantern_cap(Vector2(center.x, top), w * 0.92, r * 0.16)
		_lantern_cap(Vector2(center.x, top + h - r * 0.16), w * 0.92, r * 0.16)

		# 流苏：一结三穗
		var ty := top + h + r * 0.02
		draw_line(Vector2(center.x, ty), Vector2(center.x, ty + r * 0.52), AncientTheme.alpha(warm, 0.62), 1.0, true)
		draw_circle(Vector2(center.x, ty + r * 0.20), r * 0.09, AncientTheme.alpha(warm, 0.70))
		for k in range(3):
			draw_line(
				Vector2(center.x, ty + r * 0.46),
				Vector2(center.x + float(k - 1) * r * 0.20, ty + r * 0.86),
				AncientTheme.alpha(warm, 0.45),
				0.9,
				true
			)

	func _lantern_cap(at: Vector2, w: float, h: float) -> void:
		draw_colored_polygon(PackedVector2Array([
			at + Vector2(-w * 0.5, 0.0),
			at + Vector2(w * 0.5, 0.0),
			at + Vector2(w * 0.40, h),
			at + Vector2(-w * 0.40, h),
		]), AncientTheme.alpha(GOLD, 0.90))

	# ------------------------------------------------------------ 正面

	## 正面：宣纸底 + 双线内框 + 古物插画 + 名称
	func _draw_front(rect: Rect2) -> void:
		var tint: Color = MemoryLantern.TINTS[symbol % MemoryLantern.TINTS.size()]

		var shadow := StyleBoxFlat.new()
		shadow.bg_color = Color(0.03, 0.02, 0.06, 0.34)
		shadow.set_corner_radius_all(3)
		draw_style_box(shadow, Rect2(rect.position + Vector2(0.0, 2.2), rect.size))

		var base := StyleBoxFlat.new()
		base.bg_color = PAPER
		base.border_color = AncientTheme.alpha(AncientTheme.INK_BROWN, 0.55)
		base.set_border_width_all(1)
		base.set_corner_radius_all(3)
		draw_style_box(base, rect)

		# 纸的受光：上亮下暗，很轻
		AncientDecor.vgrad(self, rect.grow(-1.5), Color(1.0, 0.99, 0.95, 0.40), Color(0.78, 0.68, 0.56, 0.12))

		# 内框：细双线，颜色取图案的淡色
		var f1 := rect.grow(-4.5)
		draw_rect(f1, AncientTheme.alpha(tint, 0.34), false, 0.9)
		var f2 := rect.grow(-6.5)
		draw_rect(f2, AncientTheme.alpha(tint, 0.16), false, 0.7)

		# 插画
		var icon_center := Vector2(0.0, -rect.size.y * 0.075)
		var radius := rect.size.x * 0.275
		draw_circle(icon_center, radius * 1.06, AncientTheme.alpha(tint, 0.08))
		MemoryLantern.draw_symbol(self, symbol, icon_center, radius, tint.darkened(0.06), PAPER)

		# 名称
		if font != null:
			var text: String = MemoryLantern.SYMBOLS[symbol % MemoryLantern.SYMBOLS.size()]
			draw_string(
				font,
				Vector2(rect.position.x, rect.end.y - 8.0),
				text,
				HORIZONTAL_ALIGNMENT_CENTER,
				rect.size.x,
				12,
				AncientTheme.INK_BROWN
			)

		# 配对成功：卡在发光，边上一圈金
		var lit_amount := clampf(glow, 0.0, 1.0)
		if lit_amount > 0.01:
			AncientDecor.soft_glow(self, Vector2.ZERO, rect.size.x * 1.05, AncientTheme.LAMP, 12, 0.030 * lit_amount)
			draw_rect(rect.grow(1.6), AncientTheme.alpha(AncientTheme.LAMP, 0.80 * lit_amount), false, 2.2)
			draw_rect(rect.grow(-0.6), AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.70 * lit_amount), false, 1.2)

		# 通关演出：逐张点亮（留一层暖色，图案仍看得见）
		var l := clampf(lit, 0.0, 1.0)
		if l > 0.01:
			draw_rect(rect, AncientTheme.alpha(AncientTheme.LAMP, 0.42 * l), true)
			draw_rect(rect.grow(1.4), AncientTheme.alpha(AncientTheme.LAMP, 0.85 * l), false, 2.0)
			AncientDecor.soft_glow(self, Vector2.ZERO, rect.size.x * 1.05, AncientTheme.LAMP, 12, 0.028 * l)

		# 配对失败：一圈低饱和红，慢慢暗下去
		if shake > 0.0:
			var red := Color(0.62, 0.28, 0.30, 0.55 * (1.0 - shake))
			draw_rect(rect.grow(1.2), red, false, 1.8)
			AncientDecor.soft_glow(self, Vector2.ZERO, rect.size.x * 0.85, Color(0.55, 0.22, 0.24), 8, 0.012 * (1.0 - shake))


# ================================================================ 特效层

## 火花层：金色的点、花瓣、配对连线、通关汇聚，全部在一个 Control 里画
class SparkLayer extends Control:
	var _bits: Array = []
	var _links: Array = []
	var _homing: Array = []

	func clear() -> void:
		_bits.clear()
		_links.clear()
		_homing.clear()
		set_process(false)
		queue_redraw()

	func burst(at: Vector2, count: int, color: Color, speed: float) -> void:
		for i in range(count):
			var a := randf() * TAU
			var s := speed * (0.45 + randf() * 0.75)
			_bits.append({
				"p": at,
				"v": Vector2(cos(a), sin(a)) * s - Vector2(0.0, 8.0),
				"t": 0.0,
				"ttl": 0.30 + randf() * 0.22,
				"size": 1.0 + randf() * 1.3,
				"color": color,
				"petal": false,
				"spin": 0.0,
			})
		set_process(true)

	func petals(at: Vector2, count: int, color: Color) -> void:
		for i in range(count):
			var a := randf() * TAU
			var s := 14.0 + randf() * 22.0
			_bits.append({
				"p": at,
				"v": Vector2(cos(a), sin(a)) * s - Vector2(0.0, 12.0),
				"t": 0.0,
				"ttl": 0.45 + randf() * 0.40,
				"size": 1.7 + randf() * 1.3,
				"color": color,
				"petal": true,
				"spin": randf() * TAU,
			})
		set_process(true)

	## 两张牌之间掠过一串光点
	func link(from: Vector2, to: Vector2, count: int) -> void:
		_links.append({"a": from, "b": to, "t": 0.0, "ttl": 0.40, "n": count})
		set_process(true)

	## 通关：一圈金色光点向中心收束
	func converge(target: Vector2, count: int) -> void:
		var radius := maxf(size.x, size.y) * 0.46
		for i in range(count):
			var a := TAU * float(i) / float(count) + randf() * 0.30
			var r := radius * (0.55 + randf() * 0.55)
			_homing.append({
				"from": target + Vector2(cos(a) * r * 1.45, sin(a) * r * 0.85),
				"to": target,
				"t": -randf() * 0.55,
				"ttl": 1.15 + randf() * 0.45,
				"size": 1.2 + randf() * 1.5,
			})
		set_process(true)

	func _process(delta: float) -> void:
		for b: Dictionary in _bits:
			b["t"] = float(b["t"]) + delta
			if float(b["t"]) >= float(b["ttl"]):
				continue
			var v: Vector2 = b["v"]
			v *= 0.93
			v.y += 26.0 * delta
			b["v"] = v
			b["p"] = (b["p"] as Vector2) + v * delta
			if bool(b["petal"]):
				b["spin"] = float(b["spin"]) + delta * 2.4

		var keep_bits: Array = []
		for b2: Dictionary in _bits:
			if float(b2["t"]) < float(b2["ttl"]):
				keep_bits.append(b2)
		_bits = keep_bits

		var keep_links: Array = []
		for l: Dictionary in _links:
			l["t"] = float(l["t"]) + delta
			if float(l["t"]) < float(l["ttl"]):
				keep_links.append(l)
		_links = keep_links

		var keep_home: Array = []
		for h: Dictionary in _homing:
			h["t"] = float(h["t"]) + delta
			if float(h["t"]) < float(h["ttl"]):
				keep_home.append(h)
		_homing = keep_home

		queue_redraw()
		if _bits.is_empty() and _links.is_empty() and _homing.is_empty():
			set_process(false)

	func _draw() -> void:
		for b: Dictionary in _bits:
			var t := float(b["t"])
			var ttl := float(b["ttl"])
			if t < 0.0 or t >= ttl:
				continue
			var k := 1.0 - t / ttl
			var col: Color = b["color"]
			var p: Vector2 = b["p"]
			var s := float(b["size"])
			if bool(b["petal"]):
				draw_set_transform(p, float(b["spin"]), Vector2(1.0, 0.52))
				draw_circle(Vector2.ZERO, s, Color(col.r, col.g, col.b, 0.75 * k))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_circle(p, s, Color(col.r, col.g, col.b, k))
				draw_circle(p, s * 2.2, Color(col.r, col.g, col.b, 0.10 * k))

		for l: Dictionary in _links:
			var t2 := float(l["t"])
			var ttl2 := float(l["ttl"])
			if t2 < 0.0 or t2 >= ttl2:
				continue
			var k2 := 1.0 - t2 / ttl2
			var a: Vector2 = l["a"]
			var b2: Vector2 = l["b"]
			draw_line(a, b2, Color(1.0, 0.86, 0.60, 0.16 * k2), 1.2, true)
			var n := int(l["n"])
			for i in range(n):
				var u := float(i + 1) / float(n + 1)
				var p2 := a.lerp(b2, u)
				draw_circle(p2, 1.9, Color(1.0, 0.90, 0.66, 0.92 * k2))
				draw_circle(p2, 4.4, Color(1.0, 0.84, 0.56, 0.16 * k2))

		for h: Dictionary in _homing:
			var t3 := float(h["t"])
			if t3 < 0.0:
				continue
			var ttl3 := float(h["ttl"])
			if t3 >= ttl3:
				continue
			var u2 := clampf(t3 / ttl3, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - u2, 2.4)
			var p3: Vector2 = (h["from"] as Vector2).lerp(h["to"], e)
			var a3 := sin(PI * u2) * 0.9
			var s3 := float(h["size"])
			draw_circle(p3, s3, Color(1.0, 0.90, 0.66, a3))
			draw_circle(p3, s3 * 2.4, Color(1.0, 0.82, 0.52, a3 * 0.16))


## 通关时压在背景上的一层暗：背景暗下去，卡牌留在光里
class VictoryDim extends Control:
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()

	func _draw() -> void:
		var t := clampf(progress / 0.26, 0.0, 1.0)
		if t <= 0.001:
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.08, 0.66 * t), true)
		AncientDecor.soft_glow(
			self,
			Vector2(size.x * 0.5, size.y * 0.46),
			size.x * 0.32,
			AncientTheme.LAMP,
			14,
			0.010 * t
		)


## 通关题句：等卡牌都亮过，再浮出这一句
class VictoryText extends Control:
	const LINE := "那些未曾察觉的心意，原来都藏在旧物里。"

	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()

	func _draw() -> void:
		var a := clampf((progress - 0.60) / 0.16, 0.0, 1.0)
		if a <= 0.001:
			return
		var f := AncientTheme.title_font()
		var fs := 19
		var w := f.get_string_size(LINE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
		var base := Vector2((size.x - w) * 0.5, size.y * 0.50 + (1.0 - a) * 9.0)

		AncientDecor.soft_glow(self, Vector2(size.x * 0.5, base.y - 6.0), w * 0.52, AncientTheme.LAMP, 12, 0.0075 * a)
		# 题句上下各一道渐隐的暗带：像给这一句留出的横条，比糊一团黑影干净
		var band := 26.0
		AncientDecor.vgrad(self, Rect2(0.0, base.y - 32.0, size.x, band), Color(0.03, 0.025, 0.045, 0.0), Color(0.03, 0.025, 0.045, 0.70 * a))
		AncientDecor.vgrad(self, Rect2(0.0, base.y - 32.0 + band, size.x, band + 8.0), Color(0.03, 0.025, 0.045, 0.70 * a), Color(0.03, 0.025, 0.045, 0.0))
		for k in range(3):
			var off := 0.8 + 0.4 * float(k)
			draw_string(
				f, base + Vector2(off, off), LINE,
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs,
				AncientTheme.alpha(AncientTheme.LAMP, maxf(0.0, 0.10 - 0.025 * float(k)) * a)
			)
		draw_string(f, base, LINE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, Color(1.0, 0.95, 0.87, a))
		AncientDecor.divider(self, Vector2(size.x * 0.5, base.y + 15.0), 108.0, AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.50 * a))

		# 题句下的小字：点明这是哪一段旧事
		var a2 := clampf((progress - 0.66) / 0.14, 0.0, 1.0)
		if a2 > 0.001:
			var f2 := AncientTheme.body_font()
			var sub := "灯还亮着 · 人已远行"
			var w2 := f2.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11).x
			draw_string(
				f2, Vector2((size.x - w2) * 0.5, base.y + 34.0), sub,
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11,
				AncientTheme.alpha(AncientTheme.TEXT_SOFT, a2 * 0.92)
			)


# ---------------------------------------------------------------- 图案矢量绘制

## 把八种记忆物件画成图形，不依赖字体也能认牌
## void_color 用于"挖空"（玉佩的孔、铜钱的方孔、书页），穿成卡面底色
## 每件都用「本体 + 受光 + 墨线」三层来画：小到 40 像素，只有轮廓和明暗能立得住
static func draw_symbol(canvas: CanvasItem, symbol: int, center: Vector2, radius: float, color: Color, void_color: Color = MinigameUI.PAPER_WARM) -> void:
	match symbol % 8:
		0:
			_draw_peach(canvas, center, radius, color)
		1:
			_draw_bookmark(canvas, center, radius, color)
		2:
			_draw_jade(canvas, center, radius, color, void_color)
		3:
			_draw_book(canvas, center, radius, color, void_color)
		4:
			_draw_bamboo(canvas, center, radius, color)
		5:
			_draw_fan(canvas, center, radius, color)
		6:
			_draw_cup(canvas, center, radius, color)
		7:
			_draw_coin(canvas, center, radius, color, void_color)


# ---------------------------------------------------------------- 公用笔法

## 同色压深，当墨线用
static func _ink(c: Color, amount: float = 0.40) -> Color:
	return Color(c.r * (1.0 - amount), c.g * (1.0 - amount), c.b * (1.0 - amount), c.a)


## 同色提亮，当受光面用
static func _lit(c: Color, amount: float = 0.22) -> Color:
	return c.lerp(Color(1.0, 1.0, 1.0), clampf(amount, 0.0, 1.0))


## 带一点暖白的高光
static func _veil(c: Color, amount: float) -> Color:
	return c.lerp(Color(1.0, 0.97, 0.93), clampf(amount, 0.0, 1.0))


## 换个透明度（调色时 alpha 会被别的运算带跑）
static func _fade(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


## 椭圆采样：碟子、杯口这些俯视的圆
static func _ellipse(center: Vector2, rx: float, ry: float, start: float = 0.0, end: float = TAU, steps: int = 22) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		var a := lerpf(start, end, float(i) / float(steps))
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## 一片叶 / 一片花瓣：沿 dir 生长，中间最宽，两头收圆
static func _blade(canvas: CanvasItem, base: Vector2, dir: Vector2, length: float, width: float, color: Color) -> void:
	var d := dir.normalized()
	var side := Vector2(-d.y, d.x)
	var steps := 12
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		var u := -1.0 + 2.0 * float(i) / float(steps)
		var half := width * sqrt(maxf(0.0, 1.0 - u * u))
		pts.append(base + d * (length * 0.5 + u * length * 0.5) + side * half)
	for i in range(steps, -1, -1):
		var u := -1.0 + 2.0 * float(i) / float(steps)
		var half := width * sqrt(maxf(0.0, 1.0 - u * u))
		pts.append(base + d * (length * 0.5 + u * length * 0.5) - side * half)
	canvas.draw_colored_polygon(pts, color)
	canvas.draw_line(base, base + d * length * 0.90, _fade(_ink(color), 0.30), 0.9, true)


## 挂绳：顶上一个环、中段一个结、末端垂到 y_bottom
## 只画一根细线加个圆点，远看就像插了根针，所以必须有环和结
static func _hang_cord(canvas: CanvasItem, x: float, y_top: float, y_bottom: float, r: float) -> void:
	var col := _fade(MinigameUI.CINNABAR, 0.86)
	var ring := Vector2(x, y_top + r * 0.13)
	canvas.draw_arc(ring, r * 0.13, 0.0, TAU, 18, col, 1.5, true)
	canvas.draw_line(Vector2(x, ring.y + r * 0.13), Vector2(x, y_bottom), col, 1.8, true)
	# 结：一枚小菱形，把绳"打"在器物上
	var knot := Vector2(x, lerpf(ring.y + r * 0.13, y_bottom, 0.62))
	var kr := r * 0.085
	canvas.draw_colored_polygon(PackedVector2Array([
		knot + Vector2(0, -kr),
		knot + Vector2(kr * 0.85, 0),
		knot + Vector2(0, kr),
		knot + Vector2(-kr * 0.85, 0),
	]), col)


# ---------------------------------------------------------------- 八种物件

## 桃花：五片圆瓣 + 金蕊 + 两片叶
static func _draw_peach(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	# 叶压在花后，只从两侧探出一点，不抢花形
	_blade(canvas, center + Vector2(r * 0.36, r * 0.10), Vector2(0.94, 0.36), r * 0.66, r * 0.20, _fade(MinigameUI.JADE, 0.80))
	_blade(canvas, center + Vector2(-r * 0.34, r * 0.16), Vector2(-0.92, 0.42), r * 0.56, r * 0.18, _fade(MinigameUI.JADE.darkened(0.14), 0.74))

	for i in range(5):
		var a := -PI * 0.5 + TAU * float(i) / 5.0
		var d := Vector2(cos(a), sin(a))
		var side := Vector2(-d.y, d.x)
		var steps := 10
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for k in range(steps + 1):
			var u := -1.0 + 2.0 * float(k) / float(steps)
			var half := r * 0.410 * sqrt(maxf(0.0, 1.0 - u * u))
			var t := (u + 1.0) * 0.5
			pts.append(center + d * (r * 0.50 + u * r * 0.46) + side * half)
			cols.append(_fade(_veil(color, 0.26 * (1.0 - t)), 0.96))
		for k in range(steps, -1, -1):
			var u := -1.0 + 2.0 * float(k) / float(steps)
			var half := r * 0.410 * sqrt(maxf(0.0, 1.0 - u * u))
			var t := (u + 1.0) * 0.5
			pts.append(center + d * (r * 0.50 + u * r * 0.46) - side * half)
			cols.append(_fade(_veil(color, 0.26 * (1.0 - t)), 0.96))
		canvas.draw_polygon(pts, cols)
		# 只描一道很淡的边，描重了整朵花会像贴纸
		var edge := pts.duplicate()
		edge.append(pts[0])
		canvas.draw_polyline(edge, _fade(_ink(color, 0.20), 0.55), 0.8, true)

	# 五片花瓣的根部都汇到中心，先压一层同色，把交错的墨线盖掉
	canvas.draw_circle(center, r * 0.30, _fade(color, 0.97))

	# 花心：一圈深粉托着一簇金蕊
	canvas.draw_circle(center, r * 0.22, _fade(_ink(color, 0.26), 0.92))
	for i in range(7):
		var a2 := -PI * 0.5 + TAU * float(i) / 7.0 + 0.24
		var tip := center + Vector2(cos(a2), sin(a2)) * r * (0.30 + 0.05 * float(i % 2))
		canvas.draw_line(center, tip, _fade(MinigameUI.GOLD, 0.90), 1.0, true)
		canvas.draw_circle(tip, r * 0.062, _fade(MinigameUI.GOLD, 0.96))


## 书签：丝绦 + 签条（底端 V 口）+ 描金内框与小印
static func _draw_bookmark(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var w := r * 0.60
	var top := center.y - r * 0.34
	var bottom := center.y + r * 0.96
	var x := center.x - w * 0.5
	var notch := r * 0.30

	var pts := PackedVector2Array([
		Vector2(x, top),
		Vector2(x + w, top),
		Vector2(x + w, bottom),
		Vector2(center.x, bottom - notch),
		Vector2(x, bottom),
	])
	canvas.draw_colored_polygon(pts, color)
	# 右半压深、左缘提亮，签条才有厚度
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(x + w * 0.74, top),
		Vector2(x + w, top),
		Vector2(x + w, bottom),
		Vector2(center.x, bottom - notch),
	]), _fade(_ink(color, 0.22), 0.50))
	canvas.draw_line(Vector2(x + 1.5, top + 3.0), Vector2(x + 1.5, bottom - 4.0), _fade(_lit(color, 0.36), 0.55), 1.0, true)

	# 描金内框 + 一枚小印
	var frame := Rect2(x + 3.0, top + 3.4, w - 6.0, bottom - top - notch * 1.25 - 4.0)
	if frame.size.y > 4.0:
		canvas.draw_rect(frame, _fade(MinigameUI.GOLD, 0.55), false, 0.9)
	canvas.draw_rect(Rect2(Vector2(center.x - r * 0.085, top + r * 0.27), Vector2(r * 0.17, r * 0.17)), _fade(MinigameUI.CINNABAR, 0.75), true)

	var edge := pts.duplicate()
	edge.append(pts[0])
	canvas.draw_polyline(edge, _fade(_ink(color), 0.34), 1.0, true)

	# 丝绦：一个环 + 三根散须
	var knot := Vector2(center.x, top - r * 0.09)
	canvas.draw_arc(knot, r * 0.11, PI * 0.92, PI * 2.08, 14, _fade(MinigameUI.CINNABAR, 0.70), 1.2, true)
	canvas.draw_line(Vector2(knot.x, knot.y - r * 0.11), Vector2(knot.x, top + 1.0), _fade(MinigameUI.CINNABAR, 0.70), 1.2, true)
	for k in range(3):
		var sx := float(k - 1) * r * 0.13
		canvas.draw_line(knot, knot + Vector2(sx, r * 0.22), _fade(MinigameUI.CINNABAR, 0.55), 1.0, true)


## 玉佩：谷纹玉璧 + 穿孔挂绳 + 一道水头
static func _draw_jade(canvas: CanvasItem, center: Vector2, r: float, color: Color, void_color: Color) -> void:
	var disc := center + Vector2(0, r * 0.16)
	var outer := r * 0.78
	var hole := r * 0.22

	# 玉璧：外圈略压深、内圈提亮，才不是一块平饼
	canvas.draw_circle(disc, outer, _ink(color, 0.10))
	canvas.draw_circle(disc + Vector2(-outer * 0.05, -outer * 0.08), outer * 0.88, color)
	canvas.draw_circle(disc + Vector2(-outer * 0.20, -outer * 0.24), outer * 0.30, _fade(_lit(color, 0.40), 0.45))

	# 谷纹：一圈凸起的小点，玉璧的魂
	for i in range(10):
		var a := TAU * float(i) / 10.0 + 0.20
		var p := disc + Vector2(cos(a), sin(a)) * outer * 0.62
		canvas.draw_circle(p, r * 0.055, _fade(_lit(color, 0.55), 0.92))
		canvas.draw_circle(p + Vector2(0.5, 0.6), r * 0.030, _fade(_ink(color, 0.24), 0.55))

	# 孔与外廓
	canvas.draw_circle(disc, hole, void_color)
	canvas.draw_arc(disc, hole, 0.0, TAU, 26, _fade(_ink(color, 0.30), 0.90), 1.0, true)
	canvas.draw_arc(disc, outer, 0.0, TAU, 40, _fade(_ink(color, 0.34), 0.85), 1.2, true)
	canvas.draw_arc(disc, outer * 0.92, PI * 1.04, PI * 1.40, 12, Color(1.0, 1.0, 1.0, 0.40), 1.6, true)

	_hang_cord(canvas, disc.x, disc.y - r * 0.94, disc.y - hole * 0.30, r)


## 古书：线装书——封面题签、右侧纸口、左侧四个针眼与缝线
static func _draw_book(canvas: CanvasItem, center: Vector2, r: float, color: Color, void_color: Color) -> void:
	var w := r * 1.24
	var h := r * 1.12
	var left := center.x - w * 0.5
	var top := center.y - h * 0.5

	# 书页：封面右下露出的纸口
	for i in range(3):
		var off := float(3 - i) * 1.5
		canvas.draw_rect(Rect2(left + off * 0.55, top + off, w, h), _fade(void_color.darkened(0.10), 0.90))
	canvas.draw_rect(Rect2(left, top, w, h), color, true)

	# 书脊压边
	canvas.draw_rect(Rect2(left, top, w * 0.15, h), _fade(_ink(color, 0.30), 0.85))

	# 题签：浅色签条 + 两道墨线当书名
	var tag := Rect2(left + w * 0.30, top + h * 0.16, w * 0.40, h * 0.42)
	canvas.draw_rect(tag, _fade(void_color, 0.92), true)
	canvas.draw_rect(tag, _fade(_ink(color, 0.22), 0.75), false, 0.9)
	for i in range(2):
		var y := tag.position.y + tag.size.y * (0.34 + 0.32 * float(i))
		canvas.draw_line(Vector2(tag.position.x + 2.0, y), Vector2(tag.end.x - 2.0, y), _fade(_ink(color, 0.45), 0.85), 1.2)

	# 四个针眼与缝线：线装书最认得出的地方
	for i in range(4):
		var y := top + h * (0.14 + 0.24 * float(i))
		var px := left + w * 0.075
		canvas.draw_line(Vector2(px - 1.2, y + 2.0), Vector2(px + w * 0.085, y - 0.4), _fade(void_color, 0.78), 1.1, true)
		canvas.draw_circle(Vector2(px, y), r * 0.030, _fade(_ink(color, 0.55), 0.85))

	canvas.draw_rect(Rect2(left, top, w, h), _fade(_ink(color, 0.40), 0.80), false, 1.0)


## 竹简：五根竹片（深浅相间）+ 简上字迹 + 两道红编绳
static func _draw_bamboo(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var slips := 5
	var slip_w := r * 0.225
	var gap := r * 0.050
	var total := float(slips) * slip_w + float(slips - 1) * gap
	var height := r * 1.58
	var left := center.x - total * 0.5
	var top := center.y - height * 0.5

	for i in range(slips):
		var x := left + float(i) * (slip_w + gap)
		var tone := color if i % 2 == 0 else _lit(color, 0.10)
		var box := StyleBoxFlat.new()
		box.bg_color = tone
		box.set_corner_radius_all(int(slip_w * 0.46))
		canvas.draw_style_box(box, Rect2(x, top, slip_w, height))
		# 每片左边一条受光、右边一道暗边，竹片才有圆度
		canvas.draw_line(
			Vector2(x + slip_w * 0.26, top + 3.0),
			Vector2(x + slip_w * 0.26, top + height - 3.0),
			_fade(_lit(tone, 0.34), 0.55),
			1.0,
			true
		)
		canvas.draw_line(
			Vector2(x + slip_w * 0.88, top + 3.0),
			Vector2(x + slip_w * 0.88, top + height - 3.0),
			_fade(_ink(color, 0.28), 0.40),
			0.9,
			true
		)

	# 字迹：每片几个短横，像一篇小文
	for i in range(slips):
		var x := left + float(i) * (slip_w + gap) + slip_w * 0.5
		for k in range(3):
			var y := top + height * (0.30 + 0.155 * float(k))
			var half := slip_w * (0.20 + 0.07 * float((i + k) % 3))
			canvas.draw_line(Vector2(x - half, y), Vector2(x + half, y), _fade(_ink(color, 0.45), 0.75), 1.0)

	# 编绳：两道红绳，两端打结
	for i in range(2):
		var y := top + height * (0.18 + 0.62 * float(i))
		canvas.draw_line(Vector2(left - r * 0.04, y), Vector2(left + total + r * 0.04, y), _fade(MinigameUI.CINNABAR, 0.70), 1.5, true)
		canvas.draw_circle(Vector2(left - r * 0.04, y), r * 0.045, _fade(MinigameUI.CINNABAR, 0.80))
		canvas.draw_circle(Vector2(left + total + r * 0.04, y), r * 0.045, _fade(MinigameUI.CINNABAR, 0.80))


## 折扇：半开扇面 + 细包边 + 九根扇骨 + 扇钉与扇坠
static func _draw_fan(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var pivot := center + Vector2(0, r * 0.68)
	var radius := r * 1.10
	var start := -PI * 0.94
	var end := -PI * 0.06

	# 扇面
	var pts := PackedVector2Array([pivot])
	var steps := 26
	for i in range(steps + 1):
		var a := lerpf(start, end, float(i) / float(steps))
		pts.append(pivot + Vector2(cos(a), sin(a)) * radius)
	canvas.draw_colored_polygon(pts, color)

	# 扇骨：由扇钉散开，压深才看得出是折扇而不是扇贝
	for i in range(9):
		var a := lerpf(start, end, float(i) / 8.0)
		var edge := i == 0 or i == 8
		canvas.draw_line(
			pivot,
			pivot + Vector2(cos(a), sin(a)) * (radius - r * 0.02),
			_fade(_ink(color, 0.45), 0.75 if edge else 0.55),
			1.3 if edge else 1.0,
			true
		)

	# 外缘包边：一条窄色带，太宽太亮就成了贝壳边
	canvas.draw_arc(pivot, radius - r * 0.035, start, end, 26, _fade(_lit(color, 0.24), 0.85), r * 0.07, true)

	# 扇钉
	canvas.draw_circle(pivot, r * 0.080, _fade(_ink(color, 0.40), 0.95))
	canvas.draw_circle(pivot, r * 0.032, _fade(MinigameUI.GOLD, 0.90))

	# 扇坠：一小截绳 + 一粒坠子
	canvas.draw_line(pivot + Vector2(0, r * 0.07), pivot + Vector2(0, r * 0.16), _fade(MinigameUI.CINNABAR, 0.72), 1.2, true)
	canvas.draw_circle(pivot + Vector2(0, r * 0.20), r * 0.055, _fade(MinigameUI.CINNABAR, 0.85))


## 茶盏：托碟 + 浅盏 + 一盏茶汤 + 一缕热气
static func _draw_cup(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var rim_y := center.y - r * 0.34
	var foot_y := center.y + r * 0.36
	var rim_r := r * 0.62
	var foot_r := r * 0.30

	# 托碟：一只压扁的椭圆，前缘一道暗弧
	var saucer := center + Vector2(0, r * 0.60)
	canvas.draw_colored_polygon(_ellipse(saucer, r * 0.94, r * 0.19, 0.0, TAU, 28), _lit(color, 0.14))
	canvas.draw_arc(saucer, r * 0.94, 0.16, PI - 0.16, 22, _fade(_ink(color, 0.26), 0.45), 1.0, true)
	canvas.draw_arc(saucer, r * 0.94, PI + 0.16, TAU - 0.16, 16, _fade(_lit(color, 0.44), 0.50), 1.0, true)

	# 盏身：盏沿外撇、盏底收圆，用一段曲线把两侧连起来
	var body := PackedVector2Array()
	var steps := 14
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var half := lerpf(rim_r, foot_r, pow(t, 0.55))
		body.append(Vector2(center.x - half, rim_y + (foot_y - rim_y) * t))
	for i in range(steps, -1, -1):
		var t := float(i) / float(steps)
		var half := lerpf(rim_r, foot_r, pow(t, 0.55))
		body.append(Vector2(center.x + half, rim_y + (foot_y - rim_y) * t))
	canvas.draw_colored_polygon(body, color)
	# 右半压深：盏身是个回转体
	var shade := PackedVector2Array()
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var half := lerpf(rim_r, foot_r, pow(t, 0.55))
		shade.append(Vector2(center.x + half * 0.42, rim_y + (foot_y - rim_y) * t))
	for i in range(steps, -1, -1):
		var t := float(i) / float(steps)
		var half := lerpf(rim_r, foot_r, pow(t, 0.55))
		shade.append(Vector2(center.x + half, rim_y + (foot_y - rim_y) * t))
	canvas.draw_colored_polygon(shade, _fade(_ink(color, 0.22), 0.45))
	canvas.draw_polyline(body, _fade(_ink(color, 0.34), 0.85), 1.0, true)

	# 盏口与茶汤：俯视的椭圆，一眼看出「里面是满的」
	var mouth := Vector2(center.x, rim_y + r * 0.015)
	canvas.draw_colored_polygon(_ellipse(mouth, rim_r, r * 0.16, 0.0, TAU, 28), _fade(_ink(color, 0.30), 0.85))
	canvas.draw_colored_polygon(_ellipse(mouth + Vector2(0, r * 0.035), rim_r * 0.84, r * 0.115, 0.0, TAU, 26), _fade(_ink(color, 0.62), 0.95))
	canvas.draw_arc(mouth, rim_r, 0.0, TAU, 28, _fade(_lit(color, 0.36), 0.92), 1.1, true)
	# 茶汤上一点反光
	canvas.draw_arc(mouth + Vector2(-rim_r * 0.18, r * 0.035), rim_r * 0.34, PI * 1.05, PI * 1.55, 10, Color(1.0, 1.0, 1.0, 0.28), 1.0, true)

	# 热气：一缕，从盏心偏左升起，短而淡——画两缕长弯线会看成提手
	var steam := PackedVector2Array()
	for k in range(9):
		var t := float(k) / 8.0
		steam.append(Vector2(center.x - r * 0.10 + sin(t * PI * 1.7) * r * 0.07, mouth.y - r * 0.14 - r * 0.34 * t))
	canvas.draw_polyline(steam, _fade(MinigameUI.GOLD, 0.42), 1.1, true)


## 铜钱：外廓 + 方孔 + 四出纹 + 穿孔挂绳
static func _draw_coin(canvas: CanvasItem, center: Vector2, r: float, color: Color, void_color: Color) -> void:
	var disc := center + Vector2(0, r * 0.14)
	var outer := r * 0.82
	var hole := r * 0.25

	# 钱体：外圈压深、内部提亮，像一枚有厚度的铜片
	canvas.draw_circle(disc, outer, _ink(color, 0.12))
	canvas.draw_circle(disc, outer * 0.90, color)
	canvas.draw_arc(disc, outer * 0.95, PI * 1.02, PI * 1.46, 12, _fade(_lit(color, 0.40), 0.45), 2.0, true)
	canvas.draw_arc(disc, outer, 0.0, TAU, 40, _fade(_ink(color, 0.40), 0.85), 1.2, true)

	# 方孔：挖穿卡面底色，再补一圈内廓
	var sq := Rect2(disc - Vector2(hole, hole), Vector2(hole * 2.0, hole * 2.0))
	canvas.draw_rect(sq, void_color, true)
	canvas.draw_rect(sq, _fade(_ink(color, 0.40), 0.90), false, 1.1)

	# 四出纹：方孔四角各引一道短纹
	for i in range(4):
		var a := PI * 0.25 + PI * 0.5 * float(i)
		var d := Vector2(cos(a), sin(a))
		canvas.draw_line(disc + d * hole * 1.55, disc + d * hole * 2.55, _fade(_ink(color, 0.36), 0.80), 1.1, true)

	_hang_cord(canvas, disc.x, disc.y - r * 0.98, disc.y - hole * 0.55, r)
