extends Node3D
const SCENES = [preload("res://art/scene0.png"),preload("res://art/scene1.png"),preload("res://art/scene2.png")]
const SPOTS = [Vector3(-5,0,-1.2),Vector3(0,0,1.35),Vector3(5,0,-1.2)]
var heroine := Sprite3D.new()
var scholar := Sprite3D.new()
var camera := Camera3D.new()
var floor_shadow := MeshInstance3D.new()
var background := Sprite3D.new()
var furniture := Node3D.new()
var motion := 0.0

func material(color:String)->StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	return mat

func block(parent:Node3D,pos:Vector3,dimensions:Vector3,color:String):
	var piece := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	piece.mesh = box
	piece.material_override = material(color)
	piece.position = pos
	parent.add_child(piece)
	return piece

func _ready():
	add_child(background)
	background.position = Vector3(0,3,-6)
	background.pixel_size = 0.013
	add_child(furniture)
	var platform = block(self,Vector3(0,-0.21,0),Vector3(30,0.4,6),"697a70")
	var grain := FastNoiseLite.new()
	grain.frequency = 0.09
	var grain_texture := NoiseTexture2D.new()
	grain_texture.noise = grain
	grain_texture.seamless = true
	var palette := Gradient.new()
	palette.colors = PackedColorArray([Color("#3f504c"),Color("#9b9783")])
	grain_texture.color_ramp = palette
	platform.material_override.albedo_color = Color.WHITE
	platform.material_override.albedo_texture = grain_texture
	platform.material_override.uv1_scale = Vector3(6,2,1)
	for i in range(-11,12):
		block(self,Vector3(i,-0.004,0),Vector3(0.015,0.01,6),"495f59")
	for x in [-10,-3,3,10]:
		block(self,Vector3(x,2,-2.9),Vector3(0.15,4,0.15),"384e47")
	block(self,Vector3(0,4,-2.9),Vector3(22,0.17,0.22),"344a44")
	for actor in [heroine,scholar]:
		add_child(actor)
		actor.pixel_size = 0.009
		actor.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		actor.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	heroine.texture = preload("res://art/shen.png")
	scholar.texture = preload("res://art/gu.png")
	add_child(floor_shadow)
	var oval := SphereMesh.new()
	floor_shadow.mesh = oval
	floor_shadow.scale = Vector3(0.55,0.016,0.3)
	floor_shadow.material_override = material("4e6259")
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.6
	camera.current = true
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-50,-28,0)
	light.light_energy = 0.9
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#b3c5bc")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e6e7df")
	env.ambient_light_energy = 0.85
	camera.environment = env

func set_chapter(ch:int):
	background.texture = SCENES[ch]
	background.scale = Vector3(32.0/(background.texture.get_width()*background.pixel_size),12.0/(background.texture.get_height()*background.pixel_size),1)
	for item in furniture.get_children():
		furniture.remove_child(item)
		item.queue_free()
	for i in 3:
		var p:Vector3 = SPOTS[i]
		if ch==0 and i==0:
			var basin := MeshInstance3D.new()
			var rim := TorusMesh.new()
			rim.inner_radius = 0.23
			rim.outer_radius = 0.33
			basin.mesh = rim
			basin.material_override = material("a88b5c")
			basin.position = p+Vector3.UP*0.14
			furniture.add_child(basin)
		elif ch==1 and i==0:
			block(furniture,p+Vector3.UP*0.48,Vector3(0.32,0.96,0.3),"70583d")
			block(furniture,p+Vector3.UP*0.74,Vector3(0.34,0.06,0.32),"cfb589")
		else:
			for x in [-0.51,0.51]:
				for z in [-0.21,0.21]:
					block(furniture,p+Vector3(x,0.33,z),Vector3(0.08,0.66,0.08),"69503b")
			block(furniture,p+Vector3.UP*0.69,Vector3(1.35,0.1,0.68),"80654d")
			block(furniture,p+Vector3.UP*0.755,Vector3(0.62,0.03,0.33),"cab68b" if ch!=1 else "99815f")

func pose(p:Vector3,direction:Vector2,dt:float,memory:bool):
	motion += direction.length()*dt*9
	heroine.position = p+Vector3.UP*(1.04+absf(sin(motion))*0.035)
	floor_shadow.position = p
	if direction.x!=0: heroine.flip_h = direction.x<0
	scholar.visible = memory
	scholar.position = p+Vector3(1.3,1.06,-0.5)
	scholar.flip_h = true
	var center := Vector3(clampf(p.x,-5.5,5.5),1.45,0)
	camera.position = center+Vector3(0,3.4,11)
	camera.look_at(center)
