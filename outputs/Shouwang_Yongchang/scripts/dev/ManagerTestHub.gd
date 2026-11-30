extends Control

## 成员 A：MinigameManager 自测入口（A1 验收用）
##
## 与 B 的 MinigameTestHub 并存、互不干扰：
##   MinigameTestHub  → 验证「单个小游戏本身」能不能玩通
##   ManagerTestHub   → 验证「管理器这一层」：打开/关闭、暂停恢复、
##                      防重复打开、通关记录、相机还原
##
## 运行方式：Godot 里打开本场景直接 F5。

const MATCH3_SCENE := preload("res://scenes/minigames/match3_inkstone/Match3Inkstone.tscn")
const LINK_SCENE := preload("res://scenes/minigames/link_bookshelf/LinkBookshelf.tscn")

const COLOR_LOG_BG := Color(0.10, 0.09, 0.07, 1.0)


## 假玩家：只有一个 active 属性，用来验证管理器暂停/恢复是否真的生效。
## 真实项目里换成 actor.gd 那个节点即可（它也有 active）。
class DummyPlayer extends Node:
	var active := true


var manager: MinigameManager
var dummy_player: DummyPlayer

var status_label: Label
var player_label: Label
var progress_label: Label
var log_label: RichTextLabel

var btn_match3: Button
var btn_link: Button
var btn_close: Button


func _ready() -> void:
	SharedUI.add_full_background(self)
	_build_ui()
	_build_manager()


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	root.add_child(SharedUI.make_title("小游戏管理器 · 自测入口"))

	var hint := Label.new()
	hint.text = "成员 A｜验证 MinigameManager：统一开关、暂停恢复、防重复打开、通关记录"
	hint.add_theme_font_size_override("font_size", SharedUI.FONT_SMALL)
	hint.add_theme_color_override("font_color", SharedUI.COLOR_INK)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)

	# --- 按钮行 ---
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)

	btn_match3 = Button.new()
	btn_match3.text = "打开 · 消消乐"
	btn_match3.pressed.connect(_try_open.bind("match3_inkstone"))
	SharedUI.style_button(btn_match3)

	btn_link = Button.new()
	btn_link.text = "打开 · 连连看"
	btn_link.pressed.connect(_try_open.bind("link_bookshelf"))
	SharedUI.style_button(btn_link)

	btn_close = Button.new()
	btn_close.text = "强制关闭当前"
	btn_close.pressed.connect(_on_force_close)
	SharedUI.style_button(btn_close, SharedUI.COLOR_RED)
	btn_close.custom_minimum_size = Vector2(160, 44)

	row.add_child(btn_match3)
	row.add_child(btn_link)
	row.add_child(btn_close)
	root.add_child(row)

	# --- 状态面板 ---
	var panel := PanelContainer.new()
	SharedUI.style_panel(panel)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(panel)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	panel.add_child(inner)

	status_label = _make_info_label("状态：空闲")
	player_label = _make_info_label("假玩家 active：true")
	progress_label = _make_info_label("通关记录：（无）")
	inner.add_child(status_label)
	inner.add_child(player_label)
	inner.add_child(progress_label)

	var divider := HSeparator.new()
	inner.add_child(divider)

	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = true
	log_label.scroll_following = true
	log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_label.add_theme_font_size_override("normal_font_size", SharedUI.FONT_SMALL)
	log_label.add_theme_color_override("default_color", SharedUI.COLOR_INK)
	log_label.add_theme_stylebox_override("normal", SharedUI.make_style_box(COLOR_LOG_BG))
	inner.add_child(log_label)


func _make_info_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", SharedUI.FONT_BODY)
	label.add_theme_color_override("font_color", SharedUI.COLOR_INK)
	return label


func _build_manager() -> void:
	dummy_player = DummyPlayer.new()
	dummy_player.name = "DummyPlayer"
	add_child(dummy_player)

	manager = MinigameManager.new()
	manager.name = "MinigameManager"
	add_child(manager)

	manager.register_games({
		"match3_inkstone": MATCH3_SCENE,
		"link_bookshelf": LINK_SCENE,
	})
	manager.add_pause_target(dummy_player)

	manager.game_opened.connect(_on_game_opened)
	manager.game_closed.connect(_on_game_closed)
	manager.game_finished.connect(_on_game_finished)
	manager.game_exited.connect(_on_game_exited)

	_log("管理器就绪，已注册：%s" % str(manager.get_registered_ids()))
	_refresh_buttons()


# ---------------------------------------------------------------- 操作

func _try_open(game_id: String) -> void:
	var started := manager.open_game(game_id)
	if started:
		_log("open_game(\"%s\") → true" % game_id)
	else:
		# 防重复打开的正常表现：连按第二下会被挡住
		_log("[color=#c25c52]open_game(\"%s\") → false（已在小游戏中或处于冷却）[/color]" % game_id)


func _on_force_close() -> void:
	if not manager.is_open():
		_log("当前没有打开的小游戏")
		return
	_log("外部强制关闭：%s" % manager.current_game_id())
	manager.close_game(false)


# ---------------------------------------------------------------- 回调

func _on_game_opened(game_id: String) -> void:
	status_label.text = "状态：正在运行 %s" % game_id
	_sync_player_label()
	_refresh_buttons()
	_log("信号 game_opened → %s" % game_id)


func _on_game_closed(game_id: String, success: bool) -> void:
	status_label.text = "状态：空闲"
	_sync_player_label()
	_refresh_buttons()
	_refresh_progress()
	_log("信号 game_closed → %s（success=%s）" % [game_id, str(success)])


func _on_game_finished(game_id: String, success: bool) -> void:
	_log("信号 game_finished → %s（success=%s）" % [game_id, str(success)])


func _on_game_exited(game_id: String) -> void:
	_log("信号 game_exited → %s" % game_id)


# ---------------------------------------------------------------- 界面刷新

func _refresh_buttons() -> void:
	var busy := manager.is_open()
	btn_match3.disabled = busy
	btn_link.disabled = busy
	btn_close.disabled = not busy


func _sync_player_label() -> void:
	player_label.text = "假玩家 active：%s（小游戏期间应为 false）" % str(dummy_player.active)


func _refresh_progress() -> void:
	var progress := manager.get_progress()
	if progress.is_empty():
		progress_label.text = "通关记录：（无）"
		return
	var parts: Array[String] = []
	for game_id in progress.keys():
		parts.append(str(game_id))
	progress_label.text = "通关记录：%s" % ", ".join(parts)


func _log(text: String) -> void:
	log_label.append_text(text + "\n")
	print("[ManagerTestHub] " + text)
