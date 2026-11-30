extends RefCounted
class_name MinigameUI

## 小游戏共用的界面小工具。
##
## 存在的理由：项目默认字体是 Open Sans，**不含中文字形**，
## 直接给 Label 设中文会显示成方块/空白。这里统一用 SystemFont 兜底。

static var _font: Font = null


## 中文可用的字体（按优先级尝试，取系统里第一个存在的）
static func font() -> Font:
	if _font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray([
			"Microsoft YaHei",
			"Noto Sans CJK SC",
			"PingFang SC",
			"SimHei",
			"Sans-Serif",
		])
		_font = f
	return _font


static func make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func make_button(text: String, font_size: int = 18) -> Button:
	var button := Button.new()
	button.text = text
	SharedUI.style_button(button)
	button.add_theme_font_override("font", font())
	button.add_theme_font_size_override("font_size", font_size)
	return button


## 给颜色调透明度，省得到处写 Color(c.r, c.g, c.b, a)
static func with_alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)


## 秒数格式化成 mm:ss
static func format_time(seconds: float) -> String:
	var total := int(maxf(0.0, seconds))
	return "%02d:%02d" % [total / 60, total % 60]
