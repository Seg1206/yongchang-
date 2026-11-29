extends Control
class_name Match3Inkstone

## 成员 B：消消乐（砚台触发）
## 统一接口：game_finished(game_id, success) / game_exited(game_id)

signal game_finished(game_id: String, success: bool)
signal game_exited(game_id: String)

const GAME_ID := "match3_inkstone"
const ROWS := 8
const COLS := 8
const TILE_TYPES := 5
const MOVE_LIMIT := 22
const TARGET_TYPE := 1
const TARGET_COUNT := 12

const SYMBOLS := ["水", "桃", "舟", "桥", "墨"]
const TINTS := [
	Color(0.35, 0.70, 0.92),
	Color(0.95, 0.55, 0.68),
	Color(0.45, 0.80, 0.60),
	Color(0.85, 0.72, 0.45),
	Color(0.30, 0.28, 0.32),
]

var board: Array[int] = []
var tile_buttons: Array[Button] = []
var selected := Vector2i(-1, -1)
var moves_left := MOVE_LIMIT
var collected := 0
var busy := false
var game_active := false
var rng := RandomNumberGenerator.new()

var hud_label: Label
var status_label: Label
var grid: GridContainer


func _ready() -> void:
	rng.randomize()
	_build_ui()
	start_game()


func get_game_id() -> String:
	return GAME_ID


func start_game() -> void:
	moves_left = MOVE_LIMIT
	collected = 0
	selected = Vector2i(-1, -1)
	busy = false
	game_active = true
	_generate_board()
	_render_board()
	_update_hud()
	status_label.text = "交换相邻棋子，三连即可消除"


func pause_game() -> void:
	game_active = false


func resume_game() -> void:
	game_active = true


func exit_game() -> void:
	game_active = false
	game_exited.emit(GAME_ID)


func _idx(r: int, c: int) -> int:
	return r * COLS + c


func _build_ui() -> void:
	SharedUI.add_full_background(self)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	vbox.add_child(SharedUI.make_title("消消乐 · 砚中墨影"))

	var panel := PanelContainer.new()
	SharedUI.style_panel(panel)
	var hud_margin := MarginContainer.new()
	hud_margin.add_theme_constant_override("margin_left", 12)
	hud_margin.add_theme_constant_override("margin_right", 12)
	panel.add_child(hud_margin)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", SharedUI.FONT_BODY)
	hud_label.add_theme_color_override("font_color", SharedUI.COLOR_INK)
	hud_margin.add_child(hud_label)
	vbox.add_child(panel)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", SharedUI.FONT_SMALL)
	status_label.add_theme_color_override("font_color", SharedUI.COLOR_GOLD)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(status_label)

	grid = GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", SharedUI.TILE_GAP)
	grid.add_theme_constant_override("v_separation", SharedUI.TILE_GAP)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(grid)

	for r in ROWS:
		for c in COLS:
			var button := Button.new()
			button.pressed.connect(_on_tile_pressed.bind(r, c))
			tile_buttons.append(button)
			grid.add_child(button)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var reset := Button.new()
	reset.text = "重新开始"
	reset.pressed.connect(start_game)
	SharedUI.style_button(reset)
	var exit := Button.new()
	exit.text = "退出"
	exit.pressed.connect(exit_game)
	SharedUI.style_button(exit, SharedUI.COLOR_RED.darkened(0.35))
	row.add_child(reset)
	row.add_child(exit)
	vbox.add_child(row)


func _update_hud() -> void:
	hud_label.text = "步数：%d    桃花：%d / %d    目标：收集 %d 朵桃花" % [
		moves_left, collected, TARGET_COUNT, TARGET_COUNT
	]


func _generate_board() -> void:
	var attempts := 0
	while attempts < 30:
		attempts += 1
		board.clear()
		for r in ROWS:
			for c in COLS:
				var t := 0
				var guard := 0
				while guard < 60:
					guard += 1
					t = rng.randi_range(0, TILE_TYPES - 1)
					if not _would_match(r, c, t):
						break
				board.append(t)
		if _has_possible_move():
			return
	# 兜底：随机打乱直到有可行交换
	for _i in 60:
		for j in range(board.size() - 1, 0, -1):
			var k := rng.randi_range(0, j)
			var tmp := board[j]
			board[j] = board[k]
			board[k] = tmp
		if _has_possible_move():
			return


func _would_match(r: int, c: int, t: int) -> bool:
	if c >= 2 and board[_idx(r, c - 1)] == t and board[_idx(r, c - 2)] == t:
		return true
	if r >= 2 and board[_idx(r - 1, c)] == t and board[_idx(r - 2, c)] == t:
		return true
	return false


func _find_matches() -> Array[Vector2i]:
	var marked := {}
	for r in ROWS:
		var run_start := 0
		for c in range(1, COLS + 1):
			var same := false
			if c < COLS and board[_idx(r, c)] != -1:
				same = board[_idx(r, c)] == board[_idx(r, run_start)]
			if not same:
				if c - run_start >= 3 and board[_idx(r, run_start)] != -1:
					for k in range(run_start, c):
						marked["%d_%d" % [r, k]] = Vector2i(r, k)
				run_start = c
	for c in COLS:
		var run_start := 0
		for r in range(1, ROWS + 1):
			var same := false
			if r < ROWS and board[_idx(r, c)] != -1:
				same = board[_idx(r, c)] == board[_idx(run_start, c)]
			if not same:
				if r - run_start >= 3 and board[_idx(run_start, c)] != -1:
					for k in range(run_start, r):
						marked["%d_%d" % [k, c]] = Vector2i(k, c)
				run_start = r
	var result: Array[Vector2i] = []
	for key in marked.keys():
		result.append(marked[key])
	return result


func _swap(a: Vector2i, b: Vector2i) -> void:
	var ia := _idx(a.x, a.y)
	var ib := _idx(b.x, b.y)
	var tmp := board[ia]
	board[ia] = board[ib]
	board[ib] = tmp


func _has_possible_move() -> bool:
	for r in ROWS:
		for c in COLS:
			if c + 1 < COLS:
				_swap(Vector2i(r, c), Vector2i(r, c + 1))
				var ok := not _find_matches().is_empty()
				_swap(Vector2i(r, c), Vector2i(r, c + 1))
				if ok:
					return true
			if r + 1 < ROWS:
				_swap(Vector2i(r, c), Vector2i(r + 1, c))
				var ok2 := not _find_matches().is_empty()
				_swap(Vector2i(r, c), Vector2i(r + 1, c))
				if ok2:
					return true
	return false


func _drop_and_refill() -> void:
	for c in COLS:
		var write := ROWS - 1
		for r in range(ROWS - 1, -1, -1):
			var t := board[_idx(r, c)]
			if t != -1:
				board[_idx(write, c)] = t
				if write != r:
					board[_idx(r, c)] = -1
				write -= 1
		for r in range(write, -1, -1):
			board[_idx(r, c)] = rng.randi_range(0, TILE_TYPES - 1)


func _render_board() -> void:
	for i in tile_buttons.size():
		var t := board[i]
		var button := tile_buttons[i]
		if t == -1:
			button.text = ""
			button.disabled = true
		else:
			button.text = SYMBOLS[t]
			button.disabled = false
			var cell := Vector2i(int(i / COLS), i % COLS)
			SharedUI.style_tile(button, TINTS[t], cell == selected)


func _on_tile_pressed(r: int, c: int) -> void:
	if busy or not game_active or board[_idx(r, c)] == -1:
		return
	if selected == Vector2i(-1, -1):
		selected = Vector2i(r, c)
		_render_board()
		return
	if selected == Vector2i(r, c):
		selected = Vector2i(-1, -1)
		_render_board()
		return

	var delta := Vector2i(r, c) - selected
	if absi(delta.x) + absi(delta.y) != 1:
		selected = Vector2i(r, c)
		status_label.text = "只能交换相邻棋子"
		_render_board()
		return

	var a := selected
	var b := Vector2i(r, c)
	selected = Vector2i(-1, -1)
	_swap(a, b)
	if _find_matches().is_empty():
		_swap(a, b)
		_render_board()
		status_label.text = "没有三连，交换无效"
		return

	moves_left -= 1
	busy = true
	status_label.text = "消除中…"
	await _resolve_matches()
	busy = false
	_update_hud()
	_check_end()


func _resolve_matches() -> void:
	while true:
		var matches := _find_matches()
		if matches.is_empty():
			break
		for cell in matches:
			var i := _idx(cell.x, cell.y)
			if board[i] == TARGET_TYPE:
				collected += 1
			board[i] = -1
		_render_board()
		_update_hud()
		await get_tree().create_timer(0.12).timeout
		_drop_and_refill()
		_render_board()
		await get_tree().create_timer(0.12).timeout


func _check_end() -> void:
	if collected >= TARGET_COUNT:
		game_active = false
		status_label.text = "通关！水乡记忆已解锁"
		game_finished.emit(GAME_ID, true)
	elif moves_left <= 0:
		game_active = false
		status_label.text = "步数用尽，未达成目标"
		game_finished.emit(GAME_ID, false)
