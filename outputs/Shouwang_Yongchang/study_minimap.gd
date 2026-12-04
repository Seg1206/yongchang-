extends Control

const Plan := preload("res://study_floor_plan.gd")
const GOLD := Color("#e9bd7b")
const CREAM := Color("#f3dfbb")
const JADE := Color("#87e4cd")
const SHADOW := Color("#172021")
const HEIGHT_TOLERANCE := .15

var plan := Plan.new()
var body_face := SystemFont.new()
var player := Vector2.ZERO
var objective := Vector2.ZERO
var objective_rise := 0.0
var heading := 0.0
var level := ""
var destination := ""
var guide_point := Vector2.ZERO
var guide_alpha := 0.0
var guide_lotus := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	offset_left = -291
	offset_right = -17
	offset_top = 16
	offset_bottom = 248
	body_face.font_names = PackedStringArray(["KaiTi", "SimSun", "Microsoft YaHei"])
	plan.show_behind_parent = true
	add_child(plan)
	plan.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()

func update_position(point: Vector3, yaw: float, goal: Vector3, surface: String, target_name: String) -> void:
	player = Vector2(point.x,point.z)
	heading = yaw
	objective = Vector2(goal.x,goal.z)
	objective_rise = goal.y-point.y
	level = surface
	destination = target_name
	queue_redraw()

func update_guide(at: Vector3, alpha: float, blossom: bool) -> void:
	guide_point = Vector2(at.x,at.z)
	guide_alpha = alpha
	guide_lotus = blossom

func _draw() -> void:
	if level.is_empty():
		return
	var where := "知微 · " + level
	var where_width := body_face.get_string_size(where,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	var where_x := size.x-22-where_width
	draw_circle(Vector2(where_x-9,22),6,Color(JADE,.15),true,-1,true)
	draw_circle(Vector2(where_x-9,22),3.3,JADE,true,-1,true)
	draw_string(body_face,Vector2(where_x,26),where,HORIZONTAL_ALIGNMENT_LEFT,-1,13,JADE.lerp(CREAM,.48))
	draw_destination()
	if guide_alpha > .03:
		draw_guide()
	draw_player()

func draw_destination() -> void:
	var point := plan.pin(objective)
	var pulse := .5+.5*sin(float(Time.get_ticks_msec())*.005)
	draw_circle(point,10+2*pulse,Color(GOLD,.12),true,-1,true)
	draw_arc(point,8.0+3*pulse,0,TAU,36,Color(GOLD,.70-.35*pulse),1.15,true)
	diamond(point,6.0,SHADOW)
	diamond(point,4.4,GOLD)
	diamond(point,1.9,Color("#fff1cc"))
	diamond(Vector2(28,200),4.1,GOLD)
	draw_string(body_face,Vector2(40,204),"目标 · "+destination,HORIZONTAL_ALIGNMENT_LEFT,-1,13,CREAM)

	var caption := "同层"
	var direction := 0.0
	if absf(objective_rise) > HEIGHT_TOLERANCE:
		direction = -signf(objective_rise)
		caption = "向上" if direction < 0 else "向下"
		var arrow := point+Vector2(11,direction*3)
		chevron(arrow,direction)
	var caption_width := body_face.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	var left := size.x-24-caption_width
	if direction != 0:
		chevron(Vector2(left-9,200),direction)
	draw_string(body_face,Vector2(left,204),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12,GOLD)

func draw_guide() -> void:
	var at := plan.pin(guide_point)
	var color := Color("#ffeab4", guide_alpha*.85)
	var base := Color(GOLD,guide_alpha*.17)
	draw_circle(at,6,base,true,-1,true)
	if guide_lotus:
		draw_arc(at+Vector2(0,1.5),3.7,0,PI,16,color,1,true)
		diamond(at-Vector2(0,1),2.6,color)
	else:
		var flap := .5+.5*absf(cos(float(Time.get_ticks_msec())*.011))
		draw_circle(at+Vector2(flap*2.3,-1.8),1.9,color,true,-1,true)
		draw_circle(at+Vector2(-flap*2.3,-1.8),1.9,color,true,-1,true)

func draw_player() -> void:
	var at := plan.pin(player)
	var forward := Vector2(sin(heading),cos(heading))
	var edge := forward.orthogonal()
	draw_circle(at,9,Color(JADE,.12),true,-1,true)
	draw_colored_polygon(PackedVector2Array([
		at+forward*12,at+edge*5.5,at-forward*3.5,at-edge*5.5
	]),SHADOW)
	draw_colored_polygon(PackedVector2Array([
		at+forward*10,at+edge*3.6,at-forward*1.75,at-edge*3.6
	]),JADE)
	draw_circle(at,3.9,SHADOW,true,-1,true)
	draw_circle(at,2.65,Color("#e4fff2"),true,-1,true)

func diamond(at: Vector2, radius: float, tone: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at+Vector2.UP*radius,at+Vector2.RIGHT*radius,
		at+Vector2.DOWN*radius,at+Vector2.LEFT*radius]),tone)

func chevron(at: Vector2, direction: float) -> void:
	var stroke := PackedVector2Array([at+Vector2(-2.8,-1.5*direction),
		at+Vector2(0,2*direction),at+Vector2(2.8,-1.5*direction)])
	draw_polyline(stroke, SHADOW, 3, true)
	draw_polyline(stroke, GOLD, 1.35, true)
