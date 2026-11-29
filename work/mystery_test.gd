extends SceneTree
func press(g,k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._unhandled_key_input(e)
func _initialize(): run.call_deferred()
func run():
	var g=load("res://GameRoot.tscn").instantiate()
	root.add_child(g)
	press(g,KEY_ENTER)
	for ch in 3:
		press(g,KEY_R)
		assert(g.mode=="walk")
		for i in [2,0,1]:
			g.here=g.STAGE.SPOTS[i]
			press(g,KEY_E)
			assert(g.mode=="clue")
			press(g,KEY_E)
		press(g,KEY_R)
		press(g,KEY_J)
		assert(g.mode=="journal")
		press(g,KEY_J)
		var correct=int(g.cases[ch].answer)
		press(g,KEY_1+(correct+1)%3)
		assert(g.mode=="deduce")
		press(g,KEY_1+correct)
		g.begin(true)
		assert(g.mode=="reveal")
		press(g,KEY_ENTER)
	assert(g.mode=="ending")
	print("PASS 9 exhibits, journal, deductions, save restore, ending")
	g.begin(false)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().resize(1080,608)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("user://proof.png"))
	quit()
