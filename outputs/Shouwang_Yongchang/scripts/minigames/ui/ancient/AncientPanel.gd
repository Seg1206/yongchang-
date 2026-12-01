extends Control
class_name AncientPanel

## 古风面板：切角暮紫底 + 香槟金双线 + 四角回纹 + 可选标题与流光。
##
## 子节点请加到 `body`（一个铺满的 MarginContainer），面板会自己让出
## 标题与内边距。这样面板只管画，内容仍然交给容器布局。

var title := "":
	set(value):
		title = value
		queue_redraw()

## 右上角的小注解（例如「下一块」面板的单位提示）
var note := "":
	set(value):
		note = value
		queue_redraw()

var fill := Color(0.16, 0.14, 0.24, 0.82)
var accent: Color = AncientTheme.CHAMPAGNE
var cut := 8.0
## 0..1 的外发光强度，用于强调某个面板
var glow := 0.0:
	set(value):
		glow = value
		queue_redraw()

## 标题占用的高度，为 0 表示不画标题
var header_h := 0.0
var pad := Vector4(12.0, 10.0, 12.0, 10.0)

var body: MarginContainer
var _flow := 0.0
var _flowing := false


## 在 _init 里就把承载容器建好，外部可以立刻 `panel.body.add_child(...)`，
## 不必等节点进树
func _init() -> void:
	body = MarginContainer.new()
	body.name = "Body"
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(body)


func _ready() -> void:
	_apply_padding()
	resized.connect(_apply_padding)


func _apply_padding() -> void:
	if body == null:
		return
	body.add_theme_constant_override("margin_left", int(pad.x))
	body.add_theme_constant_override("margin_right", int(pad.z))
	body.add_theme_constant_override("margin_top", int(pad.y + header_h))
	body.add_theme_constant_override("margin_bottom", int(pad.w))


## 让边框保持流动光（决策：只给「当前焦点/重要」面板开启，避免全屏乱闪）
func set_flowing(state: bool) -> void:
	_flowing = state
	set_process(state)
	if not state:
		queue_redraw()


func _process(delta: float) -> void:
	_flow = fposmod(_flow + delta * 0.35, 1.0)
	queue_redraw()


func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	var rect := Rect2(Vector2.ZERO, size)

	AncientDecor.cut_panel(self, rect, fill, AncientTheme.alpha(accent, 0.55), cut, 1.0, glow)

	# 四角回纹
	AncientDecor.fret_corners(self, rect, 11.0, AncientTheme.alpha(accent, 0.72), 3.2, 1.0)

	if _flowing:
		AncientDecor.flow_edge(self, rect.grow(-1.5), _flow, AncientTheme.LAMP, 0.18, 1.3)

	# 标题：小字号宋体 + 左侧一枚菱形点缀 + 右侧细线
	if title != "" and header_h > 0.0:
		var f := AncientTheme.body_font()
		var fs := AncientTheme.F_PANEL
		var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
		var base := Vector2((size.x - tw) * 0.5, header_h * 0.62 + fs * 0.34)
		draw_string(f, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, AncientTheme.TEXT)

		var diamond_c := Vector2(base.x - 9.0, header_h * 0.62)
		draw_colored_polygon(PackedVector2Array([
			diamond_c + Vector2(0, -2.6), diamond_c + Vector2(2.6, 0),
			diamond_c + Vector2(0, 2.6), diamond_c + Vector2(-2.6, 0),
		]), AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.85))
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(tw + 6.0, -2.6), base + Vector2(tw + 8.6, 0),
			base + Vector2(tw + 6.0, 2.6), base + Vector2(tw + 3.4, 0),
		]), AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.85))

		# 标题下的淡淡一条，别太实
		AncientDecor.divider(self, Vector2(size.x * 0.5, header_h * 0.92), size.x * 0.34, AncientTheme.alpha(accent, 0.30))

	if note != "":
		var f2 := AncientTheme.body_font()
		var nw := f2.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1.0, AncientTheme.F_HINT).x
		draw_string(f2, Vector2(size.x - nw - 10.0, 18.0), note, HORIZONTAL_ALIGNMENT_LEFT, -1.0, AncientTheme.F_HINT, AncientTheme.TEXT_DIM)
