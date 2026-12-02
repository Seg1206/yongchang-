extends RefCounted

const BORDER_FX := preload("res://scripts/minigames/match3/InkstoneFrame.gdshader")
const CREAM := Color("#f4e2c3")
const GOLD := Color("#e3bc80")

static func backdrop(parent: Control, image: Texture2D, tint: Color) -> void:
	var background := TextureRect.new()
	background.texture = image
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.modulate = tint
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.z_index = -1

static func column(parent: Control, title: String) -> VBoxContainer:
	var bounds := MarginContainer.new()
	parent.add_child(bounds)
	bounds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:
		bounds.add_theme_constant_override("margin_"+side, 22)
	for side in ["top","bottom"]:
		bounds.add_theme_constant_override("margin_"+side, 12)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.alignment=BoxContainer.ALIGNMENT_CENTER
	bounds.add_child(body)
	var heading := SharedUI.make_title(title)
	var serif := SystemFont.new()
	serif.font_names=PackedStringArray(["KaiTi","SimSun","Microsoft YaHei"])
	heading.add_theme_font_override("font",serif)
	heading.add_theme_font_size_override("font_size",34)
	heading.add_theme_color_override("font_color",Color("#fff0d0"))
	heading.add_theme_color_override("font_shadow_color",Color("#27170e"))
	heading.add_theme_constant_override("shadow_offset_y",2)
	body.add_child(heading)
	return body

static func tray(grid: GridContainer, tint: Color) -> PanelContainer:
	var frame := PanelContainer.new()
	var wood := SharedUI.make_style_box(tint, GOLD, 11)
	wood.shadow_color = Color("#100a08e0")
	wood.shadow_size = 12
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		wood.set_content_margin(side,8)
	frame.add_theme_stylebox_override("panel",wood)
	frame.add_child(grid)
	var shine := ColorRect.new()
	shine.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shine.z_index=2
	var shader := ShaderMaterial.new()
	shader.shader=BORDER_FX
	shine.material=shader
	frame.add_child(shine)
	frame.resized.connect(func():shader.set_shader_parameter("dimensions",frame.size))
	return frame

static func sidebar(parent: HBoxContainer, tint: Color) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 214
	frame.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var plate := SharedUI.make_style_box(tint,Color("#a67c4f"),11)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		plate.set_content_margin(side,14)
	frame.add_theme_stylebox_override("panel",plate)
	parent.add_child(frame)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation",12)
	frame.add_child(contents)
	return contents

static func status(parent: Control) -> Label:
	var note := Label.new()
	note.custom_minimum_size.y=44
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size",14)
	note.add_theme_color_override("font_color",Color("#dfc3a1"))
	parent.add_child(note)
	return note

static func tile(button: Button, tint: Color, selected: bool, hinted: bool, tile_size: Vector2) -> void:
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var base := tint.darkened(.64)
	var border := tint.lerp(GOLD,.47)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var glow: bool = selected or hinted or state in ["hover","focus"]
		var fill := base.lightened(.09) if glow else base
		if state=="disabled":
			fill=Color("#15110f87")
		if state=="focus":
			fill=Color.TRANSPARENT
		var skin := SharedUI.make_style_box(fill, GOLD if glow else border, 7)
		skin.set_border_width_all(2 if glow else 1)
		skin.shadow_color=Color("#150e0baf")
		skin.shadow_size=2 if glow else 1
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
			skin.set_content_margin(side,3)
		button.add_theme_stylebox_override(state,skin)
	button.custom_minimum_size=tile_size
