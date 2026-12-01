extends Control
class_name MinigameResultPanel

## 小游戏共用的结算面板。
##
## 用法：
##   var panel := MinigameResultPanel.new()
##   add_child(panel)
##   panel.retry_pressed.connect(...)
##   panel.exit_pressed.connect(...)
##   panel.present("城墙守住了", "副标题", true, [["得分", "1200"]], "再来一局", "收下这段记忆", "exit")
##
## 设计要点：管理器在收到 game_finished 后只等 0.9 秒就自动收起，
## 所以面板必须在**发信号之前**就弹出来，由玩家点按钮决定何时结束。

signal retry_pressed
signal exit_pressed

const FADE_TIME := 0.16
const PANEL_WIDTH := 420

var _panel: PanelContainer
var _title: Label
var _subtitle: Label
var _stats_grid: GridContainer
var _retry_button: Button
var _exit_button: Button
var _preferred := "retry"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.15, 0.11, 0.20, 0.52)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = MinigameUI.PAPER_WARM.lightened(0.35)
	box.border_color = MinigameUI.PLUM_LINE
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	box.shadow_color = Color(0.20, 0.13, 0.24, 0.30)
	box.shadow_size = 10
	box.content_margin_left = 30
	box.content_margin_right = 30
	box.content_margin_top = 24
	box.content_margin_bottom = 22
	_panel.add_theme_stylebox_override("panel", box)
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	center.add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(column)

	_title = MinigameUI.make_label("", 26, MinigameUI.INK)
	_title.add_theme_font_override("font", MinigameUI.serif_font())
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)

	_subtitle = MinigameUI.make_label("", 14, MinigameUI.INK_SOFT)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_subtitle)

	column.add_child(_make_divider())

	_stats_grid = GridContainer.new()
	_stats_grid.columns = 2
	_stats_grid.add_theme_constant_override("h_separation", 24)
	_stats_grid.add_theme_constant_override("v_separation", 6)
	_stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_stats_grid)

	column.add_child(_make_divider())

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(buttons)

	_retry_button = MinigameUI.make_button("再来一局")
	_retry_button.pressed.connect(_on_retry)
	buttons.add_child(_retry_button)

	_exit_button = MinigameUI.make_button("离开")
	_exit_button.pressed.connect(_on_exit)
	buttons.add_child(_exit_button)


func _make_divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.66, 0.50, 0.52, 0.30)
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line


## 弹出结算面板
## stats 形如 [["得分", "1200"], ["等级", "3"]]
## preferred 为 "retry" 或 "exit"，决定高亮哪个按钮、回车默认触发哪个
func present(
	title: String,
	subtitle: String,
	success: bool,
	stats: Array,
	retry_text: String,
	exit_text: String,
	preferred: String = "retry"
) -> void:
	if _panel == null:
		_build()

	_title.text = title
	_title.add_theme_color_override("font_color", MinigameUI.JADE.darkened(0.18) if success else MinigameUI.CINNABAR)
	_subtitle.text = subtitle
	_retry_button.text = retry_text
	_exit_button.text = exit_text
	_preferred = preferred

	for child in _stats_grid.get_children():
		_stats_grid.remove_child(child)
		child.queue_free()
	for row in stats:
		var key: Label = MinigameUI.make_label(str(row[0]), 15, MinigameUI.INK_SOFT)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stats_grid.add_child(key)

		var value: Label = MinigameUI.make_label(str(row[1]), 17, MinigameUI.INK)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stats_grid.add_child(value)

	_apply_emphasis()

	visible = true
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, FADE_TIME)


func dismiss() -> void:
	visible = false
	modulate.a = 1.0


func is_showing() -> bool:
	return visible


## 主按钮用金底深字，次要按钮保持描边样式
func _apply_emphasis() -> void:
	_style_plain(_retry_button)
	_style_plain(_exit_button)
	if _preferred == "exit":
		_style_primary(_exit_button)
	else:
		_style_primary(_retry_button)


func _style_plain(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _box(MinigameUI.PAPER_WARM, MinigameUI.PLUM_LINE))
	button.add_theme_stylebox_override("hover", _box(MinigameUI.PAPER_WARM.lightened(0.25), MinigameUI.GOLD))
	button.add_theme_stylebox_override("pressed", _box(MinigameUI.PAPER_DEEP, MinigameUI.CINNABAR))
	button.add_theme_color_override("font_color", MinigameUI.INK)


func _style_primary(button: Button) -> void:
	# 主按钮像盖了一方朱砂印
	button.add_theme_stylebox_override("normal", _box(MinigameUI.CINNABAR, MinigameUI.CINNABAR.darkened(0.25)))
	button.add_theme_stylebox_override("hover", _box(MinigameUI.CINNABAR.lightened(0.12), MinigameUI.CINNABAR.lightened(0.30)))
	button.add_theme_stylebox_override("pressed", _box(MinigameUI.CINNABAR.darkened(0.18), MinigameUI.CINNABAR))
	button.add_theme_color_override("font_color", MinigameUI.PAPER_WARM)


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb


func _on_retry() -> void:
	dismiss()
	retry_pressed.emit()


func _on_exit() -> void:
	dismiss()
	exit_pressed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				accept_event()
				if _preferred == "exit":
					_on_exit()
				else:
					_on_retry()
			KEY_ESCAPE:
				accept_event()
				_on_exit()
