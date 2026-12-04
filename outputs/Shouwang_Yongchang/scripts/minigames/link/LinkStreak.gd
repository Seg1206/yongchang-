extends Control

const GOLD := Color("#ffd483")
const ROSE := Color("#ffa4bc")
const IVORY := Color("#fff4d7")

var number_font := SystemFont.new()
var caption_font := SystemFont.new()
var count := 0
var bounce := 1.0
var wave := 1.0
var milestone := 0
var origin := Vector2.ZERO
var board := Rect2()
var wisps: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	number_font.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	caption_font.font_names = PackedStringArray(["KaiTi", "SimSun", "Microsoft YaHei"])
	set_process(false)

func reset() -> void:
	wisps.clear()
	milestone = 0
	count = 0
	set_process(false)
	queue_redraw()

func confirm_match(points: PackedVector2Array, area: Rect2) -> void:
	count += 1
	bounce = 0.0
	board = area
	wisps.append({"from": points[0], "age": 0.0})
	wisps.append({"from": points[-1], "age": 0.055})
	if count == 3 or count % 5 == 0:
		milestone = count
		wave = 0.0
		origin = board.get_center()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	bounce = minf(bounce+delta/.58, 1.0)
	wave = minf(wave+delta/1.35, 1.0)
	for i in range(wisps.size()-1,-1,-1):
		wisps[i].age += delta/.56
		if wisps[i].age >= 1.0:
			wisps.remove_at(i)
	queue_redraw()
	if bounce >= 1 and wave >= 1 and wisps.is_empty():
		set_process(false)

func _draw() -> void:
	if count <= 0:
		return
	var badge := Vector2(size.x - 143, size.y - 104)
	if milestone > 0 and wave < 1:
		draw_milestone(badge)
	for wisp in wisps:
		var start: Vector2 = wisp.from
		var t: float = wisp.age
		var arc := start.lerp(badge, .5) - Vector2(0, 72)
		var trail := PackedVector2Array()
		for i in 8:
			var u := maxf(0,t-i*.028)
			trail.append(start.lerp(arc,u).lerp(arc.lerp(badge,u),u))
		var light := Color(GOLD, sin(t*PI)*.78)
		draw_polyline(trail, Color(light,.15), 6.0, true)
		draw_polyline(trail, light, 1.45, true)
		sparkle(trail[0], 4.0, Color(IVORY,light.a))
	var plate := SharedUI.make_style_box(Color("#192522ec"), Color(GOLD, .72), 11)
	plate.shadow_size = 10
	plate.shadow_color = Color("#120e0ce0")
	draw_style_box(plate, Rect2(badge-Vector2(69,42),Vector2(138,88)))
	var halo := sin(bounce*PI)
	if bounce < 1:
		draw_arc(badge, 32+25*bounce, .6, 5.86, 40, Color(GOLD,.70*(1-bounce)), 1.4, true)
	for side in [-1,1]:
		var gem := badge + Vector2(side*52, 4)
		sparkle(gem, 4+halo*3.0, Color(GOLD,.56+.38*halo))
	var number := "×%d" % count
	var font_size := 42 + roundi(halo*11)
	draw_string_outline(number_font, badge+Vector2(-60,13), number, HORIZONTAL_ALIGNMENT_CENTER, 120, font_size, 6, Color("#34231e"))
	draw_string(number_font, badge+Vector2(-60,13), number, HORIZONTAL_ALIGNMENT_CENTER, 120, font_size, IVORY.lerp(GOLD,.45*halo))
	draw_string(caption_font, badge+Vector2(-60,34), "连 消", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, GOLD)

func draw_milestone(badge: Vector2) -> void:
	var strength := pow(1-wave, 1.25)
	var colors := [GOLD, ROSE, IVORY]
	var grand := milestone >= 10
	for band in (2 if milestone == 3 else 3):
		var path := PackedVector2Array()
		var angle := wave*1.8+band*TAU/3
		var spread := ease(wave, .46)
		for step in 65:
			var a := angle+step/64.0*TAU*.79
			var radius := Vector2(54,38)+board.size*(.47*spread)+Vector2.ONE*band*12
			path.append(origin+Vector2.from_angle(a)*radius)
		draw_polyline(path, Color(colors[band],strength*.13), 9.0, true)
		draw_polyline(path, Color(colors[band],strength*.88), 1.4, true)
		sparkle(path[-1], (5.0 if grand else 3.0)*strength, Color(IVORY,strength))
	var petals := 19 if milestone == 3 else 47
	for i in (67 if grand else petals):
		var a := i*TAU*.618 + 1.14*wave
		var distance := 23.0+ease(wave,.65)*(112+i%9*15)
		var reach := 1.19 if grand else 1.0
		var point := origin + Vector2.from_angle(a)*Vector2(distance*1.5,distance)*reach + Vector2.DOWN*44*wave*wave
		var color: Color = Color(colors[i%3],strength)
		if i%3 == 0:
			sparkle(point, 2.0+i%5, color)
		else:
			draw_set_transform(point, a + wave*2.7, Vector2.ONE*(.70+i%5*.14))
			draw_colored_polygon(PackedVector2Array([Vector2(-2,-2),Vector2(0,-5),Vector2(2,-6),
				Vector2(3,-4),Vector2(5,-5),Vector2(6,-2),Vector2(4,2),Vector2(-1,5),Vector2(-3,3)]), color)
			draw_line(Vector2(-1,4),Vector2(3,-2),Color(IVORY,strength*.55),.7,true)
	draw_set_transform(Vector2.ZERO)
	var nameplate := badge+Vector2(-111,-64-16*wave)
	var caption := "%d 连消" % milestone
	draw_string_outline(caption_font, nameplate, caption, HORIZONTAL_ALIGNMENT_CENTER, 222, 26, 7, Color("#352126",strength))
	draw_string(caption_font, nameplate, caption, HORIZONTAL_ALIGNMENT_CENTER, 222, 26, Color(IVORY,strength))

func sparkle(point: Vector2, radius: float, tint: Color) -> void:
	if radius < 0.65:
		return
	var shape := PackedVector2Array()
	for i in 8:
		shape.append(point + Vector2.from_angle(i*TAU/8)*radius*(1.0 if i%2 == 0 else .24))
	draw_colored_polygon(shape, tint)
