extends Control

const COUNT:=480
var seeds:=PackedVector4Array()
var age:=0.0
var duration:=1.3
var effect:="page"

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()
	set_process(false)
	var rng:=RandomNumberGenerator.new()
	rng.seed=2817
	for i in COUNT:
		seeds.append(Vector4(rng.randf(),rng.randf(),rng.randf(),rng.randf()))

func burst(kind:String):
	effect=kind
	duration=1.15 if kind=="dark" else 1.48
	age=0
	show()
	set_process(true)
	queue_redraw()

func _process(dt):
	age+=dt
	if age>=duration:
		hide()
		set_process(false)
	else:
		queue_redraw()

func _draw():
	var t:=clampf(age/duration,0,1)
	for i in seeds.size():
		var s:=seeds[i]
		var u:=clampf((t-0.15*s.w)/0.85,0,1)
		var a:=smoothstep(0,0.14,u)*(1-smoothstep(0.50,1,u))
		if a<0.01:continue
		var x:=s.x+0.37*(u-0.44)
		var y:=0.73-0.48*x+(s.y-0.5)*0.72+0.075*sin(x*8+u*4)-0.16*u
		if effect=="dark":
			x=s.x+0.075*sin(u*3+s.w*TAU)
			y=s.y+0.32*u
		elif effect=="wake":
			var side:float=-1 if s.x<0.5 else 1
			x=0.5+side*(0.12+0.45*s.y+0.28*u)
			y=0.56+(s.z-0.5)*(0.35+u)-0.12*u
		var pos:=Vector2(x,y)*size
		var radius:=0.9+2.0*s.z
		if i%9==0:
			var axis:=Vector2.from_angle(s.w*TAU+u*3)*(3.6+4.5*s.z)
			var cross:=axis.orthogonal()*(0.22+0.22*absf(cos(u*4+s.y)))
			draw_colored_polygon(PackedVector2Array([pos-axis,pos+cross-axis*0.24,pos+axis,pos-cross]),Color(1,.69+.18*s.x,.72+.12*s.y,.8*a))
		else:
			draw_circle(pos,radius*2.4,Color(1,.69,.35,.12*a))
			draw_circle(pos,radius,Color(1,.83+.14*s.z,.59+.25*s.y,.87*a))
			if i%17==0:
				draw_line(pos-Vector2.RIGHT*radius*3,pos+Vector2.RIGHT*radius*3,Color(1,.91,.77,.7*a),1,true)
				draw_line(pos-Vector2.UP*radius*2,pos+Vector2.UP*radius*2,Color(1,.91,.77,.7*a),1,true)
