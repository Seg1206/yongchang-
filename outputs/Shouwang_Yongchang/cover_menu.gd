extends Control
signal chosen(action:String)
var mist:=ShaderMaterial.new()
var menu:=VBoxContainer.new()
var settings:=VBoxContainer.new()
var busy:=false
var cursor_ring:=Control.new()
var labels:Array[Label]=[]
var values:=[50,50,1,1]
var pending:="开始游戏"
var ring:=0.0
var config:=ConfigFile.new()
func place(n:Control,x:float,y:float,w:float,h:float):
	add_child(n)
	n.anchor_left=x
	n.anchor_top=y
	n.anchor_right=x+w
	n.anchor_bottom=y+h
func label(parent:Control,s:String,px:int)->Label:
	var l:=Label.new()
	parent.add_child(l)
	l.text=s
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",px)
	return l
func btn(parent:Control,s:String,fn:Callable)->Button:
	var b:=Button.new()
	parent.add_child(b)
	b.flat=true
	b.text=s
	b.pressed.connect(fn)
	return b
func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg:=TextureRect.new()
	place(bg,0,0,1,1)
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.texture=preload("res://art/story/5.png")
	mist.shader=preload("res://menu_mist.gdshader")
	bg.material=mist
	place(menu,.345,.14,.31,.72)
	menu.alignment=BoxContainer.ALIGNMENT_CENTER
	var heading:=label(menu,"Y O N G C H A N G",31)
	var thin:=SystemFont.new()
	thin.font_names=PackedStringArray(["Segoe UI Light","Arial"])
	heading.add_theme_font_override("font",thin)
	menu.add_child(HSeparator.new())
	var sub:=label(menu,"守望永昌   /   OLD DREAMS",11)
	sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for action in ["开始游戏","继续故事","设置","离开"]:
		var b:=btn(menu,"　".join(action.split()),select.bind(action))
		var serif:=SystemFont.new()
		serif.font_names=PackedStringArray(["SimSun"])
		b.add_theme_font_override("font",serif)
		b.disabled=action=="继续故事" and not FileAccess.file_exists("user://fairy_book.cfg")
	label(menu,"↑ ↓  选择     Enter  确认",11)
	for item in menu.get_children():
		item.modulate.a=0
		create_tween().tween_property(item,"modulate:a",1.,.8).set_delay(.5+minf(1.25,item.get_index()*.25))
	place(settings,.345,.19,.31,.66)
	settings.alignment=BoxContainer.ALIGNMENT_CENTER
	btn(settings,"‹  BACK   返回主菜单",func():swap(settings,menu))
	config.load("user://opening_settings.cfg")
	for i in 4:
		var row:=HBoxContainer.new()
		settings.add_child(row)
		values[i]=int(config.get_value("display",str(i),values[i]))
		label(row,["SFX","Volume","FPS","Screen"][i],14).custom_minimum_size.x=55
		btn(row,"‹",adjust.bind(i,-1))
		var slider:=HSlider.new()
		row.add_child(slider)
		slider.name="Track"
		slider.size_flags_horizontal=SIZE_EXPAND_FILL
		slider.max_value=[100,100,2,1][i]
		slider.step=5 if i<2 else 1
		slider.value=values[i]
		labels.append(label(row,"",13))
		labels[i].custom_minimum_size.x=52
		slider.value_changed.connect(func(v):values[i]=int(v);apply_value(i))
		btn(row,"›",adjust.bind(i,1))
		apply_value(i)
	label(settings,"灯下，往事将醒。",13)
	btn(settings,"Confirm  ›",func():begin("开始游戏"))
	settings.hide()
	add_child(cursor_ring)
	cursor_ring.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cursor_ring.draw.connect(func():cursor_ring.draw_arc(Vector2.ZERO,8,0,TAU,32,Color(1,.94,.84,.72),1,true))
	menu.get_child(3).grab_focus()
func apply_value(i:int):
	var v:int=values[i]
	labels[i].text=str(v) if i<2 else (["30 FPS","60 FPS","120 FPS"][v] if i==2 else ["Window","Full"][v])
	if i==0:
		if AudioServer.get_bus_index("SFX")<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,"SFX")
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"),linear_to_db(maxf(.0001,v/100.)))
	if i==1:AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,v/100.)))
	if i==2:Engine.max_fps=[30,60,120][v]
	if i==3 and DisplayServer.get_name()!="headless":DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED)
	config.set_value("display",str(i),v)
func adjust(i:int,d:int):
	var slider:HSlider=labels[i].get_parent().get_node("Track")
	slider.value+=d*slider.step
func swap(old:Control,next:Control):
	if busy:return
	busy=true
	await create_tween().tween_property(old,"modulate:a",0.,.65).finished
	old.hide()
	next.modulate.a=0
	next.show()
	mist.set_shader_parameter("prefs",1. if next==settings else 0.)
	await create_tween().tween_property(next,"modulate:a",1.,.65).finished
	busy=false
func select(action:String):
	if busy:return
	if action=="设置":swap(menu,settings)
	elif action=="离开":chosen.emit(action)
	else:begin(action)
func begin(action:String):
	if busy:return
	busy=true
	config.save("user://opening_settings.cfg")
	var old:=settings if settings.visible else menu
	create_tween().tween_property(old,"modulate:a",0.,.6)
	var overlay:=Control.new()
	place(overlay,0,0,1,1)
	overlay.draw.connect(func():
		var center:=size*.5
		var fade:=sin(PI*ring)
		var f:=ThemeDB.fallback_font
		for j in 26:
			var angle:=j*TAU/26+ring*1.8
			overlay.draw_set_transform(center+Vector2.from_angle(angle)*size.y*(.14+.16*ring),angle+PI/2,Vector2.ONE)
			overlay.draw_string(f,Vector2.ZERO,"YONGCHANG·MEMORY·"[j%16],HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color(1,.93,.78,fade))
		overlay.draw_set_transform(center,0,Vector2.ONE)
		overlay.draw_string(f,Vector2(-95,4),"往　　　　 昔",HORIZONTAL_ALIGNMENT_CENTER,190,29,Color(1,.94,.81,fade))
		overlay.draw_string(f,Vector2(-100,36),"A MEMORY RETURNS",HORIZONTAL_ALIGNMENT_CENTER,200,11,Color(1,.94,.81,fade)))
	await create_tween().tween_method(func(v):ring=v;mist.set_shader_parameter("gate",v);overlay.queue_redraw(),0.,1.,3.).finished
	chosen.emit(action)
	overlay.queue_free()
	settings.hide()
	menu.show()
	menu.modulate.a=1
	mist.set_shader_parameter("gate",0.)
	busy=false

func _process(_dt):
	cursor_ring.visible=settings.visible or busy
	cursor_ring.position=get_local_mouse_position()