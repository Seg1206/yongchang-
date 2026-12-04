extends Button

var trim := Control.new()
var clock := 0.0

func _ready() -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(170, 37)
	trim.mouse_filter = MOUSE_FILTER_IGNORE
	trim.show_behind_parent = true
	add_child(trim)
	trim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	trim.draw.connect(paint)
	for skin in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(skin, StyleBoxEmpty.new())
	add_theme_color_override("font_color", Color("#deb69a"))
	add_theme_color_override("font_hover_color", Color("#fff1db"))
	add_theme_color_override("font_focus_color", Color("#fff1db"))
	add_theme_color_override("font_pressed_color", Color("#ffe3ba"))
	add_theme_color_override("font_disabled_color", Color("#ac887d"))
	mouse_entered.connect(grab_focus)

func _process(delta: float) -> void:
	if is_visible_in_tree():
		clock += delta
		trim.queue_redraw()

func paint() -> void:
	var middle := size.y * 0.5
	var w := size.x
	var h := size.y
	var selected := not disabled and (has_focus() or is_hovered())
	var breath := 0.83 + 0.17 * sin(clock * 2.4)
	var edge := Color("#ffd7a2") if selected else Color("#be8e6a6e")
	var shape := PackedVector2Array([
		Vector2(15, 2), Vector2(w - 15, 2), Vector2(w - 8, 7),
		Vector2(w - 2, middle), Vector2(w - 8, h - 7), Vector2(w - 15, h - 2),
		Vector2(15, h - 2), Vector2(8, h - 7), Vector2(2, middle), Vector2(8, 7)
	])
	trim.draw_colored_polygon(shape, Color("#713d39bf") if selected else Color("#211c29b5"))
	shape.append(shape[0])
	if selected:
		trim.draw_polyline(shape, Color(0.97, 0.43, 0.28, 0.19 * breath), 10, true)
		trim.draw_polyline(shape, Color(1.0, 0.58, 0.34, 0.34 * breath), 5, true)
	trim.draw_polyline(shape, edge, 1.1, true)
	for direction in [-1.0, 1.0]:
		var tip := Vector2(w * 0.5 + direction * (w * 0.5 - 4.0), middle)
		for pair_y in [-1.0, 1.0]:
			var points := PackedVector2Array()
			for i in 11:
				var step := float(i) / 10.0
				var bend := Vector2(-direction * (4 + 17 * step), pair_y * sin(step * 2.62) * (11.5 - step * 6))
				points.append(tip + bend)
			trim.draw_polyline(points, edge, 0.95, true)
		var diamond := tip - Vector2(direction * 8, 0)
		trim.draw_polyline(PackedVector2Array([
			diamond + Vector2(-3.7, 0), diamond + Vector2(0, -4),
			diamond + Vector2(3.7, 0), diamond + Vector2(0, 4), diamond + Vector2(-3.7, 0)
		]), edge, 1.05, true)
