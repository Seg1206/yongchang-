extends Control
class_name LinkBookshelf

## 成员 B：连连看（书架触发）
## 统一接口：game_finished(game_id, success) / game_exited(game_id)

signal game_finished(game_id: String, success: bool)
signal game_exited(game_id: String)

const GAME_ID := "link_bookshelf"
const ROWS := 8
const COLS := 8
const EMPTY := -1
const BLOCKED := -2
const STONE_CELLS := [Vector2i(3, 3), Vector2i(3, 4), Vector2i(4, 3), Vector2i(4, 4)]
const STAGE_NAMES := ["开架寻宝", "封签藏阁"]
const SHUFFLE_LIMIT := 1
const TILE_GAP := 4
const TILE_SIZE := Vector2(58, 48)
const Look := preload("res://scripts/minigames/PuzzleLook.gd")
const Music := preload("res://scripts/minigames/PuzzleMusic.gd")
const SOUND := preload("res://audio/minigames/story_letter.ogg")
const MAX_TURNS := 2

const NAMES := ["永昌堡","桃花","乌篷船","水乡古桥","祈福灯","青瓷","古籍竹简","古玉佩"]
const REGIONS := [
	Rect2(9,111,370,331), Rect2(392,110,347,333), Rect2(767,153,369,291), Rect2(1155,150,380,292),
	Rect2(57,515,274,492), Rect2(422,541,303,442), Rect2(774,571,367,349), Rect2(1197,507,275,503),
]
var icons: Array[Texture2D] = []
var route := PackedVector2Array()
var route_alpha := 0.0
var route_fade: Tween
var round_id := 0
var music := Music.new()
var stage_index := 0
var shuffles_left := SHUFFLE_LIMIT
var shuffle_button: Button
var fx := preload("res://scripts/minigames/match3/InkstoneEffects.gd").new()
var opening := preload("res://scripts/minigames/link/LinkOpening.gd").new()
var streak := preload("res://scripts/minigames/link/LinkStreak.gd").new()
const TINTS := [
	Color("#a69869"), Color("#a4667b"), Color("#83684d"), Color("#537e78"),
	Color("#a87445"), Color("#457388"), Color("#998452"), Color("#537f65"),
]
const DIRECTIONS := [
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)
]

var board: Array[int] = []
var tile_buttons: Array[Button] = []
var selected := Vector2i(-1, -1)
var busy := false
var game_active := false
var rng := RandomNumberGenerator.new()

var hud_label: Label
var status_label: Label
var grid: GridContainer
var route_drawer: Control


func _ready() -> void:
	rng.randomize()
	for region in REGIONS:
		var tile := AtlasTexture.new()
		tile.atlas = preload("res://art/match3/collectibles.png")
		tile.region = region
		tile.filter_clip = true
		icons.append(tile)
	_build_ui()
	start_game()
	opening.begin()


func get_game_id() -> String:
	return GAME_ID


func start_game() -> void:
	opening.cancel()
	streak.reset()
	stage_index = 0
	shuffles_left = SHUFFLE_LIMIT
	_start_stage()


func _start_stage() -> void:
	round_id += 1
	_clear_route()
	fx.clear()
	selected = Vector2i(-1, -1)
	busy = false
	game_active = true
	_generate_board()
	_render_board()
	_update_hud()
	status_label.text = "选两个相同藏品，连线最多转两次弯。棋盘外圈也能走线。" if stage_index == 0 else "连线只能走棋盘内，最多两弯。金色封签格挡路。"


func pause_game() -> void:
	game_active = false


func resume_game() -> void:
	game_active = true


func exit_game() -> void:
	round_id += 1
	game_active = false
	opening.cancel()
	streak.reset()
	if get_tree().current_scene == self:
		get_tree().quit()
	else:
		game_exited.emit(GAME_ID)


func _idx(r: int, c: int) -> int:
	return r * COLS + c


func _build_ui() -> void:
	Look.backdrop(self, preload("res://art/match3/library.png"), Color("#a19d90"))
	var body := Look.column(self, "书香旧物 · 连连看")
	var layout := HBoxContainer.new()
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 18)
	body.add_child(layout)

	grid = GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", TILE_GAP)
	grid.add_theme_constant_override("v_separation", TILE_GAP)
	layout.add_child(Look.tray(grid, Color("#1c2522ed")))
	for r in ROWS:
		for c in COLS:
			var button := Button.new()
			button.pressed.connect(_on_tile_pressed.bind(r, c))
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 51)
			tile_buttons.append(button)
			grid.add_child(button)

	var info := Look.sidebar(layout, Color("#202c27f5"))
	var title := SharedUI.make_title("藏品配对")
	title.add_theme_font_size_override("font_size", 21)
	info.add_child(title)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 18)
	hud_label.add_theme_color_override("font_color", Look.CREAM)
	info.add_child(hud_label)
	info.add_child(HSeparator.new())
	status_label = Look.status(info)
	add_child(music)
	if not has_meta("chapter_music_managed"):
		music.start_track(SOUND)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	shuffle_button = _add_button(row, "重排", _reshuffle, Color("#4c6a5a"))
	_add_button(row, "重新开始", start_game, Color("#795131"))
	_add_button(row, "退出", exit_game, SharedUI.COLOR_RED.darkened(.35))
	body.add_child(row)
	add_child(fx)
	fx.z_index = 1
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.icons = icons
	var lines := Control.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lines)
	lines.z_index = 2
	lines.draw.connect(func():
		if route.size()<2:return
		lines.draw_polyline(route,Color(1,.72,.35,route_alpha*.32),9,true)
		lines.draw_polyline(route,Color(1,.94,.78,route_alpha),2,true))
	route_drawer=lines
	streak.name = "LinkStreak"
	add_child(streak)
	streak.z_index = 4
	streak.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opening.name = "LinkOpening"
	opening.icons = icons
	add_child(opening)
	opening.z_index = 5
	opening.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _clear_route() -> void:
	if route_fade:
		route_fade.kill()
	route.clear()
	route_drawer.queue_redraw()


func _add_button(row: HBoxContainer, caption: String, callback: Callable, tint: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(callback)
	SharedUI.style_button(button, tint)
	row.add_child(button)
	return button


func _update_hud() -> void:
	hud_label.text = "%s  %d / %d\n剩余配对    %d / %d" % [STAGE_NAMES[stage_index], stage_index + 1, STAGE_NAMES.size(), _pairs_left(), _total_pairs()]
	shuffle_button.text = "重排 %d" % shuffles_left
	shuffle_button.disabled = not game_active or shuffles_left == 0


func _pairs_left() -> int:
	var count := 0
	for t in board:
		if t >= 0:
			count += 1
	@warning_ignore("integer_division")
	return count / 2


@warning_ignore("integer_division")
func _total_pairs() -> int:
	var blocked_count := STONE_CELLS.size() if stage_index == 1 else 0
	return (ROWS * COLS - blocked_count) / 2


func _generate_board() -> void:
	board.resize(ROWS * COLS)
	board.fill(0)
	if stage_index == 1:
		for stone: Vector2i in STONE_CELLS:
			board[_idx(stone.x, stone.y)] = BLOCKED
	var kinds: Array[int] = []
	for i in _total_pairs():
		kinds.append(i % NAMES.size())
	_assign_solvable_pairs(kinds)


func _assign_solvable_pairs(kinds: Array[int]) -> void:
	# Find a legal removal order on the occupied cells, then assign matching
	# icons to each pair. This works on a full board or a partially cleared one.
	kinds.shuffle()
	var assigned := board.duplicate()
	var occupied: Array[int] = []
	for index in board.size():
		if board[index] >= 0:
			occupied.append(index)
	for kind in kinds:
		var pair := _choose_open_pair(occupied)
		var first := pair.x
		var second := pair.y
		assigned[first] = kind
		assigned[second] = kind
		board[first] = EMPTY
		board[second] = EMPTY
		occupied.erase(first)
		occupied.erase(second)
	board = assigned


func _choose_open_pair(occupied: Array[int]) -> Vector2i:
	for attempt in 12:
		var a := occupied[rng.randi_range(0, occupied.size() - 1)]
		var b := occupied[rng.randi_range(0, occupied.size() - 1)]
		if a != b and _has_path(_cell(a), _cell(b)):
			return Vector2i(a, b)
	# The central square can be skirted in two bends on an otherwise empty
	# board. If a tile interrupts such a route, its prefix is a legal pair.
	for i in occupied.size():
		for j in range(i + 1, occupied.size()):
			if _has_path(_cell(occupied[i]), _cell(occupied[j])):
				return Vector2i(occupied[i], occupied[j])
	assert(false, "No geometric pair on bookshelf layout")
	return Vector2i(occupied[0], occupied[1])


func _cell(index: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(index / COLS, index % COLS)


func _find_any_pair() -> Array:
	var cells_by_type := {}
	for r in ROWS:
		for c in COLS:
			var t := board[_idx(r, c)]
			if t < 0:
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
	return not _path(a,b).is_empty()

func _path(a: Vector2i, b: Vector2i) -> Array:
	# 在棋盘外加一圈空白作为连线通道，BFS 记录方向与转弯次数。
	var pr := ROWS + 2
	var pc := COLS + 2
	var start := Vector2i(a.x + 1, a.y + 1)
	var end := Vector2i(b.x + 1, b.y + 1)
	var queue: Array[Dictionary] = []
	queue.append({"pos": start, "dir": -1, "turns": 0, "path":[a]})
	var visited := {}

	while not queue.is_empty():
		var cur: Dictionary = queue.pop_front()
		var pos: Vector2i = cur["pos"]
		var dir: int = cur["dir"]
		var turns: int = cur["turns"]
		if pos == end:
			return cur.path
		for nd in range(DIRECTIONS.size()):
			var next_turns := turns
			if dir != -1 and dir != nd:
				next_turns += 1
			if next_turns > MAX_TURNS:
				continue
			var np: Vector2i = pos + DIRECTIONS[nd]
			if np.x < 0 or np.x >= pr or np.y < 0 or np.y >= pc:
				continue
			var inside_board := np.x > 0 and np.x <= ROWS and np.y > 0 and np.y <= COLS
			if not inside_board and stage_index == 1:
				continue
			if inside_board:
				var cell := np - Vector2i.ONE
				if cell != a and cell != b and board[_idx(cell.x, cell.y)] != EMPTY:
					continue
			var key := "%d_%d_%d_%d" % [np.x, np.y, nd, next_turns]
			if visited.has(key):
				continue
			visited[key] = true
			queue.append({"pos": np, "dir": nd, "turns": next_turns, "path":cur.path+[np-Vector2i.ONE]})
	return []


func _render_board() -> void:
	for i in tile_buttons.size():
		var t := board[i]
		var button := tile_buttons[i]
		button.text = ""
		if t == BLOCKED:
			button.icon = null
			button.text = "封"
			button.tooltip_text = "封签格 · 连线无法穿过"
			button.disabled = true
			button.modulate.a = 1
			Look.tile(button, Color("#85603c"), false, false, TILE_SIZE)
			# Disabled cells still need a visible distinction from cleared spaces.
			var seal := SharedUI.make_style_box(Color("#473827"), Look.GOLD, 7)
			button.add_theme_stylebox_override("disabled", seal)
			button.add_theme_color_override("font_disabled_color", Look.GOLD)
		elif t == EMPTY:
			button.icon = null
			button.tooltip_text = ""
			button.disabled = true
			button.modulate.a = .34
			Look.tile(button, Color("#526758"), false, false, TILE_SIZE)
		else:
			button.icon = icons[t]
			button.tooltip_text = NAMES[t]
			button.modulate.a = 1
			button.disabled = false
			var cell := _cell(i)
			Look.tile(button, TINTS[t], cell == selected, false, TILE_SIZE)


func _on_tile_pressed(r: int, c: int) -> void:
	if opening.visible or busy or not game_active or board[_idx(r, c)] < 0:
		return
	var cell := Vector2i(r, c)
	if selected == Vector2i(-1, -1):
		selected = cell
		_render_board()
		return
	if selected == cell:
		selected = Vector2i(-1, -1)
		_render_board()
		return
	if board[_idx(selected.x, selected.y)] != board[_idx(cell.x, cell.y)]:
		streak.reset()
		selected = cell
		status_label.text = "图案不同，已重新选择"
		_render_board()
		return
	var path := _path(selected,cell)
	if path.is_empty():
		streak.reset()
		selected = cell
		status_label.text = "路径不通，已重新选择"
		_render_board()
		return

	var a := selected
	var current_round := round_id
	busy = true
	var first := tile_buttons[0]
	var step := first.size + Vector2.ONE * TILE_GAP
	var center := first.global_position + first.size*.5 - global_position
	_clear_route()
	for point: Vector2i in path:
		route.append(center+Vector2(point.y,point.x)*step)
	route_alpha=1
	route_drawer.queue_redraw()
	fx.mark(PackedVector2Array([route[0]]),board[_idx(a.x,a.y)],3,1)
	fx.mark(PackedVector2Array([route[-1]]),board[_idx(a.x,a.y)],3,1)
	await get_tree().create_timer(.25).timeout
	if current_round!=round_id:return
	route_fade = create_tween()
	route_fade.tween_method(_set_route_alpha, 1.0, 0.0, .32)
	selected = Vector2i(-1, -1)
	var tile_type := board[_idx(a.x, a.y)]
	board[_idx(a.x, a.y)] = EMPTY
	board[_idx(cell.x, cell.y)] = EMPTY
	status_label.text = "%s · 已配对" % NAMES[tile_type]
	_render_board()
	_update_hud()
	streak.confirm_match(route, Rect2(grid.global_position-global_position, grid.size))
	busy = false
	_check_end()
	if game_active and _find_any_pair().is_empty():
		_shuffle_remaining("棋盘无可行配对，已自动重排。")


func _reshuffle() -> void:
	if opening.visible or busy or not game_active or shuffles_left <= 0:
		return
	shuffles_left -= 1
	streak.reset()
	_shuffle_remaining("剩余藏品已重排。")


func _set_route_alpha(value: float) -> void:
	route_alpha = value
	route_drawer.queue_redraw()


func _shuffle_remaining(message: String) -> void:
	var counts: Array[int] = []
	counts.resize(NAMES.size())
	counts.fill(0)
	for kind in board:
		if kind >= 0:
			counts[kind] += 1
	var kinds: Array[int] = []
	for kind in counts.size():
		@warning_ignore("integer_division")
		for pair in counts[kind] / 2:
			kinds.append(kind)
	_assign_solvable_pairs(kinds)
	selected = Vector2i(-1, -1)
	status_label.text = message
	_render_board()
	_update_hud()


func _check_end() -> void:
	if _pairs_left() > 0:
		return
	game_active = false
	_update_hud()
	var current_round := round_id
	fx.celebrate(grid.global_position + grid.size * .5 - fx.global_position)
	if stage_index == 0:
		status_label.text = "书架已清空，开启封签藏阁。"
		await get_tree().create_timer(.7).timeout
		if current_round == round_id:
			stage_index += 1
			_start_stage()
		return
	status_label.text = "书香记忆已解锁"
	game_finished.emit(GAME_ID, true)
