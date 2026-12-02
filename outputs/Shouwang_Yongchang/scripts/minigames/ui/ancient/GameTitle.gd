extends Control
class_name GameTitle

## 游戏主标题：书法体、加字距、暖金微光，两侧接卷云与桃花。
## 用逐字绘制来实现字间距（Label 做不到），所以这个标题是画出来的。

var text := "永昌堡 · 城砖":
	set(value):
		text = value
		queue_redraw()

var font_size := AncientTheme.F_TITLE
var spacing := 3.0
## 两侧装饰的总长度；为 0 则不画
var ornament_length := 96.0
var ornament_color: Color = AncientTheme.CHAMPAGNE
var _pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 44)
	set_process(true)


func _process(delta: float) -> void:
	_pulse = fposmod(_pulse + delta * 0.22, 1.0)
	queue_redraw()


func _draw() -> void:
	var f := AncientTheme.title_font()
	var total := _text_width(f)
	var x := (size.x - total) * 0.5
	var baseline := size.y * 0.66

	# 暖金光晕：标题正中一团很淡的光，越靠中心越亮
	if ornament_length > 0.0:
		AncientDecor.soft_glow(self, Vector2(size.x * 0.5, size.y * 0.5), total * 0.55, AncientTheme.LAMP, 12, 0.010)

	# 逐字绘制，带光晕重影
	for i in range(text.length()):
		var ch := text[i]
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		# 金色重影：模拟一点点外发光，不用 shader 也不刺眼
		for k in range(3):
			var off := 0.7 + 0.5 * float(k)
			draw_string(f, Vector2(x + off, baseline + off), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, AncientTheme.alpha(AncientTheme.LAMP, 0.10 - 0.025 * float(k)))
		draw_string(f, Vector2(x, baseline), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(1.0, 0.93, 0.80))
		x += w + spacing

	# 两侧：金线 + 卷云 + 小桃花
	if ornament_length > 0.0:
		var mid_y := size.y * 0.56
		var left_end := (size.x - total) * 0.5 - 16.0
		var right_start := (size.x + total) * 0.5 + 16.0
		_ornament(Vector2(left_end, mid_y), -1.0)
		_ornament(Vector2(right_start, mid_y), 1.0)


func _text_width(f: Font) -> float:
	var total := 0.0
	for i in range(text.length()):
		total += f.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + spacing
	return total - spacing


func _ornament(origin: Vector2, dir: float) -> void:
	var c := AncientTheme.alpha(ornament_color, 0.62)
	# 主金线，向外渐隐
	var steps := 18
	for i in range(steps):
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var a0 := origin + Vector2(dir * ornament_length * t0, 0.0)
		var a1 := origin + Vector2(dir * ornament_length * t1, 0.0)
		draw_line(a0, a1, AncientTheme.alpha(c, 0.55 * pow(1.0 - t0, 1.3)), 1.0, true)

	# 起点：一枚小菱形 + 上下两道短横，比卷云纹干净，也更像匾额上的装饰
	var dia := origin + Vector2(dir * 5.0, 0.0)
	draw_colored_polygon(PackedVector2Array([
		dia + Vector2(0, -3.0), dia + Vector2(3.0, 0),
		dia + Vector2(0, 3.0), dia + Vector2(-3.0, 0),
	]), AncientTheme.alpha(c, 0.95))
	for k in [-1.0, 1.0]:
		draw_line(origin + Vector2(dir * 10.0, 4.6 * k), origin + Vector2(dir * 22.0, 4.6 * k), AncientTheme.alpha(c, 0.40), 1.0, true)

	# 末端小桃花
	var tip := origin + Vector2(dir * (ornament_length - 6.0), 0.0)
	AncientDecor.blossom(self, tip, 4.2, AncientTheme.BLUSH, AncientTheme.LAMP)
