extends Control
class_name KeyHint

## 键帽式按键说明：一排圆角键帽 + 右侧一句人话。
## 键帽尺寸按文字自适应，整行高度固定 22。

var keys: Array = []:
	set(value):
		keys = value
		queue_redraw()

var desc := "":
	set(value):
		desc = value
		queue_redraw()

var key_height := 19.0
var gap := 3.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 22)


func _draw() -> void:
	var f := AncientTheme.body_font()
	var fs := AncientTheme.F_HINT
	var x := 0.0
	var y := (size.y - key_height) * 0.5

	for key in keys:
		var text: String = str(key)
		var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
		var kw := maxf(22.0, tw + 12.0)
		var rect := Rect2(Vector2(x, y), Vector2(kw, key_height))

		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.22, 0.19, 0.31, 0.92)
		box.border_color = AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.50)
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		draw_style_box(box, rect)
		# 上缘高光 + 下缘压深，键帽才有厚度
		draw_line(rect.position + Vector2(2.0, 1.0), Vector2(rect.end.x - 2.0, rect.position.y + 1.0), Color(1, 1, 1, 0.14), 1.0)
		draw_line(Vector2(rect.position.x + 2.0, rect.end.y - 1.0), Vector2(rect.end.x - 2.0, rect.end.y - 1.0), Color(0, 0, 0, 0.30), 1.0)

		draw_string(f, Vector2(x + (kw - tw) * 0.5, y + key_height * 0.5 + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, AncientTheme.TEXT)
		x += kw + gap

	if desc != "":
		var dy := size.y * 0.5 + AncientTheme.F_BODY * 0.36
		draw_string(f, Vector2(x + 7.0, dy), desc, HORIZONTAL_ALIGNMENT_LEFT, -1.0, AncientTheme.F_BODY, AncientTheme.TEXT_SOFT)
