extends Control

const GOLD := Color("#efc582")
const INK := Color("#172624")
const DURATION := 4.25
const LINK := [Vector2(-106, 24), Vector2(-106, -45), Vector2(106, -45), Vector2(106, 24)]

var icons: Array[Texture2D] = []
var age := 0.0
var status := Label.new()
var skip := Button.new()
var title := Label.new()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["KaiTi", "SimSun", "Microsoft YaHei"])
	for item in [title, status]:
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.mouse_filter = MOUSE_FILTER_IGNORE
		item.add_theme_font_override("font", font)
		item.add_theme_color_override("font_color", Color("#ffecd0"))
		add_child(item)
	title.text = "连线示范"
	title.add_theme_font_size_override("font_size", 28)
	status.add_theme_font_size_override("font_size", 18)
	skip.name = "SkipDemonstration"
	skip.text = "跳过演示"
	SharedUI.style_button(skip, Color("#37504a"))
	skip.add_theme_font_override("font", font)
	skip.add_theme_font_size_override("font_size", 15)
	skip.pressed.connect(cancel)
	add_child(skip)
	resized.connect(layout_card)
	layout_card()
	cancel()

func layout_card() -> void:
	var center := size / 2
	title.position = center + Vector2(-150, -126)
	title.size = Vector2(300, 38)
	status.position = center + Vector2(-220, 69)
	status.size = Vector2(440, 28)
	skip.position = center + Vector2(88, 101)

func begin() -> void:
	age = 0.0
	status.text = "先选第一枚桃花"
	show()
	set_process(true)

func cancel() -> void:
	hide()
	set_process(false)

func _process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		cancel()
		return
	if age >= 2.27:
		status.text = "消除成功！最多转两次弯"
	elif age >= 1.56:
		status.text = "绕过中间的藏品，转两次弯"
	elif age >= .43:
		status.text = "再选另一枚相同的桃花"
	queue_redraw()

func _draw() -> void:
	if icons.is_empty():
		return
	var center := size * .5
	draw_rect(Rect2(Vector2.ZERO, size), Color("#111817b7"))
	var card := SharedUI.make_style_box(Color("#172923f8"), GOLD, 14)
	card.shadow_color = Color("#0b1213dd")
	card.shadow_size = 18
	card.set_border_width_all(2)
	draw_style_box(card, Rect2(center - Vector2(225, 145), Vector2(450, 299)))
	draw_line(center+Vector2(-147,-82), center+Vector2(147,-82), Color(GOLD,.34), 1, true)
	for i in 3:
		var x := (i-1)*106.0
		var at := center + Vector2(x,24)
		var match_tile := i != 1
		var selected := (i == 0 and age >= .43) or (i == 2 and age >= 1.27)
		var fade := clampf((age-2.13)/.29, 0, 1) if match_tile else 0.0
		var tile := SharedUI.make_style_box(Color(INK.lightened(.08), 1-fade),
			Color(GOLD if selected else Color("#8e7758"), 1-fade), 9)
		tile.set_border_width_all(2 if selected else 1)
		draw_style_box(tile, Rect2(at-Vector2(38,30), Vector2(76,60)))
		draw_texture_rect(icons[1] if match_tile else icons[6],
			Rect2(at-Vector2(31,26)*(1+.3*fade), Vector2(62,52)*(1+.3*fade)), false, Color(1,1,1,1-fade))
		if match_tile and age >= 2.13 and age < 3.08:
			var t := (age-2.13)/.95
			draw_arc(at, 5+44*t, 0, TAU, 38, Color(GOLD,1-t), 1.6, true)
			for j in 9:
				var spark := at + Vector2.from_angle(j*TAU/9 + t) * t*(32+j*2)
				draw_circle(spark, 1.4, Color("#ffe8bb", 1-t), true, -1, true)
	var length := clampf((age-1.56)/.48, 0, 1) * 350.0
	var ink := 1.0-clampf((age-2.19)/.27,0,1)
	for i in range(1, LINK.size()):
		var a: Vector2 = LINK[i-1]
		var b: Vector2 = LINK[i]
		var segment := a.distance_to(b)
		if length <= 0 or ink <= 0:
			break
		var endpoint := center + a.move_toward(b, length)
		draw_line(center+a, endpoint, Color(GOLD,.32*ink), 9, true)
		draw_line(center+a, endpoint, Color("#fff5d1",ink), 2.2, true)
		length -= segment
