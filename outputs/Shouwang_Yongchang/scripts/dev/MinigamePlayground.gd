extends Control

## 小游戏试玩台（手动试玩用，不是正式游戏入口）
##
## 和 MinigameTestHub 的分工：
##   MinigameTestHub   → 自动化验证单个小游戏（B 写的）
##   MinigamePlayground → 给人手动玩，四款游戏都能一键进
##
## 运行：Godot 打开本场景按 F5（或 F6）。
## 退出当前游戏：游戏内 Esc，或点右上角「返回试玩台」（常驻最上层，防止卡在游戏里出不来）。

const GAMES := [
	{
		"id": "tetris_fort",
		"label": "俄罗斯方块",
		"subtitle": "城砖",
		"scene": "res://scenes/minigames/tetris_fort/TetrisFort.tscn",
		"author": "成员 A",
		"hint": "方向键移动 · ↑ 旋转 · ↓ 软降 · 空格硬降 · R 重开",
	},
	{
		"id": "memory_lantern",
		"label": "翻牌记忆",
		"subtitle": "灯下旧事",
		"scene": "res://scenes/minigames/memory_lantern/MemoryLantern.tscn",
		"author": "成员 A",
		"hint": "点击翻开两张，图案相同即配对 · R 重开",
	},
	{
		"id": "match3_inkstone",
		"label": "消消乐",
		"subtitle": "砚台",
		"scene": "res://scenes/minigames/match3_inkstone/Match3Inkstone.tscn",
		"author": "成员 B",
		"hint": "",
	},
	{
		"id": "link_bookshelf",
		"label": "连连看",
		"subtitle": "书架",
		"scene": "res://scenes/minigames/link_bookshelf/LinkBookshelf.tscn",
		"author": "成员 B",
		"hint": "",
	},
]

## 比 MinigameManager 的 layer(20) 更高，保证返回按钮盖在小游戏上面
const TOP_LAYER := 60


class DummyPlayer extends Node:
	var active := true


var manager: MinigameManager
var dummy_player: DummyPlayer

var hint_label: Label
var progress_label: Label
var buttons: Dictionary = {}
var back_bar: CanvasLayer
var _back_button: Button


func _ready() -> void:
	_build_ui()
	_build_manager()


# ---------------------------------------------------------------- 界面

func _build_ui() -> void:
	# 整页纸：和 3D 书房里摊开的古籍同一套纸墨
	var paper := PaperBackground.new()
	paper.style = PaperBackground.Style.BOOK
	paper.column_gap = 108.0
	add_child(paper)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(column)

	var title := MinigameUI.make_label("永昌旧梦 · 小游戏试玩台", SharedUI.FONT_TITLE + 4, MinigameUI.INK)
	title.add_theme_font_override("font", MinigameUI.serif_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var subtitle := MinigameUI.make_label(
		"挑一款进来玩。游戏里按 Esc 退出，或点右上角「返回试玩台」",
		SharedUI.FONT_SMALL,
		MinigameUI.INK_FAINT
	)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)

	column.add_child(_spacer(8))

	# 2 × 2 按钮网格（GridContainer 没有 alignment，套一层 CenterContainer 居中）
	var grid_wrap := CenterContainer.new()
	column.add_child(grid_wrap)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	grid_wrap.add_child(grid)

	for entry in GAMES:
		grid.add_child(_build_game_button(entry))

	column.add_child(_spacer(6))

	hint_label = MinigameUI.make_label(" ", SharedUI.FONT_SMALL, MinigameUI.INK_SOFT)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint_label)

	# 通关记录：套一格墨绿小条，和另两款游戏的 HUD 呼应
	var progress_panel := MinigameUI.make_ink_panel()
	progress_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(progress_panel)

	progress_label = MinigameUI.make_label("通关记录：（无）", SharedUI.FONT_SMALL, MinigameUI.CREAM)
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress_panel.add_child(progress_label)

	_build_back_bar()


## 每个游戏一张纸牌：主标题 + 「副标题」+ 作者
func _build_game_button(entry: Dictionary) -> Control:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_try_open.bind(entry["id"]))
	button.custom_minimum_size = Vector2(286, 100)
	button.add_theme_stylebox_override("normal", _card_box(MinigameUI.PAPER_WARM, Color("#8a6b3e")))
	button.add_theme_stylebox_override("hover", _card_box(MinigameUI.PAPER_WARM.lightened(0.35), MinigameUI.GOLD))
	button.add_theme_stylebox_override("pressed", _card_box(MinigameUI.PAPER_DEEP, MinigameUI.CINNABAR))
	button.add_theme_stylebox_override("disabled", _card_box(MinigameUI.PAPER_DEEP.lerp(MinigameUI.PAPER, 0.5), MinigameUI.INK_FAINT))

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)

	var name_label := MinigameUI.make_label(entry["label"], 22, MinigameUI.INK)
	name_label.add_theme_font_override("font", MinigameUI.serif_font())
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)

	var sub_label := MinigameUI.make_label("「%s」" % entry["subtitle"], SharedUI.FONT_SMALL, MinigameUI.INK_SOFT)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sub_label)

	var author_label := MinigameUI.make_label(entry["author"], 12, MinigameUI.INK_FAINT)
	author_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	author_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(author_label)

	buttons[entry["id"]] = button
	return button


static func _card_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0.30, 0.22, 0.10, 0.14)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(1.5, 2.0)
	return sb


## 返回按钮放在独立 CanvasLayer 里，层级高于小游戏，永远点得到
func _build_back_bar() -> void:
	back_bar = CanvasLayer.new()
	back_bar.layer = TOP_LAYER
	add_child(back_bar)

	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_bar.add_child(holder)

	var back := MinigameUI.make_ink_button("← 返回试玩台", SharedUI.FONT_SMALL)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.position = Vector2(-176.0 - 16.0, 14.0)
	back.custom_minimum_size = Vector2(176, 38)
	back.pressed.connect(_on_back_pressed)
	back.visible = false
	holder.add_child(back)

	# 游戏打开时显示
	_back_button = back


func _spacer(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	return spacer


# ---------------------------------------------------------------- 管理器

func _build_manager() -> void:
	dummy_player = DummyPlayer.new()
	add_child(dummy_player)

	manager = MinigameManager.new()
	manager.name = "MinigameManager"
	add_child(manager)

	var table := {}
	for entry in GAMES:
		var scene := load(entry["scene"]) as PackedScene
		if scene == null:
			push_warning("[Playground] 场景加载失败：%s" % entry["scene"])
			continue
		table[entry["id"]] = scene
	manager.register_games(table)
	manager.add_pause_target(dummy_player)

	manager.game_opened.connect(_on_game_opened)
	manager.game_closed.connect(_on_game_closed)
	manager.game_finished.connect(_on_game_finished)
	manager.game_exited.connect(_on_game_exited)

	print("[Playground] 已就绪，可玩的游戏：%s" % str(manager.get_registered_ids()))


# ---------------------------------------------------------------- 操作

func _try_open(game_id: String) -> void:
	if not manager.open_game(game_id):
		# 冷却期（0.35 秒）或已在小游戏里，属于正常拦截
		hint_label.text = "稍等一下再点（刚关闭有 0.35 秒冷却）"


func _on_back_pressed() -> void:
	if manager.is_open():
		manager.close_game(false)


func _input(event: InputEvent) -> void:
	# 兜底：万一某款游戏自己不处理 Esc，这里也能退出来
	if not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	if event.keycode != KEY_ESCAPE:
		return
	if manager != null and manager.is_open():
		manager.close_game(false)
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- 回调

func _on_game_opened(game_id: String) -> void:
	_back_button.visible = true
	_set_buttons_enabled(false)
	var entry := _find_entry(game_id)
	if entry.is_empty():
		hint_label.text = "正在玩：%s" % game_id
		return
	var hint: String = entry["hint"]
	if hint.is_empty():
		hint_label.text = "正在玩：%s · %s" % [entry["label"], entry["subtitle"]]
	else:
		hint_label.text = "%s · %s　｜　%s" % [entry["label"], entry["subtitle"], hint]


func _on_game_closed(game_id: String, success: bool) -> void:
	_back_button.visible = false
	_set_buttons_enabled(true)
	var entry := _find_entry(game_id)
	var name: String = entry.get("label", game_id)
	if success:
		hint_label.text = "「%s」通关了 ✓  再来一局？" % name
	else:
		hint_label.text = "「%s」已退出，随时可以再进" % name
	_refresh_progress()


func _on_game_finished(game_id: String, success: bool) -> void:
	print("[Playground] game_finished → %s (success=%s)" % [game_id, str(success)])


func _on_game_exited(game_id: String) -> void:
	print("[Playground] game_exited → %s" % game_id)


# ---------------------------------------------------------------- 辅助

func _set_buttons_enabled(enabled: bool) -> void:
	for id in buttons.keys():
		(buttons[id] as Button).disabled = not enabled


func _refresh_progress() -> void:
	var progress := manager.get_progress()
	if progress.is_empty():
		progress_label.text = "通关记录：（无）"
		return
	var names: Array[String] = []
	for id in progress.keys():
		var entry := _find_entry(str(id))
		names.append(entry.get("label", str(id)))
	progress_label.text = "已通关：%s" % "、".join(names)


func _find_entry(game_id: String) -> Dictionary:
	for entry in GAMES:
		if entry["id"] == game_id:
			return entry
	return {}
