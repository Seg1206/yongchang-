extends TextureRect

const ART := preload("res://art/ui/dialogue_blossom.png")
const BOTTOM := Rect2(0.024, 0.622, 0.952, 0.391)
const NAME := Rect2(0.129, 0.196, 0.191, 0.129)
const TEXT := Rect2(0.089, 0.375, 0.735, 0.326)
const NEXT := Rect2(0.828, 0.628, 0.057, 0.161)
const INK := Color("#41292d")
const IVORY := Color("#fff0db")

func _init() -> void:
	texture = ART
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_SCALE
	mouse_filter = MOUSE_FILTER_IGNORE

func mount(parent: Node) -> void:
	parent.add_child(self)
	place(self, BOTTOM)

func fit(item: Control, area: Rect2) -> void:
	add_child(item)
	place(item, area)

func place(item: Control, area: Rect2) -> void:
	item.anchor_left = area.position.x
	item.anchor_top = area.position.y
	item.anchor_right = area.end.x
	item.anchor_bottom = area.end.y
	item.offset_left = 0
	item.offset_top = 0
	item.offset_right = 0
	item.offset_bottom = 0

func style_name(item: Label) -> void:
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.mouse_filter = MOUSE_FILTER_IGNORE
	item.add_theme_color_override("font_color", IVORY)

func add_next(action: Callable) -> void:
	var next := Button.new()
	next.name = "NextLine"
	next.tooltip_text = "下一句"
	next.pressed.connect(action)
	for state in ["normal", "hover", "pressed"]:
		next.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	next.draw.connect(func() -> void:
		var center := next.size * 0.5
		var color := Color("#9b4f4c") if next.is_hovered() else Color("#703e43")
		next.draw_colored_polygon(PackedVector2Array([
			center + Vector2(-7, -3), center + Vector2(7, -3), center + Vector2(0, 5)
		]), color)
	)
	fit(next, NEXT)
