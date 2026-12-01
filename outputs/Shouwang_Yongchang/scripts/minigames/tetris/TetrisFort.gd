extends Control
class_name TetrisFort

## 成员 A：俄罗斯方块（A2）· 第二轮：城墙主题化 + 手感打磨
##
## 玩法：10 列 × 20 行。方砖下落，拼满整行即消除。
## 达到目标行数 → game_finished("tetris_fort", true)
## 方砖顶到出生区 → game_finished("tetris_fort", false)
##
## 操作：
##   ← →     左右移动（支持长按连发）
##   ↑ / W   旋转
##   ↓ / S   软降（每格 +1 分）
##   空格    硬降（每格 +2 分）
##   R       重开
##   Esc     退出
##
## 第二轮新增：
##   · 城墙砖缝渲染（错缝排列）、箭垛边框、城门拱形装饰
##   · 下一个方块预览
##   · 幽灵落点（半透明投影）
##   · 消行白闪反馈 + 消除行数提示
##   · 7-bag 随机（七种方块每轮各出现一次，比纯随机公平）
##   · 升级提示

signal game_finished(game_id: String, success: bool)
signal game_exited(game_id: String)

const GAME_ID := "tetris_fort"
const COLS := 10
const ROWS := 20

## 通关目标：消满这么多行算过关
const TARGET_LINES := 10

## 单元格像素边长
const CELL := 24.0

## 自动下落基础间隔（秒），等级越高越快
const FALL_BASE := 0.8
const FALL_MIN := 0.12
const FALL_STEP := 0.06

## 左右长按连发：首次延迟 / 连发间隔（秒）
const DAS_DELAY := 0.17
const DAS_REPEAT := 0.05

## 经典消行计分表（1/2/3/4 行）
const LINE_SCORES := [0, 100, 300, 500, 800]

## 消行白闪时长（秒）
const CLEAR_FLASH_TIME := 0.18

## 预览区单元格边长与方框格数
const PREVIEW_CELL := 16.0
const PREVIEW_BOX := 4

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

## 砖块配色：盖在绢面上的矿物色块
## 青瓷、赭黄、胭脂、苔绿、赭红、靛青、木褐
const PIECE_COLORS := [
	Color("#8fa89c"),
	Color("#c9a34e"),
	Color("#b0465a"),
	Color("#5d7f5a"),
	Color("#b06a4a"),
	Color("#4a6274"),
	Color("#8a6a3f"),
]

## 棋盘是「绢」，不是暗色牌桌。比背景绢面略亮一档，显得是压在上面的一层
const COLOR_BOARD_BG := Color("#fdf6e9")
const COLOR_GRID := Color(0.20, 0.17, 0.30, 0.13)
const COLOR_BACKDROP := Color(0.20, 0.17, 0.30, 0.04)
const COLOR_GHOST := Color(0.30, 0.22, 0.40, 0.05)
const COLOR_GHOST_EDGE := Color(0.32, 0.24, 0.44, 0.45)
## 绢面上的外框与装饰线：暗朱金
const COLOR_FRAME := Color("#9a7358")
const COLOR_DECOR := Color(0.34, 0.24, 0.40, 0.58)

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

var _fall_timer := 0.0
var _das_timer := 0.0
var _das_dir := 0
var _rng := RandomNumberGenerator.new()
var _bag: Array = []

## 界面节点
var board_view: Control
var next_view: Control
var title_label: Label
var score_label: Label
var lines_label: Label
var level_label: Label
var status_label: Label
var restart_button: Button

## 音效与结算面板（共用组件）
var sfx: MinigameSfx
var result_panel: MinigameResultPanel

## 本局用时（秒）
var elapsed := 0.0
## 本次会话里是否通关过：重开后仍然保留，避免玩家通关后手滑重玩把进度弄丢
var _ever_won := false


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
	_fall_timer = 0.0
	_das_timer = 0.0
	_das_dir = 0
	piece_type = 0
	_bag.clear()
	next_type = _draw_type()

	_spawn_piece()
	_refresh_hud()
	if status_label != null:
		status_label.text = "消满 %d 行即过关" % TARGET_LINES
	if restart_button != null:
		restart_button.visible = false
	if result_panel != null:
		result_panel.dismiss()
	_redraw()


## 供管理器暂停 / 恢复
func pause_game() -> void:
	running = false


func resume_game() -> void:
	if not game_over and not cleared and not _clearing:
		running = true


# ================================================================ 主循环

func _process(delta: float) -> void:
	if _clearing:
		_clear_timer -= delta
		if _clear_timer <= 0.0:
			_finish_clear()
		else:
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
	# 结算面板开着的时候，按键交给面板自己处理（回车确认 / Esc 离开）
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


## 长按左右时的连发（DAS）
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

## 7-bag 随机：把七种方块洗成一副牌，依次发完再洗新的一副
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


## 幽灵落点：当前方块直接落到底会在哪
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

	# 先播白闪，闪完再真正消除
	_flash_rows = full_rows
	_clearing = true
	_clear_timer = CLEAR_FLASH_TIME
	running = false
	# 一次消得越多，声音越响
	_play("clear", -2.0 + 1.5 * float(full_rows.size()))
	_redraw()


func _finish_clear() -> void:
	var count := _flash_rows.size()
	_remove_rows(_flash_rows)
	_flash_rows.clear()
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
			status_label.text = "城墙加固！进入第 %d 级，落速加快" % level
	elif status_label != null:
		status_label.text = "消除 %d 行，+%d 分" % [count, gain]

	_spawn_piece()


## 找出所有满行（行号从小到大）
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


## 去掉指定行，上面的行整体下落，顶部补空行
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


## 兼容旧调用：直接消除所有满行并返回行数（不等动画）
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
			status_label.text = "城墙守住了！消行 %d，得分 %d" % [lines, score]
		else:
			status_label.text = "方砖堆到顶了，消行 %d，得分 %d" % [lines, score]

	_play("win" if success else "lose")
	_redraw()
	_show_result(success)


## 结算面板：先弹出来，由玩家决定何时结束。
## 管理器收到 game_finished 后只等 0.9 秒就自动收起，所以信号必须等玩家确认再发。
func _show_result(success: bool) -> void:
	if result_panel == null:
		# 没有界面（纯逻辑测试环境）时退回旧行为，直接上报
		game_finished.emit(GAME_ID, success)
		return

	var stats := [
		["得分", str(score)],
		["消除行数", "%d / %d" % [lines, target_lines]],
		["到达等级", str(level)],
		["用时", MinigameUI.format_time(elapsed)],
	]

	if success:
		result_panel.present(
			"城墙守住了",
			"砖石归位，这一段旧事替你记下了",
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
	if result_panel != null:
		result_panel.dismiss()
	# 本次会话里赢过就按通关上报，别因为多玩一局把已拿到的进度弄丢
	if _ever_won:
		game_finished.emit(GAME_ID, true)
	else:
		game_exited.emit(GAME_ID)


func _request_exit() -> void:
	if result_panel != null and result_panel.is_showing():
		_on_result_exit()
		return
	running = false
	if result_panel != null:
		result_panel.dismiss()
	# 本次会话赢过就直接按通关上报，否则算放弃
	if _ever_won:
		game_finished.emit(GAME_ID, true)
	else:
		game_exited.emit(GAME_ID)


func _play(sound: String, extra_db: float = 0.0) -> void:
	if sfx != null:
		sfx.play(sound, extra_db)


# ================================================================ 界面

func _build_ui() -> void:
	# 绢本黄昏底的背景：暖金天光 + 藕粉花影 + 飘落花瓣
	var bg := SilkBackground.new()
	bg.style = SilkBackground.Style.SHEET
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	center.add_child(row)

	# --- 左：标题 + 棋盘 ---
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)

	title_label = MinigameUI.make_label("永昌堡 · 城砖", 26, MinigameUI.INK)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(title_label)

	board_view = BoardView.new()
	board_view.host = self
	board_view.custom_minimum_size = Vector2(COLS * CELL, ROWS * CELL)
	left.add_child(board_view)

	# --- 右：数据 + 预览 + 说明（墨绿卡片，与书房 HUD 同色） ---
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.custom_minimum_size = Vector2(224, 0)
	row.add_child(right)

	var panel := MinigameUI.make_ink_panel()
	right.add_child(panel)

	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 6)
	panel.add_child(stats)

	score_label = _make_stat(stats, "得分：0")
	lines_label = _make_stat(stats, "消行：0 / %d" % TARGET_LINES)
	level_label = _make_stat(stats, "等级：1")

	# 下一个方块预览
	var next_panel := MinigameUI.make_ink_panel()
	right.add_child(next_panel)

	var next_box := VBoxContainer.new()
	next_box.add_theme_constant_override("separation", 4)
	next_panel.add_child(next_box)

	var next_title := MinigameUI.make_label("下一个", SharedUI.FONT_SMALL, MinigameUI.SAND)
	next_box.add_child(next_title)

	next_view = NextPieceView.new()
	next_view.host = self
	next_view.custom_minimum_size = Vector2(PREVIEW_BOX * PREVIEW_CELL, PREVIEW_BOX * PREVIEW_CELL)
	next_box.add_child(next_view)

	# 状态提示在卡片之外，落在纸面上，必须用墨色才看得清
	status_label = MinigameUI.make_label(" ", SharedUI.FONT_SMALL, MinigameUI.INK_SOFT)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(200, 52)
	right.add_child(status_label)

	var help := MinigameUI.make_label(
		"← →  移动\n↑ / W  旋转\n↓ / S  软降\n空格  直落\nR  重开　Esc  退出",
		SharedUI.FONT_SMALL,
		MinigameUI.INK_FAINT
	)
	right.add_child(help)

	restart_button = MinigameUI.make_paper_button("再来一局", SharedUI.FONT_BODY)
	restart_button.visible = false
	restart_button.pressed.connect(start_game)
	right.add_child(restart_button)

	var exit_button := MinigameUI.make_paper_button("离开", SharedUI.FONT_BODY, MinigameUI.CINNABAR)
	exit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	exit_button.custom_minimum_size = Vector2(132, 42)
	exit_button.pressed.connect(_request_exit)
	right.add_child(exit_button)

	# 音效与结算面板：最后添加，保证面板盖在所有内容之上
	sfx = MinigameSfx.new()
	add_child(sfx)

	result_panel = MinigameResultPanel.new()
	result_panel.retry_pressed.connect(_on_result_retry)
	result_panel.exit_pressed.connect(_on_result_exit)
	add_child(result_panel)

	# 项目默认字体不含中文，统一换成系统字体；标题单独用衬线体
	MinigameUI.apply_font_to_tree(self)
	title_label.add_theme_font_override("font", MinigameUI.serif_font())


func _make_stat(parent: Node, text: String) -> Label:
	var label := MinigameUI.make_label(text, SharedUI.FONT_BODY, MinigameUI.CREAM)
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
	if next_view != null:
		next_view.queue_redraw()


# ================================================================ 绘制

func _draw_board(canvas: CanvasItem) -> void:
	var width := COLS * CELL
	var height := ROWS * CELL
	var board_rect := Rect2(Vector2.ZERO, Vector2(width, height))

	canvas.draw_rect(board_rect, COLOR_BOARD_BG, true)
	# 绢面受光：顶上一抹暖、底下一层冷，整块才不是死白
	canvas.draw_polygon(
		PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(width, 0.0),
			Vector2(width, height),
			Vector2(0.0, height),
		]),
		PackedColorArray([
			Color(1.0, 0.84, 0.58, 0.16),
			Color(1.0, 0.84, 0.58, 0.16),
			Color(0.62, 0.52, 0.78, 0.10),
			Color(0.62, 0.52, 0.78, 0.10),
		])
	)
	_draw_wall_backdrop(canvas, width, height)
	_draw_grid(canvas, width, height)

	# 已锁定的砖
	for row in range(ROWS):
		for col in range(COLS):
			var value: int = board[row][col]
			if value > 0:
				_draw_brick(canvas, col, row, PIECE_COLORS[value - 1])

	# 幽灵落点（画在实际方块下面）
	if piece_type > 0 and running:
		_draw_ghost(canvas)

	# 正在下落的方块
	if piece_type > 0 and (running or _clearing) and not game_over:
		var color: Color = PIECE_COLORS[piece_type - 1]
		for cell in piece_cells:
			var bx: int = piece_pos.x + cell.x
			var by: int = piece_pos.y + cell.y
			if by >= 0:
				_draw_brick(canvas, bx, by, color)

	# 消行闪白（纸面上用接近纯白的暖白，闪完就消失）
	if _clearing:
		var ratio: float = clampf(_clear_timer / CLEAR_FLASH_TIME, 0.0, 1.0)
		for row in _flash_rows:
			canvas.draw_rect(Rect2(0, row * CELL, width, CELL), Color(1.0, 0.99, 0.93, 0.88 * ratio), true)

	# 双线版框，像古籍页面的边栏
	canvas.draw_rect(board_rect, COLOR_FRAME, false, 2.0)
	canvas.draw_rect(board_rect.grow(-4.0), MinigameUI.with_alpha(COLOR_FRAME, 0.45), false, 1.0)
	_draw_merlons(canvas, width)
	_draw_seal(canvas, width, height)


## 城墙背景：淡墨砖缝 + 底部城门拱
func _draw_wall_backdrop(canvas: CanvasItem, width: float, height: float) -> void:
	var brick_h := 40.0
	var brick_w := 64.0
	var course := 0
	var y := 0.0
	while y < height:
		canvas.draw_line(Vector2(0, y), Vector2(width, y), COLOR_BACKDROP, 1.0)
		var x := 0.0 if course % 2 == 0 else brick_w * 0.5
		while x < width:
			canvas.draw_line(Vector2(x, y), Vector2(x, minf(y + brick_h, height)), COLOR_BACKDROP, 1.0)
			x += brick_w
		y += brick_h
		course += 1

	# 底部城门：两根门柱 + 半圆拱，墨线线描
	var gate_w := width * 0.36
	var gate_h := 74.0
	var cx := width * 0.5
	var top := height - gate_h
	canvas.draw_line(Vector2(cx - gate_w * 0.5, height), Vector2(cx - gate_w * 0.5, top + gate_w * 0.5), COLOR_DECOR, 1.5)
	canvas.draw_line(Vector2(cx + gate_w * 0.5, height), Vector2(cx + gate_w * 0.5, top + gate_w * 0.5), COLOR_DECOR, 1.5)
	canvas.draw_arc(Vector2(cx, top + gate_w * 0.5), gate_w * 0.5, PI, TAU, 24, COLOR_DECOR, 1.5)


func _draw_grid(canvas: CanvasItem, width: float, height: float) -> void:
	for col in range(COLS + 1):
		canvas.draw_line(Vector2(col * CELL, 0), Vector2(col * CELL, height), COLOR_GRID, 1.0)
	for row in range(ROWS + 1):
		canvas.draw_line(Vector2(0, row * CELL), Vector2(width, row * CELL), COLOR_GRID, 1.0)


## 顶部箭垛：墨色短垛，压在版框上沿之外
func _draw_merlons(canvas: CanvasItem, width: float) -> void:
	var step := CELL * 2.0
	var x := step * 0.5
	while x + CELL * 0.7 <= width:
		canvas.draw_line(Vector2(x, -5.0), Vector2(x + CELL * 0.66, -5.0), COLOR_DECOR, 4.0)
		x += step


## 右下角的朱砂小印，给整张纸一点「藏书章」的意思
func _draw_seal(canvas: CanvasItem, width: float, height: float) -> void:
	var side := 17.0
	var pos := Vector2(width - side - 8.0, height - side - 8.0)
	var c := MinigameUI.with_alpha(MinigameUI.CINNABAR, 0.55)
	canvas.draw_rect(Rect2(pos, Vector2(side, side)), c, false, 1.5)
	canvas.draw_rect(Rect2(pos + Vector2(3.5, 3.5), Vector2(side - 7.0, side - 7.0)), MinigameUI.with_alpha(MinigameUI.CINNABAR, 0.32), true)


## 一块砖：纸面上的暖色印块，深墨描边 + 错缝砖纹
func _draw_brick(canvas: CanvasItem, col: int, row: int, color: Color) -> void:
	var rect := Rect2(col * CELL + 1.5, row * CELL + 1.5, CELL - 3.0, CELL - 3.0)
	canvas.draw_rect(rect, color, true)

	var mortar := color.darkened(0.40)
	var mid_y := rect.position.y + rect.size.y * 0.5
	canvas.draw_line(Vector2(rect.position.x, mid_y), Vector2(rect.end.x, mid_y), mortar, 1.0)

	# 错缝：相邻行砖缝错开
	var ratio := 0.5 if row % 2 == 0 else 0.28
	var vx_top := rect.position.x + rect.size.x * ratio
	canvas.draw_line(Vector2(vx_top, rect.position.y), Vector2(vx_top, mid_y), mortar, 1.0)
	var vx_bottom := rect.position.x + rect.size.x * (1.0 - ratio)
	canvas.draw_line(Vector2(vx_bottom, mid_y), Vector2(vx_bottom, rect.end.y), mortar, 1.0)

	# 上沿受光、下沿落影，都克制一点，避免在纸上太「塑料」
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2.0)), color.lightened(0.18), true)
	canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 2.0), Vector2(rect.size.x, 2.0)), color.darkened(0.26), true)
	canvas.draw_rect(rect, color.darkened(0.55), false, 1.0)


## 幽灵落点：淡墨填充 + 虚线框，一眼看出是「预告」不是实体砖
func _draw_ghost(canvas: CanvasItem) -> void:
	var ghost := _ghost_position()
	if ghost == piece_pos:
		return  # 已经贴底，画了也重叠

	for cell in piece_cells:
		var bx: int = ghost.x + cell.x
		var by: int = ghost.y + cell.y
		if by < 0:
			continue
		var rect := Rect2(bx * CELL + 3.5, by * CELL + 3.5, CELL - 7.0, CELL - 7.0)
		canvas.draw_rect(rect, COLOR_GHOST, true)
		_dashed_rect(canvas, rect, COLOR_GHOST_EDGE, 3.5, 3.0)


func _dashed_rect(canvas: CanvasItem, rect: Rect2, color: Color, dash: float, gap: float) -> void:
	_dashed_line(canvas, rect.position, Vector2(rect.end.x, rect.position.y), color, dash, gap)
	_dashed_line(canvas, Vector2(rect.end.x, rect.position.y), rect.end, color, dash, gap)
	_dashed_line(canvas, rect.end, Vector2(rect.position.x, rect.end.y), color, dash, gap)
	_dashed_line(canvas, Vector2(rect.position.x, rect.end.y), rect.position, color, dash, gap)


func _dashed_line(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, dash: float, gap: float) -> void:
	var total := from.distance_to(to)
	if total <= 0.01:
		return
	var dir := (to - from) / total
	var pos := 0.0
	while pos < total:
		var seg := minf(dash, total - pos)
		canvas.draw_line(from + dir * pos, from + dir * (pos + seg), color, 1.0)
		pos += dash + gap


## 预览区绘制
func _draw_next(canvas: CanvasItem) -> void:
	if next_type <= 0:
		return
	var cells: Array = PIECES[PIECE_ORDER[next_type - 1]]["cells"]
	var box: int = int(PIECES[PIECE_ORDER[next_type - 1]]["box"])
	var color: Color = PIECE_COLORS[next_type - 1]

	var offset_x: float = (PREVIEW_BOX - box) * 0.5 * PREVIEW_CELL
	var offset_y: float = (PREVIEW_BOX - box) * 0.5 * PREVIEW_CELL

	for cell in cells:
		var rect := Rect2(
			offset_x + cell.x * PREVIEW_CELL + 1.5,
			offset_y + cell.y * PREVIEW_CELL + 1.5,
			PREVIEW_CELL - 3.0,
			PREVIEW_CELL - 3.0
		)
		canvas.draw_rect(rect, color, true)
		canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1.5)), color.lightened(0.18), true)
		canvas.draw_rect(rect, color.darkened(0.55), false, 1.0)


# ================================================================ 内部视图类

## 棋盘视图：只负责转调绘制，状态全部留在 TetrisFort 里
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
