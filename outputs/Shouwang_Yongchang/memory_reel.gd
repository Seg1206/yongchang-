extends Control
var pictures:Array[Texture2D]=[]
var clock:=0.0
func _ready():
	for i in range(4,9):
		pictures.append(load("res://art/story/%d.%s"%[i,"jpg" if i==8 else "png"]))
	var glass:=ShaderMaterial.new()
	var sh:=Shader.new()
	sh.code="shader_type canvas_item; varying vec4 tint; void vertex(){tint=COLOR;} void fragment(){vec2 d=TEXTURE_PIXEL_SIZE*2.4*(1.-tint.a);vec4 c=texture(TEXTURE,UV)*.4;c+=.15*(texture(TEXTURE,UV+d)+texture(TEXTURE,UV-d)+texture(TEXTURE,UV+vec2(d.x,-d.y))+texture(TEXTURE,UV+vec2(-d.x,d.y)));COLOR=c*tint;}"
	glass.shader=sh
	material=glass
	mouse_filter=MOUSE_FILTER_IGNORE
func _draw():
	var layout:=preload("res://art/chapter_memories.jpg")
	draw_texture_rect(layout,Rect2(Vector2.ZERO,size),false)
	var strip:=Rect2(size*Vector2(.438,.031),size*Vector2(.457,.879))
	var stride:=size.y*.447
	var center_y:=size.y*.415
	var beat:=minf(clock/3.5,4.)
	var phase:=floorf(beat)+smoothstep(.12,.93,fmod(beat,1.0))
	for i in pictures.size():
		var offset:=float(i)-phase
		var box:=Rect2(Vector2(strip.position.x,center_y+offset*stride-stride*.5),Vector2(strip.size.x,stride))
		var visible_part:=box.intersection(strip)
		if not visible_part.has_area():continue
		var dims:=pictures[i].get_size()
		var src:=Rect2((visible_part.position-box.position)/box.size*dims,visible_part.size/box.size*dims)
		var light:=.53+.47*exp(-offset*offset*2.)
		draw_texture_rect_region(pictures[i],visible_part,src,Color(light,light,light))
	var frame:=Rect2(size*Vector2(.429,.21),size*Vector2(.472,.407))
	draw_rect(frame,Color("#e8ad6b"),false,2,true)
	var track_x:=size.x*.943
	var y:=lerpf(size.y*.207,size.y*.701,clampf(phase/4,0,1))
	draw_line(Vector2(track_x,size.y*.203),Vector2(track_x,size.y*.711),Color("#795733"),7,true)
	draw_circle(Vector2(track_x,y),5,Color("#ffe1a1"))
	draw_rect(Rect2(Vector2.ZERO,size),Color(.035,.065,.096,1.-smoothstep(0,.7,clock)))
