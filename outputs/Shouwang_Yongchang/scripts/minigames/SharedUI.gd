extends RefCounted
class_name SharedUI

## 成员 B 维护的四款小游戏共用 UI 规范。
## 所有颜色、间距、按钮样式集中在这里，避免各游戏各写一套。

const COLOR_BG := Color(0.07, 0.06, 0.05, 1.0)
const COLOR_PANEL := Color(0.16, 0.13, 0.10, 0.96)
const COLOR_INK := Color(0.92, 0.88, 0.78, 1.0)
const COLOR_GOLD := Color(0.83, 0.66, 0.32, 1.0)
const COLOR_GREEN := Color(0.42, 0.68, 0.45, 1.0)
const COLOR_RED := Color(0.78, 0.36, 0.32, 1.0)
const COLOR_TILE_BASE := Color(0.24, 0.20, 0.16, 1.0)

const FONT_TITLE := 30
const FONT_BODY := 18
const FONT_SMALL := 14
const TILE_SIZE := 58.0
const TILE_GAP := 6


static func make_style_box(bg: Color, border: Color = COLOR_GOLD, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func style_button(button: Button, bg: Color = COLOR_PANEL) -> void:
	button.add_theme_stylebox_override("normal", make_style_box(bg))
	button.add_theme_stylebox_override("hover", make_style_box(bg.lightened(0.12)))
	button.add_theme_stylebox_override("pressed", make_style_box(bg.darkened(0.15)))
	button.add_theme_color_override("font_color", COLOR_INK)
	button.add_theme_font_size_override("font_size", FONT_BODY)
	button.custom_minimum_size = Vector2(120, 44)


static func style_panel(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", make_style_box(COLOR_PANEL))


static func style_tile(button: Button, tint: Color, selected: bool = false, hinted: bool = false) -> void:
	var bg := COLOR_TILE_BASE.lerp(tint, 0.35)
	if selected:
		bg = bg.lightened(0.25)
	elif hinted:
		bg = bg.lerp(COLOR_GOLD, 0.35)
	button.add_theme_stylebox_override("normal", make_style_box(bg, COLOR_GOLD if selected or hinted else COLOR_INK, 6))
	button.add_theme_stylebox_override("hover", make_style_box(bg.lightened(0.12), COLOR_GOLD, 6))
	button.add_theme_stylebox_override("pressed", make_style_box(bg.darkened(0.12), COLOR_GOLD, 6))
	button.add_theme_color_override("font_color", tint.lightened(0.35))
	button.add_theme_font_size_override("font_size", 26)
	button.custom_minimum_size = Vector2(TILE_SIZE, TILE_SIZE)


static func add_full_background(parent: Control) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = COLOR_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	return bg


static func make_title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", FONT_TITLE)
	label.add_theme_color_override("font_color", COLOR_GOLD)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
