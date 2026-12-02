extends Node3D
const ROOM_COLLISION=preload("res://models/courtyard.glb")
const ROOM=preload("res://models/study_detail/study.glb")
const STUDY_BOUNDARY := preload("res://study_boundary.gd")
const STUDY_WINDOW := preload("res://study_window.gd")
const MEMORY_BLOOM := preload("res://scripts/minigames/match3/MemoryBloom.gd")
const TIDE_DIALOGUE := preload("res://TideDialogue.tscn")
const RELIEF_SHADER := preload("res://models/study_detail/timber_relief.gdshader")
const RELIEF_TIMBERS := ["Daybed | recessed walnut heartwood", "Daybed | polished carved rim",
	"Daybed | raised orchard branches", "Daybed | warm carved pearwood", "Daybed | cinnamon carved pearwood",
	"Furniture | carved walnut joinery", "Furniture | warm varnished molding"]
const FAIRY=preload("res://models/hero_full/hero.glb")
const SPOTS=[Vector2(-1.56,.80),Vector2(-.96,.19),Vector2(.77,.48)]
const NAMES=["藏书 · 雨痕","青瓷 · 渡笺","宫灯 · 潮声"]
const SAVE="user://fairy_book.cfg"
var stage:=0
var mode:="cover"
var intro_page:=0
var page_time:=0.0
var story:=ColorRect.new()
var picture:=TextureRect.new()
var story_layer:=CanvasLayer.new()
var story_hint:=Label.new()

var motes:=preload("res://memory_motes.gd").new()
var transition_particles:=preload("res://transition_particles.gd").new()
var reel:=preload("res://memory_reel.gd").new()
var tide:=ColorRect.new()
var tide_mat:=ShaderMaterial.new()
const FAIRY_SCALE:=.060
var minimap:=preload("res://study_minimap.gd").new()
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
	story_layer.add_child(tide)
	tide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tide.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tide_mat.shader=preload("res://gold_tide.gdshader")
	tide.material=tide_mat
	story_layer.add_child(lids)
	story_layer.add_child(window_vignette)
	window_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vignette_material := ShaderMaterial.new()
	vignette_material.shader = preload("res://models/window/window_vignette.gdshader")
	window_vignette.material = vignette_material
	window_vignette.hide()
	story_layer.add_child(window_exit)
	window_exit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	window_exit.offset_left = -170
	window_exit.offset_top = -39
	window_exit.text = "V / Esc   返回书房"
	window_exit.add_theme_font_override("font", font)
	window_exit.add_theme_color_override("font_color", Color("#ffe1bf"))
	window_exit.add_theme_color_override("font_outline_color", Color("#39251f"))
	window_exit.add_theme_constant_override("outline_size", 6)
	window_exit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window_exit.hide()
	lids.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lid_material.shader=preload("res://eye_open.gdshader")
	lids.material=lid_material
	story.add_child(reel)
	reel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	story.add_child(story_hint)
	story_hint.position=Vector2(16,12)
	story_hint.add_theme_font_override("font",font)
	story_hint.add_theme_constant_override("outline_size",5)
	story_hint.add_theme_color_override("font_outline_color",Color("#352525"))

func update_story():
	reel.visible=mode=="intro"
	tide.visible=false
	lids.visible=false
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
	story_hint.visible=mode!="intro"
	if mode!="intro" and (picture.texture==null or picture.texture.resource_path!=path):
		transition_particles.burst("page")
	picture.texture=load(path)
	page_time=0
	story_hint.text=("往昔　%d / 5　·　点击翻页　 Esc 跳过"%[intro_page+1]) if mode=="intro" else "点击或按 Enter 翻页"
	if mode=="intro" and FileAccess.file_exists(SAVE):story_hint.text+="　 C 续读"

func advance_intro():
	if intro_page<4:
		intro_page+=1
		update_story()
	else:
		mode="fade_out"
		transition_particles.hide()
		fade_time=0
		story_hint.visible=false
var avatar:=CharacterBody3D.new()
var model:Node3D
var camera:=Camera3D.new()
var skeleton: Skeleton3D
var aerial := preload("res://fairy_air_motion.gd").new()
var landing_fx := preload("res://fairy_landing_fx.gd").new()
const DESCENT_DURATION := 2.75
const ORBIT_HOLD_MS := 145
var orbit_started := -1
var orbit_yaw := 0.0
var orbit_tilt := 0.0
var anim:AnimationPlayer
var marker:=Node3D.new()
var hud:=CanvasLayer.new()
var card:=preload("res://gold_panel.gd").new()
var title:=Label.new()
var copy:=Label.new()
var hint:=Label.new()
var dust=preload("res://memory_dust.gd").new()
var diagram=preload("res://water_line.gd").new()
var font:=SystemFont.new()
var time:=0.0
const Awakening=preload("res://awakening.gd")
var wake:=0.0
var dy:=0.0
var height:=0.0
var p:=Vector2(-.44,.62)
var match3: Control
var memory_bloom: CanvasLayer
var picked:Array=[]
var notice:=""
var overview:=false
var viewing_window := false
var window_exit := Label.new()
var window_vignette := ColorRect.new()
var server:=TCPServer.new()
var clients:Array=[]
var token:=""
var port:=0
func _ready():
	var collision_room=ROOM_COLLISION.instantiate()
	add_child(collision_room)
	for node in collision_room.find_children("*","MeshInstance3D",true,false):
		if node.mesh!=null:
			add_room_collision(node)
	collision_room.hide()
	STUDY_BOUNDARY.build(self)
	var exterior := STUDY_WINDOW.new()
	exterior.name = "StudyWindowView"
	add_child(exterior)
	var room=ROOM.instantiate()
	add_child(room)
	for node in room.find_children("*","MeshInstance3D",true,false):
		if node.mesh==null:continue
		for i in node.mesh.get_surface_count():
			var material=node.mesh.surface_get_material(i)
			if material is StandardMaterial3D:
				var bough_material := STUDY_WINDOW.bough_material(material.resource_name)
				if bough_material:
					node.set_surface_override_material(i, bough_material)
				elif material.resource_name in RELIEF_TIMBERS:
					var carving := ShaderMaterial.new()
					carving.shader = RELIEF_SHADER
					carving.set_shader_parameter("timber", material.albedo_color)
					node.set_surface_override_material(i, carving)
				elif material.resource_name == "Flower | young olive leaves":
					material.cull_mode = BaseMaterial3D.CULL_DISABLED
				elif material.resource_name == "Lamp | painted woven silk":
					material.emission_energy_multiplier = .18
				material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if material and material.resource_name=="page2":
				var printed=StandardMaterial3D.new()
				printed.albedo_texture=preload("res://art/folio_print.jpg")
				printed.albedo_color=Color("#d9d5c9")
				printed.roughness=.88
				printed.cull_mode=BaseMaterial3D.CULL_DISABLED
				printed.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				node.set_surface_override_material(i,printed)
	add_child(avatar)
	avatar.collision_layer=2
	avatar.collision_mask |= STUDY_BOUNDARY.COLLISION_LAYER
	avatar.safe_margin=.0004
	avatar.floor_snap_length=.011
	avatar.floor_max_angle=deg_to_rad(57)
	var collider:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.015
	capsule.height=.066
	collider.shape=capsule
	collider.position.y=.0335
	avatar.add_child(collider)
	model=FAIRY.instantiate()
	avatar.add_child(model)
	model.scale=Vector3.ONE*FAIRY_SCALE
	for node in model.find_children("*","AnimationPlayer",true,false):
		anim=node
		break
	skeleton = model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	skeleton.add_child(aerial)
	add_child(landing_fx)
	if anim:Awakening.new().install(anim,skeleton)
	add_child(camera)
	camera.near=.003
	camera.far=80
	camera.fov=43
	camera.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b6c9cc")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#eff1f4")
	env.ambient_light_energy=.32
	env.ambient_light_sky_contribution=0.0
	camera.environment=env
	var sun:=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-37,-29,0)
	sun.light_color=Color("#f3f5f8")
	sun.light_energy=.36
	sun.shadow_enabled=true
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill:=OmniLight3D.new()
	add_child(fill)
	fill.position=Vector3(-.5,2.35,1.18)
	fill.omni_range=4
	fill.light_energy=.22
	fill.light_color=Color("#eff2f5")
	sun.directional_shadow_max_distance=12
	add_study_light(Vector3(-3.75,3.0,1.50),Color("#f1f3f6"),.41,5.0)
	add_study_light(Vector3(.78,1.57,.22),Color("#f8f8f6"),.21,1.75)
	add_study_light(Vector3(-3.13,3.87,-.65),Color("#f4f4f3"),.31,3.1)
	add_study_light(Vector3(2.3,3.87,-.65),Color("#f4f4f3"),.29,3.1)
	var cabinet_key:=SpotLight3D.new()
	add_child(cabinet_key)
	cabinet_key.position=Vector3(-5.8,3.15,2.45)
	cabinet_key.look_at(Vector3(-4,1.32,-.80))
	cabinet_key.light_color=Color("#f2f4f7")
	cabinet_key.light_energy=.60
	cabinet_key.spot_angle=51
	cabinet_key.spot_range=8
	cabinet_key.shadow_enabled=true
	cabinet_key.shadow_bias=.045
	cabinet_key.shadow_normal_bias=.18
	var relief_light := SpotLight3D.new()
	add_child(relief_light)
	relief_light.position = Vector3(1.82,1.75,-.48)
	relief_light.look_at(Vector3(3.46,1.09,-2.05))
	relief_light.light_color = Color("#f4f5f7")
	relief_light.light_energy = .43
	relief_light.spot_angle = 38.0
	relief_light.spot_range = 4.65
	relief_light.shadow_enabled = true
	relief_light.shadow_bias = .034
	relief_light.shadow_normal_bias = .03
	add_child(marker)
	var bead:=MeshInstance3D.new()
	var gem:=PrismMesh.new()
	gem.size=Vector3(.018,.045,.012)
	bead.rotation.z=-.32
	bead.mesh=gem
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("#ffce84bb")
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.emission_enabled=true
	mat.emission=Color("#af7233")
	bead.material_override=mat
	marker.add_child(bead)
	var shard:=Sprite3D.new()
	shard.texture=preload("res://art/memory_shard.png")
	shard.pixel_size=.000055
	shard.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	var crystal:=ShaderMaterial.new()
	crystal.shader=preload("res://crystal.gdshader")
	crystal.set_shader_parameter("art",shard.texture)
	shard.material_override=crystal
	marker.add_child(shard)
	bead.hide()
	add_child(hud)
	hud.add_child(minimap)
	hud.add_child(card)
	var badge:=Label.new()
	hud.add_child(badge)
	badge.position=Vector2(18,15)
	badge.text="  ❖  卷中精灵  ·  第一章  "
	badge.add_theme_font_override("font",font)
	badge.add_theme_color_override("font_color",Color("#ffe1aa"))
	var plaque:=StyleBoxFlat.new()
	plaque.bg_color=Color("#4a3025db")
	plaque.border_color=Color("#d4ad78")
	plaque.border_width_bottom=1
	badge.add_theme_stylebox_override("normal",plaque)
	card.color=Color("#422d25eb")
	font.font_names=PackedStringArray(["SimSun","Microsoft YaHei"])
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
	var menu:=preload("res://cover_menu.gd").new()
	story_layer.add_child(menu)
	menu.chosen.connect(func(action):
		if action=="离开":
			get_tree().quit()
			return
		mode="title"
		menu.hide()
		var key:=InputEventKey.new()
		key.keycode=KEY_C if action=="继续故事" else KEY_ENTER
		key.pressed=true
		_input(key))
	menu.add_to_group("cover_menu")
	reset_pose()
	refresh()
func add_study_light(at:Vector3,tint:Color,energy:float,reach:float):
	var source:=OmniLight3D.new()
	add_child(source)
	source.position=at
	source.light_color=tint
	source.light_energy=energy
	source.omni_range=reach
	source.omni_attenuation=1.6

func reset_pose():
	orbit_started = -1
	orbit_yaw = 0.0
	orbit_tilt = 0.0
	aerial.target_strength = 0.0
	aerial.target_wind = Vector3.ZERO
	aerial.landing = 0.0
	aerial.descent = -1.0
	avatar.velocity = Vector3.ZERO
	landing_fx.reset()
	avatar.position=Vector3(p.x,floor_at(p),p.y)
	model.position.y=.017
	model.rotation=Vector3(0,.48,0)
	if anim:
		anim.stop()
		skeleton.reset_bone_poses()
	camera.position=avatar.position+Vector3(.057,.078,.154)
	camera.look_at(avatar.position+Vector3.UP*.022)
func play(n:String):
	if anim and anim.has_animation(n) and anim.current_animation!=n:
		if n in ["Walk","Run"]:anim.get_animation(n).loop_mode=Animation.LOOP_LINEAR
		anim.play(n,.07)
func surface_ray(a:Vector3,b:Vector3,mask:int=1)->Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(a,b,mask)
	query.hit_back_faces=true
	return get_world_3d().direct_space_state.intersect_ray(query)

func floor_at(v:Vector2)->float:
	var ray:=surface_ray(Vector3(v.x,1.65,v.y),Vector3(v.x,1.20,v.y))
	return ray.position.y+.001 if not ray.is_empty() else 1.36

func add_room_collision(node:MeshInstance3D):
	var faces:=PackedVector3Array()
	var fabric_faces:=PackedVector3Array()
	for surface in node.mesh.get_surface_count():
		var material:=node.mesh.surface_get_material(surface)
		if material and material.resource_name in ["Incense | translucent","Cherry petals","Ivory petals"]:
			continue
		var arrays:=node.mesh.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		var target:=fabric_faces if material and material.resource_name=="linen" else faces
		if not indices.is_empty():
			for index in indices:
				target.append(vertices[index])
		else:
			target.append_array(vertices)
	add_collision_faces(node,faces,1)
	add_collision_faces(node,fabric_faces,4)

func add_collision_faces(node:MeshInstance3D,faces:PackedVector3Array,layer:int):
	if faces.is_empty():return
	var body:=StaticBody3D.new()
	body.collision_layer=layer
	body.collision_mask=0
	node.add_child(body)
	var collider:=CollisionShape3D.new()
	var mesh_shape:=ConcavePolygonShape3D.new()
	mesh_shape.set_faces(faces)
	mesh_shape.backface_collision=true
	collider.shape=mesh_shape
	body.add_child(collider)

func minimap_level()->String:
	var at:=avatar.position
	if at.y>.65 and at.x>=1.9 and at.x<=4.9 and at.z>=-2.25 and at.z<=-1.04:return "罗汉榻"
	if at.y>1.19 and at.x>=-2.04 and at.x<=1.34 and at.z>=-.3 and at.z<=1.3:return "书桌"
	if at.y<.11:return "地面"
	return "高处"

func _physics_process(dt):
	if mode!="walk" or viewing_window:return
	var axis:=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))+Input.get_axis("ui_left","ui_right"),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))+Input.get_axis("ui_up","ui_down")).limit_length()
	var sprint:=Input.is_key_pressed(KEY_SHIFT)
	var speed:=.34 if sprint else .22
	var travel := Vector3(axis.x,0,axis.y).rotated(Vector3.UP, orbit_yaw) * speed
	var foot:=avatar.position
	var fly:=Input.is_key_pressed(KEY_F)
	avatar.velocity.x=travel.x
	avatar.velocity.z=travel.z
	if fly:avatar.velocity.y=move_toward(avatar.velocity.y,.48,dt*3.6)
	elif dy>0:
		avatar.velocity.y=dy
		dy=0
	else:avatar.velocity.y=maxf(-2.5,avatar.velocity.y-dt*1.35)
	if axis.length()>.01 and (avatar.is_on_floor() or absf(avatar.velocity.y)<.05) and avatar.test_move(avatar.transform,travel.normalized()*.012):
		var book_zone:=foot.y>1.25 and absf(foot.z-.62)<.55 and foot.x>-1.95 and foot.x<.22
		var step:=.34 if book_zone else .027
		var forward:=travel.normalized()*(.075 if book_zone else .025)
		var dest:Vector3=foot+forward+travel*dt
		var top:=surface_ray(dest+Vector3.UP*step,dest-Vector3.UP*.002)
		if not top.is_empty() and top.normal.y>.56:
			var lift:float=top.position.y-foot.y+.008
			if lift>.001 and not avatar.test_move(avatar.transform,Vector3.UP*lift):
				var raised:=avatar.transform.translated(Vector3.UP*lift)
				if not avatar.test_move(raised,forward+travel*dt):avatar.position.y+=lift
	avatar.move_and_slide()
	avatar.position = avatar.position.clamp(STUDY_BOUNDARY.MINIMUM, STUDY_BOUNDARY.MAXIMUM)
	p=Vector2(avatar.position.x,avatar.position.z)
	height=0 if avatar.is_on_floor() else .02
	if axis.length()>.02:
		model.rotation.y=lerp_angle(model.rotation.y,atan2(travel.x,travel.z),minf(1,dt*12))
	var airborne := not avatar.is_on_floor()
	aerial.target_strength = 1.0 if airborne else 0.0
	aerial.target_wind = avatar.velocity.rotated(Vector3.UP, -model.rotation.y)
	if not airborne and axis.length() > .02:
		play("Run" if sprint else "Walk")
	elif anim and anim.is_playing():
		anim.stop()
		skeleton.reset_bone_poses()
	refresh_walk()
func _process(dt):
	if mode=="intro":
		page_time+=dt
		picture.pivot_offset=picture.size*0.5
		picture.scale=Vector2.ONE*(1.0+0.032*smoothstep(0,4.5,page_time))
		tide_mat.set_shader_parameter("stage",minf(1,page_time/1.8))
		dissolve.modulate.a=1.0-smoothstep(.72,1.12,page_time)
		reel.clock=intro_page*3.5+page_time
		reel.queue_redraw()
		if page_time>=3.5:advance_intro()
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
	if mode in ["entering_minigame", "leaving_minigame"]:
		return
	if mode == "wake":
		update_descent(dt)
	if viewing_window:
		camera.position = camera.position.lerp(STUDY_WINDOW.VIEW_POSITION, 1.0 - exp(-dt * 10))
		var direction := camera.position.direction_to(STUDY_WINDOW.VIEW_TARGET)
		var facing := Basis.looking_at(direction)
		camera.basis = camera.basis.slerp(facing, 1.0 - exp(-dt * 9))
		return
	var wide:=overview and mode=="walk"
	var target:=avatar.position+Vector3.UP*.038
	if mode == "wake":target = model.global_position + Vector3.UP*.043
	var aim:=target if not wide else Vector3(-.35,1.35,.51)
	var offset:=Vector3(.018,.135,.245) if not wide else Vector3(.20,2.35,3.85)
	if mode == "walk":
		offset = orbit_offset(offset)
	elif mode == "wake":
		var t := wake / DESCENT_DURATION
		var angle := lerpf(-.40,.0,smoothstep(.12,.98,t))
		offset = Vector3(.018,lerpf(.106,.135,t),lerpf(.395,.245,smoothstep(.08,.96,t))).rotated(Vector3.UP,angle)
		if wake <= dt:
			camera.position = clear_camera_point(aim, aim + offset)
	if mode=="title":
		aim=avatar.position+Vector3(-.015,-.018,0)
		offset=Vector3(.048,.092,.138)
	follow_camera(aim,offset,dt,wide)
	var goal:Vector2=SPOTS[mini(stage,2)]
	marker.position=Vector3(goal.x,floor_at(goal)+.063+.008*sin(time*3),goal.y)
	marker.visible=mode=="walk"
	minimap.visible=mode=="walk"
	if minimap.visible:
		minimap.update_position(avatar.position,model.rotation.y,goal,minimap_level())
func update_descent(dt: float) -> void:
	wake = minf(wake + dt, DESCENT_DURATION)
	var t := wake / DESCENT_DURATION
	var drift := 1.0 - smoothstep(.07,.76,t)
	var fall := .62 * drift
	var sway := sin(PI * clampf(t/.76,0.0,1.0))
	var absorb := sin(PI * smoothstep(.75,.98,t))
	var velocity_y := (fall - model.position.y) / maxf(dt,.001)
	model.position = Vector3(-.079*drift+.047*sway,fall,.046*drift-.036*sway)
	model.rotation = Vector3(.045*absorb,lerpf(-.42,.48,smoothstep(0.02,.94,t)),.115*drift-.062*sway)
	aerial.target_strength = 1.0 - smoothstep(.69,.93,t)
	aerial.target_wind = Vector3(.07*sway,velocity_y,.12*drift)
	aerial.landing = .74*absorb
	aerial.descent = t
	landing_fx.descend(model.global_position,avatar.global_position,t)
	if t >= 1.0:
		model.position = Vector3.ZERO
		model.rotation = Vector3(0,.48,0)
		aerial.target_strength = 0.0
		aerial.target_wind = Vector3.ZERO
		aerial.landing = 0.0
		aerial.descent = -1.0
		mode = "walk"
		refresh()


func orbit_offset(offset: Vector3) -> Vector3:
	var flat := Vector3(offset.x,0,offset.z).normalized().rotated(Vector3.UP,orbit_yaw)
	var elevation := atan2(offset.y,Vector2(offset.x,offset.z).length()) + orbit_tilt
	elevation = clampf(elevation,-.14,1.18)
	return (flat*cos(elevation) + Vector3.UP*sin(elevation))*offset.length()


func handle_orbit(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		orbit_started = Time.get_ticks_msec() if event.pressed else -1
		return true
	if event is InputEventMouseMotion and orbit_started >= 0:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			orbit_started = -1
			return false
		if Time.get_ticks_msec() - orbit_started >= ORBIT_HOLD_MS:
			orbit_yaw = wrapf(orbit_yaw - event.relative.x*.007,-PI,PI)
			orbit_tilt = clampf(orbit_tilt + event.relative.y*.0055,-.59,.63)
		return true
	return false


func follow_camera(aim:Vector3,offset:Vector3,dt:float,wide:bool):
	var eye_line:=aim+Vector3.UP*(.032 if mode=="walk" and not wide else 0.)
	var wanted:=clear_camera_point(eye_line,aim+offset)
	if not wide and wanted.distance_to(aim)<.21:
		for angle in [0,42,-42,85,-85,135,-135,180]:
			var shoulder:=offset.rotated(Vector3.UP,deg_to_rad(angle))+Vector3.UP*.115
			var candidate:=clear_camera_point(eye_line,aim+shoulder)
			if candidate.distance_to(aim)>wanted.distance_to(aim):
				wanted=candidate
			if wanted.distance_to(aim)>.26:break
	var next:=camera.position.lerp(wanted,1-exp(-dt*8))
	next=clear_camera_point(eye_line,next)
	# A close obstruction must not put the camera inside the character.
	if next.distance_to(aim)<.19 and wanted.distance_to(aim)>next.distance_to(aim):
		next=wanted
	camera.position=next
	if camera.position.distance_to(aim)>.001:
		camera.look_at(aim)

func clear_camera_point(from:Vector3,to:Vector3)->Vector3:
	to = to.clamp(STUDY_BOUNDARY.MINIMUM + Vector3.ONE*.012, STUDY_BOUNDARY.MAXIMUM - Vector3.ONE*.012)
	var obstruction:=surface_ray(from,to,5)
	if obstruction.is_empty():return to
	return obstruction.position+(from-to).normalized()*.012

func near_study_window() -> bool:
	return avatar.position.z < -2.55 and absf(avatar.position.x - STUDY_WINDOW.VIEW_POSITION.x) < 2.04

func set_window_view(enabled: bool) -> void:
	viewing_window = enabled
	window_exit.visible = enabled
	window_vignette.visible = enabled
	hud.visible = not enabled
	if enabled:
		orbit_started = -1
		aerial.target_strength = 0.0
		aerial.target_wind = Vector3.ZERO
		avatar.velocity = Vector3.ZERO
		dy = 0
		marker.hide()
		play("Idle")
	else:
		refresh_walk()

func refresh_walk():
	var g:Vector2=SPOTS[mini(stage,2)]
	var d:=g-p
	var dir:="←" if d.x<0 else "→"
	if abs(d.y)>.07:dir+="远" if d.y<0 else "近"
	title.text="卷中精灵　·　"+str(NAMES[mini(stage,2)])+"　"+dir
	hint.text=("E　观中墨影" if stage==0 else ("E　书香旧物" if stage==1 else "E　触碰物证")) if d.length()<.14 else "WASD 移动　Shift 跑　空格 跳　F 飞升　左键长按拖动视角　Tab 俯瞰"
	if near_study_window():
		hint.text = "V　望向窗外　　 WASD 移动　　F 飞升"
func refresh():
	update_story()
	card.position=Vector2(0,510 if mode=="walk" else 360)
	card.size=Vector2(1080,248)
	title.position=card.position+Vector2(35,14)
	copy.position=card.position+Vector2(35,59)
	hint.position=Vector2(35,566)
	copy.visible=mode!="walk"
	diagram.visible=false
	diagram.slots=picked
	dust.visible=mode in ["memory","end"]
	if dust.visible:dust.elapsed=0
	match mode:
		"title":
			title.text="守望 · 永昌　｜　书页初醒"
			copy.text="我写过沈知微的每一步，却没写过她如何醒来。纸上的一横墨迹，此刻竟比我的手掌还宽。"
			hint.text="Enter　从书里醒来"+("　　 C　续读" if FileAccess.file_exists(SAVE) else "")
		"wake":
			title.text="序　·　纸间"
			copy.text="我轻轻落在书页上。桌边那盏灯，高得像一座楼。"
			hint.text="系统　靠近物件后按 E，寻找原稿之外的记忆。"
		"walk":refresh_walk()
		"puzzle":
			if stage==1:
				title.text="龙湾渡笺　｜　循潮痕补全航记"
				copy.text="原稿只写了上船。按线索复原之前的次序：箱盖内侧有拆钉痕，板两端留绳痕，湿鞋印盖在绳痕上。\n1　踏板登舟　　 2　解下箱盖　　 3　系板过水"
				hint.text="依序按数字　已选 "+str(picked)+"　　Backspace 撤回　 "+notice
			else:
				title.text="宫灯留影　｜　未寄出的三个字"
				copy.text="🤟  我爱你　｜　掌心朝前，伸出拇指、食指和小指，收起中指、无名指，做出“我爱你”的手势，让光点找到顾清辞。"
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
	if stage < 2:
		mode = "tide_dialogue"
		update_story()
		hud.hide()
		var scene := TIDE_DIALOGUE.instantiate()
		if stage == 1:
			scene.use_bookshelf_memory()
		story_layer.add_child(scene)
		scene.finished.connect(func():
			scene.queue_free()
			complete_memory())
		return
	mode = "memory"
	refresh()

func complete_memory():
	stage += 1
	save_page()
	mode = "end" if stage == 3 else "walk"
	refresh()

func open_book_minigame():
	if is_instance_valid(memory_bloom) or is_instance_valid(match3):
		return
	mode = "entering_minigame"
	orbit_started = -1
	var focus := camera.unproject_position(marker.global_position)
	play_memory_bloom(focus, show_book_minigame, true)

func show_book_minigame():
	$StudyMusic.stream_paused=true
	mode="match3"
	hud.hide()
	marker.hide()
	var scene: PackedScene
	var game_id: String
	if stage==0:
		scene=preload("res://scenes/minigames/match3_inkstone/Match3Inkstone.tscn")
		game_id="match3_inkstone"
	else:
		scene=preload("res://scenes/minigames/link_bookshelf/LinkBookshelf.tscn")
		game_id="link_bookshelf"
	match3=scene.instantiate()
	var game=match3
	game.game_finished.connect(func(id,success):
		if id==game_id and success and not is_instance_valid(memory_bloom):
			mode = "leaving_minigame"
			play_memory_bloom(game.grid.get_global_rect().get_center(), func():
				close_match3()
				reveal()))
	game.game_exited.connect(func(_id):close_match3())
	story_layer.add_child(game)

func play_memory_bloom(focus: Vector2, swap_scene: Callable, entering := false) -> void:
	var bloom := MEMORY_BLOOM.new()
	memory_bloom = bloom
	bloom.completed.connect(func(): memory_bloom = null)
	add_child(bloom)
	bloom.begin(focus, swap_scene, entering)

func close_match3():
	$StudyMusic.stream_paused=false
	if is_instance_valid(match3):
		match3.hide()
		match3.queue_free()
		match3=null
	mode="walk"
	refresh()

func _input(event):
	if is_instance_valid(memory_bloom):
		get_viewport().set_input_as_handled()
		return
	if mode == "walk" and not viewing_window and handle_orbit(event):
		get_viewport().set_input_as_handled()
		return
	if viewing_window:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_V, KEY_ESCAPE]:
			set_window_view(false)
		return
	if mode=="match3":
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
			close_match3()
			get_viewport().set_input_as_handled()
		return
	var click:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
	if click and mode not in ["intro","memory","end","title"]:return
	if not click and (not event is InputEventKey or not event.pressed or event.echo):return
	var k=KEY_ENTER if click else event.keycode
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
			if k == KEY_V and near_study_window():
				set_window_view(true)
				return
			if k==KEY_TAB:overview=not overview
			if k==KEY_SPACE:dy=maxf(1.12,avatar.velocity.y+.38)
			if k==KEY_E and stage<SPOTS.size() and p.distance_to(SPOTS[stage])<.14:
				if stage<2:
					open_book_minigame()
					return
				mode="puzzle"
				picked=[]
				notice=""
				refresh()
		"puzzle":
			if k==KEY_ESCAPE:
				stop_camera()
				mode="walk"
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
				complete_memory()
		"end":
			if k==KEY_ENTER:
				mode="cover"
				get_tree().get_first_node_in_group("cover_menu").show()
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

