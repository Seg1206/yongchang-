extends CanvasLayer

signal completed

const ENTER_DURATION := 2.02
const STORY_DURATION := 2.38
const FRAGMENT_DURATION := 3.42
const HANDOFF := 0.5
const VEIL := preload("res://scripts/minigames/match3/MemoryBloom.gdshader")
const PETAL_COUNT := 44
const MOTE_COUNT := 180
var petal_shape := PackedVector2Array([
	Vector2(-1,0), Vector2(-.73,-.36), Vector2(-.24,-.54), Vector2(.23,-.48),
	Vector2(.74,-.25), Vector2(1,-.02), Vector2(.52,.31), Vector2(.08,.51),
	Vector2(-.39,.55), Vector2(-.79,.32)
])
var petal_fold := PackedVector2Array([
	Vector2(-1,0), Vector2(-.39,.55), Vector2(.08,.51), Vector2(.52,.31), Vector2(1,-.02),
	Vector2(.37,.05), Vector2(-.24,.11)
])

var wheel := Control.new()
var veil := ShaderMaterial.new()
var seeds := PackedVector4Array()
var origin_uv := Vector2(.5,.5)
var age := 0.0
var duration := STORY_DURATION
var from_study := false
var handoff: Callable
var memory_image: Texture2D


func begin(origin: Vector2, swap_scene: Callable, entering := false, memory: Texture2D = null) -> void:
	layer = 28
	handoff = swap_scene
	from_study = entering
	duration = ENTER_DURATION if entering else STORY_DURATION
	memory_image = memory
	if memory_image:
		duration = FRAGMENT_DURATION
	origin_uv = (origin / get_viewport().get_visible_rect().size).clamp(Vector2(.10,.12), Vector2(.90,.82))
	var wash := ColorRect.new()
	wash.material = veil
	veil.shader = VEIL
	veil.set_shader_parameter("center_uv", origin_uv)
	veil.set_shader_parameter("from_study", from_study)
	add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wheel)
	wheel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel.draw.connect(_draw_light)

	var rng := RandomNumberGenerator.new()
	rng.seed = 16019 if entering else 50291
	for i in PETAL_COUNT + MOTE_COUNT:
		seeds.append(Vector4(rng.randf(), rng.randf(), rng.randf(), rng.randf()))


func _process(dt: float) -> void:
	var last := age / duration
	age = minf(age + dt, duration)
	var t := age / duration
	veil.set_shader_parameter("progress", t)
	veil.set_shader_parameter("aspect", wheel.size.x / maxf(wheel.size.y, 1.0))
	if last < HANDOFF and t >= HANDOFF:
		handoff.call()
	wheel.queue_redraw()
	if age >= duration:
		completed.emit()
		queue_free()


func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _draw_light() -> void:
	var t := age / duration
	var center := wheel.size * origin_uv
	var unit := wheel.size.y / 608.0
	var bloom := smoothstep(.035,.24,t) * (1.0 - smoothstep(.52,.87,t))
	var radius := wheel.size.y * lerpf(.044, 1.24, smoothstep(.19,.77,t))
	var turn := t * 3.6
	if bloom > .001:
		wheel.draw_arc(center,radius,0,TAU,120,Color(1,.53,.35,.15*bloom),18.0*unit,true)
		wheel.draw_arc(center,radius,0,TAU,120,Color(1,.82,.57,.58*bloom),2.0*unit,true)
		wheel.draw_arc(center,radius*.86,0,TAU,120,Color(1,.73,.62,.30*bloom),1.0*unit,true)
		for i in 3:
			var start := turn + i*TAU/3
			wheel.draw_arc(center,radius*1.025,start,start+1.16,38,Color(1,.93,.76,.92*bloom),2.0*unit,true)
		for i in 4:
			var start := -turn*.62 + i*TAU/4
			wheel.draw_arc(center,radius*.72,start,start+.44,22,Color(1,.79,.76,.59*bloom),1.3*unit,true)

	if memory_image:
		_draw_memory(center, t, unit)
	for i in seeds.size():
		var seed := seeds[i]
		var petal := i < PETAL_COUNT
		var life := clampf((t - seed.w * .22) / .78, 0.0, 1.0)
		var opacity := smoothstep(.0,.19,life) * (1.0 - smoothstep(.55,1.0,life))
		if opacity <= .002:
			continue
		var angle := seed.x*TAU + life*(.84 + .92*seed.z)
		var pull := 1.0 - smoothstep(.03,.43,life)
		var scatter := smoothstep(.28,.99,life)
		var spread := .02 + scatter * (.29 + seed.y)
		if from_study:
			spread += pull * (.10 + seed.y*.73)
		else:
			spread += life * seed.z * .16
		var at := center + Vector2.from_angle(angle) * spread * wheel.size.y
		at += Vector2(.12,.23) * wheel.size.y * scatter*scatter
		if petal:
			_draw_petal(at, angle + life * lerpf(2.5,6.0,seed.w), seed, life, opacity, unit)
		else:
			_draw_star(at, seed, life, opacity, unit, i % 9 == 0)

func _draw_memory(source: Vector2, t: float, unit: float) -> void:
	var convergence := smoothstep(.06,.39,t)
	var center := source.lerp(wheel.size*Vector2(.5,.46),smoothstep(.05,.35,t))
	var appear := smoothstep(.13,.34,t)*(1.0-smoothstep(.50,.70,t))
	if appear > .002:
		var height := wheel.size.y*lerpf(.43,.75,convergence)
		var portrait := Vector2(height*memory_image.get_width()/memory_image.get_height(),height)
		var halo := center+Vector2(0,36*unit)
		wheel.draw_arc(halo,151*unit,t*4.0,t*4.0+TAU*.90,77,Color(1.0,.74,.42,.46*appear),1.5*unit,true)
		wheel.draw_arc(halo,160*unit,-t*3.0,-t*3.0+TAU*.72,64,Color(1.0,.85,.68,.25*appear),1.0*unit,true)
		wheel.draw_texture_rect(memory_image,Rect2(center-portrait*.5,portrait),false,Color(1,1,1,appear))
	var opacity := smoothstep(.03,.20,t)*(1.0-smoothstep(.46,.64,t))
	if opacity <= .002:
		return
	for i in 70:
		var seed := seeds[i]
		var angle := seed.x*TAU-convergence*3.7
		var far := lerpf(65.0,260.0,seed.z)*unit
		var gathered := lerpf(11.0,83.0,seed.y)*unit
		var spread := lerpf(far,gathered,convergence)
		var drift := Vector2.from_angle(angle)*spread*Vector2(.95,1.18)
		_draw_star(center+drift,seed,t,opacity,unit,i%7 == 0)

func _draw_petal(at: Vector2, angle: float, seed: Vector4, life: float, opacity: float, unit: float) -> void:
	var length := unit * lerpf(4.0,15.0,seed.z)
	var roll := .30 + .52*absf(sin(life*7.0+seed.y*TAU))
	wheel.draw_set_transform(at,angle,Vector2(length,length*roll))
	wheel.draw_colored_polygon(petal_shape,Color(1.0,.72+seed.y*.17,.76+seed.w*.16,opacity*.90))
	wheel.draw_colored_polygon(petal_fold,Color(.78,.36,.49,opacity*.68))
	wheel.draw_line(Vector2(-.88,.02),Vector2(.62,-.025),Color(1,.94,.87,opacity*.66),.05,true)
	wheel.draw_set_transform(Vector2.ZERO)


func _draw_star(at: Vector2, seed: Vector4, life: float, opacity: float, unit: float, sparkle: bool) -> void:
	var pulse := .46 + .54*absf(sin(seed.z*TAU+life*12.0))
	var light := opacity*pulse
	var radius := unit * lerpf(.65,2.25,seed.y)
	wheel.draw_circle(at, radius*2.6, Color(1,.65,.40,.20*light),true,-1,true)
	wheel.draw_circle(at, radius, Color(1,.87,.66,.86*light),true,-1,true)
	if sparkle:
		var ray := Vector2.from_angle(seed.w-.50)*radius*3.4
		wheel.draw_line(at-ray,at+ray,Color(1,.95,.85,light),unit,true)
		var cross := ray.orthogonal()*.71
		wheel.draw_line(at-cross,at+cross,Color(1,.94,.82,light),unit,true)
