extends Control

const BOUNDS := preload("res://study_boundary.gd")
const ROOM_MIN := Vector2(BOUNDS.MINIMUM.x, BOUNDS.MINIMUM.z)
const ROOM_SPAN := Vector2(BOUNDS.MAXIMUM.x, BOUNDS.MAXIMUM.z) - ROOM_MIN
const MAP_SIZE := Vector2(207,122)
const MAP_ORIGIN := Vector2(12,29)
const WOOD := Color("#7c533c")
const GOLD := Color("#dcc190")
var position_on_floor := Vector2.ZERO
var objective := Vector2.ZERO
var heading := 0.0
var level := ""

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	offset_left=-249
	offset_right=-17
	offset_top=16
	offset_bottom=194

func update_position(point:Vector3, yaw:float, goal:Vector2, surface:String) -> void:
	position_on_floor=Vector2(point.x,point.z)
	heading=yaw
	objective=goal
	level=surface
	queue_redraw()

func pin(at:Vector2)->Vector2:
	return MAP_ORIGIN+((at-ROOM_MIN)/ROOM_SPAN).clamp(Vector2.ZERO,Vector2.ONE)*MAP_SIZE

func furniture(at:Vector2, span:Vector2, name:String, color:Color)->void:
	var top:=pin(at)
	var rect:=Rect2(top,pin(at+span)-top)
	draw_rect(rect,color)
	draw_rect(rect,Color("#b88c5a"),false,1)
	if not name.is_empty():
		draw_string(ThemeDB.fallback_font,rect.get_center()+Vector2(-11,3),name,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#f8ddb7"))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#281b18e8"))
	draw_rect(Rect2(Vector2.ONE,size-Vector2(2,2)),Color("#aa794a"),false,1)
	draw_rect(Rect2(Vector2(5,5),size-Vector2(10,10)),Color("#694536"),false,1)
	var f:=ThemeDB.fallback_font
	draw_string(f,Vector2(12,21),"书房",HORIZONTAL_ALIGNMENT_LEFT,-1,13,GOLD)
	draw_string(f,Vector2(76,21),level,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#f5dfbd"))
	draw_rect(Rect2(MAP_ORIGIN,MAP_SIZE),Color("#3b2b24"))
	draw_rect(Rect2(MAP_ORIGIN,MAP_SIZE),Color("#815838"),false,1)
	draw_line(pin(Vector2(.6,-3.72)),pin(Vector2(4.95,-3.72)),GOLD,2)
	furniture(Vector2(-6.4,-3.6),Vector2(5.64,.83),"书架",WOOD)
	furniture(Vector2(5,-3.6),Vector2(2,.83),"",WOOD)
	furniture(Vector2(-5.62,-1.36),Vector2(3.04,.72),"博古架",WOOD.darkened(.12))
	furniture(Vector2(1.9,-2.25),Vector2(3,1.20),"罗汉榻",Color("#41675f"))
	furniture(Vector2(-2.02,-.25),Vector2(3.35,1.5),"书桌",WOOD.lightened(.12))
	furniture(Vector2(-4.1,2.95),Vector2(2.5,.88),"",WOOD.darkened(.16))
	furniture(Vector2(.29,1.65),Vector2(.73,.62),"",WOOD.darkened(.22))
	var goal:=pin(objective)
	draw_colored_polygon(PackedVector2Array([goal+Vector2(0,-5),goal+Vector2(4,0),
		goal+Vector2(0,5),goal+Vector2(-4,0)]),Color("#ffd17a"))
	var player:=pin(position_on_floor)
	var forward:=Vector2(sin(heading),cos(heading))
	draw_circle(player,8,Color("#90e7d44b"),true,-1,true)
	draw_circle(player,4,Color("#c0f8e6"),true,-1,true)
	draw_line(player,player+forward*9,Color("#e9fff7"),2,true)
	draw_string(f,Vector2(12,168),"青点  知微     金菱  目标",HORIZONTAL_ALIGNMENT_LEFT,-1,11,GOLD)
