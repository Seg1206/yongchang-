extends Control

var elapsed:=0.0

func _process(delta):
	if is_visible_in_tree():
		elapsed+=delta
		queue_redraw()

func _draw():
	for i in 23:
		var speed:=0.017+0.013*fmod(i*0.618,1.0)
		var y:=1.0-fposmod(i*0.38197+elapsed*speed,1.0)
		var x:=fposmod(i*0.61803+0.016*sin(elapsed*0.36+i),1.0)
		var center:=Vector2(x,y)*size
		var glow:=0.12+0.15*(1.0+sin(elapsed*1.2+i))
		draw_circle(center,3.4,Color(1.0,0.79,0.59,glow*0.19),true,-1,true)
		draw_circle(center,1.15,Color(1.0,0.91,0.75,glow),true,-1,true)
