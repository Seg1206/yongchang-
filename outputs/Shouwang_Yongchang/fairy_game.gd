extends Node3D
const ROOM_COLLISION=preload("res://models/courtyard.glb")
const ROOM=preload("res://models/study_detail/study.glb")
const ARCHITECTURE := preload("res://models/study_detail/architecture.glb")
const LEGACY_WALL := "Warm plaster"
const STUDY_BOUNDARY := preload("res://study_boundary.gd")
const STUDY_WINDOW := preload("res://study_window.gd")
const MEMORY_BLOOM := preload("res://scripts/minigames/match3/MemoryBloom.gd")
const GU_MEMORY := preload("res://art/ui/gu_memory.png")
const TIDE_DIALOGUE := preload("res://TideDialogue.tscn")
const ENDING_ART := preload("res://art/story/ending_hd.png")
const DialogueFrame := preload("res://scripts/DialogueFrame.gd")
const MEMORY_STORIES := preload("res://scenes/memory_stories/MemoryStories.tscn")
const STORY_BY_GAME := {
	"link_bookshelf": "letter",
	"memory_lantern": "lantern",
	"tetris_fort": "peach",
}
const RELIEF_SHADER := preload("res://models/study_detail/timber_relief.gdshader")
const BROCADE_SHADER := preload("res://models/study_detail/peach_brocade.gdshader")
const BROCADE_PATTERN := preload("res://models/study_detail/study_brocade_peach.png")
const BROCADE_EMBROIDERY := preload("res://models/study_detail/study_peach_embroidery.png")
const STUDY_LIGHTING := preload("res://study_lighting.gd")
const RELIEF_TIMBERS := ["Daybed | recessed walnut heartwood", "Daybed | polished carved rim",
	"Daybed | raised orchard branches", "Daybed | warm carved pearwood", "Daybed | cinnamon carved pearwood",
	"Furniture | carved walnut joinery", "Furniture | warm varnished molding"]
const FAIRY=preload("res://models/hero_full/hero.glb")
const SPOTS := [Vector2(-4.22, -2.968), Vector2(3.59, -1.48), Vector2(6.85, 1.04), Vector2(0.94, 0.92)]
const SUPPORT_LEVELS := [1.095, 0.799, 0.0, 1.28]
const NAMES := ["书架第二层 · 渡笺", "罗汉榻坐垫 · 潮声", "侧门 · 筑城", "书桌桌面 · 雨痕"]
const GAME_PROMPTS := ["书香旧物","灯影翻牌","俄罗斯方块","观中墨影"]
const MINIGAMES := [
	preload("res://scenes/minigames/link_bookshelf/LinkBookshelf.tscn"),
	preload("res://scenes/minigames/memory_lantern/MemoryLantern.tscn"),
	preload("res://scenes/minigames/tetris_fort/TetrisFort.tscn"),
	preload("res://scenes/minigames/match3_inkstone/Match3Inkstone.tscn"),
]
const CHAPTER_TRACKS: Array[AudioStreamOggVorbis] = [
	preload("res://audio/minigames/story_letter.ogg"),
	preload("res://audio/minigames/story_lantern.ogg"),
	preload("res://audio/minigames/story_peach.ogg"),
	preload("res://audio/minigames/story_tide.ogg"),
]
const SAVE="user://fairy_book.cfg"
const SAVE_ORDER_VERSION := 2
const LEGACY_STAGES := [0, 0, 1, 1, 4]
@onready var ending_layer: CanvasLayer = $EndingLayer
@onready var ending_video: VideoStreamPlayer = $EndingLayer/Background/Frame/Video

var stage:=0
var mode:="cover"
var story:=ColorRect.new()
var picture:=TextureRect.new()
var story_layer:=CanvasLayer.new()
var story_hint:=Label.new()
var narration := DialogueFrame.new()
var narrator := Label.new()
var narration_text := Label.new()
var narration_prompt := Label.new()

var transition_particles:=preload("res://transition_particles.gd").new()
var reel:=preload("res://memory_reel.gd").new()
const FAIRY_SCALE:=.060
var minimap:=preload("res://study_minimap.gd").new()
var study_guide := preload("res://study_guide.gd").new()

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
	story_layer.add_child(transition_particles)
	transition_particles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	story.add_child(reel)
	reel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reel.finished.connect(finish_prologue)
	story.add_child(story_hint)
	story_hint.position=Vector2(16,12)
	story_hint.add_theme_font_override("font",font)
	story_hint.add_theme_constant_override("outline_size",5)
	story_hint.add_theme_color_override("font_outline_color",Color("#352525"))
	narration.mount(story_layer)
	narrator.add_theme_font_override("font", font)
	narrator.add_theme_font_size_override("font_size", 22)
	narration.fit(narrator, DialogueFrame.NAME)
	narration.style_name(narrator)
	narration.fit(narration_text, Rect2(0.089, 0.369, 0.803, 0.311))
	narration.fit(narration_prompt, Rect2(0.089, 0.674, 0.79, 0.108))
	for label in [narration_text, narration_prompt]:
		label.add_theme_font_override("font", font)
		label.add_theme_color_override("font_color", DialogueFrame.INK)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	narration_text.add_theme_font_size_override("font_size", 21)
	narration_prompt.add_theme_font_size_override("font_size", 15)
	narration.hide()

func update_story():
	var opening := mode in ["intro", "intro_transition"]
	var ending := mode == "end"
	reel.visible = opening
	picture.visible = ending
	story_hint.visible = ending
	hud.visible = mode != "wake" and not opening
	story.visible = opening or ending
	if not story.visible:
		return
	story.modulate = Color.WHITE
	if ending and picture.texture != ENDING_ART:
		transition_particles.burst("page")
		picture.texture = ENDING_ART
	story_hint.text = "点击或按 Enter 合卷"

func finish_prologue() -> void:
	if mode != "intro":
		return
	mode = "intro_transition"
	var focus := get_viewport().get_visible_rect().size * Vector2(.70,.49)
	play_memory_bloom(focus, awaken_in_study)

func awaken_in_study() -> void:
	mode = "wake"
	wake = 0.0
	reset_pose()
	refresh()
var avatar:=CharacterBody3D.new()
var model:Node3D
var camera:=Camera3D.new()
var skeleton: Skeleton3D
var aerial := preload("res://fairy_air_motion.gd").new()
var landing_fx := preload("res://fairy_landing_fx.gd").new()
const DESCENT_DURATION := 3.24
const FLIGHT_DELAY := preload("res://fairy_air_motion.gd").LIFT_DELAY
const LANDING_TIME := 0.64
const ORBIT_HOLD_MS := 145
var flight_age := -1.0
var touchdown_age := -1.0
var flew := false
var orbit_started := -1
var orbit_yaw := 0.0
var orbit_tilt := 0.0
var anim:AnimationPlayer
var marker:=Node3D.new()
var supports := {}
var study_lighting := STUDY_LIGHTING.new()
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
	var architecture := ARCHITECTURE.instantiate()
	architecture.name = "StudyArchitecture"
	add_child(architecture)
	var exterior := STUDY_WINDOW.new()
	exterior.name = "StudyWindowView"
	add_child(exterior)
	var room=ROOM.instantiate()
	add_child(room)
	var retired_wall := StandardMaterial3D.new()
	retired_wall.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	retired_wall.albedo_color = Color.TRANSPARENT
	var carpet := ShaderMaterial.new()
	carpet.shader = BROCADE_SHADER
	carpet.set_shader_parameter("pattern", BROCADE_PATTERN)
	carpet.set_shader_parameter("sprig", BROCADE_EMBROIDERY)
	for node in room.find_children("*","MeshInstance3D",true,false):
		if node.mesh==null:continue
		for i in node.mesh.get_surface_count():
			var material=node.mesh.surface_get_material(i)
			if material is StandardMaterial3D:
				var bough_material := STUDY_WINDOW.bough_material(material.resource_name)
				if material.resource_name == LEGACY_WALL:
					node.set_surface_override_material(i, retired_wall)
				elif material.resource_name == "Carpet | peach silk flat weave":
					node.set_surface_override_material(i, carpet)
				elif bough_material:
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
	env.ambient_light_color=Color("#e8edf4")
	env.ambient_light_energy=0.28
	env.ambient_light_sky_contribution=0.0
	camera.environment=env
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	study_lighting.name = "StudyLighting"
	add_child(study_lighting)
	add_child(marker)
	study_guide.name = "StudyGuide"
	add_child(study_guide)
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
func reset_pose():
	orbit_started = -1
	orbit_yaw = 0.0
	orbit_tilt = 0.0
	clear_flight()
	avatar.velocity = Vector3.ZERO
	avatar.position=Vector3(p.x,floor_at(p),p.y)
	model.position.y=.017
	model.rotation=Vector3(0,.48,0)
	if anim:
		anim.stop()
		skeleton.reset_bone_poses()
	camera.position=avatar.position+Vector3(.057,.078,.154)
	camera.look_at(avatar.position+Vector3.UP*.022)

func clear_flight() -> void:
	flight_age = -1.0
	touchdown_age = -1.0
	flew = false
	aerial.clear()
	landing_fx.reset()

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

func spot_height(index: int) -> float:
	if supports.has(index):
		return supports[index]
	var point: Vector2 = SPOTS[index]
	var expected := Vector3(point.x, SUPPORT_LEVELS[index], point.y)
	# Select the intended shelf or cushion even when other pieces are stacked above it.
	var hit := surface_ray(expected + Vector3.UP * 0.072, expected - Vector3.UP * 0.075, 5)
	if not hit.is_empty() and hit.normal.y > 0.57:
		supports[index] = float(hit.position.y)
		return supports[index]
	return expected.y

func spot_anchor(index: int) -> Vector3:
	var point: Vector2 = SPOTS[index]
	return Vector3(point.x, spot_height(index), point.y)

func at_minigame_spot(index: int) -> bool:
	return p.distance_to(SPOTS[index]) < 0.23 and absf(avatar.position.y - spot_height(index)) < 0.12

func add_room_collision(node:MeshInstance3D):
	var faces:=PackedVector3Array()
	var fabric_faces:=PackedVector3Array()
	for surface in node.mesh.get_surface_count():
		var material:=node.mesh.surface_get_material(surface)
		if material and material.resource_name in [LEGACY_WALL,"Incense | translucent","Cherry petals","Ivory petals"]:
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
	if at.y > 0.25 and at.x >= -6.4 and at.x <= -0.76 and at.z >= -3.66 and at.z <= -2.78:
		return "书架"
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
	var started_on_floor := avatar.is_on_floor()
	if fly:
		var before := flight_age
		if before < 0.0:
			flight_age = 0.0 if started_on_floor else FLIGHT_DELAY * 0.63
			touchdown_age = -1.0
		flight_age += dt
		if before < FLIGHT_DELAY and flight_age >= FLIGHT_DELAY:
			flew = true
			if started_on_floor:
				landing_fx.release(avatar.global_position)
	else:
		flight_age = -1.0
	avatar.velocity.x=travel.x
	avatar.velocity.z=travel.z
	if fly and flight_age >= FLIGHT_DELAY:
		var rise := smoothstep(FLIGHT_DELAY, FLIGHT_DELAY + 0.24, flight_age)
		avatar.velocity.y = move_toward(avatar.velocity.y, lerpf(0.16, 0.48, rise), dt * 3.6)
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
	var fall_speed := -avatar.velocity.y
	avatar.move_and_slide()
	avatar.position = avatar.position.clamp(STUDY_BOUNDARY.MINIMUM, STUDY_BOUNDARY.MAXIMUM)
	p=Vector2(avatar.position.x,avatar.position.z)
	height=0 if avatar.is_on_floor() else .02
	if axis.length()>.02:
		model.rotation.y=lerp_angle(model.rotation.y,atan2(travel.x,travel.z),minf(1,dt*12))
	var airborne := not avatar.is_on_floor()
	update_landing_state(dt, started_on_floor, airborne, fall_speed, axis.length() > 0.02)
	aerial.target_strength = 1.0 if airborne else (0.62 if fly else 0.0)
	aerial.target_wind = avatar.velocity.rotated(Vector3.UP, -model.rotation.y)
	aerial.flight = flight_age
	aerial.touchdown = touchdown_age / LANDING_TIME if touchdown_age >= 0.0 else -1.0
	if fly:
		landing_fx.fly(model.global_position, aerial.palms, avatar.velocity, flight_age, FLIGHT_DELAY)
	else:
		landing_fx.settle()
	if not airborne and not fly and axis.length() > .02:
		play("Run" if sprint else "Walk")
	elif anim and anim.is_playing():
		anim.stop()
		skeleton.reset_bone_poses()
	refresh_walk()

func update_landing_state(dt: float, started_on_floor: bool, airborne: bool, fall_speed: float, moving: bool) -> void:
	if airborne:
		touchdown_age = -1.0
		return
	if not started_on_floor and fall_speed > 0.19:
		touchdown_age = 0.0
		if flew:
			landing_fx.release(avatar.global_position)
	if touchdown_age >= 0.0:
		touchdown_age += dt * (1.75 if moving else 1.0)
		if touchdown_age >= LANDING_TIME:
			touchdown_age = -1.0
	if flight_age < 0.0:
		flew = false

func _process(dt):
	time+=dt
	poll_camera()
	if mode in ["entering_minigame", "leaving_minigame"]:
		return
	if mode == "wake":
		update_descent(dt)
	update_study_shadow()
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
		var angle := lerpf(-0.74, 0.0, smoothstep(0.22, 0.99, t))
		offset = Vector3(0.023, lerpf(0.069, 0.120, t), lerpf(0.282, 0.234, smoothstep(0.13, 0.96, t))).rotated(Vector3.UP,angle)
		if wake <= dt:
			camera.position = clear_camera_point(aim, aim + offset)
	if mode=="title":
		aim=avatar.position+Vector3(-.015,-.018,0)
		offset=Vector3(.048,.092,.138)
	follow_camera(aim,offset,dt,wide)
	var target_index := mini(stage,SPOTS.size()-1)
	var goal := spot_anchor(target_index)
	marker.position = goal + Vector3.UP * (0.063 + 0.008 * sin(time * 3.0))
	marker.visible=mode=="walk"
	minimap.visible=mode=="walk"
	if minimap.visible:
		study_guide.steer(dt, avatar.global_position, goal, target_index)
		minimap.update_guide(study_guide.global_position,study_guide.intensity,study_guide.lotus)
		minimap.update_position(avatar.position,model.rotation.y,goal,minimap_level(),NAMES[target_index].get_slice(" · ",0))
	else:
		study_guide.stop()

func update_study_shadow() -> void:
	if mode not in ["wake", "walk"] or viewing_window:
		study_lighting.contact.hide()
		return
	var feet := model.global_position
	var support := surface_ray(feet + Vector3.UP * 0.025, feet - Vector3.UP * 0.49)
	study_lighting.update_contact(feet, support)
func update_descent(dt: float) -> void:
	wake = minf(wake + dt, DESCENT_DURATION)
	var t := wake / DESCENT_DURATION
	var drift := 1.0 - smoothstep(0.05, 0.77, t)
	var fall := 0.60 * drift + 0.012 * sin(PI * smoothstep(0.07, 0.34, t))
	var sway := sin(PI * clampf(t / 0.77, 0.0, 1.0))
	var absorb := smoothstep(0.73, 0.82, t) * (1.0 - smoothstep(0.83, 0.98, t))
	var velocity_y := (fall - model.position.y) / maxf(dt,.001)
	model.position = Vector3(-0.086 * drift + 0.058 * sway, fall, 0.057 * drift - 0.041 * sway)
	model.rotation = Vector3(0.056 * absorb, lerpf(-0.50, 0.48, smoothstep(0.04, 0.94, t)), 0.132 * drift - 0.096 * sway)
	aerial.target_strength = 1.0 - smoothstep(0.70, 0.94, t)
	aerial.target_wind = Vector3(0.09 * sway, velocity_y, 0.14 * drift)
	aerial.descent = t
	landing_fx.descend(model.global_position, avatar.global_position, aerial.palms, t)
	if t >= 1.0:
		model.position = Vector3.ZERO
		model.rotation = Vector3(0,.48,0)
		aerial.clear()
		landing_fx.settle()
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
	var margin := Vector3(.15,.04,.11)
	to = to.clamp(STUDY_BOUNDARY.MINIMUM + margin, STUDY_BOUNDARY.MAXIMUM - margin)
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
		clear_flight()
		avatar.velocity = Vector3.ZERO
		dy = 0
		marker.hide()
		study_guide.stop()
		play("Idle")
	else:
		refresh_walk()

func refresh_walk():
	var index := mini(stage,SPOTS.size()-1)
	var g:Vector2=SPOTS[index]
	var d:=g-p
	var dir := ("←" if d.x < 0.0 else "→") if absf(d.x) > 0.075 else ""
	if abs(d.y)>.07:dir+="远" if d.y<0 else "近"
	var rise := spot_height(index) - avatar.position.y
	if absf(rise) > 0.15:
		dir += " ↑" if rise > 0.0 else " ↓"
	title.text="卷中精灵　·　"+str(NAMES[index])+"　"+dir
	hint.text=("E　"+GAME_PROMPTS[index]) if at_minigame_spot(index) else "WASD 移动　Shift 跑　空格 跳　长按 F 飞升　左键长按拖动视角　Tab 俯瞰"
	if near_study_window():
		hint.text = "V　望向窗外　　 WASD 移动　　F 飞升"
func refresh():
	update_story()
	narration.visible = mode in ["title", "end"]
	card.visible = not narration.visible
	title.visible = not narration.visible
	hint.visible = not narration.visible
	card.position=Vector2(0,510 if mode=="walk" else 360)
	card.size=Vector2(1080,248)
	title.position=card.position+Vector2(35,14)
	copy.position=card.position+Vector2(35,59)
	hint.position=Vector2(35,566)
	copy.visible=mode!="walk" and not narration.visible
	diagram.visible=false
	diagram.slots=picked
	dust.visible=mode=="end"
	if dust.visible:dust.elapsed=0
	match mode:
		"title":
			title.text="守望 · 永昌　｜　书页初醒"
			copy.text="我写过沈知微的每一步，却没写过她如何醒来。纸上的一横墨迹，此刻竟比我的手掌还宽。"
			hint.text="Enter　从书里醒来"+("　　 C　续读" if FileAccess.file_exists(SAVE) else "")
		"wake":
			title.text="序　·　纸间"
			copy.text="是沈家的书房。顾清辞，你从前总坐在那张椅子上。"
			hint.text="卷中指引　靠近星光后按 E，拾回旧物中的记忆。"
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
		"end":
			title.text="卷末　·　原稿之外"
			copy.text="我把那三个字留在灯下。这一次，从书里回答他的人，是我。"
			hint.text="Enter　合卷"
	if narration.visible:
		narrator.text = "沈知微" if mode == "end" else "旁白"
		narration_text.text = title.text + "\n" + copy.text
		narration_prompt.text = hint.text
	if mode == "end":
		play_ending()

func play_ending() -> void:
	if ending_layer.visible or ending_video.stream == null:
		return
	ending_video.play()
	if ending_video.is_playing():
		$StudyMusic.stream_paused = true
		ending_layer.show()

func finish_ending() -> void:
	ending_video.stop()
	ending_layer.hide()
	$StudyMusic.stream_paused = false
	mode = "cover"
	get_tree().get_first_node_in_group("cover_menu").show()
	refresh()

func save_page():
	var cfg:=ConfigFile.new()
	cfg.set_value("page","stage",stage)
	cfg.set_value("page","order_version",SAVE_ORDER_VERSION)
	cfg.save(SAVE)
func read_saved_stage(cfg: ConfigFile) -> int:
	var progress := clampi(cfg.get_value("page", "stage", 0), 0, MINIGAMES.size())
	if cfg.get_value("page", "order_version", 1) < SAVE_ORDER_VERSION:
		return LEGACY_STAGES[progress]
	return progress

func reveal(game_id := "memory_lantern"):
	stop_camera()
	mode = "tide_dialogue"
	update_story()
	hud.hide()
	if STORY_BY_GAME.has(game_id):
		var scene := MEMORY_STORIES.instantiate()
		scene.entry_story = STORY_BY_GAME[game_id]
		scene.story_completed.connect(finish_story.bind(scene, true))
		scene.exit_requested.connect(finish_story.bind(scene, false))
		story_layer.add_child(scene)
	else:
		var scene := TIDE_DIALOGUE.instantiate()
		scene.finished.connect(finish_story.bind(scene, true))
		story_layer.add_child(scene)

func finish_story(scene: Control, completed: bool) -> void:
	if is_instance_valid(memory_bloom):
		return
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	play_memory_bloom(get_viewport().get_visible_rect().get_center(), func():
		scene.hide()
		scene.queue_free()
		stop_chapter_music()
		if completed:
			complete_memory()
		else:
			mode = "walk"
			refresh())

func complete_memory():
	stage += 1
	save_page()
	mode = "end" if stage == MINIGAMES.size() else "walk"
	refresh()

func open_book_minigame():
	if is_instance_valid(memory_bloom) or is_instance_valid(match3):
		return
	mode = "entering_minigame"
	orbit_started = -1
	clear_flight()
	var focus := camera.unproject_position(marker.global_position)
	study_guide.stop()
	minimap.hide()
	start_chapter_music()
	play_memory_bloom(focus, show_book_minigame, true, GU_MEMORY)

func start_chapter_music() -> void:
	var track := CHAPTER_TRACKS[stage]
	track.loop = true
	$StudyMusic.stream_paused = true
	$ChapterMusic.stream = track
	$ChapterMusic.play()

func stop_chapter_music() -> void:
	$ChapterMusic.stop()
	$StudyMusic.stream_paused = false

func show_book_minigame():
	mode="match3"
	hud.hide()
	marker.hide()
	match3=MINIGAMES[stage].instantiate()
	var game=match3
	game.set_meta("chapter_music_managed", true)
	var game_id: String = game.get_game_id()
	game.game_finished.connect(func(id,success):
		if id==game_id and success and not is_instance_valid(memory_bloom):
			mode = "leaving_minigame"
			play_memory_bloom(minigame_focus(game), func():
				close_match3(true)
				reveal(game_id)))
	game.game_exited.connect(func(_id):exit_book_minigame())
	story_layer.add_child(game)

func minigame_focus(game: Control) -> Vector2:
	var board: Control = game.board_view if game.get_game_id() == "tetris_fort" else game.grid
	return board.get_global_rect().get_center()

func exit_book_minigame() -> void:
	if is_instance_valid(memory_bloom) or not is_instance_valid(match3):
		return
	mode = "leaving_minigame"
	play_memory_bloom(minigame_focus(match3), close_match3)

func play_memory_bloom(focus: Vector2, swap_scene: Callable, entering := false, memory: Texture2D = null) -> void:
	var bloom := MEMORY_BLOOM.new()
	memory_bloom = bloom
	bloom.completed.connect(func(): memory_bloom = null)
	add_child(bloom)
	bloom.begin(focus, swap_scene, entering, memory)

func close_match3(continue_to_story := false) -> void:
	if is_instance_valid(match3):
		match3.hide()
		match3.queue_free()
		match3=null
	if not continue_to_story:
		stop_chapter_music()
		mode="walk"
		refresh()

func _input(event):
	if ending_layer.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			finish_ending()
		return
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
			exit_book_minigame()
			get_viewport().set_input_as_handled()
		return
	if mode == "intro":
		handle_prologue_input(event)
		return
	var click:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
	if click and mode not in ["end","title"]:return
	if not click and (not event is InputEventKey or not event.pressed or event.echo):return
	var k=KEY_ENTER if click else event.keycode
	match mode:
		"title":
			if k==KEY_ENTER or k==KEY_C:
				stage=0
				if k==KEY_C:
					var cfg:=ConfigFile.new()
					if cfg.load(SAVE)==OK:stage=read_saved_stage(cfg)
				p=Vector2(-.44,.62)
				height=0
				dy=0
				wake=0
				reset_pose()
				mode=("end" if stage==MINIGAMES.size() else "wake") if k==KEY_C else "intro"
				if mode == "intro":
					reel.restart()
				refresh()
		"walk":
			if k == KEY_V and near_study_window():
				set_window_view(true)
				return
			if k==KEY_TAB:overview=not overview
			if k==KEY_SPACE:dy=maxf(1.12,avatar.velocity.y+.38)
			if k==KEY_E and stage<SPOTS.size() and at_minigame_spot(stage):
				open_book_minigame()
				return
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
		"end":
			if k==KEY_ENTER:
				finish_ending()

func handle_prologue_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: reel.select_page(reel.page - 1)
			MOUSE_BUTTON_WHEEL_DOWN: reel.select_page(reel.page + 1)
			_: return
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_UP: reel.select_page(reel.page - 1)
			KEY_RIGHT, KEY_DOWN, KEY_SPACE, KEY_ENTER: reel.advance()
			KEY_ESCAPE: reel.finish()
			_: return
	else:
		return
	get_viewport().set_input_as_handled()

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

