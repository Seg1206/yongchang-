extends Control
class_name TetrisFort

## 成员 A：俄罗斯方块（A2）· 第一轮：可玩的核心闭环
##
## 玩法：10 列 × 20 行。方砖下落，拼满整行即消除。
## 达到目标行数 → game_finished("tetris_fort", true)
## 方砖顶到出生区 → game_finished("tetris_fort", false)
##
## 操作：
##   ← →     左右移动（支持长按连发）
##   ↑ / W   旋转
##   ↓ / S   软降（加速下落，每格 +1 分）
##   空格    硬降（直接落底，每格 +2 分）
##   R       重开
##   Esc     退出
##
## 第一轮只做「能玩的闭环」，主题化砖块贴图、下一个方块预览、
## 幽灵落点、关卡加速、音效留到第二轮。

signal game_finished(game_id: String, success: bool)
signal game_exited(game_id: String)

const GAME_ID := "tetris_fort"
const COLS := 10
const ROWS := 20

## 通关目标：消满这么多行算过关
const TARGET_LINES := 10

## 单元格像素边长
const CELL := 26.0

## 自动下落基础间隔（秒），等级越高越快
const FALL_BASE := 0.8
const FALL_MIN := 0.12

## 左右长按连发：首次延迟 / 连发间隔（秒）
const DAS_DELAY := 0.17
const DAS_REPEAT := 0.05

## 经典消行计分表（1/2/3/4 行）
const LINE_SCORES := [0, 100, 300, 500, 800]

## 7 种方块的初始形态，坐标是「方框内」的相对格
## I 用 4×4 方框，O 用 2×2，其余用 3×3 —— 旋转时按方框尺寸绕中心转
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

## 古堡主题配色：城砖、青瓦、木梁、铜绿、沙石、墨漆、朱漆
const PIECE_COLORS := [
	Color(0.55, 0.62, 0.66),  # I 青灰瓦
	Color(0.82, 0.70, 0.42),  # O 沙石
	Color(0.72, 0.32, 0.28),  # T 朱漆
	Color(0.42, 0.66, 0.48),  # S 苔绿
	Color(0.78, 0.45, 0.35),  # Z 旧砖
	Color(0.45, 0.55, 0.72),  # J 石青
	Color(0.60, 0.42, 0.28),  # L 木褐
]

const COLOR_BOARD_BG := Color(0.09, 0.08, 0.07, 1.0)
const COLOR_GRID := Color(1.0, 1.0, 1.0, 0.05)

## 棋盘：board[row][col]，0 表示空，1..7 表示已锁定的方块类型
var board: Array = []

## 当前方块
var piece_type := 0            # 1..7，0 表示无
var piece_cells: Array = []    # 方框内相对坐标
var piece_box := 3             # 方框边长
var piece_pos := Vector2i(0, 0)

## 计分
var score := 0
var lines := 0
var level := 1
var target_lines := TARGET_LINES

## 状态
var running := false
var cleared := false
var game_over := false

var _fall_timer := 0.0
var _das_timer := 0.0
var _das_dir := 0
var _rng := RandomNumberGenerator.new()

## 界面节点
var board_view: Control
var score_label: Label
var lines_label: Label
var level_label: Label
var status_label: Label
var restart_button: Button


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
	for row in range(ROWS):
		var line: Array = []
		line.resize(COLS)
		line.fill(0)
		board.append(line)

	score = 0
	lines = 0
	level = 1
	running = true
	cleared = false
	game_over = false
	_fall_timer = 0.0
	_das_timer = 0.0
	_das_dir = 0
	piece_type = 0

	_spawn_piece()
	_refresh_hud()
	if status_label != null:
		status_label.text = "方砖落满整行即消除，消满 %d 行过关" % TARGET_LINES
	if restart_button != null:
		restart_button.visible = false
	_redraw()


## 供管理器暂停 / 恢复（本项目暂时不用，但保持接口统一）
func pause_game() -> void:
	running = false


func resume_game() -> void:
	if not game_over and not cleared:
		running = true


# ================================================================ 主循环

func _process(delta: float) -> void:
	if not running:
		return

	_handle_held_keys(delta)

	_fall_timer += delta
	if _fall_timer >= _fall_interval():
		_fall_timer = 0.0
		_step_down()


func _fall_interval() -> float:
	var interval: float = FALL_BASE - float(level - 1) * 0.06
	return maxf(interval, FALL_MIN)


# ================================================================ 输入

func _input(event: InputEvent) -> void:
	if not visible:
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
			get_viewport().set_input_as_handled()
		KEY_RIGHT, KEY_D:
			if _try_move(1, 0):
				_das_dir = 1
				_das_timer = 0.0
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


## 长按左右时的连发（DAS）
func _handle_held_keys(delta: float) -> void:
	if _das_dir == 0:
		return
	var dir := _das_dir
	var still_held := Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A) if dir < 0 \
			else Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
	if not still_held:
		_das_dir = 0
		return

	_das_timer += delta
	var threshold: float = DAS_DELAY if _das_timer < DAS_DELAY else DAS_REPEAT
	if _das_timer >= threshold:
		_das_timer = 0.0
		_try_move(dir, 0)


func _unhandled_key_input(_event: InputEvent) -> void:
	pass


# ================================================================ 方块操作

func _spawn_piece() -> void:
	piece_type = _rng.randi_range(1, PIECE_ORDER.size())
	_apply_piece_shape(piece_type)
	piece_box = int(PIECES[PIECE_ORDER[piece_type - 1]]["box"])
	piece_pos = Vector2i(int((COLS - piece_box) / 2), 0)

	if not _can_place(piece_cells, piece_pos):
		_end_game(false)


func _apply_piece_shape(type_index: int) -> void:
	var key: String = PIECE_ORDER[type_index - 1]
	piece_cells = (PIECES[key]["cells"] as Array).duplicate()
	piece_box = int(PIECES[key]["box"])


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
		return  # O 型旋转没意义

	var rotated: Array = []
	for cell in piece_cells:
		# 顺时针 90°：(x, y) → (box-1-y, x)
		rotated.append(Vector2i(piece_box - 1 - cell.y, cell.x))

	# 简易踢墙：中心不行就左右挪一格试试，避免贴边时转不动
	for offset in [0, -1, 1, -2, 2]:
		var candidate := piece_pos + Vector2i(offset, 0)
		if _can_place(rotated, candidate):
			piece_cells = rotated
			piece_pos = candidate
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


## 判断这组格子放在 pos 是否合法：不越界、不重叠
func _can_place(cells: Array, origin: Vector2i) -> bool:
	for cell in cells:
		var bx: int = origin.x + cell.x
		var by: int = origin.y + cell.y

		if bx < 0 or bx >= COLS:
			return false
		if by >= ROWS:
			return false
		# 出生区允许在棋盘上方（by < 0），此时只看横向
		if by < 0:
			continue
		if board[by][bx] != 0:
			return false
	return true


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

	var cleared_rows := _clear_full_rows()
	if cleared_rows > 0:
		score += LINE_SCORES[min(cleared_rows, 4)] * level
		lines += cleared_rows
		level = 1 + int(lines / 10)
		_refresh_hud()

	_redraw()

	if cleared_rows > 0 and lines >= target_lines:
		_end_game(true)
		return

	_spawn_piece()


## 消除所有满行，返回消除的行数
func _clear_full_rows() -> int:
	var remaining: Array = []
	var cleared_count := 0

	for row in range(ROWS):
		var full := true
		for col in range(COLS):
			if board[row][col] == 0:
				full = false
				break
		if full:
			cleared_count += 1
		else:
			remaining.append(board[row])

	# 顶部补齐空行
	while remaining.size() < ROWS:
		var empty: Array = []
		empty.resize(COLS)
		empty.fill(0)
		remaining.push_front(empty)

	board = remaining
	return cleared_count


# ================================================================ 结束

func _end_game(success: bool) -> void:
	if game_over or cleared:
		return

	running = false
	game_over = not success
	cleared = success

	if status_label != null:
		if success:
			status_label.text = "城墙守住了！消行 %d，得分 %d" % [lines, score]
		else:
			status_label.text = "方砖堆到顶了，消行 %d，得分 %d" % [lines, score]
	if restart_button != null:
		restart_button.visible = true

	_redraw()
	game_finished.emit(GAME_ID, success)


func _request_exit() -> void:
	running = false
	game_exited.emit(GAME_ID)


# ================================================================ 界面

func _build_ui() -> void:
	SharedUI.add_full_background(self)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	center.add_child(row)

	# --- 左：标题 + 棋盘 ---
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)

	var title := SharedUI.make_title("永昌堡 · 城砖")
	left.add_child(title)

	board_view = BoardView.new()
	board_view.host = self
	board_view.custom_minimum_size = Vector2(COLS * CELL, ROWS * CELL)
	left.add_child(board_view)

	# --- 右：数据 + 操作说明 ---
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 12)
	right.custom_minimum_size = Vector2(220, 0)
	row.add_child(right)

	var panel := PanelContainer.new()
	SharedUI.style_panel(panel)
	right.add_child(panel)

	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	panel.add_child(stats)

	score_label = _make_stat(stats, "得分：0")
	lines_label = _make_stat(stats, "消行：0 / %d" % TARGET_LINES)
	level_label = _make_stat(stats, "等级：1")

	status_label = Label.new()
	status_label.text = ""
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(200, 60)
	status_label.add_theme_font_size_override("font_size", SharedUI.FONT_SMALL)
	status_label.add_theme_color_override("font_color", SharedUI.COLOR_INK)
	right.add_child(status_label)

	var help := Label.new()
	help.text = "← →  移动\n↑ / W  旋转\n↓ / S  软降\n空格  直落\nR  重开　Esc  退出"
	help.add_theme_font_size_override("font_size", SharedUI.FONT_SMALL)
	help.add_theme_color_override("font_color", Color(0.72, 0.68, 0.60, 1.0))
	right.add_child(help)

	restart_button = Button.new()
	restart_button.text = "再来一局"
	restart_button.visible = false
	restart_button.pressed.connect(start_game)
	SharedUI.style_button(restart_button, SharedUI.COLOR_GREEN)
	right.add_child(restart_button)

	var exit_button := Button.new()
	exit_button.text = "离开"
	exit_button.pressed.connect(_request_exit)
	SharedUI.style_button(exit_button, SharedUI.COLOR_RED)
	right.add_child(exit_button)


func _make_stat(parent: Node, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", SharedUI.FONT_BODY)
	label.add_theme_color_override("font_color", SharedUI.COLOR_GOLD)
	parent.add_child(label)
	return label


func _refresh_hud() -> void:
	if score_label != null:
		score_label.text = "得分：%d" % score
	if lines_label != null:
		lines_label.text = "消行：%d / %d" % [lines, target_lines]
	if level_label != null:
		level_label.text = "等级：%d" % level


func _redraw() -> void:
	if board_view != null:
		board_view.queue_redraw()


# ================================================================ 绘制

## 棋盘绘制由内部类回调到这里，避免把 200 个格子做成 200 个节点
func _draw_board(canvas: CanvasItem) -> void:
	var width := COLS * CELL
	var height := ROWS * CELL
	var board_rect := Rect2(Vector2.ZERO, Vector2(width, height))

	canvas.draw_rect(board_rect, COLOR_BOARD_BG, true)

	for col in range(COLS + 1):
		canvas.draw_line(Vector2(col * CELL, 0), Vector2(col * CELL, height), COLOR_GRID, 1.0)
	for row in range(ROWS + 1):
		canvas.draw_line(Vector2(0, row * CELL), Vector2(width, row * CELL), COLOR_GRID, 1.0)

	# 已锁定的砖
	for row in range(ROWS):
		for col in range(COLS):
			var value: int = board[row][col]
			if value > 0:
				_draw_cell(canvas, col, row, PIECE_COLORS[value - 1])

	# 正在下落的方块
	if piece_type > 0 and running:
		var color: Color = PIECE_COLORS[piece_type - 1]
		for cell in piece_cells:
			var bx: int = piece_pos.x + cell.x
			var by: int = piece_pos.y + cell.y
			if by >= 0:
				_draw_cell(canvas, bx, by, color)

	canvas.draw_rect(board_rect, SharedUI.COLOR_GOLD, false, 2.0)


func _draw_cell(canvas: CanvasItem, col: int, row: int, color: Color) -> void:
	var rect := Rect2(col * CELL + 1.5, row * CELL + 1.5, CELL - 3.0, CELL - 3.0)
	canvas.draw_rect(rect, color, true)
	# 顶部高光 + 底部阴影，做出砖块的体积感
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3.0)), color.lightened(0.28), true)
	canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 3.0), Vector2(rect.size.x, 3.0)), color.darkened(0.30), true)
	canvas.draw_rect(rect, color.darkened(0.42), false, 1.0)


## 棋盘视图：只负责转调绘制，状态全部留在 TetrisFort 里
class BoardView extends Control:
	var host: Control

	func _draw() -> void:
		if host != null and host.has_method("_draw_board"):
			host.call("_draw_board", self)
