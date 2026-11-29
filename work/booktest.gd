extends SceneTree
func key(g,k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)
func snap(path):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func _initialize():run.call_deferred()
func run():
	var g=load("res://BookWorld.tscn").instantiate()
	root.add_child(g)
	print("ANIM ",g.anim.get_animation_list())
	await snap(ProjectSettings.globalize_path("user://book_start.png"))
	key(g,KEY_ENTER)
	g._process(1.4)
	assert(g.mode=="walk")
	g._process(.2)
	await snap(ProjectSettings.globalize_path("user://book_walk.png"))
	for i in 3:
		g.p=g.SPOTS[i]
		key(g,KEY_E)
		assert(g.mode=="puzzle")
		if i==0:
			key(g,KEY_1);key(g,KEY_1);key(g,KEY_2);key(g,KEY_ENTER)
			if g.mode=="water":await create_timer(2.0).timeout
		elif i==1:
			key(g,KEY_2);key(g,KEY_3);key(g,KEY_1)
		else:
			key(g,KEY_K)
			for k in [KEY_A,KEY_S,KEY_F]:Input.action_press("ui_accept") if false else Input.parse_input_event(make_event(k))
			await process_frame
			if g.mode=="keyboard":g._input(make_event(KEY_F))
		assert(g.mode=="memory")
		key(g,KEY_ENTER)
	assert(g.mode=="end")
	print("PASS")
	quit()
func make_event(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	return e
