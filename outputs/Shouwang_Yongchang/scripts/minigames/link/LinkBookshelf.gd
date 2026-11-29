extends Control
class_name LinkBookshelf

## 成员 B：连连看（书架触发）
## 统一接口：game_finished(game_id, success) / game_exited(game_id)

signal game_finished(game_id: String, success: bool)
signal game_exited(game_id: String)

const GAME_ID := "link_bookshelf"
const ROWS := 6
const COLS := 6
const PAIR_COUNT := 18
const MAX_TURNS := 2

const SYMBOLS := ["桃", "笔", "玉", "书", "伞", "舟", "梅", "竹", "菊"]
const TINTS := [
	Color(0.95, 0.55, 0.68),
	Color(0.55, 0.60, 0.70),
	Color(0.45, 0.80, 0.70),
	Color(0.85, 0.72, 0.45),
	Color(0.72, 0.55, 0.88),
	Color(0.40, 0.72, 0.88),
	Color(0.90, 0.45, 0.50),
	Color(0.45, 0.75, 0.45),
	Color(0.92, 0.78, 0.35),
]
const DIRECTIONS := [
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)
]

var board: Array[int] = []
var tile_buttons: Array[Button] = []
var selected := Vector2i(-1, -1)
var hint_cells: Array = []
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
	selected = Vector2i(-1, -1)
	hint_cells.clear()
	busy = false
	game_active = true
	_generate_board()
	_render_board()
	_update_hud()
	status_label.text = "点击两个相同图案，连线最多转两次弯"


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

	vbox.add_child(SharedUI.make_title("连连看 · 书香旧物"))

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
	var hint := Button.new()
	hint.text = "提示"
	hint.pressed.connect(_show_hint)
	SharedUI.style_button(hint)
	var shuffle := Button.new()
	shuffle.text = "重排"
	shuffle.pressed.connect(_reshuffle)
	SharedUI.style_button(shuffle)
	var reset := Button.new()
	reset.text = "重新开始"
	reset.pressed.connect(start_game)
	SharedUI.style_button(reset)
	var exit := Button.new()
	exit.text = "退出"
	exit.pressed.connect(exit_game)
	SharedUI.style_button(exit, SharedUI.COLOR_RED.darkened(0.35))
	row.add_child(hint)
	row.add_child(shuffle)
	row.add_child(reset)
	row.add_child(exit)
	vbox.add_child(row)


func _update_hud() -> void:
	hud_label.text = "剩余配对：%d / %d" % [_pairs_left(), PAIR_COUNT]


func _pairs_left() -> int:
	var count := 0
	for t in board:
		if t != -1:
			count += 1
	return int(count / 2)


func _generate_board() -> void:
	var attempts := 0
	while attempts < 40:
		attempts += 1
		board.clear()
		for i in PAIR_COUNT:
			var t := i % TINTS.size()
			board.append(t)
			board.append(t)
		for i in range(board.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp := board[i]
			board[i] = board[j]
			board[j] = tmp
		if not _find_any_pair().is_empty():
			return


func _find_any_pair() -> Array:
	var cells_by_type := {}
	for r in ROWS:
		for c in COLS:
			var t := board[_idx(r, c)]
			if t == -1:
				continue
			if not cells_by_type.has(t):
				cells_by_type[t] = []
			cells_by_type[t].append(Vector2i(r, c))
	for t in cells_by_type.keys():
		var cells: Array = cells_by_type[t]
		for i in cells.size():
			for j in range(i + 1, cells.size()):
				if _has_path(cells[i], cells[j]):
					return [cells[i], cells[j]]
	return []


func _has_path(a: Vector2i, b: Vector2i) -> bool:
	# 在棋盘外加一圈空白作为连线通道，BFS 记录方向与转弯次数。
	var pr := ROWS + 2
	var pc := COLS + 2
	var start := Vector2i(a.x + 1, a.y + 1)
	var end := Vector2i(b.x + 1, b.y + 1)
	var queue: Array[Dictionary] = []
	queue.append({"pos": start, "dir": -1, "turns": 0})
	var visited := {}

	while not queue.is_empty():
		var cur: Dictionary = queue.pop_front()
		var pos: Vector2i = cur["pos"]
		var dir: int = cur["dir"]
		var turns: int = cur["turns"]
		if pos == end:
			return true
		for nd in range(DIRECTIONS.size()):
			var next_turns := turns
			if dir != -1 and dir != nd:
				next_turns += 1
			if next_turns > MAX_TURNS:
				continue
			var np: Vector2i = pos + DIRECTIONS[nd]
			if np.x < 0 or np.x >= pr or np.y < 0 or np.y >= pc:
				continue
			if np.x > 0 and np.x <= ROWS and np.y > 0 and np.y <= COLS:
				var cell := Vector2i(np.x - 1, np.y - 1)
				if cell != a and cell != b and board[_idx(cell.x, cell.y)] != -1:
					continue
			var key := "%d_%d_%d_%d" % [np.x, np.y, nd, next_turns]
			if visited.has(key):
				continue
			visited[key] = true
			queue.append({"pos": np, "dir": nd, "turns": next_turns})
	return false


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
			var is_hint := hint_cells.has(cell)
			SharedUI.style_tile(button, TINTS[t], cell == selected, is_hint)


func _on_tile_pressed(r: int, c: int) -> void:
	if busy or not game_active or board[_idx(r, c)] == -1:
		return
	var cell := Vector2i(r, c)
	hint_cells.clear()
	if selected == Vector2i(-1, -1):
		selected = cell
		_render_board()
		return
	if selected == cell:
		selected = Vector2i(-1, -1)
		_render_board()
		return
	if board[_idx(selected.x, selected.y)] != board[_idx(cell.x, cell.y)]:
		selected = cell
		status_label.text = "图案不同，已重新选择"
		_render_board()
		return
	if not _has_path(selected, cell):
		selected = cell
		status_label.text = "路径不通，已重新选择"
		_render_board()
		return

	var a := selected
	selected = Vector2i(-1, -1)
	board[_idx(a.x, a.y)] = -1
	board[_idx(cell.x, cell.y)] = -1
	status_label.text = "配对成功"
	_render_board()
	_update_hud()
	_check_end()


func _show_hint() -> void:
	if not game_active:
		return
	hint_cells = _find_any_pair()
	if hint_cells.is_empty():
		status_label.text = "当前无可行配对，请点击重排"
	else:
		status_label.text = "已标出一组可消除的图案"
	_render_board()


func _reshuffle() -> void:
	if not game_active:
		return
	var values: Array[int] = []
	for t in board:
		if t != -1:
			values.append(t)
	for i in range(values.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := values[i]
		values[i] = values[j]
		values[j] = tmp
	var k := 0
	for i in board.size():
		if board[i] != -1:
			board[i] = values[k]
			k += 1
	selected = Vector2i(-1, -1)
	hint_cells.clear()
	status_label.text = "已重新排列"
	_render_board()
	_update_hud()


func _check_end() -> void:
	if _pairs_left() == 0:
		game_active = false
		status_label.text = "通关！书香记忆已解锁"
		game_finished.emit(GAME_ID, true)
