extends Control

const POOL_SIZE := 32
const COLORS := [Color("#f7c276"), Color("#ffb4cd"), Color("#dba16d"), Color("#9be1e8"), Color("#ff9956"), Color("#82d4ed"), Color("#ffe297"), Color("#95edc8")]
var emitters: Array[CPUParticles2D] = []
var bursts: Array[Dictionary] = []
var cursor := 0
var elapsed := 0.0
var wave := -1.0
var victory := false
var icons: Array[Texture2D] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in POOL_SIZE:
		var emitter := CPUParticles2D.new()
		emitter.emitting = false
		emitter.one_shot = true
		emitter.explosiveness = 0.95
		emitter.lifetime = .66
		emitter.spread = 180
		emitter.initial_velocity_min = 28
		emitter.initial_velocity_max = 146
		emitter.scale_amount_min = 1
		emitter.scale_amount_max = 3
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.8),Color(1,1,1,0)])
		fade.offsets = PackedFloat32Array([0,.4,1])
		emitter.color_ramp = fade
		add_child(emitter)
		emitters.append(emitter)

func mark(points: PackedVector2Array, kind: int, rank: int, chain: int) -> void:
	bursts.append({"age":0., "points":points, "kind":kind, "rank":rank, "chain":chain})

func celebrate(center: Vector2) -> void:
	victory = true
	wave = 0
	for i in 8:
		mark(PackedVector2Array([center+Vector2.from_angle(i*TAU/8)*22]),1,5,4)

func clear() -> void:
	bursts.clear()
	wave = -1
	victory = false
	for emitter in emitters:
		emitter.emitting = false

func _process(dt: float) -> void:
	elapsed += dt
	if wave >= 0: wave += dt
	for n in range(bursts.size()-1,-1,-1):
		var burst := bursts[n]
		var old: float = burst.age
		burst.age += dt
		if old < .17 and burst.age >= .17:
			if burst.rank >= 5: wave = 0
			for point: Vector2 in burst.points:
				var emitter := emitters[cursor]
				cursor = (cursor+1)%POOL_SIZE
				emitter.position = point
				emitter.color = COLORS[burst.kind]
				emitter.amount = mini(64, 20+8*(burst.rank-3)+burst.chain*5)
				emitter.gravity = Vector2(0, 58 if burst.kind in [1,2,3] else -28)
				emitter.restart()
				emitter.emitting = true
		if burst.age >= .92: bursts.remove_at(n)
	queue_redraw()

func _draw() -> void:
	for i in 24:
		var point := Vector2(fposmod(i*.618+sin(elapsed*.35+i)*.04,1),fposmod(i*.387+elapsed*(.025+.013*sin(i)),1))*size
		draw_set_transform(point,i+elapsed*.45,Vector2(1,.55))
		draw_circle(Vector2.ZERO,2.1+i%4,Color(1,.61,.68,.16),true,-1,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for burst in bursts:
		var points: PackedVector2Array = burst.points
		var c: Color = COLORS[burst.kind]
		var age: float = burst.age
		if age < .23 and points.size()>1:
			draw_line(points[0],points[-1],Color(1,.76,.29,.23),8,true)
			draw_line(points[0],points[-1],Color("#fff0ba"),2,true)
		var u := clampf((age-.17)/.71,0,1)
		for point in points:
			var opacity := pow(1-u,2)
			draw_circle(point,12+31*u,Color(c,.23*opacity))
			draw_rect(Rect2(point-Vector2(28,23),Vector2(56,46)),Color(1,.83,.51,opacity),false,1.5)
			if burst.kind in [2,3,7] or burst.rank>=4:
				for ring in 2:
					draw_arc(point,10+u*42+ring*7,age*5,age*5+(TAU if burst.rank==3 else 4.3),32,Color(c,.72*opacity),1.4,true)
			if burst.kind==0 and icons.size()>0:
				draw_texture_rect(icons[0],Rect2(point-Vector2(20,38+u*10),Vector2(40,37)),false,Color(c,.43*opacity))
			if burst.kind in [1,2,4,5,6]:
				for i in 9:
					var angle := i*TAU/9+age*(.7+i*.08)
					var trail := point+Vector2.from_angle(angle)*u*(23+i*4)+Vector2.DOWN*u*u*12
					draw_set_transform(trail,angle+age*5)
					if burst.kind==6:
						draw_string(ThemeDB.fallback_font,Vector2.ZERO,["永","昌","卷","墨"][i%4],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(c,opacity))
					else:
						draw_colored_polygon(PackedVector2Array([Vector2(-2,0),Vector2(0,-5),Vector2(3,0),Vector2(0,4)]),Color(c,opacity))
				draw_set_transform(Vector2.ZERO,0)
	if wave>=0 and wave<1.4:
		var t := wave/1.4
		var center := size*.5
		draw_rect(Rect2(Vector2.ZERO,size),Color(1,.75,.34,.09*sin(PI*t)))
		draw_arc(center,10+t*size.length()*.5,0,TAU,80,Color(1,.79,.42,.65*(1-t)),3,true)
		for i in 80:
			var radius := (1-t)*size.y*(.22+.29*fposmod(i*.618,1))
			var point := center+Vector2.from_angle(i*2.4+t*4)*radius
			draw_circle(point,1.1+i%3*.48,Color(1,.82,.49,.74*sin(PI*t)),true,-1,true)
