extends Node2D
const PLAYER = preload("res://Player.tscn")
const WORLD = preload("res://landscape.gd")
const DialogueFrame := preload("res://scripts/DialogueFrame.gd")
const SAVE = "user://spring.cfg"
const TITLES = ["春信 · 初见","夏蝉 · 心动不知","秋书 · 旧约浮现"]
const OBJECTS = ["桃枝间的书页","藏书阁 · 顾清辞","旧水闸","桃花渡 · 顾清辞","族谱室","双鱼印旧箱"]
const PLACES = [580,1750,900,1750,660,1710]
var chapter := 0
var step := 0
var mode := "menu"
var line := 0
var past := false
var opened := false
var talk:Array
var player
var npc
var world
var deck:StaticBody2D
const FACES = {"沈知微":preload("res://art/shen_face.png"),"顾清辞":preload("res://art/gu_face.png"),"陆怀瑾":preload("res://art/lu_face.png")}
var portrait := TextureRect.new()
var panel := Label.new()
var hint := Label.new()
var heading := Label.new()
var marker := Label.new()
var shade := ColorRect.new()
var dialogue_frame := DialogueFrame.new()
var dialogue_name := Label.new()
var dialogue_text := Label.new()
var dialogue_hint := Label.new()
var font := SystemFont.new()

func slab(x:float,w:float,y:float)->StaticBody2D:
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w,40)
	c.shape = shape
	b.position = Vector2(x+w/2,y+20)
	b.add_child(c)
	add_child(b)
	return b

func label(parent:Node,l:Label,pos:Vector2,size_px:int):
	parent.add_child(l)
	l.position = pos
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",size_px)
	l.add_theme_color_override("font_color",Color("#2d4541"))

func _ready():
	font.font_names = PackedStringArray(["SimSun","Microsoft YaHei","Noto Serif CJK SC"])
	talk = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue.json"))
	world = WORLD.new()
	add_child(world)
	slab(-50,1060,480)
	slab(1230,1080,480)
	deck = slab(1010,220,480)
	player = PLAYER.instantiate()
	add_child(player)
	player.position = Vector2(155,480)
	npc = PLAYER.instantiate()
	npc.get_node("Camera").enabled = false
	npc.scholar = true
	npc.facing = -1
	add_child(npc)
	npc.collision_layer = 0
	npc.collision_mask = 0
	label(self,marker,Vector2.ZERO,18)
	var ui := CanvasLayer.new()
	add_child(ui)
	label(ui,heading,Vector2(39,24),24)
	heading.add_theme_color_override("font_color",Color("#fff2d5"))
	heading.add_theme_constant_override("outline_size",4)
	heading.add_theme_color_override("font_outline_color",Color("#1e312f"))
	marker.add_theme_color_override("font_color",Color("#fff2d5"))
	marker.add_theme_constant_override("outline_size",4)
	marker.add_theme_color_override("font_outline_color",Color("#1e312f"))
	ui.add_child(shade)
	ui.add_child(portrait)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.position = Vector2(72,235)
	portrait.size = Vector2(158,181)
	shade.color = Color("#f6eedeea")
	label(ui,panel,Vector2(54,415),23)
	panel.size.x = 954
	panel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(ui,hint,Vector2(54,554),17)
	dialogue_frame.mount(ui)
	for item in [dialogue_name, dialogue_text, dialogue_hint]:
		item.add_theme_font_override("font", font)
		item.add_theme_color_override("font_color", DialogueFrame.INK)
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_name.add_theme_font_size_override("font_size", 22)
	dialogue_text.add_theme_font_size_override("font_size", 24)
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_hint.add_theme_font_size_override("font_size", 16)
	dialogue_frame.fit(dialogue_name, DialogueFrame.NAME)
	dialogue_frame.style_name(dialogue_name)
	dialogue_frame.fit(dialogue_text, DialogueFrame.TEXT)
	dialogue_frame.fit(dialogue_hint, Rect2(0.089, 0.681, 0.75, 0.11))
	refresh()

func refresh():
	npc.role = 2 if chapter==2 else 1
	npc.queue_redraw()
	portrait.hide()
	dialogue_frame.visible = mode in ["talk", "end"]
	shade.visible = not dialogue_frame.visible
	panel.visible = not dialogue_frame.visible
	hint.visible = not dialogue_frame.visible
	panel.position.x = 54
	panel.size.x = 954
	world.chapter = chapter
	world.remembered = past
	world.bridge = opened
	deck.collision_layer = int(chapter != 1 or opened)
	npc.position = Vector2(PLACES[chapter*2+1]+54,480)
	npc.visible = chapter!=1 or opened
	player.active = mode=="walk"
	var idx := chapter*2+mini(step,1)
	marker.position = Vector2(PLACES[idx]-55,326)
	marker.text = "◇  "+OBJECTS[idx]
	marker.visible = mode=="walk"
	heading.text = "守望 · 永昌    /    "+str(TITLES[chapter])
	shade.position = Vector2(0,509 if mode=="walk" else 387)
	shade.size = Vector2(1080,225)
	panel.position.y = 522 if mode=="walk" else 411
	panel.add_theme_font_size_override("font_size",19 if mode=="walk" else 26)
	hint.position.x = 54
	hint.text = "A D 或 ← →  移动      空格  跳跃      E  交互      Esc  归卷"
	match mode:
		"menu":
			heading.text = "龙湾水乡     /     叙事试玩"
			panel.text = "守 望 · 永 昌\n花开不候故人归"
			hint.text = "Enter  入卷" + ("       C  续读存档" if FileAccess.file_exists(SAVE) else "")
		"walk":
			panel.text = "向右寻找　"+OBJECTS[idx]
			if chapter==1 and step==0: panel.text += "　·　靠近水闸，按 M 对照旧时水路"
			if absf(player.position.x-PLACES[idx])<90: panel.text = "E　"+OBJECTS[idx]+("　｜　M 切换记忆，循旧桥开闸" if chapter==1 and step==0 else "")
		"talk":
			var parts := str(talk[idx][line]).split("｜",true,1)
			if FACES.has(parts[0]):
				portrait.texture = FACES[parts[0]]
				portrait.show()
			dialogue_name.text = parts[0]
			dialogue_text.text = parts[1]
			dialogue_hint.text = "E 或 Enter   继续"
		"end":
			dialogue_name.text = "旁白"
			dialogue_text.text = "秋书 · 卷末\n窗外传来船桨声。知微没有抬头。"
			dialogue_hint.text = "本次试玩结束     ·     Enter  返回题页"

func save_game():
	var cfg := ConfigFile.new()
	for key in ["chapter","step","past","opened"]: cfg.set_value("story",key,get(key))
	cfg.set_value("story","x",player.position.x if player.is_on_floor() else 160.0)
	cfg.save(SAVE)

func start(resume:bool):
	chapter=0
	step=0
	opened=false
	past=false
	player.position=Vector2(155,480)
	if resume:
		var cfg := ConfigFile.new()
		if cfg.load(SAVE)==OK:
			for key in ["chapter","step","past","opened"]: set(key,cfg.get_value("story",key,get(key)))
			player.position.x = cfg.get_value("story","x",155)
	mode="end" if step==2 else "walk"
	player.velocity=Vector2.ZERO
	refresh()

func _process(_dt):
	if mode=="walk":
		if player.position.y>630:
			player.position=Vector2(920,465)
			player.velocity=Vector2.ZERO
		refresh()

func _unhandled_key_input(event):
	if not event.pressed or event.echo: return
	var k = event.keycode
	match mode:
		"menu":
			if k==KEY_ENTER: start(false)
			elif k==KEY_C and FileAccess.file_exists(SAVE): start(true)
		"walk":
			if k==KEY_ESCAPE:
				save_game()
				mode="menu"
			elif k==KEY_M and chapter==1 and step==0: past=not past
			elif k==KEY_E and absf(player.position.x-PLACES[chapter*2+step])<90:
				if chapter!=1 or step!=0 or past:
					mode="talk"
					line=0
		"talk":
			if k in [KEY_E,KEY_ENTER]:
				line+=1
				if line>=talk[chapter*2+step].size():
					mode="walk"
					if chapter==1 and step==0: opened=true
					step+=1
					if step==2:
						if chapter==2: mode="end"
						else:
							chapter+=1
							step=0
							past=false
							opened=false
							player.position=Vector2(155,480)
					save_game()
		"end":
			if k==KEY_ENTER: mode="menu"
	refresh()


