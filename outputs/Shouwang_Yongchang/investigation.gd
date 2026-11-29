extends Node3D
const STAGE = preload("res://stage.gd")
const SAVE = "user://author_mystery.cfg"
var stage = STAGE.new()
var cases:Array
var chapter := 0
var found := 0
var mode := "title"
var prior := "walk"
var here := Vector3(-7,0,1)
var cursor := 0
var detail := ""
var font := SystemFont.new()
var hud := CanvasLayer.new()
var card := ColorRect.new()
var heading := Label.new()
var body := Label.new()
var keys := Label.new()
var banner := Label.new()
var marks:Array[Label3D] = []

func _ready():
	cases = JSON.parse_string(FileAccess.get_file_as_string("res://data/investigations.json"))
	add_child(stage)
	font.font_names = PackedStringArray(["SimSun","Microsoft YaHei"])
	for i in 3:
		var tag := Label3D.new()
		stage.add_child(tag)
		tag.font = font
		tag.font_size = 26
		tag.pixel_size = 0.007
		tag.outline_size = 10
		tag.outline_modulate = Color("#172d26")
		tag.no_depth_test = true
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = STAGE.SPOTS[i]+Vector3.UP*1.45
		marks.append(tag)
	add_child(hud)
	hud.add_child(card)
	card.color = Color("#162c2af1")
	for label in [heading,body,keys,banner]:
		hud.add_child(label)
		label.add_theme_font_override("font",font)
		label.add_theme_color_override("font_color",Color("#f3eddc"))
		label.size.x = 984
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size",21)
	heading.add_theme_font_size_override("font_size",26)
	keys.add_theme_font_size_override("font_size",16)
	keys.add_theme_color_override("font_color",Color("#d3c39f"))
	banner.position = Vector2(30,18)
	banner.add_theme_constant_override("outline_size",5)
	banner.add_theme_color_override("font_outline_color",Color("#23352e"))
	stage.set_chapter(0)
	refresh()

func nearest()->int:
	for i in 3:
		if here.distance_to(STAGE.SPOTS[i]) < 1.48: return i
	return -1

func _process(dt):
	var axis := Vector2.ZERO
	if mode=="walk":
		axis = Vector2(Input.get_axis("ui_left","ui_right")+int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),Input.get_axis("ui_up","ui_down")+int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).limit_length()
		here += Vector3(axis.x,0,axis.y)*dt*3.6
		here.x = clampf(here.x,-8,8)
		here.z = clampf(here.z,-2.25,2.25)
		var near := nearest()
		keys.text = ("E　查验「"+str(cases[chapter].objects[near])+"」      " if near>=0 else "")+"WASD / 方向键　移动（上下走入前后景）      J　手记"+("      R　推理" if found==7 else "")
	stage.pose(here,axis,dt,mode=="reveal")

func refresh():
	var c:Dictionary = cases[chapter]
	var compact := mode=="walk"
	var y := 511 if compact else (285 if mode=="journal" else 347)
	card.position = Vector2(0,y)
	card.size = Vector2(1080,608-y)
	heading.position = Vector2(38,y+13)
	body.position = Vector2(39,y+53)
	keys.position = Vector2(39,568)
	body.visible = not compact
	banner.text = "守望 · 永昌     /     "+str(c.title)
	for i in 3:
		marks[i].visible = compact
		marks[i].text = ("✓ " if found & (1<<i) else "◇ ")+str(c.objects[i])
	match mode:
		"title":
			heading.text = "守望 · 永昌　｜　原稿之外"
			body.text = "合上终稿时，我的手指沾了墨。再睁眼，那点墨落在沈知微的袖口。\n\n我写过她的一生。可窗外的雨停了，有人在我没写过的地方走动。"
			keys.text = "Enter　从第一页醒来"+("       C　续读" if FileAccess.file_exists(SAVE) else "")
		"walk":
			heading.text = c.question
		"clue":
			heading.text = c.objects[cursor]
			body.text = c.clues[cursor]
			keys.text = "E / Enter　记入手记并返回"
		"journal":
			heading.text = "作者手记　·　"+str(c.title)
			body.text = "原稿　"+str(c.original)+"\n"
			for i in 3:
				body.text += "\n"+(str(c.objects[i])+"　"+str(c.clues[i]) if found & (1<<i) else "□　尚未查验")+"\n" if i==0 else (str(c.objects[i])+"　"+str(c.clues[i]) if found & (1<<i) else "□　尚未查验")+"\n"
			keys.text = "J / Esc　合上手记"
		"deduce":
			heading.text = c.question
			body.text = detail+"\n" if detail!="" else ""
			for i in 3: body.text += str(i+1)+"　"+str(c.options[i])+"\n"
			keys.text = "按 1、2、3 拼合证词      J　核对手记      Esc　再看看"
		"reveal":
			heading.text = "未写下的一幕　·　顾清辞"
			body.text = str(c.reveal)+"\n\n"+str(c.note)
			keys.text = "Enter　把这一幕写进页边"
		"ending":
			heading.text = "卷末　｜　知微亲启"
			body.text = "书里，沈知微只说了一句“我知道了”。\n如今轮到我握笔。我在那句话旁添了一行小字：\n\n清辞，那天垫在我脚下的字，我看见了。"
			keys.text = "Enter　合卷"

func persist():
	var cfg := ConfigFile.new()
	cfg.set_value("case","chapter",chapter)
	cfg.set_value("case","found",found)
	cfg.set_value("case","position",here)
	cfg.set_value("case","page",mode if mode in ["ending","reveal"] else "walk")
	cfg.save(SAVE)

func begin(resume:bool):
	var cfg := ConfigFile.new()
	if resume: cfg.load(SAVE)
	chapter = clampi(cfg.get_value("case","chapter",0),0,2)
	found = int(cfg.get_value("case","found",0)) & 7
	here = cfg.get_value("case","position",Vector3(-7,0,1))
	mode = cfg.get_value("case","page","walk")
	stage.set_chapter(chapter)
	refresh()

func _unhandled_key_input(event):
	if not event.pressed or event.echo: return
	var k = event.keycode
	match mode:
		"title":
			if k==KEY_ENTER: begin(false)
			elif k==KEY_C and FileAccess.file_exists(SAVE): begin(true)
		"walk":
			if k==KEY_E and nearest()>=0:
				cursor=nearest()
				found |= 1<<cursor
				mode="clue"
				persist()
			elif k==KEY_J:
				prior="walk"
				mode="journal"
			elif k==KEY_R and found==7:
				detail=""
				mode="deduce"
			elif k==KEY_ESCAPE:
				persist()
				mode="title"
		"clue":
			if k in [KEY_ENTER,KEY_E,KEY_ESCAPE]: mode="walk"
		"journal":
			if k in [KEY_J,KEY_ESCAPE]: mode=prior
		"deduce":
			if k==KEY_J:
				prior="deduce"
				mode="journal"
			elif k==KEY_ESCAPE: mode="walk"
			elif k in [KEY_1,KEY_2,KEY_3]:
				if k-KEY_1==int(cases[chapter].answer):
					mode="reveal"
					persist()
				else: detail="这说法还解释不了全部物证。再对照手记想想。"
		"reveal":
			if k==KEY_ENTER:
				if chapter==2: mode="ending"
				else:
					chapter+=1
					found=0
					here=Vector3(-7,0,1)
					stage.set_chapter(chapter)
					mode="walk"
				persist()
		"ending":
			if k==KEY_ENTER: mode="title"
	refresh()
