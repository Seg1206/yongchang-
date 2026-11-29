extends Control

## 成员 B 的自测入口：独立运行两款小游戏，验证统一信号与胜负流程。

const MATCH3_SCENE := preload("res://scenes/minigames/match3_inkstone/Match3Inkstone.tscn")
const LINK_SCENE := preload("res://scenes/minigames/link_bookshelf/LinkBookshelf.tscn")

var current_game: Control


func _ready() -> void:
	SharedUI.add_full_background(self)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	center.add_child(vbox)

	vbox.add_child(SharedUI.make_title("永昌旧梦 · 小游戏自测入口"))

	var note := Label.new()
	note.text = "成员 B：消消乐 / 连连看\n点击按钮进入游戏，通关或退出后自动返回本页。"
	note.add_theme_font_size_override("font_size", SharedUI.FONT_BODY)
	note.add_theme_color_override("font_color", SharedUI.COLOR_INK)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(note)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER

	var btn_match3 := Button.new()
	btn_match3.text = "消消乐 · 砚台"
	btn_match3.pressed.connect(_open_game.bind(MATCH3_SCENE))
	SharedUI.style_button(btn_match3)

	var btn_link := Button.new()
	btn_link.text = "连连看 · 书架"
	btn_link.pressed.connect(_open_game.bind(LINK_SCENE))
	SharedUI.style_button(btn_link)

	row.add_child(btn_match3)
	row.add_child(btn_link)
	vbox.add_child(row)


func _open_game(scene: PackedScene) -> void:
	if current_game != null and is_instance_valid(current_game):
		current_game.queue_free()
	var inst: Control = scene.instantiate()
	add_child(inst)
	inst.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	current_game = inst
	inst.game_finished.connect(_on_game_finished.bind(inst))
	inst.game_exited.connect(_on_game_exited.bind(inst))


func _on_game_finished(game_id: String, success: bool, inst: Control) -> void:
	print("[MinigameTestHub] %s finished, success=%s" % [game_id, success])
	await get_tree().create_timer(1.0).timeout
	_close_game(inst)


func _on_game_exited(game_id: String, inst: Control) -> void:
	print("[MinigameTestHub] %s exited" % game_id)
	_close_game(inst)


func _close_game(inst: Control) -> void:
	if is_instance_valid(inst):
		inst.queue_free()
	if current_game == inst:
		current_game = null
