extends Control
class_name StatDisplay

## 数据展示：左侧一枚小图标，右侧标签与数值，可选底部进度条。
## 全部自绘，不走主题样式，这样数值跳变时能立刻做高亮。

enum Kind { TROPHY, BRICK, STAR, NONE }

var kind: Kind = Kind.TROPHY:
	set(value):
		kind = value
		queue_redraw()

var label := "得分":
	set(value):
		label = value
		queue_redraw()

var value: String:
	get:
		return _value
	set(v):
		if v == _value:
			return
		_value = v
		queue_redraw()
		if is_node_ready():
			flash()

var show_bar := false:
	set(value):
		show_bar = value
		queue_redraw()

var bar_ratio := 0.0:
	set(value):
		bar_ratio = clampf(value, 0.0, 1.0)
		queue_redraw()

var _value := "0"
var _flash := 0.0
var _flash_tween: Tween

## 紧凑模式：不画图标，文字从左边 8px 起，用于一排并列的小数据
var compact := false:
	set(value):
		compact = value
		queue_redraw()

## 单行模式：标签与数值排在同一行。
## 上下两行需要「12px 标签 + 18px 数值」约 30px，横向数据条压到 38px 时
## 两者字身会相撞，所以矮条子改用同一基线排一行。
var inline := false:
	set(value):
		inline = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size.y <= 0.0:
		custom_minimum_size = Vector2(0, 46)
	if compact:
		queue_redraw()


## 数值变动时闪一下暖金，让玩家注意到
func flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, 0.45)


func _set_flash(v: float) -> void:
	_flash = v
	queue_redraw()


func _draw() -> void:
	if size.x < 20.0:
		return
	var f := AncientTheme.body_font()
	if inline:
		_draw_inline(f)
		return
	# 有进度条时整体上收，给条子腾出底部空间
	var label_ratio := 0.26 if show_bar else 0.34
	var num_ratio := 0.58 if show_bar else 0.76

	var x := 8.0
	if not compact:
		var icon_c := Vector2(21.0, size.y * (0.34 if show_bar else 0.42))
		_draw_icon(icon_c, 13.0)
		x = 42.0

	var label_y := size.y * label_ratio
	draw_string(f, Vector2(x, label_y + AncientTheme.F_BODY * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, AncientTheme.F_BODY, AncientTheme.TEXT_SOFT)

	# 数值：暖金，变化时再亮一档
	var num_col := AncientTheme.LAMP.lerp(Color(1, 0.98, 0.92), _flash * 0.55)
	var num_size := AncientTheme.F_VALUE + 1
	var num_y := size.y * num_ratio
	var num_w := f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, num_size).x
	# 数值底下一层极淡的光，避免压在深色上发灰
	draw_string(f, Vector2(x + 0.6, num_y + 0.6), value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, num_size, AncientTheme.alpha(AncientTheme.LAMP, 0.10 + _flash * 0.18))
	draw_string(f, Vector2(x, num_y), value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, num_size, num_col)

	if show_bar:
		_draw_bar(Rect2(Vector2(x, size.y - 10.5), Vector2(maxf(10.0, size.x - x - 26.0), 7.0)))
		_draw_wall_icon(Vector2(size.x - 13.0, size.y - 9.0), 10.0)


## 单行：浅色小字标签，暖金数值紧跟其后，共用一条基线
func _draw_inline(f: Font) -> void:
	var base_y := size.y * 0.5 + AncientTheme.F_BODY * 0.42
	var x := 4.0
	draw_string(f, Vector2(x, base_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
		AncientTheme.F_BODY, AncientTheme.TEXT_SOFT)
	var lw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, AncientTheme.F_BODY).x

	var num_col := AncientTheme.LAMP.lerp(Color(1, 0.98, 0.92), _flash * 0.55)
	var nx := x + lw + 7.0
	# 数值底下一层极淡的光，避免压在深色上发灰
	draw_string(f, Vector2(nx + 0.6, base_y + 0.8), value, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
		AncientTheme.F_VALUE, AncientTheme.alpha(AncientTheme.LAMP, 0.10 + _flash * 0.18))
	draw_string(f, Vector2(nx, base_y + 0.2), value, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
		AncientTheme.F_VALUE, num_col)


func _draw_bar(rect: Rect2) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.23, 0.185, 0.28, 0.92)
	track.border_color = AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.44)
	track.set_border_width_all(1)
	track.set_corner_radius_all(3)
	draw_style_box(track, rect)

	# 槽内壁压一道暗边，0 进度时也看得出是个"槽"
	draw_rect(Rect2(rect.position + Vector2(1.0, 1.0), rect.size - Vector2(2.0, 2.0)),
		Color(0.03, 0.025, 0.05, 0.35), true)

	if bar_ratio <= 0.001:
		return
	var fill_w := maxf(4.0, rect.size.x * bar_ratio)
	var fill_rect := Rect2(rect.position + Vector2(1.0, 1.0), Vector2(fill_w - 2.0, rect.size.y - 2.0))
	var fill := StyleBoxFlat.new()
	fill.bg_color = AncientTheme.LAMP.lerp(AncientTheme.CHAMPAGNE, 0.35)
	fill.set_corner_radius_all(2)
	draw_style_box(fill, fill_rect)
	# 高光：条子上缘一道细亮线
	draw_line(fill_rect.position + Vector2(1.0, 0.5), Vector2(fill_rect.end.x - 1.0, fill_rect.position.y + 0.5), Color(1, 1, 1, 0.35), 1.0)


## 城墙图标：三座垛口压在墙头上，小尺寸下才认得出是"墙"而不是字母
func _draw_wall_icon(center: Vector2, r: float) -> void:
	var col := AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.85)
	var w := r * 1.5
	var body_h := r * 0.62
	var base := Rect2(center + Vector2(-w * 0.5, r * 0.34), Vector2(w, body_h))
	draw_rect(base, AncientTheme.alpha(col, 0.5), true)
	draw_rect(base, col, false, 1.0)
	# 三座垛口等分，垛口间的缺口留出来
	var gap := w * 0.10
	var merlon_w := (w - gap * 2.0) / 3.0
	for i in range(3):
		var mr := Rect2(base.position + Vector2(float(i) * (merlon_w + gap), -body_h * 0.62),
			Vector2(merlon_w, body_h * 0.62))
		draw_rect(mr, AncientTheme.alpha(col, 0.5), true)
		draw_rect(mr, col, false, 1.0)


func _draw_icon(center: Vector2, r: float) -> void:
	match kind:
		Kind.TROPHY:
			_draw_trophy(center, r)
		Kind.BRICK:
			_draw_bricks(center, r)
		Kind.STAR:
			_draw_star(center, r)


func _draw_trophy(center: Vector2, r: float) -> void:
	var gold := AncientTheme.LAMP
	var body_w := r * 1.16
	var body := Rect2(center + Vector2(-body_w * 0.5, -r * 0.88), Vector2(body_w, r * 1.18))
	# 杯体：上宽下收，底圆
	var pts := PackedVector2Array([
		body.position,
		Vector2(body.end.x, body.position.y),
		Vector2(body.position.x + body.size.x * 0.80, body.end.y - r * 0.10),
		Vector2(body.position.x + body.size.x * 0.66, body.end.y),
		Vector2(body.position.x + body.size.x * 0.34, body.end.y),
		Vector2(body.position.x + body.size.x * 0.20, body.end.y - r * 0.10),
	])
	draw_colored_polygon(pts, AncientTheme.alpha(gold, 0.92))
	# 双耳
	draw_arc(Vector2(body.position.x - 1.2, body.position.y + body.size.y * 0.30), r * 0.34, PI * 0.55, PI * 1.55, 10, AncientTheme.alpha(gold, 0.80), 1.4, true)
	draw_arc(Vector2(body.end.x + 1.2, body.position.y + body.size.y * 0.30), r * 0.34, -PI * 0.55, PI * 0.45, 10, AncientTheme.alpha(gold, 0.80), 1.4, true)
	# 立柱与底座
	draw_rect(Rect2(center + Vector2(-r * 0.10, r * 0.30), Vector2(r * 0.20, r * 0.34)), AncientTheme.alpha(gold, 0.92), true)
	draw_rect(Rect2(center + Vector2(-r * 0.40, r * 0.64), Vector2(r * 0.80, r * 0.16)), AncientTheme.alpha(gold, 0.88), true)
	# 杯口内一道暗影，别看起来像实心铲子
	draw_line(Vector2(body.position.x + 1.5, body.position.y + 1.6), Vector2(body.end.x - 1.5, body.position.y + 1.6), AncientTheme.alpha(AncientTheme.INK_BROWN, 0.45), 1.2)


func _draw_bricks(center: Vector2, r: float) -> void:
	var gold := AncientTheme.LAMP
	var w := r * 0.86
	var h := r * 0.50
	var gap := 1.0
	# 下面两块、上面一块，经典砖堆
	var positions := [
		Vector2(-w - gap, 0.0),
		Vector2(0.0, 0.0),
		Vector2(-w * 0.5 - gap * 0.5, -h - gap),
	]
	for p in positions:
		var rect := Rect2(center + (p as Vector2) + Vector2(0, -h * 0.10), Vector2(w, h))
		draw_rect(rect, AncientTheme.alpha(gold, 0.88), true)
		draw_rect(rect, AncientTheme.alpha(AncientTheme.INK_BROWN, 0.55), false, 1.0)
		draw_line(rect.position + Vector2(1.0, 1.0), Vector2(rect.end.x - 1.0, rect.position.y + 1.0), Color(1, 1, 1, 0.30), 1.0)


func _draw_star(center: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a := -PI * 0.5 + TAU * float(i) / 10.0
		var rad := r * (0.92 if i % 2 == 0 else 0.40)
		pts.append(center + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, AncientTheme.alpha(AncientTheme.LAMP, 0.92))
	# 中心一点暗色，星才有厚度
	draw_circle(center, r * 0.16, AncientTheme.alpha(AncientTheme.INK_BROWN, 0.25))
