extends Control
class_name PaperBackground

## 古籍纸面背景
##
## 统一小游戏的视觉母题：它们不是「悬浮的黑色牌桌」，而是**摊开在书桌上的一页纸**，
## 和 3D 书房里的那本古籍是同一个世界。
##
## 画的是：米黄纸底 → 纸纤维 → 淡墨竖界栏（古籍行线）→ 双线版框 → 四边压暗。
## 全部用 `_draw()` 一次性绘制，不生成任何子节点。

enum Style {
	SHEET, ## 单页
	BOOK,  ## 摊开的书：中间有书脊阴影，左右两半略有色差
}

## 取自 3D 书房的纸色
const PAPER_BASE := Color("#efe3b8")
const PAPER_WARM := Color("#f4e9c4")
const RULE_INK := Color("#b9a06a")
const FRAME_INK := Color("#8a6b3e")

@export var style: Style = Style.SHEET:
	set(value):
		style = value
		queue_redraw()

@export var show_frame := true:
	set(value):
		show_frame = value
		queue_redraw()

@export var column_gap := 92.0:
	set(value):
		column_gap = value
		queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return

	draw_rect(Rect2(Vector2.ZERO, size), PAPER_BASE, true)

	if style == Style.BOOK:
		_draw_book_halves()

	_draw_fibers()
	_draw_columns()

	if show_frame:
		_draw_frame()

	_draw_vignette()


## 摊开书：左页略暖、右页略冷，中间压一道书脊阴影
func _draw_book_halves() -> void:
	var half := size.x * 0.5
	draw_rect(Rect2(0, 0, half, size.y), Color(PAPER_WARM.r, PAPER_WARM.g, PAPER_WARM.b, 0.55), true)

	var spine_w := 76.0
	var cx := half
	for i in range(int(spine_w)):
		var t: float = 1.0 - absf(float(i) - spine_w * 0.5) / (spine_w * 0.5)
		draw_line(
			Vector2(cx - spine_w * 0.5 + i, 0),
			Vector2(cx - spine_w * 0.5 + i, size.y),
			Color(0.45, 0.36, 0.20, 0.10 * t),
			1.0
		)


## 纸纤维：短横线，明暗交错，凑近看才有
func _draw_fibers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261130
	var count := int(size.x * size.y / 2600.0)
	for i in range(count):
		var x := rng.randf_range(0.0, size.x)
		var y := rng.randf_range(0.0, size.y)
		var l := rng.randf_range(5.0, 24.0)
		var col: Color
		if rng.randf() > 0.45:
			col = Color(1.0, 1.0, 1.0, 0.055)
		else:
			col = Color(0.42, 0.33, 0.16, 0.035)
		draw_line(Vector2(x, y), Vector2(x + l, y), col, 1.0)


## 淡墨竖界栏，就是古籍页面上那些行线
func _draw_columns() -> void:
	var col := Color(RULE_INK.r, RULE_INK.g, RULE_INK.b, 0.20)
	var top := 30.0
	var bottom := size.y - 30.0
	var x := column_gap
	while x < size.x - 12.0:
		draw_line(Vector2(x, top), Vector2(x, bottom), col, 1.0)
		x += column_gap


## 双线版框，像古书页四周的边栏
func _draw_frame() -> void:
	var m := 20.0
	var outer := Rect2(m, m, size.x - m * 2.0, size.y - m * 2.0)
	draw_rect(outer, FRAME_INK, false, 2.0)
	var inner := outer.grow(-4.0)
	draw_rect(inner, Color(FRAME_INK.r, FRAME_INK.g, FRAME_INK.b, 0.45), false, 1.0)


## 四边压暗，让纸面有厚度
func _draw_vignette() -> void:
	var steps := 30
	for i in range(steps):
		var t := float(i) / float(steps)
		var a := (1.0 - t) * 0.13
		var c := Color(0.38, 0.28, 0.12, a)
		draw_line(Vector2(0, i), Vector2(size.x, i), c, 1.0)
		draw_line(Vector2(0, size.y - 1 - i), Vector2(size.x, size.y - 1 - i), c, 1.0)
		draw_line(Vector2(i, 0), Vector2(i, size.y), c, 1.0)
		draw_line(Vector2(size.x - 1 - i, 0), Vector2(size.x - 1 - i, size.y), c, 1.0)
