extends Control
class_name Match3Inkstone

## 成员 B：消消乐（砚台触发）
## 统一接口：game_finished(game_id, success) / game_exited(game_id)

signal game_finished(game_id: String, success: bool)
signal game_exited(game_id: String)

const GAME_ID := "match3_inkstone"
const ROWS := 8
const COLS := 8
const TILE_TYPES := 8
const ROUNDS := [
	{"name": "桃笺寻墨", "moves": 28, "kinds": [1, 6], "counts": [15, 9], "seals": 0},
	{"name": "青玉叠影", "moves": 30, "kinds": [5, 7], "counts": [12, 9], "seals": 1},
]
const Look := preload("res://scripts/minigames/PuzzleLook.gd")
const Music := preload("res://scripts/minigames/PuzzleMusic.gd")
const SOUND := preload("res://audio/minigames/story_tide.ogg")
const CLEAR_SOUND := preload("res://audio/inkstone_clear.wav")
const IDLE_HINT_SECONDS := 8.0
const NO_CELL := Vector2i(-1, -1)
const DIRECTIONS := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
const MEMORY_BLOOM := preload("res://scripts/minigames/match3/MemoryBloom.gd")
const TIDE_DIALOGUE := preload("res://TideDialogue.tscn")
var music := Music.new()
var clear_audio := AudioStreamPlayer.new()
var hinted_cells: Array[Vector2i] = []
var idle_seconds := 0.0
var stage_index := 0
var collected := [0, 0]
var seals_created := 0
var next_stage_button: Button

const NAMES := ["永昌堡", "桃花", "乌篷船", "水乡古桥", "祈福灯", "青瓷", "古籍竹简", "古玉佩"]
const TINTS := [
	Color("#b18c60"), Color("#aa5777"), Color("#766051"), Color("#347078"),
	Color("#a86138"), Color("#3c677e"), Color("#8f703f"), Color("#4c735e"),
]
const Effects = preload("res://scripts/minigames/match3/InkstoneEffects.gd")
var fx := Effects.new()
var icons: Array[Texture2D] = []
var specials := {}
var victory_panel: PanelContainer
var victory_animation := AnimationPlayer.new()

var board: Array[int] = []
var tile_buttons: Array[Button] = []
var selected := Vector2i(-1, -1)
var moves_left := 0
var busy := false
var game_active := false
var round_id := 0
var rng := RandomNumberGenerator.new()

var hud_label: Label
var status_label: Label
var restart_button: Button
var grid: GridContainer


func _ready() -> void:
	rng.randomize()
	add_child(clear_audio)
	clear_audio.stream = CLEAR_SOUND
	clear_audio.volume_db = -9.0
	if AudioServer.get_bus_index("SFX") >= 0:
		clear_audio.bus = &"SFX"
	_load_icons()
	_build_ui()
	start_game()


func get_game_id() -> String:
	return GAME_ID


func start_game() -> void:
	stage_index = 0
	_start_stage()


func _start_stage() -> void:
	round_id += 1
	clear_audio.stop()
	idle_seconds = 0.0
	hinted_cells.clear()
	moves_left = ROUNDS[stage_index].moves
	collected.fill(0)
	seals_created = 0
	selected = Vector2i(-1, -1)
	busy = false
	specials.clear()
	fx.clear()
	victory_animation.stop()
	restart_button.show()
	restart_button.text = "重新开始"
	next_stage_button.hide()
	victory_panel.hide()
	game_active = true
	_generate_board()
	_render_board()
	_update_hud()
	status_label.text = _stage_instructions()


func pause_game() -> void:
	game_active = false


func resume_game() -> void:
	game_active = true


func exit_game() -> void:
	round_id += 1
	game_active = false
	if get_tree().current_scene == self:
		get_tree().quit()
	else:
		game_exited.emit(GAME_ID)


func _idx(r: int, c: int) -> int:
	return r * COLS + c


func _build_ui() -> void:
	Look.backdrop(self,preload("res://art/match3/watertown.png"),Color("#ac9390"))
	add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.icons = icons
	var vbox := Look.column(self,"观中墨影")
	var layout := HBoxContainer.new()
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation",18)
	vbox.add_child(layout)
	grid = GridContainer.new()
	grid.columns=COLS
	grid.add_theme_constant_override("h_separation",4)
	grid.add_theme_constant_override("v_separation",4)
	layout.add_child(Look.tray(grid,Color("#2c1c1ae8")))
	var info := Look.sidebar(layout,Color("#2b1c19f4"))
	var title := SharedUI.make_title("收集目标")
	title.add_theme_font_size_override("font_size",21)
	info.add_child(title)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size",18)
	hud_label.add_theme_color_override("font_color",Look.CREAM)
	info.add_child(hud_label)
	info.add_child(HSeparator.new())
	status_label=Look.status(info)
	add_child(music)
	if not has_meta("chapter_music_managed"):
		music.start_track(SOUND)

	for r in ROWS:
		for c in COLS:
			var button := Button.new()
			button.pressed.connect(_on_tile_pressed.bind(r, c))
			tile_buttons.append(button)
			grid.add_child(button)
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 51)
			button.mouse_entered.connect(_zoom.bind(button, 1.075))
			button.mouse_exited.connect(_zoom.bind(button, 1.0))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var reset := Button.new()
	reset.text = "重新开始"
	restart_button = reset
	reset.pressed.connect(_start_stage)
	SharedUI.style_button(reset, Color("#795131"))
	var exit := Button.new()
	exit.text = "退出"
	exit.pressed.connect(exit_game)
	SharedUI.style_button(exit, SharedUI.COLOR_RED.darkened(0.35))
	next_stage_button = Button.new()
	next_stage_button.text = "下一关"
	SharedUI.style_button(next_stage_button, Color("#795131"))
	next_stage_button.pressed.connect(_advance_stage)
	row.add_child(next_stage_button)
	row.add_child(reset)
	row.add_child(exit)
	vbox.add_child(row)
	fx.z_index = 1
	_build_victory()



func _update_hud() -> void:
	var rules: Dictionary = ROUNDS[stage_index]
	hud_label.text = "%s  %d / %d\n剩余步数    %d" % [rules.name, stage_index + 1, ROUNDS.size(), moves_left]
	for i in rules.kinds.size():
		hud_label.text += "\n%s    %d / %d" % [NAMES[rules.kinds[i]], mini(collected[i], rules.counts[i]), rules.counts[i]]
	if rules.seals > 0:
		hud_label.text += "\n制成印记    %d / %d" % [mini(seals_created, rules.seals), rules.seals]


func _advance_stage() -> void:
	if not next_stage_button.visible:
		return
	stage_index += 1
	_start_stage()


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
	var first: int = specials.get(ia, 0)
	var second: int = specials.get(ib, 0)
	specials.erase(ia)
	specials.erase(ib)
	if first > 0: specials[ib] = first
	if second > 0: specials[ia] = second


func _has_possible_move() -> bool:
	return not _find_possible_swap().is_empty()


func _find_possible_swap(preferred: Vector2i = NO_CELL) -> Array[Vector2i]:
	if _inside(preferred):
		for direction: Vector2i in DIRECTIONS:
			var neighbor := preferred + direction
			if _swap_would_match(preferred, neighbor):
				return [preferred, neighbor]
	for r in ROWS:
		for c in COLS:
			var at := Vector2i(r, c)
			for direction: Vector2i in [DIRECTIONS[0], DIRECTIONS[1]]:
				var neighbor := at + direction
				if _swap_would_match(at, neighbor):
					return [at, neighbor]
	return []


func _swap_would_match(a: Vector2i, b: Vector2i) -> bool:
	if not _inside(b) or board[_idx(a.x, a.y)] == board[_idx(b.x, b.y)]:
		return false
	_swap(a, b)
	var matches := _find_matches()
	_swap(a, b)
	return matches.has(a) or matches.has(b)


func _stage_instructions() -> String:
	if stage_index == 0:
		return "交换相邻棋子。四连制成灯印，五连制成金印。"
	return "集齐青瓷与古玉佩，并在一条直线上连成至少四枚，制成一枚印。"


func _reset_idle_hint() -> void:
	idle_seconds = 0.0
	if hinted_cells.is_empty():
		return
	hinted_cells.clear()
	status_label.text = _stage_instructions()
	_render_board()


func _input(event: InputEvent) -> void:
	if not game_active or busy or not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_reset_idle_hint()
	elif event is InputEventScreenTouch and event.pressed:
		_reset_idle_hint()


func _update_idle_hint(delta: float) -> void:
	if busy or not game_active or not hinted_cells.is_empty():
		return
	idle_seconds += delta
	if idle_seconds < IDLE_HINT_SECONDS:
		return
	idle_seconds = 0.0
	hinted_cells = _find_possible_swap(selected)
	if hinted_cells.is_empty():
		return
	if selected != hinted_cells[0]:
		selected = NO_CELL
	status_label.text = "交换发光的两枚棋子，可以连成三枚或更多。"
	_render_board()


func _drop_and_refill() -> void:
	for c in COLS:
		var write := ROWS - 1
		for r in range(ROWS - 1, -1, -1):
			var t := board[_idx(r, c)]
			if t != -1:
				board[_idx(write, c)] = t
				if write != r:
					var from := _idx(r,c)
					if specials.has(from):
						specials[_idx(write,c)] = specials[from]
						specials.erase(from)
					board[from] = -1
				write -= 1
		for r in range(write, -1, -1):
			board[_idx(r, c)] = rng.randi_range(0, TILE_TYPES - 1)


func _render_board() -> void:
	for i in tile_buttons.size():
		var t := board[i]
		var button := tile_buttons[i]
		if t == -1:
			button.text = ""
			button.icon = null
			button.tooltip_text = ""
			button.disabled = true
		else:
			button.text = ""
			button.icon = icons[t]
			button.disabled = false
			var cell := Vector2i(int(i / COLS), i % COLS)
			Look.tile(button,TINTS[t],cell==selected,specials.has(i) or hinted_cells.has(cell),Vector2(58,48))
			button.tooltip_text = NAMES[t] + (" · 四连灯印（横排）" if specials.get(i,0)==4 else " · 五连金印（同类）" if specials.has(i) else "")



func _on_tile_pressed(r: int, c: int) -> void:
	if busy or not game_active or board[_idx(r, c)] == -1:
		return
	_reset_idle_hint()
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
	var current_round := round_id
	await _resolve_matches(current_round)
	if current_round != round_id:
		return
	busy = false
	_update_hud()
	_check_end()


func _resolve_matches(current_round: int) -> void:
	var chain := 0
	var targets: Array = ROUNDS[stage_index].kinds
	while true:
		var matches := _find_matches()
		if matches.is_empty(): return
		chain += 1
		var reward := _mark_runs(matches, chain)
		for cell in matches:
			var index := _idx(cell.x, cell.y)
			var power: int = specials.get(index, 0)
			if power == 0: continue
			for candidate in board.size():
				var hit := int(candidate / COLS) == int(index / COLS) if power == 4 else board[candidate] == board[index]
				var extra := Vector2i(candidate / COLS, candidate % COLS)
				if hit and not matches.has(extra): matches.append(extra)
		status_label.text = "连续消除 × %d" % chain if chain > 1 else "墨影流光"
		await get_tree().create_timer(.20).timeout
		if current_round != round_id: return
		clear_audio.pitch_scale = 1.0 + minf(chain - 1, 4) * .055
		clear_audio.play()
		for cell in matches: _zoom(tile_buttons[_idx(cell.x,cell.y)],1.0)
		for cell in matches:
			var i := _idx(cell.x, cell.y)
			if i == reward.x:
				specials[i] = reward.y
				seals_created += 1
				continue
			var target := targets.find(board[i])
			if target >= 0:
				collected[target] += 1
			board[i] = -1
			specials.erase(i)
		_render_board()
		_update_hud()
		await get_tree().create_timer(.18).timeout
		if current_round != round_id: return
		_drop_and_refill()
		_render_board()
		for button in tile_buttons:
			var shift := button.position
			button.position.y -= 11
			create_tween().tween_property(button,"position",shift,.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(.24).timeout
		if current_round != round_id: return


func _mark_runs(matches: Array[Vector2i], chain: int) -> Vector2i:
	var reward := Vector2i(-1, 0)
	for cell in matches:
		var kind := board[_idx(cell.x,cell.y)]
		for axis in [Vector2i(0,1),Vector2i(1,0)]:
			var previous: Vector2i = cell-axis
			if _inside(previous) and board[_idx(previous.x,previous.y)] == kind: continue
			var run: Array[int] = []
			var at := cell
			while _inside(at) and board[_idx(at.x,at.y)] == kind:
				run.append(_idx(at.x,at.y))
				at += axis
			if run.size() < 3: continue
			var centers := PackedVector2Array()
			for index in run:
				var button := tile_buttons[index]
				centers.append(button.global_position+button.size*.5-fx.global_position)
				_zoom(button,1.13)
			fx.mark(centers,kind,run.size(),chain)
			if run.size() >= 4 and run.size() > reward.y and not specials.has(run[1]):
				reward = Vector2i(run[1],mini(5,run.size()))
	return reward


func _inside(cell: Vector2i) -> bool:
	return cell.x>=0 and cell.x<ROWS and cell.y>=0 and cell.y<COLS


func _check_end() -> void:
	var rules: Dictionary = ROUNDS[stage_index]
	if collected[0] >= rules.counts[0] and collected[1] >= rules.counts[1] and seals_created >= rules.seals:
		game_active = false
		restart_button.hide()
		status_label.text = "收集完成。"
		if stage_index + 1 < ROUNDS.size():
			next_stage_button.show()
		else:
			_show_victory()
	elif moves_left <= 0:
		game_active = false
		restart_button.text = "重试本关"
		status_label.text = "步数用尽。可以重试本关。"
		game_finished.emit(GAME_ID, false)
	elif not _has_possible_move():
		specials.clear()
		_generate_board()
		_render_board()
		status_label.text = "棋盘已重排，可继续交换。"


func _load_icons() -> void:
	var sheet := preload("res://art/match3/collectibles.png")
	var regions := [
		Rect2(9,111,370,331), Rect2(392,110,347,333),
		Rect2(767,153,369,291), Rect2(1155,150,380,292),
		Rect2(57,515,274,492), Rect2(422,541,303,442),
		Rect2(774,571,367,349), Rect2(1197,507,275,503),
	]
	for region in regions:
		var icon := AtlasTexture.new()
		icon.atlas = sheet
		icon.region = region
		icon.filter_clip = true
		icons.append(icon)


func _zoom(button: Button, amount: float) -> void:
	button.pivot_offset = button.size*.5
	create_tween().tween_property(button,"scale",Vector2.ONE*amount,.14)


func _process(delta: float) -> void:
	_update_idle_hint(delta)
	var pulse := .86 + .14*sin(Time.get_ticks_msec()*.004)
	for i in tile_buttons.size():
		var button := tile_buttons[i]
		var cell := Vector2i(i/COLS,i%COLS)
		var glow := specials.has(i) or cell==selected or fx.victory
		if hinted_cells.has(cell):
			button.modulate = Color(1.14, 1.04, pulse * .82)
		else:
			button.modulate = Color(1.10,1.03,pulse) if glow else Color.WHITE


func _build_victory() -> void:
	victory_panel = PanelContainer.new()
	SharedUI.style_panel(victory_panel)
	victory_panel.z_index = 3
	add_child(victory_panel)
	victory_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	victory_panel.offset_left = -240
	victory_panel.offset_right = 240
	victory_panel.offset_top = -146
	victory_panel.offset_bottom = 146
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 14)
	victory_panel.add_child(content)
	var seal := TextureRect.new()
	seal.texture = icons[0]
	seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal.custom_minimum_size.y = 56
	seal.modulate = Color("#ffdc8e")
	content.add_child(seal)
	content.add_child(SharedUI.make_title("记忆已拾起"))
	var subtitle := Label.new()
	subtitle.text = "原来那些未曾察觉的温柔，\n一直都藏在岁月深处。"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(subtitle)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(actions)
	var button := Button.new()
	button.text = "查看回忆"
	SharedUI.style_button(button)
	actions.add_child(button)
	button.pressed.connect(_finish_victory)
	victory_panel.hide()
	add_child(victory_animation)
	var reveal := Animation.new()
	reveal.length = .42
	var track := reveal.add_track(Animation.TYPE_VALUE)
	reveal.track_set_path(track, NodePath(str(get_path_to(victory_panel))+":modulate"))
	reveal.track_insert_key(track,0.,Color(1,1,1,0))
	reveal.track_insert_key(track,.42,Color.WHITE)
	var library := AnimationLibrary.new()
	library.add_animation("reveal",reveal)
	victory_animation.add_animation_library("",library)


func _show_victory() -> void:
	fx.celebrate(grid.global_position + grid.size * .5 - fx.global_position)
	victory_panel.modulate.a = 0
	victory_panel.show()
	victory_animation.play("reveal")


func _finish_victory() -> void:
	if not victory_panel.visible:
		return
	victory_panel.hide()
	if get_tree().current_scene != self:
		game_finished.emit(GAME_ID, true)
		return

	var transition := MEMORY_BLOOM.new()
	add_child(transition)
	transition.begin(grid.get_global_rect().get_center(), _open_memory.bind(transition))


func _open_memory(transition: CanvasLayer) -> void:
	# The standalone playtest has no BookWorld to open the scene.
	music.stream_paused = true
	var dialogue := TIDE_DIALOGUE.instantiate()
	dialogue.z_index = 5
	add_child(dialogue)
	move_child(transition, -1)
	dialogue.finished.connect(func():
		dialogue.queue_free()
		music.stream_paused = false
		start_game())
