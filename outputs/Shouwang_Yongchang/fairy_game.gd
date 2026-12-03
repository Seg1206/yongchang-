extends Node3D
const ROOM=preload("res://models/courtyard.glb")
const FAIRY=preload("res://models/fairy.glb")
const SPOTS=[Vector2(-1.56,.80),Vector2(-.96,.19),Vector2(.77,.48)]
const NAMES=["藏书 · 雨痕","青瓷 · 渡笺","宫灯 · 潮声"]
const SAVE="user://fairy_book.cfg"
var stage:=0
var mode:="intro"
var intro_page:=0
var page_time:=0.0
var story:=ColorRect.new()
var picture:=TextureRect.new()
var story_layer:=CanvasLayer.new()
var story_hint:=Label.new()

var motes:=preload("res://memory_motes.gd").new()
var transition_particles:=preload("res://transition_particles.gd").new()
var lids:=ColorRect.new()
var lid_material:=ShaderMaterial.new()
var dissolve:=TextureRect.new()
var fade_time:=0.0

func build_story():
	story_layer.layer=8
	add_child(story_layer)
	story_layer.add_child(story)
	story.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	story.color=Color("#251b1b")
	story.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	story.add_child(dissolve)
	dissolve.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dissolve.expand_mode=picture.expand_mode
	dissolve.stretch_mode=picture.stretch_mode
	story.add_child(motes)
	motes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	story_layer.add_child(transition_particles)
	transition_particles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	story_layer.add_child(lids)
	lids.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lid_material.shader=preload("res://eye_open.gdshader")
	lids.material=lid_material
	story.add_child(story_hint)
	story_hint.position=Vector2(16,12)
	story_hint.add_theme_font_override("font",font)
	story_hint.add_theme_constant_override("outline_size",5)
	story_hint.add_theme_color_override("font_outline_color",Color("#352525"))

func update_story():
	lids.visible=mode=="wake"
	lid_material.set_shader_parameter("opening",0.0)
	hud.visible=mode!="wake"
	motes.visible=mode=="intro"
	dissolve.visible=mode=="intro" and intro_page>0
	story.visible=mode in ["intro","memory","end"]
	if not story.visible:return
	var page:=intro_page+4 if mode=="intro" else (3 if mode=="end" else stage)
	var path:="res://art/story/%d.%s"%[page,"jpg" if page==8 else "png"]
	dissolve.texture=picture.texture
	dissolve.scale=picture.scale
	dissolve.pivot_offset=picture.pivot_offset
	dissolve.modulate.a=1.0
	picture.scale=Vector2.ONE
	story.modulate=Color.WHITE
	story_hint.visible=true
	if picture.texture==null or picture.texture.resource_path!=path:
		transition_particles.burst("page")
	picture.texture=load(path)
	page_time=0
	story_hint.text=("往昔　%d / 5　·　点击翻页　 Esc 跳过"%[intro_page+1]) if mode=="intro" else "点击或按 Enter 翻页"
	if mode=="intro":story_hint.text+="　 M 卷中旧忆"
	if mode=="intro" and FileAccess.file_exists(SAVE):story_hint.text+="　 C 续读"

func advance_intro():
	if intro_page<4:
		intro_page+=1
		update_story()
	else:
		mode="fade_out"
		transition_particles.burst("dark")
		fade_time=0
		story_hint.visible=false
var avatar:=Node3D.new()
var model:Node3D
var camera:=Camera3D.new()
var anim:AnimationPlayer
var marker:=Node3D.new()
var hud:=CanvasLayer.new()
var card:=ColorRect.new()
var title:=Label.new()
var copy:=Label.new()
var hint:=Label.new()
var dust=preload("res://memory_dust.gd").new()
var diagram=preload("res://water_line.gd").new()
var font:=SystemFont.new()
var time:=0.0
var wake:=0.0
var dy:=0.0
var height:=0.0
var p:=Vector2(-.44,.62)
var puzzle:=0
var picked:Array=[]
var notice:=""
var overview:=false
var server:=TCPServer.new()
var clients:Array=[]
var token:=""
var port:=0
func _ready():
	var room=ROOM.instantiate()
	add_child(room)
	for node in room.find_children("*","MeshInstance3D",true,false):
		for i in node.mesh.get_surface_count():
			var material=node.mesh.surface_get_material(i)
			if material and material.resource_name=="page2":
				var printed=StandardMaterial3D.new()
				printed.albedo_texture=preload("res://art/folio_print.jpg")
				printed.cull_mode=BaseMaterial3D.CULL_DISABLED
				node.set_surface_override_material(i,printed)
	add_child(avatar)
	model=FAIRY.instantiate()
	avatar.add_child(model)
	model.scale=Vector3.ONE*.045
	for node in model.find_children("*","AnimationPlayer",true,false):
		anim=node
		break
	add_child(camera)
	camera.near=.003
	camera.far=80
	camera.fov=43
	camera.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b6c9cc")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#fff0db")
	env.ambient_light_energy=.85
	camera.environment=env
	var sun:=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-53,-32,0)
	sun.light_color=Color("#ffe6be")
	sun.light_energy=1.12
	sun.shadow_enabled=true
	var fill:=OmniLight3D.new()
	add_child(fill)
	fill.position=Vector3(-.5,2.35,1.18)
	fill.omni_range=4
	fill.light_energy=.68
	fill.light_color=Color("#fff0de")
	sun.directional_shadow_max_distance=12
	add_child(marker)
	var bead:=MeshInstance3D.new()
	var gem:=SphereMesh.new()
	gem.radius=.009
	gem.height=.032
	bead.mesh=gem
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("#ffdb87")
	bead.material_override=mat
	marker.add_child(bead)
	add_child(hud)
	hud.add_child(card)
	card.color=Color("#172b29ee")
	font.font_names=PackedStringArray(["Microsoft YaHei","SimSun"])
	for l in [title,copy,hint]:
		hud.add_child(l)
		l.add_theme_font_override("font",font)
		l.add_theme_color_override("font_color",Color("#f5ebd9"))
		l.size.x=990
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size",24)
	copy.add_theme_font_size_override("font_size",20)
	hint.add_theme_font_size_override("font_size",16)
	hint.add_theme_color_override("font_color",Color("#dcc896"))
	hud.add_child(diagram)
	diagram.position=Vector2(712,156)
	diagram.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(dust)
	dust.position=Vector2(792,75)
	build_story()
	reset_pose()
	refresh()
func reset_pose():
	avatar.position=Vector3(p.x,floor_at(p),p.y)
	model.position.y=.017
	model.rotation=Vector3(0,.48,PI/2)
	play("Walk")
	if anim:anim.pause()
	camera.position=avatar.position+Vector3(.057,.078,.154)
	camera.look_at(avatar.position+Vector3.UP*.022)
func play(n:String):
	if anim and anim.has_animation(n) and anim.current_animation!=n:
		if n in ["Walk","Run","HoverFlight"]:anim.get_animation(n).loop_mode=Animation.LOOP_LINEAR
		anim.play(n,.07)
func floor_at(v:Vector2)->float:
	var h:=1.29
	if v.x>=-.88 and v.x<=.02 and v.y>=.33 and v.y<=.90:h=1.335+.033*abs(sin((v.x+.88)/.9*TAU))
	for x in [-.89,.05]:
		if abs(v.x-x)<.061 and abs(v.y-.61)<.32:h=maxf(h,1.35+sqrt(maxf(0,.0036-pow(v.x-x,2))))
	if abs(v.x+1.53)<.26 and abs(v.y-.57)<.18:h=1.55
	if abs(v.x-.48)<.27:h=maxf(h,1.323)
	return h
func blocked(v:Vector2)->bool:
	return (v.distance_to(Vector2(-.903,-.05))<.175 or v.distance_to(Vector2(.78,.19))<.253 or v.distance_to(Vector2(.31,.73))<.072 or v.distance_to(Vector2(.61,.73))<.072)
func _process(dt):
	if mode=="intro":
		page_time+=dt
		picture.pivot_offset=picture.size*0.5
		picture.scale=Vector2.ONE*(1.0+0.032*smoothstep(0,4.5,page_time))
		dissolve.modulate.a=1.0-smoothstep(0,0.65,page_time)
		if page_time>=4.5:advance_intro()
	elif mode=="fade_out":
		fade_time+=dt
		var light:=1.0-smoothstep(0,1.25,fade_time)
		story.modulate=Color(light,light,light,1)
		if fade_time>=1.5:
			mode="wake"
			wake=0
			reset_pose()
			refresh()
	time+=dt
	poll_camera()
	if mode=="wake":
		if wake<1.16 and wake+dt>=1.16:transition_particles.burst("wake")
		wake+=dt
		var aperture:=0.25*smoothstep(0.25,0.87,wake)-0.21*smoothstep(0.87,1.15,wake)+0.96*smoothstep(1.16,2.55,wake)
		lid_material.set_shader_parameter("opening",aperture)
		model.position.y=.017*(1-smoothstep(1.25,2.85,wake))
		model.rotation.z=lerpf(PI/2,0,smoothstep(1.25,2.85,wake))
		if wake>=2.55:hud.visible=true
		if wake>=3.45:
			mode="walk"
			refresh()
	if mode=="walk":
		var axis:=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))+Input.get_axis("ui_left","ui_right"),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))+Input.get_axis("ui_up","ui_down")).limit_length()
		var sprint:=Input.is_key_pressed(KEY_SHIFT)
		var speed:=.34 if sprint else .22
		if Input.is_key_pressed(KEY_F):
			height=minf(.34,height+dt*.18)
			dy=0
		else:
			dy-=dt*.88
			height=maxf(0,height+dy*dt)
			if height==0:dy=0
		for delta in [Vector2(axis.x,0),Vector2(0,axis.y)]:
			var next:Vector2=(p+delta*speed*dt).clamp(Vector2(-1.98,-.20),Vector2(1.28,1.21))
			var rise:=floor_at(next)-floor_at(p)
			if not blocked(next) and rise<height+.054:
				p=next
				height=maxf(0,height-rise)
		if axis.length()>.02:
			model.rotation.y=lerp_angle(model.rotation.y,atan2(axis.x,axis.y),minf(1,dt*12))
		if height>.012:play("HoverFlight")
		elif axis.length()>.02:play("Run" if sprint else "Walk")
		elif anim:anim.pause()
		avatar.position=Vector3(p.x,floor_at(p)+height,p.y)
		refresh_walk()
	var wide:=overview and mode=="walk"
	var target:=avatar.position+Vector3.UP*.028
	var aim:=target if not wide else Vector3(-.35,1.35,.51)
	var offset:=Vector3(.013,.115,.235) if not wide else Vector3(.20,2.35,3.85)
	if mode=="title":
		aim=avatar.position+Vector3(-.015,-.018,0)
		offset=Vector3(.048,.092,.138)
	camera.position=camera.position.lerp(aim+offset,1-exp(-dt*6))
	camera.look_at(aim)
	var goal:Vector2=SPOTS[mini(stage,2)]
	marker.position=Vector3(goal.x,floor_at(goal)+.063+.008*sin(time*3),goal.y)
	marker.visible=mode=="walk"
func refresh_walk():
	var g:Vector2=SPOTS[mini(stage,2)]
	var d:=g-p
	var dir:="←" if d.x<0 else "→"
	if abs(d.y)>.07:dir+="远" if d.y<0 else "近"
	title.text="卷中精灵　·　"+str(NAMES[mini(stage,2)])+"　"+dir
	hint.text="E　触碰物证" if d.length()<.14 else "WASD 移动　Shift 跑　空格 跳　按住 F 飞升　Tab 俯瞰　·　循金色光点探索"
func refresh():
	update_story()
	card.position=Vector2(0,510 if mode=="walk" else 360)
	card.size=Vector2(1080,248)
	title.position=card.position+Vector2(35,14)
	copy.position=card.position+Vector2(35,59)
	hint.position=Vector2(35,566)
	copy.visible=mode!="walk"
	diagram.visible=mode=="puzzle" and stage==0
	diagram.slots=picked
	dust.visible=mode in ["memory","end"]
	if dust.visible:dust.elapsed=0
	match mode:
		"title":
			title.text="守望 · 永昌　｜　书页初醒"
			copy.text="我写过沈知微的每一步，却没写过她如何醒来。纸上的一横墨迹，此刻竟比我的手掌还宽。"
			hint.text="Enter　从书里醒来　　 M　卷中旧忆"+("　　 C　续读" if FileAccess.file_exists(SAVE) else "")
		"wake":
			title.text="序　·　纸间"
			copy.text="我撑着书页坐了起来。桌边那盏灯，高得像一座楼。"
			hint.text="系统　靠近物件后按 E，寻找原稿之外的记忆。"
		"walk":refresh_walk()
		"puzzle":
			if stage==0:
				title.text="棉线引雨　｜　替第七回留一页干纸"
				copy.text="窗钉高四格，沟沿高一格。让中间的两个线结自高而低，每段恰好降一格。\n窗钉 4　　 第一结 %d　　 第二结 %d　　 水沟 1"%[picked[0],picked[1]]
				hint.text="1　调整第一结　　 2　调整第二结　　 Enter　滴水试线　　 "+notice
			elif stage==1:
				title.text="龙湾渡笺　｜　循潮痕补全航记"
				copy.text="原稿只写了上船。按线索复原之前的次序：箱盖内侧有拆钉痕，板两端留绳痕，湿鞋印盖在绳痕上。\n1　踏板登舟　　 2　解下箱盖　　 3　系板过水"
				hint.text="依序按数字　已选 "+str(picked)+"　　Backspace 撤回　 "+notice
			else:
				title.text="宫灯留影　｜　未寄出的三个字"
				copy.text="系统：掌心朝前，伸出拇指、食指和小指，收起中指、无名指，做出“我爱你”的手势，让光点找到顾清辞。"
				hint.text="C　打开本机摄像头交互　　 K　用键盘凝聚光点　　 "+notice
		"keyboard":
			title.text="三指成信"
			copy.text="让三束光分别对应拇指、食指和小指。"
			hint.text="同时按住 A、S、F 完成手势"
		"memory":
			title.text=["页边记忆　·　一根湿线","页边记忆　·　朝下的名字","页边记忆　·　归潮"][stage]
			copy.text=["昨夜，顾清辞看见夹在第七回的桃叶，把已经抱起的书放了回去。他绕到桌后，把漏雨沿棉线引进盏里。\n我写她清早翻到了昨天那页。原来这一个顺手，有人试了半宿。","渡口涨潮。他拆下自己的书箱盖，把刻着清辞二字的那面翻向水，再将板系牢。知微踏过去时，鞋尖只沾了一瓣花。","顾清辞：知微，那天你问我，龙湾的水一直往哪儿去。我只答了一个海字。其实我还想说，等你愿意动身的那天，我想和你一起去。"][stage]
			hint.text="Enter　收入作者手记"
		"end":
			title.text="卷末　·　原稿之外"
			copy.text="我把那三个字留在灯下。这一次，从书里回答他的人，是我。"
			hint.text="Enter　合卷"
func save_page():
	var cfg:=ConfigFile.new()
	cfg.set_value("page","stage",stage)
	cfg.save(SAVE)
func reveal():
	stop_camera()
	mode="memory"
	refresh()
func _input(event):
	var click:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
	if click and mode not in ["intro","memory","end","title"]:return
	if not click and (not event is InputEventKey or not event.pressed or event.echo):return
	var k=KEY_ENTER if click else event.keycode
	if k==KEY_M and mode in ["intro","title"]:
		get_tree().change_scene_to_file("res://scenes/memory_stories/MemoryStories.tscn")
		return
	if mode=="intro":
		if k==KEY_C and FileAccess.file_exists(SAVE):
			mode="title"
		elif k==KEY_ESCAPE:
			intro_page=4
			advance_intro()
			return
		else:
			if k in [KEY_SPACE,KEY_ENTER]:advance_intro()
			return
	match mode:
		"title":
			if k==KEY_ENTER or k==KEY_C:
				stage=0
				if k==KEY_C:
					var cfg:=ConfigFile.new()
					if cfg.load(SAVE)==OK:stage=clampi(cfg.get_value("page","stage",0),0,3)
				p=Vector2(-.44,.62)
				height=0
				dy=0
				wake=0
				reset_pose()
				intro_page=0
				mode=("end" if stage==3 else "wake") if k==KEY_C else "intro"
				refresh()
		"walk":
			if k==KEY_TAB:overview=not overview
			if k==KEY_SPACE and height<.01:dy=.37
			if k==KEY_E and p.distance_to(SPOTS[stage])<.14:
				mode="puzzle"
				diagram.trial=-1.0
				picked=[1,1] if stage==0 else []
				notice=""
				refresh()
		"puzzle":
			if k==KEY_ESCAPE:
				stop_camera()
				mode="walk"
			elif stage==0:
				if k in [KEY_1,KEY_2]:picked[k-KEY_1]=1+picked[k-KEY_1]%4
				if k==KEY_ENTER:
					diagram.trial=0.0
					if picked==[3,2]:
						mode="water"
						title.text="水沿棉线绕开了书匣"
						hint.text="一滴雨落进窗下的瓷盏……"
						await get_tree().create_timer(1.85).timeout
						reveal()
					else:notice="水停在线结上，再试一次。"
			elif stage==1:
				if k==KEY_BACKSPACE and not picked.is_empty():picked.pop_back()
				if k in [KEY_1,KEY_2,KEY_3]:
					picked.append(k-KEY_1+1)
					if picked.size()==3:
						if picked==[2,3,1]:reveal()
						else:
							picked.clear()
							notice="鞋印比绳痕晚，请重排。"
			else:
				if k==KEY_C:start_camera()
				if k==KEY_K:
					stop_camera()
					mode="keyboard"
			refresh()
		"keyboard":
			if Input.is_key_pressed(KEY_A) and Input.is_key_pressed(KEY_S) and Input.is_key_pressed(KEY_F):reveal()
			if k==KEY_ESCAPE:
				mode="puzzle"
				refresh()
		"memory":
			if k==KEY_ENTER:
				stage+=1
				save_page()
				mode="end" if stage==3 else "walk"
				refresh()
		"end":
			if k==KEY_ENTER:
				mode="title"
				refresh()
func start_camera():
	if not server.is_listening():
		port=0
		for n in range(24831,24845):
			if server.listen(n,"127.0.0.1")==OK:
				port=n
				break
		if port==0:
			notice="端口不可用，可按 K。"
			return
		token=Crypto.new().generate_random_bytes(16).hex_encode()
	OS.shell_open("http://127.0.0.1:%d/%s"%[port,token])
	notice="在浏览器完成手势后回到游戏。"
func stop_camera():
	server.stop()
	for item in clients:item.peer.disconnect_from_host()
	clients.clear()
func poll_camera():
	if not server.is_listening():return
	while server.is_connection_available():clients.append({"peer":server.take_connection(),"buf":"","age":Time.get_ticks_msec()})
	var success:=false
	for item in clients.duplicate():
		var peer:StreamPeerTCP=item.peer
		peer.poll()
		if Time.get_ticks_msec()-item.age>5000 or peer.get_status()!=StreamPeerTCP.STATUS_CONNECTED:
			clients.erase(item)
			continue
		if peer.get_available_bytes()>0:item.buf+=peer.get_utf8_string(peer.get_available_bytes())
		if not "\r\n\r\n" in item.buf:continue
		var path:String=item.buf.get_slice(" ",1)
		var request:String=item.buf.get_slice(" ",0)
		var body:=""
		var code:="404 Not Found"
		if path=="/"+token and request=="GET":
			code="200 OK"
			body=FileAccess.get_file_as_string("res://gesture.html")
		if path=="/"+token+"/done" and request=="POST":
			code="200 OK"
			body="OK"
			success=true
		var response:="HTTP/1.1 %s\r\nContent-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s"%[code,body.to_utf8_buffer().size(),body]
		peer.put_data(response.to_utf8_buffer())
		peer.disconnect_from_host()
		clients.erase(item)
	if success and stage==2 and mode=="puzzle":reveal()
