extends Control
signal finished

const DialogueFrame := preload("res://scripts/DialogueFrame.gd")

const PAGES := [
	[0,"旁白","午后，阳光透过雕花木窗。沈知微翻开龙湾水乡旧志，指尖轻轻描过地图上的河流。"],
	[0,"沈知微","这里就是永昌吗？"],
	[0,"顾清辞","嗯，永昌堡外的水道。"],
	[0,"沈知微","书上说，退潮的时候，能看见河底的青石路。"],
	[0,"沈知微","真想去看看。"],
	[0,"顾清辞","那便去看看。"],
	[0,"沈知微","说得容易，父亲若知道了，又要说我不懂规矩。"],
	[0,"旁白","顾清辞没有再接话，只将那本旧志翻到了下一页。"],
	[1,"旁白","深夜，顾清辞重新绘制永昌水道图。他核对渡口，标出潮汐时段、容易积水的石阶，以及一条绕开渡口的小路。"],
	[1,"小笺","若至永昌，宜在退潮之后。"],
	[1,"旁白","他停笔片刻，将纸翻了过去。"],
	[1,"顾清辞 · 题记","等潮退了，再带你去。"],
	[1,"旁白","他把地图折好，夹进旧志的第七回，没有留下姓名。"],
	[2,"旁白","数日后，沈知微重新翻开旧志，一张折得整整齐齐的地图掉了出来。"],
	[2,"沈知微","这是谁画的？"],
	[2,"侍女","许是旧志里夹着的吧。"],
	[2,"沈知微","画得倒是很仔细。"],
	[2,"沈知微","等潮退了，再带你去。"],
	[2,"沈知微","也不知道是谁，写得这样不明不白。"],
	[2,"旁白","她把地图夹回书中。后来家中事务渐多，她忘了那张地图，那场约定也始终没有实现。"],
	[3,"旁白","今生，沈知微在巨大的书页之间找到摊开的旧志。上面绘着一幅熟悉的水道图。"],
	[3,"沈知微","这字迹……"],
	[3,"旁白","她伸手触碰，地图化作金色光点。前世的顾清辞重新出现在书房中。"],
	[4,"顾清辞","知微，你总说想看看退潮后的永昌。"],
	[4,"顾清辞","我已经替你找好了路。"],
	[4,"顾清辞","只是……"],
	[4,"顾清辞","不知道还有没有机会，亲自带你去。"],
	[4,"旁白","影像渐渐淡去。她终于想起，那天她问过他哪一条河通往永昌。他一直记得，她却从未认真看过他为自己准备的地图。"],
	[4,"沈知微","顾清辞……"],
	[4,"沈知微","你明明答应过我的。"],
	[4,"沈知微","为什么没有再问我一次呢？"],
	[4,"旁白","最后一片地图碎片化作粒子，落在她的掌心。"],
]
const ACTS := ["随口的一句话","他没有说出口的准备","前世的错过","今生重新发现","迟来的约定"]
const ART := [
	"res://art/tide/hd/reading.png",
	"res://art/tide/hd/gu.png",
	"res://art/tide/hd/drawing.png",
	"res://art/tide/hd/map.png",
	"res://art/tide/hd/looking.png",
	"res://art/tide/hd/farewell.png",
	"res://art/tide/hd/01.png",
	"res://art/tide/hd/02.png",
	"res://art/tide/hd/03.png",
	"res://art/tide/hd/04.png",
	"res://art/tide/hd/05.png",
	"res://art/tide/hd/06.png",
	"res://art/tide/hd/07.png",
	"res://art/tide/hd/08.png",
	"res://art/tide/hd/09.png",
	"res://art/tide/hd/10.png",
	"res://art/tide/hd/11-leaf.png",
]
const SHOTS := [0, 0, 1, 0, 4, 1, 4, 6, 2, 2, 7, 8, 9, 3, 3, 10, 3, 11, 12, 13, 3, 14, 15, 1, 2, 5, 5, 5, 4, 4, 4, 16]
var index := 0
var auto := false
var auto_age := 0.0
var ended := false
var shot := TextureRect.new()
var previous := TextureRect.new()
var speaker := Label.new()
var dialogue := RichTextLabel.new()
var chapter := Label.new()
var motion: Tween
var auto_button: Button
var font := SystemFont.new()

func area(n:Control,l:float,t:float,r:float,b:float):
	add_child(n)
	n.anchor_left=l
	n.anchor_top=t
	n.anchor_right=r
	n.anchor_bottom=b

func _ready():
	font.font_names=PackedStringArray(["KaiTi","SimSun","Microsoft YaHei"])
	clip_contents=true
	for image_control in [previous,shot]:
		area(image_control,0,0,1,1)
		image_control.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image_control.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image_control.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var glow:=preload("res://memory_motes.gd").new()
	area(glow,0,0,1,1)
	glow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	area(chapter,.04,.045,.54,.11)
	ink(chapter,16,Color("#ffe9bc"))
	var panel := DialogueFrame.new()
	panel.mount(self)
	panel.fit(speaker, DialogueFrame.NAME)
	ink(speaker, 22, DialogueFrame.IVORY)
	panel.style_name(speaker)
	panel.fit(dialogue, DialogueFrame.TEXT)
	dialogue.add_theme_font_override("normal_font",font)
	dialogue.add_theme_font_size_override("normal_font_size",24)
	dialogue.add_theme_color_override("default_color",DialogueFrame.INK)
	dialogue.add_theme_constant_override("line_separation", 6)
	dialogue.scroll_active = false
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_next(advance)
	make_button("回顾",.856,.15,history)
	auto_button=make_button("自动",.856,.218,toggle_auto)
	make_button("跳过",.856,.286,finish)
	show_line()

func ink(l:Label,px:int,color:Color):
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)

func make_button(caption:String,x:float,y:float,callback:Callable)->Button:
	var button:=Button.new()
	area(button,x,y,x+.102,y+.056)
	button.text=caption
	button.add_theme_font_override("font",font)
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("#493036da")
	skin.border_color=Color("#c8a775")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(8)
	button.add_theme_stylebox_override("normal",skin)
	button.pressed.connect(callback)
	return button

func show_line():
	if motion:motion.kill()
	var row: Array = PAGES[index]
	var act:int=row[0]
	chapter.text = "未寄出的地图   ·   "+ACTS[act]
	speaker.text=row[1]
	dialogue.text=row[2]
	dialogue.visible_ratio=0
	previous.texture=shot.texture
	previous.scale=shot.scale
	previous.pivot_offset=shot.pivot_offset
	previous.rotation=shot.rotation
	var art_index: int = SHOTS[index]
	shot.texture = load(ART[art_index]) as Texture2D
	var focus := [
		Vector2(.52,.35),Vector2(.55,.32),Vector2(.65,.55),
		Vector2(.50,.48),Vector2(.44,.31),Vector2(.63,.30),
	][mini(art_index,5)] as Vector2
	if art_index>=6:focus=Vector2(.5,.44)
	var drift := Vector2(float(index%3-1)*.06,float(index%5-2)*.027)
	shot.pivot_offset=size*(focus+drift)
	shot.scale=Vector2.ONE*(1.026+.003*float(index%5))
	shot.rotation=-.006+.0018*float(index%7)
	shot.modulate.a=0.0 if previous.texture else 1.0
	auto_age=0
	motion=create_tween().set_parallel()
	motion.tween_property(shot,"modulate:a",1.,.52)
	motion.tween_property(shot,"scale",shot.scale+Vector2.ONE*(.014+.003*(index%4)),3.5).set_trans(Tween.TRANS_SINE)
	motion.tween_property(shot,"rotation",shot.rotation*.25,2.8)
	motion.tween_property(dialogue,"visible_ratio",1.,clampf(dialogue.text.length()*.039,.24,2.7))

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		advance()
		accept_event()

func _unhandled_key_input(event):
	if event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_SPACE,KEY_RIGHT]:
		advance()
		get_viewport().set_input_as_handled()

func advance():
	if ended:return
	if dialogue.visible_ratio<.999:
		dialogue.visible_ratio=1
		if motion:motion.kill()
		shot.modulate.a=1
		return
	if index>=PAGES.size()-1:
		finish()
	else:
		index+=1
		show_line()

func history():
	index=maxi(0,index-1)
	show_line()

func toggle_auto():
	auto=not auto
	auto_button.text="自动 · 开" if auto else "自动"
	auto_age=0

func _process(delta):
	if auto and dialogue.visible_ratio>=.999:
		auto_age+=delta
		if auto_age>=1.55:advance()

func finish():
	if ended:return
	ended=true
	finished.emit()
