extends Node2D
const VIEWS = [preload("res://art/scene0.png"),preload("res://art/scene1.png"),preload("res://art/scene2.png")]
var chapter := 0
var remembered := false
var bridge := false
var clock := 0.0
var fade := 0.0

func _process(dt):
	clock += dt
	fade = move_toward(fade,float(remembered),dt)
	queue_redraw()

func _draw():
	draw_texture_rect(VIEWS[chapter],Rect2(0,-12,2240,610),false,Color.WHITE.lerp(Color("#ffdda8"),fade*0.55))
	draw_rect(Rect2(0,598,2240,12),Color("#20332d"))
	if chapter==1:
		draw_rect(Rect2(1010,480,220,19),Color("#315553"))
		for i in 11:
			var x := 1010+i*20
			if bridge or fade>0.01:
				draw_rect(Rect2(x,479,19,8),Color("#947e60") if bridge else Color(1,0.91,0.65,fade*0.8))
		draw_line(Vector2(900,480),Vector2(900,444),Color("#514737"),6,true)
		draw_arc(Vector2(900,444),26,0,TAU,50,Color("#5e5644"),5,true)
		for i in 8:
			draw_line(Vector2(900,444),Vector2(900,444)+Vector2.from_angle(i*PI/4+fade*0.35)*25,Color("#746a50"),3,true)
	if chapter==0:
		draw_set_transform(Vector2(580,458),-0.19,Vector2.ONE)
		draw_rect(Rect2(-10,-13,20,26),Color("#f4e4bd"))
		for i in 3: draw_line(Vector2(-6,-6+i*5),Vector2(6,-6+i*5),Color("#81745c"))
		draw_set_transform(Vector2.ZERO)
	for i in 45:
		var pos := Vector2(fposmod(i*127.4+clock*(12+i%9),2240),fposmod(i*71.1+clock*(10+i%7),510))
		draw_set_transform(pos,sin(clock+i),Vector2(1,0.44))
		draw_circle(Vector2.ZERO,2+i%3,Color("#f7d9d3b0") if chapter==0 else Color("#e1e9c899"))
	draw_set_transform(Vector2.ZERO)
