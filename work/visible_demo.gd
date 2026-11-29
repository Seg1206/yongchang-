extends SceneTree
func _initialize():demo.call_deferred()
func beat(t):await create_timer(t).timeout
func press(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	Input.parse_input_event(e)
	await process_frame
	e=e.duplicate()
	e.pressed=false
	Input.parse_input_event(e)
	await process_frame
func demo():
	var g=load("res://BookWorld.tscn").instantiate()
	root.add_child(g)
	await beat(1.4)
	await press(KEY_ENTER)
	await beat(1.6)
	for i in 3:
		var target:Vector2=g.SPOTS[i]
		# Traverse the tabletop on foot, with a brief lift over the scroll rollers.
		var origin:Vector2=g.p
		g.play("Run")
		for j in 100:
			await process_frame
			g.p=origin.lerp(target,(j+1)/100.0)
			g.height=.08*sin(PI*(j+1)/100)
			g.model.rotation.y=atan2(target.x-origin.x,target.y-origin.y)
			g.play("Run")
		await press(KEY_E)
		await beat(1.4)
		if i==0:
			for k in [KEY_1,KEY_1,KEY_2,KEY_ENTER]:
				await press(k)
				await beat(.32)
			await beat(2)
		elif i==1:
			for k in [KEY_2,KEY_3,KEY_1]:
				await press(k)
				await beat(.45)
		else:
			await press(KEY_K)
			for k in [KEY_A,KEY_S,KEY_F]:
				var e=InputEventKey.new()
				e.keycode=k
				e.pressed=true
				Input.parse_input_event(e)
				await process_frame
			for k in [KEY_A,KEY_S,KEY_F]:
				var e=InputEventKey.new()
				e.keycode=k
				Input.parse_input_event(e)
			await process_frame
		if g.mode!="memory":
			print("STOP ",g.mode)
			quit()
			return
		await beat(3.1)
		await press(KEY_ENTER)
	print("DEMO ",g.mode)
	await beat(2)
	quit()
