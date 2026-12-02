extends Control
class_name TetrisFort

## 成员 A：俄罗斯方块（A2）· 古风界面版
##
## 玩法（未改动）：10 列 × 20 行，方砖下落拼满整行即消除，
## 消满 TARGET_LINES 行通关，堆到顶失败。
## 操作（未改动）：
##   ← → / A D  左右移动（长按连发）
##   ↑ / W      旋转
##   ↓ / S      软降（+1 分/格）
##   空格        硬降（+2 分/格）
##   R          重开
##   Esc        退出
##
## 本轮只重构表现层：场景、棋盘外框、城砖质感、数据面板、进度条、
## 键帽说明、消行四阶段动画、通关演出。计分与胜负判定保持原样。

signal game_finished(game_id: String, success: bool)
signal game_exited(game_id: String)

const GAME_ID := "tetris_fort"
const COLS := 10
const ROWS := 20

## 通关目标：消满这么多行算过关
const TARGET_LINES := 10

## 单元格像素边长（1080×608 下棋盘 250×500）
const CELL := 25.0

## 棋盘外框的内边距
const FRAME_PAD := 14.0

## 自动下落基础间隔（秒），等级越高越快
const FALL_BASE := 0.8
const FALL_MIN := 0.12
const FALL_STEP := 0.06

## 左右长按连发：首次延迟 / 连发间隔（秒）
const DAS_DELAY := 0.17
const DAS_REPEAT := 0.05

## 经典消行计分表（1/2/3/4 行）
const LINE_SCORES := [0, 100, 300, 500, 800]

## 消行动画总时长（秒）：裂纹 → 发光震动 → 碎片上飘 → 汇入进度
const CLEAR_TIME := 0.36

## 预览区单元格边长与方框格数
const PREVIEW_CELL := 17.0
const PREVIEW_BOX := 4

## 通关演出的时长（秒）
const VICTORY_TIME := 2.4

## 7 种方块的初始形态，坐标是「方框内」的相对格
const PIECES := {
	"I": {"box": 4, "cells": [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)]},
	"O": {"box": 2, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]},
	"T": {"box": 3, "cells": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]},
	"S": {"box": 3, "cells": [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)]},
	"Z": {"box": 3, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)]},
	"J": {"box": 3, "cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]},
	"L": {"box": 3, "cells": [Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]},
}

const PIECE_ORDER := ["I", "O", "T", "S", "Z", "J", "L"]

## 七种城砖配色：青玉绿、胭脂红、靛青蓝、琥珀橙、暖金黄、古铜棕、水墨青
const PIECE_COLORS := [
	Color("#5E8578"), ## 青玉绿
	Color("#8E4450"), ## 胭脂红
	Color("#445E78"), ## 靛青蓝
	Color("#A06340"), ## 琥珀橙
	Color("#A8863E"), ## 暖金黄
	Color("#6E5640"), ## 古铜棕
	Color("#4A6468"), ## 水墨青
]

## 棋盘内部：深紫半透明底、极淡网格、虚线幽灵
const BOARD_FILL_TOP := Color(0.17, 0.13, 0.22, 0.90)
const BOARD_FILL_BOTTOM := Color(0.12, 0.09, 0.17, 0.94)
const GRID_LINE := Color(1.0, 0.92, 0.82, 0.035)
const GHOST_FILL := Color(1.0, 0.88, 0.68, 0.06)
const GHOST_EDGE := Color(1.0, 0.86, 0.62, 0.42)

## 棋盘：board[row][col]，0 表示空，1..7 表示已锁定的方块类型
var board: Array = []

## 当前方块
var piece_type := 0
var piece_cells: Array = []
var piece_box := 3
var piece_pos := Vector2i(0, 0)

## 下一个方块类型（预览用）
var next_type := 0

## 计分
var score := 0
var lines := 0
var level := 1
var target_lines := TARGET_LINES
var last_clear_count := 0

## 状态
var running := false
var cleared := false
var game_over := false

## 消行动画
var _clearing := false
var _clear_timer := 0.0
var _flash_rows: Array = []
var _shards: Array = []

var _fall_timer := 0.0
var _das_timer := 0.0
var _das_dir := 0
var _rng := RandomNumberGenerator.new()
var _bag: Array = []

## 界面节点
var ui_root: Control
var board_frame: Control
var board_view: Control
var next_view: Control
var stat_score: StatDisplay
var stat_lines: StatDisplay
var stat_level: StatDisplay
var status_label: Label
var help_panel: AncientPanel
var overlay: Control

## 音效与结算面板（共用组件）
var sfx: MinigameSfx
var bgm: MinigameBgm
var result_panel: MinigameResultPanel

## 本局用时（秒）
var elapsed := 0.0
## 本次会话里是否通关过
var _ever_won := false

## 进度条的平滑显示值（0..1）
var _progress_shown := 0.0
## 通关演出进度，<0 表示没在演出
var _victory_t := -1.0
var _flow := 0.0


# ================================================================ 生命周期

func _ready() -> void:
	_rng.randomize()
	_build_ui()
	start_game()


func get_game_id() -> String:
	return GAME_ID


# ================================================================ 对外接口

## 开始 / 重开一局
func start_game() -> void:
	board = []
	for _row in range(ROWS):
		var line: Array = []
		line.resize(COLS)
		line.fill(0)
		board.append(line)

	score = 0
	lines = 0
	level = 1
	elapsed = 0.0
	last_clear_count = 0
	running = true
	cleared = false
	game_over = false
	_clearing = false
	_clear_timer = 0.0
	_flash_rows.clear()
	_shards.clear()
	_fall_timer = 0.0
	_das_timer = 0.0
	_das_dir = 0
	piece_type = 0
	_progress_shown = 0.0
	_victory_t = -1.0
	_bag.clear()
	next_type = _draw_type()

	_spawn_piece()
	_refresh_hud()
	if status_label != null:
		status_label.text = "消满 %d 行，城墙即可修复" % TARGET_LINES
	if result_panel != null:
		result_panel.dismiss()
	if overlay != null:
		overlay.visible = false
	if ui_root != null:
		ui_root.visible = true
	if bgm != null:
		bgm.open("fort")
	_redraw()


## 供管理器暂停 / 恢复
func pause_game() -> void:
	running = false
	if bgm != null:
		bgm.duck(true)


func resume_game() -> void:
	if not game_over and not cleared and not _clearing and _victory_t < 0.0:
		running = true
		if bgm != null:
			bgm.duck(false)


# ================================================================ 主循环

func _process(delta: float) -> void:
	_flow = fposmod(_flow + delta * 0.25, 1.0)

	# 通关演出优先，期间不接受操作
	if _victory_t >= 0.0:
		if _victory_t < 1.0:
			_victory_t = minf(1.0, _victory_t + delta / VICTORY_TIME)
			if overlay != null:
				overlay.queue_redraw()
			if _victory_t >= 1.0:
				_show_result(true)
		return

	# 进度条平滑追上目标
	var target_ratio := float(lines) / float(maxi(1, target_lines))
	if absf(_progress_shown - target_ratio) > 0.001:
		_progress_shown = move_toward(_progress_shown, target_ratio, delta * 1.6)
		if stat_lines != null:
			stat_lines.bar_ratio = _progress_shown

	if _clearing:
		_clear_timer -= delta
		if _clear_timer <= 0.0:
			_finish_clear()
		_redraw()
		return

	if not running:
		return

	elapsed += delta
	_handle_held_keys(delta)

	_fall_timer += delta
	if _fall_timer >= _fall_interval():
		_fall_timer = 0.0
		_step_down()


func _fall_interval() -> float:
	var interval: float = FALL_BASE - float(level - 1) * FALL_STEP
	return maxf(interval, FALL_MIN)


# ================================================================ 输入

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if result_panel != null and result_panel.is_showing():
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return

	var key_event := event as InputEventKey
	if key_event.keycode == KEY_ESCAPE:
		_request_exit()
		get_viewport().set_input_as_handled()
		return

	if key_event.keycode == KEY_R:
		start_game()
		get_viewport().set_input_as_handled()
		return

	if not running:
		return

	match key_event.keycode:
		KEY_LEFT, KEY_A:
			if _try_move(-1, 0):
				_das_dir = -1
				_das_timer = 0.0
				_play("tick")
			get_viewport().set_input_as_handled()
		KEY_RIGHT, KEY_D:
			if _try_move(1, 0):
				_das_dir = 1
				_das_timer = 0.0
				_play("tick")
			get_viewport().set_input_as_handled()
		KEY_UP, KEY_W:
			_rotate()
			get_viewport().set_input_as_handled()
		KEY_DOWN, KEY_S:
			_soft_drop()
			get_viewport().set_input_as_handled()
		KEY_SPACE:
			_hard_drop()
			get_viewport().set_input_as_handled()


func _handle_held_keys(delta: float) -> void:
	if _das_dir == 0:
		return
	var dir := _das_dir
	var still_held := false
	if dir < 0:
		still_held = Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)
	else:
		still_held = Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)

	if not still_held:
		_das_dir = 0
		return

	_das_timer += delta
	var threshold: float = DAS_DELAY if _das_timer < DAS_DELAY else DAS_REPEAT
	if _das_timer >= threshold:
		_das_timer = 0.0
		if _try_move(dir, 0):
			_play("tick", -6.0)


# ================================================================ 方块生成

func _draw_type() -> int:
	if _bag.is_empty():
		_bag = [1, 2, 3, 4, 5, 6, 7]
		for i in range(_bag.size() - 1, 0, -1):
			var j: int = _rng.randi_range(0, i)
			var tmp = _bag[i]
			_bag[i] = _bag[j]
			_bag[j] = tmp
	return int(_bag.pop_back())


func _spawn_piece() -> void:
	piece_type = next_type if next_type > 0 else _draw_type()
	next_type = _draw_type()

	_apply_piece_shape(piece_type)
	piece_pos = Vector2i(int((COLS - piece_box) / 2), 0)
	_das_dir = 0
	_fall_timer = 0.0
	last_clear_count = 0

	if not _can_place(piece_cells, piece_pos):
		_end_game(false)

	if next_view != null:
		next_view.queue_redraw()


func _apply_piece_shape(type_index: int) -> void:
	var key: String = PIECE_ORDER[type_index - 1]
	piece_cells = (PIECES[key]["cells"] as Array).duplicate()
	piece_box = int(PIECES[key]["box"])


# ================================================================ 方块操作

func _try_move(dx: int, dy: int) -> bool:
	if not running:
		return false
	var target := piece_pos + Vector2i(dx, dy)
	if _can_place(piece_cells, target):
		piece_pos = target
		_redraw()
		return true
	return false


func _rotate() -> void:
	if not running:
		return
	if piece_type == 2:
		return

	var rotated: Array = []
	for cell in piece_cells:
		rotated.append(Vector2i(piece_box - 1 - cell.y, cell.x))

	for offset in [0, -1, 1, -2, 2]:
		var candidate := piece_pos + Vector2i(offset, 0)
		if _can_place(rotated, candidate):
			piece_cells = rotated
			piece_pos = candidate
			_play("rotate")
			_redraw()
			return


func _soft_drop() -> void:
	if _try_move(0, 1):
		score += 1
		_fall_timer = 0.0
		_refresh_hud()


func _step_down() -> void:
	if not _try_move(0, 1):
		_lock_piece()


func _hard_drop() -> void:
	if not running:
		return
	var dropped := 0
	while _can_place(piece_cells, piece_pos + Vector2i(0, 1)):
		piece_pos += Vector2i(0, 1)
		dropped += 1
	score += dropped * 2
	_refresh_hud()
	_lock_piece()


func _can_place(cells: Array, origin: Vector2i) -> bool:
	for cell in cells:
		var bx: int = origin.x + cell.x
		var by: int = origin.y + cell.y

		if bx < 0 or bx >= COLS:
			return false
		if by >= ROWS:
			return false
		if by < 0:
			continue
		if board[by][bx] != 0:
			return false
	return true


func _ghost_position() -> Vector2i:
	var probe := piece_pos
	while _can_place(piece_cells, probe + Vector2i(0, 1)):
		probe += Vector2i(0, 1)
	return probe


# ================================================================ 锁定与消行

func _lock_piece() -> void:
	if piece_type == 0:
		return

	for cell in piece_cells:
		var bx: int = piece_pos.x + cell.x
		var by: int = piece_pos.y + cell.y
		if by >= 0 and by < ROWS and bx >= 0 and bx < COLS:
			board[by][bx] = piece_type

	piece_type = 0
	_fall_timer = 0.0
	_play("lock")

	var full_rows := _find_full_rows()
	if full_rows.is_empty():
		_redraw()
		_spawn_piece()
		return

	# 四阶段消行动画：先起裂纹，闪完再真正移除
	_flash_rows = full_rows
	_spawn_shards(full_rows)
	_clearing = true
	_clear_timer = CLEAR_TIME
	running = false
	_play("clear", -2.0 + 1.5 * float(full_rows.size()))
	_redraw()


## 预生成碎片：每格 2 片，向上飘散
func _spawn_shards(rows: Array) -> void:
	_shards.clear()
	for row in rows:
		for col in range(COLS):
			var base := Vector2(col * CELL + CELL * 0.5, row * CELL + CELL * 0.5)
			for k in range(2):
				_shards.append({
					"pos": base + Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-8.0, 8.0)),
					"vel": Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-52.0, -22.0)),
					"size": Vector2(_rng.randf_range(2.6, 5.2), _rng.randf_range(2.6, 5.2)),
					"spin": _rng.randf_range(-4.0, 4.0),
					"delay": _rng.randf_range(0.0, 0.12),
				})


func _finish_clear() -> void:
	var count := _flash_rows.size()
	_remove_rows(_flash_rows)
	_flash_rows.clear()
	_shards.clear()
	_clearing = false
	_clear_timer = 0.0

	last_clear_count = count
	var gain: int = LINE_SCORES[min(count, 4)] * level
	score += gain
	lines += count

	var new_level := 1 + int(lines / 10)
	var leveled_up := new_level > level
	level = new_level

	_refresh_hud()
	_redraw()

	if lines >= target_lines:
		_end_game(true)
		return

	running = true

	if leveled_up:
		_play("level")
		if status_label != null:
			status_label.text = "城墙加固 · 第 %d 级 · 落速加快" % level
	elif status_label != null:
		status_label.text = "消除 %d 行 · +%d 分" % [count, gain]

	_spawn_piece()


func _find_full_rows() -> Array:
	var rows: Array = []
	for row in range(ROWS):
		var full := true
		for col in range(COLS):
			if board[row][col] == 0:
				full = false
				break
		if full:
			rows.append(row)
	return rows


func _remove_rows(rows: Array) -> void:
	var remaining: Array = []
	for row in range(ROWS):
		if not rows.has(row):
			remaining.append(board[row])

	while remaining.size() < ROWS:
		var empty: Array = []
		empty.resize(COLS)
		empty.fill(0)
		remaining.push_front(empty)

	board = remaining


func _clear_full_rows() -> int:
	var rows := _find_full_rows()
	if rows.is_empty():
		return 0
	_remove_rows(rows)
	return rows.size()


# ================================================================ 结束

func _end_game(success: bool) -> void:
	if game_over or cleared:
		return

	running = false
	_clearing = false
	game_over = not success
	cleared = success
	if success:
		_ever_won = true

	if status_label != null:
		if success:
			status_label.text = "城墙修复 · 消行 %d · 得分 %d" % [lines, score]
		else:
			status_label.text = "方砖堆到顶了 · 消行 %d · 得分 %d" % [lines, score]

	_play("win" if success else "lose")
	if bgm != null:
		bgm.duck(true)
	_redraw()

	if success:
		# 先演一段「砖瓦归城」，演完再弹结算；演出期间收起界面，画面才干净
		_victory_t = 0.0
		if ui_root != null:
			ui_root.visible = false
		if overlay != null:
			overlay.visible = true
			overlay.queue_redraw()
	else:
		_show_result(false)


func _show_result(success: bool) -> void:
	if result_panel == null:
		game_finished.emit(GAME_ID, success)
		return

	if overlay != null:
		overlay.visible = false
	if ui_root != null:
		ui_root.visible = true

	var stats := [
		["得分", str(score)],
		["消除行数", "%d / %d" % [lines, target_lines]],
		["到达等级", str(level)],
		["用时", AncientTheme.format_time(elapsed)],
	]

	if success:
		result_panel.present(
			"城墙守住了",
			"一砖一瓦，皆是守望",
			true,
			stats,
			"再来一局",
			"收下这段记忆",
			"exit"
		)
	else:
		result_panel.present(
			"方砖堆到顶了",
			"还差 %d 行，再试一次" % maxi(0, target_lines - lines),
			false,
			stats,
			"再来一次",
			"离开",
			"retry"
		)


func _on_result_retry() -> void:
	start_game()


func _on_result_exit() -> void:
	running = false
	_clearing = false
	if bgm != null:
		bgm.close()
	if result_panel != null:
		result_panel.dismiss()
	if _ever_won:
		game_finished.emit(GAME_ID, true)
	else:
		game_exited.emit(GAME_ID)


func _request_exit() -> void:
	if result_panel != null and result_panel.is_showing():
		_on_result_exit()
		return
	running = false
	if bgm != null:
		bgm.close()
	if result_panel != null:
		result_panel.dismiss()
	if _ever_won:
		game_finished.emit(GAME_ID, true)
	else:
		game_exited.emit(GAME_ID)


## 被管理器 queue_free 时兜底，别让曲子留在管理器上继续响
func _exit_tree() -> void:
	if bgm != null and not bgm.is_closing():
		bgm.close()


func _play(sound: String, extra_db: float = 0.0) -> void:
	if sfx != null:
		sfx.play(sound, extra_db)


# ================================================================ 界面

func _build_ui() -> void:
	add_child(FortScene.new())

	# 环境花瓣：密度压得很低，且不接收鼠标
	var petals := AmbientParticles.new()
	petals.kind = AmbientParticles.Kind.PETALS
	petals.area = Rect2(Vector2.ZERO, Vector2(1080, 608))
	petals.density = 0.55
	petals.tint = AncientTheme.BLUSH
	add_child(petals)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	ui_root = center

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	center.add_child(column)

	# --- 顶部标题 ---
	var title := GameTitle.new()
	title.text = "永昌堡 · 城砖"
	title.custom_minimum_size = Vector2(0, 46)
	title.ornament_length = 108.0
	column.add_child(title)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)

	# --- 棋盘（含外壳）---
	board_frame = _build_board_frame()
	row.add_child(board_frame)

	# --- 数据列 ---
	var stats_col := VBoxContainer.new()
	stats_col.add_theme_constant_override("separation", 8)
	stats_col.custom_minimum_size = Vector2(238, 0)
	stats_col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(stats_col)

	stat_score = _add_stat_panel(stats_col, "得分", StatDisplay.Kind.TROPHY, 74.0, false)
	stat_lines = _add_stat_panel(stats_col, "消行", StatDisplay.Kind.BRICK, 98.0, true)
	stat_level = _add_stat_panel(stats_col, "等级", StatDisplay.Kind.STAR, 74.0, false)

	# 下一块
	var next_panel := AncientPanel.new()
	next_panel.title = "下一块城砖"
	next_panel.header_h = 24.0
	next_panel.custom_minimum_size = Vector2(238, 136)
	stats_col.add_child(next_panel)

	var next_holder := CenterContainer.new()
	next_panel.body.add_child(next_holder)
	next_view = NextPieceView.new()
	next_view.host = self
	next_view.custom_minimum_size = Vector2(PREVIEW_BOX * PREVIEW_CELL, PREVIEW_BOX * PREVIEW_CELL)
	next_holder.add_child(next_view)

	# --- 右列：操作说明 + 退出 ---
	var help_col := VBoxContainer.new()
	help_col.add_theme_constant_override("separation", 10)
	help_col.custom_minimum_size = Vector2(252, 0)
	help_col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(help_col)

	help_panel = AncientPanel.new()
	help_panel.title = "操作说明"
	help_panel.header_h = 26.0
	help_panel.custom_minimum_size = Vector2(252, 268)
	help_col.add_child(help_panel)

	var keys := VBoxContainer.new()
	keys.add_theme_constant_override("separation", 3)
	help_panel.body.add_child(keys)
	_add_key_row(keys, ["←", "→"], "左右移动")
	_add_key_row(keys, ["↑", "W"], "旋转")
	_add_key_row(keys, ["↓", "S"], "软降")
	_add_key_row(keys, ["Space"], "直接下落")
	_add_key_row(keys, ["R"], "重新开始")
	_add_key_row(keys, ["Esc"], "退出")

	var exit_button := AncientButton.new()
	exit_button.text = "退 出 游 戏"
	exit_button.custom_minimum_size = Vector2(252, 36)
	exit_button.pressed.connect(_request_exit)
	help_col.add_child(exit_button)

	# 状态提示：放在按钮下面，一行小字
	status_label = Label.new()
	status_label.text = " "
	status_label.add_theme_font_override("font", AncientTheme.body_font())
	status_label.add_theme_font_size_override("font_size", AncientTheme.F_HINT)
	status_label.add_theme_color_override("font_color", AncientTheme.TEXT_DIM)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.custom_minimum_size = Vector2(252, 16)
	help_col.add_child(status_label)

	# 音效、背景乐、结算面板、通关演出
	sfx = MinigameSfx.new()
	add_child(sfx)

	bgm = MinigameBgm.attach(self)

	result_panel = MinigameResultPanel.new()
	result_panel.retry_pressed.connect(_on_result_retry)
	result_panel.exit_pressed.connect(_on_result_exit)
	add_child(result_panel)

	overlay = VictoryOverlay.new()
	overlay.host = self
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.visible = false
	add_child(overlay)


func _build_board_frame() -> Control:
	var frame := BoardFrame.new()
	frame.host = self
	frame.custom_minimum_size = Vector2(
		COLS * CELL + FRAME_PAD * 2.0,
		ROWS * CELL + FRAME_PAD * 2.0
	)
	board_view = BoardView.new()
	board_view.host = self
	board_view.position = Vector2(FRAME_PAD, FRAME_PAD)
	board_view.size = Vector2(COLS * CELL, ROWS * CELL)
	board_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(board_view)
	return frame


func _add_stat_panel(parent: Node, title: String, kind: StatDisplay.Kind, height: float, with_bar: bool) -> StatDisplay:
	# 面板不再单独画标题：图标 + 标签 + 数值本身已经把事说清楚了，
	# 再叠一层面板标题会挤成两行字
	var panel := AncientPanel.new()
	panel.header_h = 0.0
	panel.custom_minimum_size = Vector2(238, height)
	parent.add_child(panel)

	var stat := StatDisplay.new()
	stat.kind = kind
	stat.label = title
	stat.value = "0"
	stat.show_bar = with_bar
	panel.body.add_child(stat)
	return stat


func _add_key_row(parent: Node, keys: Array, desc: String) -> void:
	var hint := KeyHint.new()
	hint.keys = keys
	hint.desc = desc
	parent.add_child(hint)


func _refresh_hud() -> void:
	if stat_score != null:
		stat_score.value = str(score)
	if stat_lines != null:
		stat_lines.value = "%d / %d" % [lines, target_lines]
	if stat_level != null:
		stat_level.value = str(level)


func _redraw() -> void:
	if board_view != null:
		board_view.queue_redraw()
	if next_view != null:
		next_view.queue_redraw()
	if board_frame != null:
		board_frame.queue_redraw()


# ================================================================ 绘制：棋盘

func _draw_board(canvas: CanvasItem) -> void:
	var width := COLS * CELL
	var height := ROWS * CELL

	# 内部底板：上暖下冷的深紫，压一层极淡的宣纸纹理
	AncientDecor.vgrad(canvas, Rect2(0, 0, width, height), BOARD_FILL_TOP, BOARD_FILL_BOTTOM)
	_draw_paper_grain(canvas, width, height)

	# 网格
	for col in range(COLS + 1):
		canvas.draw_line(Vector2(col * CELL, 0), Vector2(col * CELL, height), GRID_LINE, 1.0)
	for row in range(ROWS + 1):
		canvas.draw_line(Vector2(0, row * CELL), Vector2(width, row * CELL), GRID_LINE, 1.0)

	# 消行进度：t=0 起裂，t=0.55 后化作碎片
	var t := 0.0
	if _clearing:
		t = clampf(1.0 - _clear_timer / CLEAR_TIME, 0.0, 1.0)

	# 已锁定的砖
	for row in range(ROWS):
		var shake := Vector2.ZERO
		if _clearing and _flash_rows.has(row) and t > 0.18 and t < 0.5:
			shake = Vector2(sin(t * 90.0) * 1.3, 0.0)
		for col in range(COLS):
			var value: int = board[row][col]
			if value > 0:
				var fade := 1.0
				if _clearing and _flash_rows.has(row):
					fade = 1.0 - clampf((t - 0.62) / 0.22, 0.0, 1.0)
				_draw_brick(canvas, col, row, PIECE_COLORS[value - 1], shake, fade)

	# 裂纹：金线在满行里蔓开，先暗后亮；同时整行泛一层暖光
	if _clearing and t < 0.62:
		var ca := clampf(t / 0.22, 0.0, 1.0)
		var glow := clampf((t - 0.22) / 0.2, 0.0, 1.0)
		for row in _flash_rows:
			canvas.draw_rect(Rect2(0.0, row * CELL, width, CELL), Color(1.0, 0.82, 0.50, 0.11 * glow), true)
			_draw_cracks(canvas, row, ca, glow)

	# 幽灵落点（画在实际方块下面）
	if piece_type > 0 and running:
		_draw_ghost(canvas)

	# 正在下落的方块
	if piece_type > 0 and (running or _clearing) and not game_over and _victory_t < 0.0:
		var color: Color = PIECE_COLORS[piece_type - 1]
		for cell in piece_cells:
			var bx: int = piece_pos.x + cell.x
			var by: int = piece_pos.y + cell.y
			if by >= 0:
				_draw_brick(canvas, bx, by, color, Vector2.ZERO, 1.0)

	# 碎片：从砖块位置向上飘散，越飘越淡
	if _clearing and t > 0.52:
		for sh in _shards:
			var local := clampf((t - 0.52 - float(sh["delay"])) / 0.42, 0.0, 1.0)
			if local <= 0.0:
				continue
			var pos: Vector2 = sh["pos"] + (sh["vel"] as Vector2) * local * 1.35
			var sz: Vector2 = sh["size"]
			var a: float = (1.0 - local) * 0.92
			var col := Color(1.0, 0.86, 0.58, a)
			canvas.draw_rect(Rect2(pos, sz), col, true)


## 极淡的纸面颗粒：几十个点，不代表任何图案，只是让大块深色不发死
func _draw_paper_grain(canvas: CanvasItem, width: float, height: float) -> void:
	for i in range(70):
		var x := _hash01(i, 3) * width
		var y := _hash01(i, 7) * height
		canvas.draw_circle(Vector2(x, y), 0.9, Color(1.0, 0.94, 0.84, 0.020))


## 稳定伪随机（同一格永远得到同一个值，避免颗粒闪烁）
func _hash01(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(absi(h) % 10007) / 10007.0


## 一块城砖：石面 + 倒角 + 左上受光 + 右下阴影 + 中央浅浮雕
func _draw_brick(canvas: CanvasItem, col: int, row: int, color: Color, shake: Vector2, fade: float = 1.0) -> void:
	if fade <= 0.02:
		return
	var x := col * CELL + 1.2 + shake.x
	var y := row * CELL + 1.2 + shake.y
	var rect := Rect2(x, y, CELL - 2.4, CELL - 2.4)
	var c := color if fade >= 1.0 else Color(color.r, color.g, color.b, color.a * fade)

	# 右下投影：砖块之间的缝，让每块独立
	canvas.draw_rect(Rect2(rect.position + Vector2(1.6, 1.8), rect.size), Color(0.05, 0.04, 0.08, 0.55 * fade), true)

	# 每块砖的明度按位置微抖一下，整片堆起来才不会像塑料积木
	var j := 0.93 + 0.14 * _hash01(col * 13 + row, 7)
	# 石面：本体 + 竖向微渐变（上亮下暗），对比压小一点才像石不像糖
	AncientDecor.vgrad(canvas, rect,
		Color(c.r * j, c.g * j, c.b * j, 0.98 * fade),
		Color(c.r * j * 0.88, c.g * j * 0.88, c.b * j * 0.88, 0.98 * fade))

	# 倒角：左上受光，右下压深
	canvas.draw_line(rect.position + Vector2(1.0, 1.0), Vector2(rect.end.x - 1.0, rect.position.y + 1.0), Color(1, 1, 1, 0.17 * fade), 1.0)
	canvas.draw_line(rect.position + Vector2(1.0, 1.0), Vector2(rect.position.x + 1.0, rect.end.y - 1.0), Color(1, 1, 1, 0.10 * fade), 1.0)
	canvas.draw_line(Vector2(rect.position.x + 1.0, rect.end.y - 1.0), Vector2(rect.end.x - 1.0, rect.end.y - 1.0), Color(0, 0, 0, 0.32 * fade), 1.0)
	canvas.draw_line(Vector2(rect.end.x - 1.0, rect.position.y + 1.0), Vector2(rect.end.x - 1.0, rect.end.y - 1.0), Color(0, 0, 0, 0.24 * fade), 1.0)

	# 独立的深色轮廓
	canvas.draw_rect(rect, Color(0.06, 0.05, 0.08, 0.62 * fade), false, 1.0)

	# 浅浮雕：一道横向凿线 + 左上角一小块磨痕，像被砌过、被摸过的旧砖
	var gy := rect.position.y + rect.size.y * 0.42
	canvas.draw_line(
		Vector2(rect.position.x + 4.0, gy),
		Vector2(rect.end.x - 4.0, gy),
		Color(0, 0, 0, 0.16 * fade),
		1.0
	)
	canvas.draw_line(
		Vector2(rect.position.x + 4.0, gy - 1.0),
		Vector2(rect.end.x - 4.0, gy - 1.0),
		Color(1, 1, 1, 0.10 * fade),
		1.0
	)
	canvas.draw_line(
		Vector2(rect.position.x + 3.6, rect.position.y + 3.6),
		Vector2(rect.position.x + rect.size.x * 0.44, rect.position.y + 3.6),
		Color(1, 1, 1, 0.13 * fade),
		1.4
	)

	# 石材颗粒：每格固定位置，不会闪；亮粒与暗坑各来几颗
	for i in range(5):
		var px := rect.position.x + 3.0 + _hash01(col * 7 + i, row * 11) * (rect.size.x - 6.0)
		var py := rect.position.y + 3.0 + _hash01(col * 3, row * 13 + i) * (rect.size.y - 6.0)
		if i < 3:
			canvas.draw_circle(Vector2(px, py), 0.7, Color(1, 1, 1, 0.09 * fade))
		else:
			canvas.draw_circle(Vector2(px, py), 0.9, Color(0, 0, 0, 0.12 * fade))


## 满行裂纹：一条主裂 + 两条分叉，先暗后亮（glow 控制发光）
func _draw_cracks(canvas: CanvasItem, row: int, alpha: float, glow: float) -> void:
	var row_y := row * CELL
	for col in range(COLS):
		var x0 := col * CELL
		var seed_a := col * 17 + row * 5
		# 七段折线：每段的上下起伏都另取一个种子，裂纹才不会一格一格重样
		var pts := PackedVector2Array()
		var seg_n := 7
		for i in range(seg_n):
			var u := float(i) / float(seg_n - 1)
			var px := x0 + 2.0 + u * (CELL - 4.0)
			var jitter := (_hash01(seed_a, 10 + i) - 0.5) * CELL * 0.46
			pts.append(Vector2(px, row_y + CELL * 0.5 + jitter))
		var col_lo := Color(1.0, 0.74, 0.36, 0.42 * alpha)
		var col_hi := Color(1.0, 0.90, 0.66, (0.40 + 0.60 * glow) * alpha)
		canvas.draw_polyline(pts, col_lo, 1.0 + glow * 0.8, true)
		if glow > 0.05:
			canvas.draw_polyline(pts, Color(col_hi.r, col_hi.g, col_hi.b, col_hi.a * glow), 1.8 * glow, true)
		# 分叉：从中间某一段再岔出去一小截
		var mid_i := 2 + int(_hash01(seed_a, 30) * 3.0)
		var mid: Vector2 = pts[mid_i]
		var dir := -1.0 if _hash01(seed_a, 31) > 0.5 else 1.0
		canvas.draw_line(
			mid,
			mid + Vector2(CELL * 0.12 * dir, CELL * (0.22 + 0.14 * _hash01(seed_a, 32))),
			Color(1.0, 0.84, 0.54, 0.26 * alpha * (0.4 + glow)),
			1.0,
			true
		)


## 幽灵落点：虚线框 + 极淡填充，一眼看出是「预告」
func _draw_ghost(canvas: CanvasItem) -> void:
	var ghost := _ghost_position()
	if ghost == piece_pos:
		return

	for cell in piece_cells:
		var bx: int = ghost.x + cell.x
		var by: int = ghost.y + cell.y
		if by < 0:
			continue
		var rect := Rect2(bx * CELL + 3.5, by * CELL + 3.5, CELL - 7.0, CELL - 7.0)
		canvas.draw_rect(rect, GHOST_FILL, true)
		AncientDecor.dashed_rect(canvas, rect, GHOST_EDGE, 3.5, 3.0)


# ================================================================ 绘制：预览

func _draw_next(canvas: CanvasItem) -> void:
	if next_type <= 0:
		return
	var cells: Array = PIECES[PIECE_ORDER[next_type - 1]]["cells"]
	var color: Color = PIECE_COLORS[next_type - 1]

	# 按方块实际占用的包围盒居中，而不是按矢量矩形的边长；
	# 否则 T / L / S 这类贴边的方块会整体偏左偏上
	var min_c := 99
	var max_c := -1
	var min_r := 99
	var max_r := -1
	for cell in cells:
		min_c = mini(min_c, cell.x)
		max_c = maxi(max_c, cell.x)
		min_r = mini(min_r, cell.y)
		max_r = maxi(max_r, cell.y)
	var offset_x: float = (PREVIEW_BOX - float(max_c - min_c + 1)) * 0.5 * PREVIEW_CELL - min_c * PREVIEW_CELL
	var offset_y: float = (PREVIEW_BOX - float(max_r - min_r + 1)) * 0.5 * PREVIEW_CELL - min_r * PREVIEW_CELL

	# 轻微呼吸：整块上下浮动 0.8px，不妨碍辨认形状
	var breathe := sin(_flow * TAU) * 0.8

	for cell in cells:
		var rect := Rect2(
			offset_x + cell.x * PREVIEW_CELL + 1.0,
			offset_y + cell.y * PREVIEW_CELL + 1.0 + breathe,
			PREVIEW_CELL - 2.0,
			PREVIEW_CELL - 2.0
		)
		canvas.draw_rect(Rect2(rect.position + Vector2(1.2, 1.4), rect.size), Color(0.05, 0.04, 0.08, 0.5), true)
		AncientDecor.vgrad(canvas, rect, color, color.darkened(0.18))
		canvas.draw_rect(rect, Color(0.06, 0.05, 0.08, 0.6), false, 1.0)
		canvas.draw_line(rect.position + Vector2(1.0, 1.0), Vector2(rect.end.x - 1.0, rect.position.y + 1.0), Color(1, 1, 1, 0.22), 1.0)
		canvas.draw_circle(rect.get_center(), PREVIEW_CELL * 0.13, Color(color.r * 1.25, color.g * 1.25, color.b * 1.25, 0.20))


# ================================================================ 内部视图类

## 棋盘外壳：切角铜框 + 双金边 + 四角回纹 + 流光
class BoardFrame extends Control:
	var host: Control
	var _flow := 0.0

	func _ready() -> void:
		set_process(true)

	func _process(delta: float) -> void:
		_flow = fposmod(_flow + delta * 0.22, 1.0)
		# 只有消行 / 通关时才让边框发光流动，平时保持安静
		if host != null and (host.get("_clearing") == true or host.get("_victory_t") >= 0.0):
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var glow := 0.0
		if host != null:
			if host.get("_clearing") == true:
				glow = 1.0
			elif host.get("_victory_t") >= 0.0:
				glow = 1.0

		# 外框底板：深铜色，比棋盘更暗
		AncientDecor.cut_panel(self, rect, Color(0.14, 0.11, 0.18, 0.94), AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.72), 12.0, 1.4, glow)

		# 内凹槽：压深一圈，棋盘才像嵌进去的
		var inner := Rect2(
			Vector2(TetrisFort.FRAME_PAD - 4.0, TetrisFort.FRAME_PAD - 4.0),
			size - Vector2((TetrisFort.FRAME_PAD - 4.0) * 2.0, (TetrisFort.FRAME_PAD - 4.0) * 2.0)
		)
		AncientDecor.cut_panel(self, inner, Color(0.06, 0.05, 0.09, 0.55), AncientTheme.alpha(AncientTheme.LAMP, 0.22 + glow * 0.3), 8.0, 1.0)

		# 四角回纹
		AncientDecor.fret_corners(self, rect, 16.0, AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.62 + glow * 0.3), 5.0, 1.2)

		# 内沿暖金描边（棋盘内容压在上面，所以只在外壳内缘画）
		var lip := inner.grow(1.5)
		var lip_pts := AncientDecor.cut_rect(lip, 8.0)
		var lip_closed := lip_pts.duplicate()
		lip_closed.append(lip_pts[0])
		draw_polyline(lip_closed, AncientTheme.alpha(AncientTheme.LAMP, 0.30 + glow * 0.45), 1.4, true)

		# 流光：只在强调态
		if glow > 0.5:
			AncientDecor.flow_edge(self, rect.grow(-2.0), _flow, AncientTheme.LAMP, 0.20, 1.8)

		# 右下角朱砂印
		AncientDecor.seal(self, Vector2(size.x - 22.0, size.y - 22.0), 13.0, AncientTheme.ROUGE, 0.45)


## 棋盘视图：只负责转调绘制
class BoardView extends Control:
	var host: Control

	func _draw() -> void:
		if host != null and host.has_method("_draw_board"):
			host.call("_draw_board", self)


## 预览视图
class NextPieceView extends Control:
	var host: Control

	func _draw() -> void:
		if host != null and host.has_method("_draw_next"):
			host.call("_draw_next", self)


## 通关演出：全屏暗下，城墙由碎片"砌"起来，再浮出题句
class VictoryOverlay extends Control:
	var host: Control

	func _draw() -> void:
		if host == null:
			return
		var t: float = host.get("_victory_t")
		if t < 0.0:
			return

		var s := size
		# 先压暗整个画面，UI 已在上层被隐藏
		var dim := clampf(t * 1.8, 0.0, 0.78)
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.04, 0.08, dim), true)

		var wall_w := s.x * 0.34
		var wall_h := s.y * 0.22
		var base := Vector2(s.x * 0.5, s.y * 0.82)
		var rise := clampf((t - 0.06) / 0.42, 0.0, 1.0)

		# 地平线光：托住城墙，也把画面下半部提亮一点
		AncientDecor.vgrad(self, Rect2(0.0, base.y - 26.0, s.x, s.y - base.y + 26.0),
			Color(0, 0, 0, 0), Color(1.0, 0.72, 0.44, 0.13 * clampf((t - 0.10) / 0.5, 0.0, 1.0)))

		if rise > 0.001:
			var h := wall_h * rise
			var top_y := base.y - h

			# 墙后一圈暖光，把发光砖墙托在暮色里
			AncientDecor.soft_glow(self, Vector2(base.x, base.y - wall_h * 0.5), wall_w * 0.82,
				Color(1.0, 0.74, 0.46), 16, 0.016 * rise)

			# 城墙用"发光砖格"砌，而不是一整块实心色块：
			# 砖一块块亮起来，才看得出是在筑城，也不会糊成一块黑方块。
			var rows := 9
			var cols := 13
			var bw := wall_w / float(cols)
			var rh := wall_h / float(rows)
			var filled := rise * float(rows)
			var gold := Color(1.0, 0.86, 0.60)
			for r in range(rows):
				var a := clampf(filled - float(r), 0.0, 1.0)
				if a <= 0.01:
					continue
				var y := base.y - float(r + 1) * rh
				var shift := bw * 0.5 if r % 2 == 0 else 0.0
				for c in range(-1, cols + 1):
					var x := base.x - wall_w * 0.5 + shift + float(c) * bw
					var cell := Rect2(x + 1.0, y + 1.0, bw - 2.0, rh - 2.0)
					if cell.end.x < base.x - wall_w * 0.5 - 0.5 or cell.position.x > base.x + wall_w * 0.5 + 0.5:
						continue
					# 只留墙身范围内的砖，边缘裁齐
					cell = cell.intersection(Rect2(base.x - wall_w * 0.5, y, wall_w, rh - 1.0))
					if cell.size.x < 2.0 or cell.size.y < 2.0:
						continue
					draw_rect(cell, Color(1.0, 0.78, 0.50, 0.055 * a), true)
					draw_rect(cell, Color(gold.r, gold.g, gold.b, 0.30 * a), false, 1.0)

			# 垛口：墙砌到顶后再长出来
			if rise > 0.82:
				var m := clampf((rise - 0.82) / 0.18, 0.0, 1.0)
				# 垛口要宽、缝要开，太密会像一排窗格而不是城垛
				var merlon := 22.0
				var mx := base.x - wall_w * 0.5
				while mx < base.x + wall_w * 0.5 - 4.0:
					var mw := minf(merlon, base.x + wall_w * 0.5 - mx)
					var mr := Rect2(mx, top_y - 11.0 * m, mw, 11.0 * m)
					if mr.size.y > 1.5 and mr.size.x > 3.0:
						draw_rect(mr, Color(1.0, 0.78, 0.50, 0.055 * m), true)
						draw_rect(mr, Color(gold.r, gold.g, gold.b, 0.32 * m), false, 1.0)
					mx += merlon + 11.0

			# 墙顶金线 + 贴地的地平线，把墙"放"在地上而不是浮着
			draw_line(Vector2(base.x - wall_w * 0.5, top_y), Vector2(base.x + wall_w * 0.5, top_y),
				Color(1.0, 0.90, 0.68, (0.85 if rise > 0.82 else 0.10) * rise), 1.6)
			# 墙脚一抹暗影，墙才"坐"在地上而不是浮着
			AncientDecor.vgrad(self, Rect2(base.x - wall_w * 0.62, base.y - 2.0, wall_w * 1.24, 16.0),
				Color(0.04, 0.03, 0.06, 0.55 * rise), Color(0, 0, 0, 0))
			draw_line(Vector2(base.x - wall_w * 0.62, base.y), Vector2(base.x + wall_w * 0.62, base.y),
				Color(1.0, 0.84, 0.56, 0.34 * rise), 1.2)

			# 门洞：一圈拱形轮廓 + 里面一团暖光，是"有人在守"的意思
			# 拱顶半径 = 门宽一半，门太矮时拱会翻到地平线以下、轮廓自交，
			# 三角化会直接报错，所以必须等墙砌够了再画
			var gate_w := minf(wall_w * 0.16, 30.0)
			var gate_r := gate_w * 0.5
			var gate_h := minf(wall_h * 0.58, 34.0) * rise
			if gate_h > gate_r + 3.0:
				var gx := base.x - gate_w * 0.5
				var gy := base.y - gate_h
				var arch := PackedVector2Array()
				arch.append(Vector2(gx, base.y))
				# 拱弧从 PI 起，第一个点就是 (gx, gy + r)，别再补一遍
				for i2 in range(9):
					var a2 := PI + PI * float(i2) / 8.0
					arch.append(Vector2(base.x + cos(a2) * gate_r, gy + gate_r + sin(a2) * gate_r))
				arch.append(Vector2(gx + gate_w, base.y))
				AncientDecor.soft_glow(self, Vector2(base.x, base.y - gate_h * 0.5), gate_w * 1.5,
					Color(1.0, 0.82, 0.54), 14, 0.045 * rise)
				draw_colored_polygon(arch, Color(1.0, 0.74, 0.44, 0.13 * rise))
				draw_polyline(arch, Color(1.0, 0.88, 0.64, 0.62 * rise), 1.2, true)

		# 汇聚的碎片：由外向内收到墙顶，收束后化作一点金芒
		var gather := clampf((t - 0.10) / 0.55, 0.0, 1.0)
		var fade_out := clampf((t - 0.52) / 0.30, 0.0, 1.0)
		if gather > 0.0 and fade_out < 1.0:
			for i in range(56):
				var ang := TAU * float(i) / 56.0 + float(i % 3) * 0.4
				var radius := lerpf(400.0, 5.0, gather)
				# 落点沿墙顶一字排开，碎片是"砌"上去的，不是堆成一团
				var seed_x := float((i * 7919) % 1000) / 1000.0
				var target := Vector2(base.x + (seed_x - 0.5) * wall_w * 0.92, base.y - wall_h * rise - 1.0)
				var p := target + Vector2(cos(ang) * radius * 1.55, sin(ang) * radius * 0.62)
				var a: float = (1.0 - fade_out) * (0.35 + 0.55 * gather)
				draw_rect(Rect2(p, Vector2(2.2, 2.2)), Color(1.0, 0.86, 0.58, a), true)

		# 题句
		var text_alpha := clampf((t - 0.58) / 0.30, 0.0, 1.0)
		if text_alpha > 0.01:
			var f := AncientTheme.title_font()
			var fs := 21
			var line := "一砖一瓦，皆是守望。"
			var tw := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
			var pos := Vector2((s.x - tw) * 0.5, s.y * 0.905 + (1.0 - text_alpha) * 10.0)
			AncientDecor.soft_glow(self, Vector2(s.x * 0.5, pos.y - 7.0), tw * 0.85, Color(0.04, 0.03, 0.06), 16, 0.030 * text_alpha)
			draw_string(f, pos + Vector2(0.8, 0.8), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, AncientTheme.alpha(AncientTheme.LAMP, 0.16 * text_alpha))
			draw_string(f, pos, line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, Color(1.0, 0.93, 0.80, text_alpha))
			AncientDecor.divider(self, Vector2(s.x * 0.5, pos.y + 15.0), 96.0, AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.55 * text_alpha))
