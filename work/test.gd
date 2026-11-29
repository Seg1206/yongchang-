extends SceneTree
func key(game,k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	game._unhandled_key_input(e)
func _initialize(): run.call_deferred()
func run():
	var g=load("res://GameRoot.tscn").instantiate()
	root.add_child(g)
	key(g,KEY_ENTER)
	for idx in 6:
		g.player.position.x=g.PLACES[idx]
		if idx==2:
			key(g,KEY_E)
			assert(g.mode=="walk")
			key(g,KEY_M)
		key(g,KEY_E)
		assert(g.mode=="talk")
		for s in g.talk[idx]: key(g,KEY_E)
		if idx==2:
			assert(g.opened)
			key(g,KEY_ESCAPE)
			key(g,KEY_C)
			assert(g.chapter==1 and g.step==1 and g.opened)
	assert(g.mode=="end")
	print("PASS six encounters, memory gate, save restore, chapter ending")
	quit()
