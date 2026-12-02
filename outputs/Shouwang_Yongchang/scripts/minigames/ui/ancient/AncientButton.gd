extends Control
class_name AncientButton

## 古风按钮：切角木牌造型，香槟金细边，四角回纹，悬停流光。
##
## 不用 Button 节点，是因为要彻底避开引擎默认样式（圆角灰底、系统高亮）。
## 绘制、命中、焦点全部自己处理，行为仍然是一个标准按钮：
## 按下 → 抬起（仍在按钮内）才发 pressed。

signal pressed

var text := "":
	set(value):
		text = value
		queue_redraw()

## 文字与描边的强调色；默认暖灯金
var accent: Color = AncientTheme.LAMP:
	set(value):
		accent = value
		queue_redraw()

## 主按钮：底更亮、描边更实
var primary := false:
	set(value):
		primary = value
		queue_redraw()

var font_size := AncientTheme.F_BUTTON

var _hovered := false
var _held := false
var _flow := 0.0
var _scale_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(132, 34)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	resized.connect(_sync_pivot)
	_sync_pivot()
	set_process(false)


func _sync_pivot() -> void:
	pivot_offset = size * 0.5


func _on_hover(state: bool) -> void:
	_hovered = state
	set_process(state)
	if not state:
		_flow = 0.0
	_tween_scale(1.03 if state else 1.0, 0.14)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_held = true
			_tween_scale(0.96, 0.08)
			queue_redraw()
			accept_event()
		else:
			var was_held := _held
			_held = false
			_tween_scale(1.03 if _hovered else 1.0, 0.10)
			queue_redraw()
			if was_held:
				pressed.emit()
			accept_event()


func _tween_scale(target: float, time: float) -> void:
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", Vector2(target, target), time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_flow = fposmod(_flow + delta * 0.42, 1.0)
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var cut := 7.0

	# 底板：切角 + 竖向渐变，上缘受光
	var fill_top := Color(0.20, 0.17, 0.29, 0.92) if primary else Color(0.17, 0.15, 0.25, 0.86)
	var fill_bottom := Color(0.13, 0.11, 0.20, 0.94)
	if _hovered:
		fill_top = fill_top.lightened(0.10)
		fill_bottom = fill_bottom.lightened(0.06)
	if _held:
		fill_top = fill_top.darkened(0.10)

	var pts := AncientDecor.cut_rect(rect, cut)
	var colors := PackedColorArray()
	for p in pts:
		colors.append(fill_top if p.y < rect.size.y * 0.5 else fill_bottom)
	draw_polygon(pts, colors)

	# 描边：悬停时金光增强
	var edge := AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.42)
	if primary:
		edge = AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.72)
	if _hovered:
		edge = AncientTheme.alpha(AncientTheme.LAMP, 0.95)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, edge, 1.0, true)

	# 内层第二道线
	var inner := rect.grow(-2.6)
	if inner.size.x > 8.0:
		var ipts := AncientDecor.cut_rect(inner, cut - 2.0)
		var iclosed := ipts.duplicate()
		iclosed.append(ipts[0])
		draw_polyline(iclosed, AncientTheme.alpha(edge, 0.30), 1.0, true)

	# 四角回纹：小一号，别喧宾夺主
	AncientDecor.fret_corners(self, rect, 6.0, AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.55 if not _hovered else 0.85), 3.0, 1.0)

	# 悬停流光：沿边框滑过一段光尾
	if _hovered:
		AncientDecor.flow_edge(self, rect.grow(-1.0), _flow, AncientTheme.LAMP, 0.22, 1.4)

	# 文字：暖白，主按钮略带暖金
	var f := AncientTheme.body_font()
	var col := AncientTheme.TEXT if not primary else Color(1.0, 0.94, 0.82)
	if _hovered:
		col = AncientTheme.LAMP
	var text_size := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var pos := Vector2((size.x - text_size.x) * 0.5, size.y * 0.5 + text_size.y * 0.32)
	# 轻微暖金光晕：只在文字下面垫一层低透明度重影
	draw_string(f, pos + Vector2(0.0, 0.6), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, AncientTheme.alpha(AncientTheme.LAMP, 0.16))
	draw_string(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, col)
