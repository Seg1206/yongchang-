extends Control
class_name SilkBackground

## 绢本黄昏背景
##
## 统一小游戏的视觉母题。参考的是游戏的几张过场/加载插画：
## 永昌街道的紫藤花影、永昌堡的夕照城楼、书房里的灯火与花瓣。
##
## 共同的语言是——**暖金的天光、藕粉的花色、墨蓝的深色、灯笼的暖晕**。
## 所以这层背景画的是：
##   绢白→藕粉→暮紫的竖向渐变天光
##   三两处柔和的暖晕（像画外的灯笼与斜阳）
##   上方斜探进来的花枝剪影
##   四边压暗到墨紫，把视线收到画面中心
##   一圈极细的描金装裱线
## 再加一层独立的飘落花瓣（只重绘花瓣，不重绘背景）。

enum Style {
	SHEET, ## 单幅绢面
	BOOK,  ## 摊开的书：中心多一层灯下暖光
}

# ---------------------------------------------------------------- 色

const SKY_TOP := Color("#fbe7c6")     ## 天光最亮处，暖金
const SKY_UPPER := Color("#f7cfc6")   ## 藕粉
const SKY_LOWER := Color("#e9c2d9")   ## 淡紫
const SKY_BOTTOM := Color("#b992ae")  ## 暮色

const GLOW_WARM := Color(1.0, 0.87, 0.66)   ## 斜阳 / 灯笼
const GLOW_ROSE := Color(0.99, 0.79, 0.82)  ## 花影透光
const GLOW_LILAC := Color(0.80, 0.74, 0.92) ## 紫藤

const INK_PLUM := Color("#3b3148")    ## 花枝与暗角
const GOLD_LINE := Color("#c49a63")   ## 描金装裱线

const PETAL_COLORS := [
	Color("#f7c3ce"),
	Color("#fbdde2"),
	Color("#f6cdb8"),
	Color("#f2d6e6"),
]

@export var style: Style = Style.SHEET:
	set(value):
		style = value
		queue_redraw()

@export var show_frame := true:
	set(value):
		show_frame = value
		queue_redraw()

@export var petals := true:
	set(value):
		petals = value
		if _petal_layer != null:
			_petal_layer.visible = value

var _rng := RandomNumberGenerator.new()
var _petal_layer: PetalLayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	_rng.seed = 20261201

	_petal_layer = PetalLayer.new()
	_petal_layer.visible = petals
	add_child(_petal_layer)


func _draw() -> void:
	if size.x <= 16.0 or size.y <= 16.0:
		return

	_draw_sky()
	_draw_bokeh()
	_draw_light()
	if style == Style.BOOK:
		_draw_book_lamp()
	_draw_branches()
	_draw_vignette()
	if show_frame:
		_draw_frame()


# ---------------------------------------------------------------- 天光

## 竖向渐变：两段四边形拼出来，避免一条条色带
func _draw_sky() -> void:
	var stops := [
		[0.0, SKY_TOP],
		[0.34, SKY_UPPER],
		[0.70, SKY_LOWER],
		[1.0, SKY_BOTTOM],
	]
	for i in range(stops.size() - 1):
		var c0: Color = stops[i][1]
		var c1: Color = stops[i + 1][1]
		var y0: float = size.y * float(stops[i][0])
		var y1: float = size.y * float(stops[i + 1][0])
		var pts := PackedVector2Array([
			Vector2(0.0, y0),
			Vector2(size.x, y0),
			Vector2(size.x, y1),
			Vector2(0.0, y1),
		])
		draw_polygon(pts, PackedColorArray([c0, c0, c1, c1]))


## 空气里飘着的光斑，凑近才看得出
func _draw_bokeh() -> void:
	var count := clampi(int(size.x * size.y / 24000.0), 14, 40)
	for i in range(count):
		var p := Vector2(_rng.randf_range(0.0, size.x), _rng.randf_range(0.0, size.y))
		var r := _rng.randf_range(5.0, 24.0)
		var a := _rng.randf_range(0.020, 0.075)
		var warm := _rng.randf() > 0.45
		var col := GLOW_WARM if warm else GLOW_ROSE
		draw_circle(p, r, Color(col.r, col.g, col.b, a))
		draw_circle(p, r * 0.6, Color(1.0, 1.0, 1.0, a * 0.7))


## 三处暖晕：左上斜阳、右上花影、下方一点紫
func _draw_light() -> void:
	_soft_glow(Vector2(size.x * 0.18, -size.y * 0.14), size.x * 0.68, GLOW_WARM, 0.44)
	_soft_glow(Vector2(size.x * 0.86, size.y * 0.10), size.x * 0.46, GLOW_ROSE, 0.30)
	_soft_glow(Vector2(size.x * 0.52, size.y * 1.10), size.x * 0.56, GLOW_LILAC, 0.24)


## 摊开书：中心多一层灯下的暖光
func _draw_book_lamp() -> void:
	_soft_glow(Vector2(size.x * 0.5, size.y * 0.42), size.x * 0.34, Color(1.0, 0.93, 0.80), 0.26)


## 一圈圈叠出柔光，比单次大圆更接近插画里的光晕
func _soft_glow(center: Vector2, radius: float, color: Color, strength: float) -> void:
	var steps := 20
	for i in range(steps):
		var t := 1.0 - float(i) / float(steps)
		draw_circle(center, radius * t, Color(color.r, color.g, color.b, strength / float(steps)))


# ---------------------------------------------------------------- 花枝

## 三枝从画面边角探进来的花枝：枝干渐细，花是成簇的
func _draw_branches() -> void:
	_branch(Vector2(-16.0, size.y * 0.18), Vector2(1.0, -0.55), size.x * 0.22, 1.0)
	_branch(Vector2(size.x + 16.0, size.y * 0.10), Vector2(-1.0, 0.48), size.x * 0.19, -1.0)
	_branch(Vector2(size.x * 0.02, size.y + 12.0), Vector2(0.85, -1.0), size.y * 0.16, -1.0)


func _branch(origin: Vector2, dir: Vector2, length: float, bias: float) -> void:
	var steps := 14
	var step_len := length / float(steps)
	var p := origin
	var d := dir.normalized()
	var pts := PackedVector2Array()

	for i in range(steps + 1):
		pts.append(p)
		d = d.rotated(bias * 0.095)
		p += d * step_len

	# 枝干：从根部到枝头逐渐变细，才不会像一根铜丝
	for i in range(pts.size() - 1):
		var t := float(i) / float(pts.size() - 1)
		draw_line(
			pts[i],
			pts[i + 1],
			Color(INK_PLUM.r, INK_PLUM.g, INK_PLUM.b, lerpf(0.34, 0.14, t)),
			lerpf(3.6, 0.8, t)
		)

	# 三簇花：花要成团才像枝头，散开点挂就成了装饰串
	for cluster in range(3):
		var at: Vector2 = pts[2 + cluster * 4]
		var shrink := lerpf(1.0, 0.52, float(cluster) / 2.0)
		var side := Vector2(0.0, 1.0).rotated(bias * 1.6 + float(cluster) * 0.85)
		draw_line(
			at,
			at + side * 18.0 * shrink,
			Color(INK_PLUM.r, INK_PLUM.g, INK_PLUM.b, 0.20),
			1.4 * shrink
		)
		for k in range(4):
			var offset := Vector2(cos(float(k) * 1.9 + bias), sin(float(k) * 2.3 + bias)) * 7.5 * shrink
			_blossom(at + offset + side * 5.0 * shrink, (5.5 + float(k % 2) * 2.4) * shrink)


## 五瓣小花：外圈一层柔光，边缘才不硬
func _blossom(center: Vector2, r: float) -> void:
	if r < 1.5:
		return
	for i in range(3):
		draw_circle(center, r * (1.30 - 0.12 * float(i)), Color(1.0, 0.86, 0.88, 0.09))
	var pink := Color(0.97, 0.72, 0.78, 0.62)
	for i in range(5):
		var a := TAU * float(i) / 5.0
		draw_circle(center + Vector2(cos(a), sin(a)) * r * 0.72, r * 0.52, pink)
	draw_circle(center, r * 0.34, Color(1.0, 0.95, 0.86, 0.78))


# ---------------------------------------------------------------- 收边

## 四边压到墨紫，中心留亮
func _draw_vignette() -> void:
	var steps := 26
	for i in range(steps):
		var t := float(i) / float(steps)
		var a := (1.0 - t) * 0.24
		var c := Color(INK_PLUM.r, INK_PLUM.g, INK_PLUM.b, a)
		draw_line(Vector2(0.0, float(i)), Vector2(size.x, float(i)), c, 1.0)
		draw_line(Vector2(0.0, size.y - 1.0 - float(i)), Vector2(size.x, size.y - 1.0 - float(i)), c, 1.0)
		draw_line(Vector2(float(i), 0.0), Vector2(float(i), size.y), c, 1.0)
		draw_line(Vector2(size.x - 1.0 - float(i), 0.0), Vector2(size.x - 1.0 - float(i), size.y), c, 1.0)


## 极细的描金装裱线 + 四角短记，像绢本的边
func _draw_frame() -> void:
	var m := 16.0
	var gold := Color(GOLD_LINE.r, GOLD_LINE.g, GOLD_LINE.b, 0.34)
	draw_rect(Rect2(m, m, size.x - m * 2.0, size.y - m * 2.0), gold, false, 1.0)

	var len := 22.0
	var strong := Color(GOLD_LINE.r, GOLD_LINE.g, GOLD_LINE.b, 0.55)
	var corners := [
		[Vector2(m, m), Vector2(1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(size.x - m, m), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(m, size.y - m), Vector2(1.0, 0.0), Vector2(0.0, -1.0)],
		[Vector2(size.x - m, size.y - m), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)],
	]
	for c in corners:
		var p: Vector2 = c[0]
		var along: Vector2 = c[1]
		var down: Vector2 = c[2]
		draw_line(p, p + along * len, strong, 1.6)
		draw_line(p, p + down * len, strong, 1.6)


# ================================================================ 花瓣

## 独立的一层，只重绘花瓣，背景不用每帧重画
class PetalLayer extends Control:
	## 花瓣的轮廓，单位大小，画的时候按 size 缩放、按 rot 旋转
	const SHAPE := [
		Vector2(0.0, -1.0),
		Vector2(0.45, -0.30),
		Vector2(0.32, 0.62),
		Vector2(0.0, 1.0),
		Vector2(-0.32, 0.62),
		Vector2(-0.45, -0.30),
	]

	var items: Array[Dictionary] = []
	var _rng := RandomNumberGenerator.new()
	var _t := 0.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 771026

	func _process(delta: float) -> void:
		if size.x < 16.0:
			return
		if items.is_empty():
			_spawn()
			return

		_t += delta
		for i in range(items.size()):
			var p: Dictionary = items[i]
			p["y"] += p["vy"] * delta
			p["x"] += sin(_t * p["sway"] + p["phase"]) * p["drift"] * delta
			p["rot"] += p["spin"] * delta
			if p["y"] > size.y + 30.0 or p["x"] < -40.0 or p["x"] > size.x + 40.0:
				items[i] = _make_petal(true)
		queue_redraw()

	func _spawn() -> void:
		items.clear()
		var count := clampi(int(size.x * size.y / 20000.0), 16, 40)
		for i in range(count):
			items.append(_make_petal(false))

	func _make_petal(reset: bool) -> Dictionary:
		var y: float = -20.0 if reset else _rng.randf_range(0.0, size.y)
		return {
			"x": _rng.randf_range(0.0, size.x),
			"y": y,
			"vy": _rng.randf_range(9.0, 30.0),
			"sway": _rng.randf_range(0.6, 1.7),
			"phase": _rng.randf_range(0.0, TAU),
			"drift": _rng.randf_range(6.0, 22.0),
			"spin": _rng.randf_range(-0.7, 0.7),
			"size": _rng.randf_range(4.0, 8.5),
			"rot": _rng.randf_range(0.0, TAU),
			"color": SilkBackground.PETAL_COLORS[_rng.randi_range(0, SilkBackground.PETAL_COLORS.size() - 1)],
		}

	func _draw() -> void:
		for p: Dictionary in items:
			var s: float = p["size"]
			var rot: float = p["rot"]
			var origin := Vector2(p["x"], p["y"])
			var pts := PackedVector2Array()
			for v: Vector2 in SHAPE:
				pts.append(origin + v.rotated(rot) * s)
			var col: Color = p["color"]
			draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.80))
