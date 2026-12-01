extends RefCounted
class_name SceneKit

## 场景笔法库：天光、山水、屋瓦、灯笼、花枝这些两个小游戏都要用的东西。
##
## 原则：所有元素都是矢量绘制，靠层次（远淡近实）、柔和（多段渐变而非硬边）
## 和低饱和来出质感。不追求写实，追求「看一眼就信」的氛围。

# ---------------------------------------------------------------- 天光

## 竖向多段天光：colors 从顶到底
static func sky(canvas: CanvasItem, rect: Rect2, colors: Array) -> void:
	if colors.size() < 2:
		return
	var segs := colors.size() - 1
	var h := rect.size.y / float(segs)
	for i in range(segs):
		var top: Color = colors[i]
		var bottom: Color = colors[i + 1]
		var r := Rect2(rect.position + Vector2(0, h * float(i)), Vector2(rect.size.x, h + 1.0))
		AncientDecor.vgrad(canvas, r, top, bottom)


## 星点：稀疏、暖白、带一点点闪烁感（静态绘制，不逐帧闪以免分散注意）
static func stars(canvas: CanvasItem, rect: Rect2, count: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for _i in range(count):
		var p := Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.position.y + rect.size.y * 0.55))
		var r := rng.randf_range(0.5, 1.3)
		var a := rng.randf_range(0.16, 0.45)
		canvas.draw_circle(p, r, Color(1.0, 0.96, 0.88, a))


## 远山：一条起伏的剪影，越远越淡
static func ridge(canvas: CanvasItem, y: float, width: float, height: float, color: Color, seed_value: int, roughness: float = 0.55) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pts := PackedVector2Array()
	pts.append(Vector2(0.0, y + height))
	var steps := 14
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var peak := y - height * roughness * (0.4 + 0.6 * rng.randf())
		pts.append(Vector2(width * t, peak + sin(t * PI * 2.3) * height * 0.18))
	pts.append(Vector2(width, y + height))
	canvas.draw_colored_polygon(pts, color)


## 薄雾横带：中间亮两头淡
static func mist_band(canvas: CanvasItem, rect: Rect2, color: Color, strength: float = 0.5) -> void:
	var steps := 12
	for i in range(steps):
		var t := float(i) / float(steps)
		var band := Rect2(rect.position + Vector2(0, rect.size.y * t), Vector2(rect.size.x, rect.size.y / float(steps) + 1.0))
		var a := strength * sin(PI * t) * 0.30
		AncientDecor.hgrad(canvas, band, Color(color.r, color.g, color.b, 0.0), Color(color.r, color.g, color.b, a))


# ---------------------------------------------------------------- 水

## 水面：底色 + 十几道缓慢波纹 + 零散的暖色反光
static func water(canvas: CanvasItem, rect: Rect2, deep: Color, glow: Color, seed_value: int) -> void:
	AncientDecor.vgrad(canvas, rect, AncientTheme.alpha(deep, 0.92), AncientTheme.alpha(deep.darkened(0.35), 0.96))

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	# 横向波纹：越近越粗、越亮，形成纵深
	for i in range(26):
		var t := float(i) / 25.0
		var y := rect.position.y + rect.size.y * pow(t, 1.35)
		var w := rect.size.x * rng.randf_range(0.10, 0.55)
		var x := rng.randf_range(rect.position.x - w * 0.2, rect.end.x - w * 0.6)
		var a := rng.randf_range(0.05, 0.16) * (0.4 + t)
		canvas.draw_line(Vector2(x, y), Vector2(x + w, y), Color(1.0, 0.90, 0.78, a), 1.0 + t * 1.2, true)

	# 灯火倒影：竖向拉长的暖色光柱，底部散开
	for i in range(7):
		var cx := rect.position.x + rect.size.x * (0.28 + 0.09 * float(i)) + rng.randf_range(-8.0, 8.0)
		var col_h := rect.size.y * rng.randf_range(0.35, 0.85)
		var col_w := rng.randf_range(3.0, 9.0)
		for k in range(10):
			var t := float(k) / 10.0
			var w := col_w * (0.5 + t * 1.4)
			var a := 0.20 * (1.0 - t)
			canvas.draw_rect(
				Rect2(cx - w * 0.5, rect.position.y + col_h * t, w, col_h / 10.0 + 1.0),
				AncientTheme.alpha(glow, a)
			)

	# 水面上的碎光
	for _i in range(40):
		var p := Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.end.y))
		var r := rng.randf_range(0.8, 2.2)
		canvas.draw_circle(p, r, AncientTheme.alpha(glow, rng.randf_range(0.10, 0.42)))


# ---------------------------------------------------------------- 建筑

## 瓦顶：一条带瓦垄的深色屋顶
static func tile_roof(canvas: CanvasItem, rect: Rect2, color: Color, rows: int = 3) -> void:
	canvas.draw_rect(rect, color, true)
	# 瓦垄：竖向细线，越靠两端越淡
	var cols := maxi(6, int(rect.size.x / 7.0))
	for i in range(cols + 1):
		var x := rect.position.x + rect.size.x * float(i) / float(cols)
		canvas.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), AncientTheme.alpha(color.darkened(0.35), 0.55), 1.0)
	# 瓦片横缝
	for r in range(rows):
		var y := rect.position.y + rect.size.y * (float(r) + 0.5) / float(rows)
		canvas.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), AncientTheme.alpha(color.darkened(0.45), 0.35), 1.0)
	# 檐口：一条略亮的压边
	canvas.draw_line(Vector2(rect.position.x - 2.0, rect.end.y), Vector2(rect.end.x + 2.0, rect.end.y), AncientTheme.alpha(color.lightened(0.22), 0.75), 1.6)


## 白墙：受光的墙面 + 底部返潮的暗影
static func white_wall(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	AncientDecor.vgrad(canvas, rect, AncientTheme.alpha(color, 0.90), AncientTheme.alpha(color.darkened(0.22), 0.92))
	canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y * 0.78), Vector2(rect.size.x, rect.size.y * 0.22)), AncientTheme.alpha(color.darkened(0.40), 0.30), true)


## 亮着的窗：暖黄小方块 + 光晕
static func lit_window(canvas: CanvasItem, rect: Rect2, warm: Color, glow: bool = true) -> void:
	if glow:
		AncientDecor.soft_glow(canvas, rect.get_center(), rect.size.x * 2.4, warm, 8, 0.020)
	canvas.draw_rect(rect, AncientTheme.alpha(warm, 0.85), true)
	# 窗棂：一横一竖
	canvas.draw_line(Vector2(rect.position.x, rect.get_center().y), Vector2(rect.end.x, rect.get_center().y), AncientTheme.alpha(AncientTheme.INK_BROWN, 0.55), 1.0)
	canvas.draw_line(Vector2(rect.get_center().x, rect.position.y), Vector2(rect.get_center().x, rect.end.y), AncientTheme.alpha(AncientTheme.INK_BROWN, 0.55), 1.0)


## 窗棂格：用于书房雕花窗与月洞窗
static func lattice(canvas: CanvasItem, rect: Rect2, color: Color, cols: int = 4, rows: int = 5) -> void:
	for i in range(1, cols):
		var x := rect.position.x + rect.size.x * float(i) / float(cols)
		canvas.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), color, 1.0)
	for i in range(1, rows):
		var y := rect.position.y + rect.size.y * float(i) / float(rows)
		canvas.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), color, 1.0)
	canvas.draw_rect(rect, AncientTheme.alpha(color, 0.9), false, 1.2)


## 拱桥：一个半圆拱 + 桥面弧
static func arch_bridge(canvas: CanvasItem, center: Vector2, span: float, height: float, color: Color) -> void:
	var r := span * 0.5
	# 桥身：拱形减去拱洞
	var body := PackedVector2Array()
	var steps := 16
	for i in range(steps + 1):
		var a := PI + PI * float(i) / float(steps)
		body.append(center + Vector2(cos(a) * r, sin(a) * r * 0.62))
	for i in range(steps, -1, -1):
		var a := PI + PI * float(i) / float(steps)
		body.append(center + Vector2(cos(a) * r * 0.62, sin(a) * r * 0.46 + height * 0.10))
	canvas.draw_colored_polygon(body, color)
	# 桥面：一条微微上拱的亮线
	var deck := PackedVector2Array()
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		deck.append(Vector2(center.x - r, center.y) + Vector2(r * 2.0 * t, -sin(PI * t) * height * 0.42))
	canvas.draw_polyline(deck, AncientTheme.alpha(color.lightened(0.30), 0.85), 2.0, true)
	# 栏杆立柱
	for i in range(5):
		var t := 0.12 + 0.19 * float(i)
		var p := Vector2(center.x - r + r * 2.0 * t, center.y - sin(PI * t) * height * 0.42)
		canvas.draw_line(p, p + Vector2(0, -6.0), AncientTheme.alpha(color.lightened(0.20), 0.70), 1.2)


# ---------------------------------------------------------------- 灯笼

## 宫灯：鼓腹灯身 + 竖向受光 + 两侧流苏，参考插画里那种暖黄的纸灯
static func lantern(canvas: CanvasItem, center: Vector2, r: float, warm: Color, with_stand: bool = false) -> void:
	# 灯下光晕
	AncientDecor.soft_glow(canvas, center, r * 4.2, warm, 18, 0.016)

	var w := r * 1.5
	var h := r * 1.9
	var top := center.y - h * 0.5

	# 提梁
	canvas.draw_arc(Vector2(center.x, top - r * 0.42), r * 0.42, PI * 0.15, PI * 0.85, 12, AncientTheme.alpha(AncientTheme.CHAMPAGNE, 0.75), 1.4, true)

	# 灯身：竖向渐变，上亮下暖
	var steps := 26
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var lit := Color(1.0, 0.94, 0.76)
	var deep := Color(0.96, 0.66, 0.36)
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		pts.append(Vector2(center.x - w * 0.5 * _barrel(t), top + h * t))
		cols.append(lit.lerp(deep, t))
	for i in range(steps, -1, -1):
		var t := float(i) / float(steps)
		pts.append(Vector2(center.x + w * 0.5 * _barrel(t), top + h * t))
		cols.append(lit.lerp(deep, t))
	canvas.draw_polygon(pts, cols)

	# 骨架：两道顺腹弧线
	for ratio: float in [-0.55, 0.0, 0.55]:
		var rib := PackedVector2Array()
		for i in range(13):
			var t := float(i) / 12.0
			rib.append(Vector2(center.x + w * 0.5 * _barrel(t) * ratio, top + h * t))
		canvas.draw_polyline(rib, Color(0.62, 0.36, 0.22, 0.35), 1.0, true)

	# 上下压边
	_cap(canvas, Vector2(center.x, top), w * 0.92, r * 0.16, AncientTheme.CHAMPAGNE)
	_cap(canvas, Vector2(center.x, top + h), w * 0.92, r * 0.16, AncientTheme.CHAMPAGNE)

	# 流苏
	var ty := top + h + r * 0.16
	canvas.draw_line(Vector2(center.x, ty), Vector2(center.x, ty + r * 0.55), AncientTheme.alpha(warm, 0.70), 1.2, true)
	for k in range(3):
		canvas.draw_line(Vector2(center.x, ty + r * 0.42), Vector2(center.x + float(k - 1) * r * 0.16, ty + r * 0.86), AncientTheme.alpha(warm, 0.55), 1.0, true)

	if with_stand:
		# 灯架：一根立柱 + 底座 + 斜撑
		var foot := center.y + h * 0.5 + r * 2.4
		canvas.draw_line(Vector2(center.x, ty + r * 0.8), Vector2(center.x, foot), AncientTheme.alpha(AncientTheme.INK_BROWN, 0.85), 2.4)
		canvas.draw_line(Vector2(center.x - r * 1.4, foot), Vector2(center.x + r * 1.4, foot), AncientTheme.alpha(AncientTheme.INK_BROWN, 0.85), 2.4)
		canvas.draw_line(Vector2(center.x, foot - r * 0.9), Vector2(center.x + r * 0.9, foot), AncientTheme.alpha(AncientTheme.INK_BROWN, 0.55), 1.4)


static func _barrel(t: float) -> float:
	return 0.62 + 0.38 * sin(PI * t)


static func _cap(canvas: CanvasItem, at: Vector2, w: float, h: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		at + Vector2(-w * 0.5, 0),
		at + Vector2(w * 0.5, 0),
		at + Vector2(w * 0.42, h),
		at + Vector2(-w * 0.42, h),
	]), AncientTheme.alpha(color, 0.90))


# ---------------------------------------------------------------- 花枝

## 桃花枝：从 origin 沿 dir 生长，枝分两级，末端成簇开花
static func plum_branch(canvas: CanvasItem, origin: Vector2, dir: Vector2, length: float, thick: float, petal: Color, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var curves: Array = [[origin, dir.normalized(), length, thick]]
	# 主枝之外再生两根侧枝，枝条才有「探进来」的姿态
	while curves.size() < 4:
		var parent: Array = curves[rng.randi_range(0, curves.size() - 1)]
		var p0: Vector2 = parent[0]
		var d0: Vector2 = parent[1]
		var l0: float = parent[2]
		var t0: float = parent[3]
		if l0 < 40.0:
			break
		var start := p0 + d0 * l0 * rng.randf_range(0.45, 0.75)
		var nd := d0.rotated(rng.randf_range(-0.75, 0.75))
		curves.append([start, nd, l0 * rng.randf_range(0.42, 0.62), t0 * 0.55])

	for c in curves:
		var p0: Vector2 = c[0]
		var d0: Vector2 = c[1]
		var l0: float = c[2]
		var t0: float = c[3]
		var steps := 18
		var pts := PackedVector2Array()
		var d := d0
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			pts.append(p0 + d * l0 * t)
			d = d.rotated(0.055)
		# 枝干：三段粗细递减，末端几乎看不见
		for i in range(steps):
			var t := float(i) / float(steps)
			canvas.draw_line(pts[i], pts[i + 1], AncientTheme.alpha(AncientTheme.INK_BROWN, 0.85 - t * 0.35), maxf(0.8, t0 * (1.0 - t * 0.82)), true)

		# 花：隔几节一簇
		var idx := 0
		for i in range(3, steps, 4):
			var at: Vector2 = pts[i]
			var shrink := 1.0 - float(i) / float(steps + 5)
			if idx % 2 == 1:
				var side := Vector2(0.0, 1.0).rotated(float(idx))
				canvas.draw_line(at, at + side * 9.0 * shrink, AncientTheme.alpha(AncientTheme.INK_BROWN, 0.55), 1.0, true)
				_blossom_cluster(canvas, at + side * 9.0 * shrink, 3.6 * shrink, petal, rng)
			_blossom_cluster(canvas, at, 5.0 * shrink, petal, rng)
			idx += 1


static func _blossom_cluster(canvas: CanvasItem, at: Vector2, r: float, petal: Color, rng: RandomNumberGenerator) -> void:
	if r < 1.2:
		return
	for i in range(rng.randi_range(2, 3)):
		var off := Vector2(rng.randf_range(-r, r), rng.randf_range(-r, r)) * 0.8
		var rr := r * rng.randf_range(0.6, 1.0)
		AncientDecor.blossom(canvas, at + off, rr, petal, AncientTheme.LAMP)


# ---------------------------------------------------------------- 收尾

## 暗角 + 中央压暗：保证 UI 区域对比度，同时把视线收向中心
static func vignette(canvas: CanvasItem, rect: Rect2, strength: float = 0.55) -> void:
	# 四条边的渐变条，模拟径向压暗（比逐像素便宜）
	var band := rect.size.y * 0.26
	AncientDecor.vgrad(canvas, Rect2(rect.position, Vector2(rect.size.x, band)), AncientTheme.alpha(AncientTheme.DUSK_DEEP, strength * 0.55), Color(0, 0, 0, 0))
	AncientDecor.vgrad(canvas, Rect2(Vector2(rect.position.x, rect.end.y - band), Vector2(rect.size.x, band)), AncientTheme.alpha(AncientTheme.DUSK_DEEP, strength * 0.75), Color(0, 0, 0, 0))
	AncientDecor.hgrad(canvas, Rect2(rect.position, Vector2(rect.size.x * 0.16, rect.size.y)), AncientTheme.alpha(AncientTheme.DUSK_DEEP, strength * 0.6), Color(0, 0, 0, 0))
	AncientDecor.hgrad(canvas, Rect2(Vector2(rect.end.x - rect.size.x * 0.16, rect.position.y), Vector2(rect.size.x * 0.16, rect.size.y)), AncientTheme.alpha(AncientTheme.DUSK_DEEP, strength * 0.6), Color(0, 0, 0, 0))


## 底部金色流光：一条极细的暖金线，中间最亮
static func gold_horizon(canvas: CanvasItem, y: float, width: float, color: Color) -> void:
	var steps := 40
	for i in range(steps):
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var a := pow(sin(PI * t0), 2.2)
		canvas.draw_line(Vector2(width * t0, y), Vector2(width * t1, y), AncientTheme.alpha(color, 0.55 * a), 1.2, true)
		canvas.draw_line(Vector2(width * t0, y + 1.2), Vector2(width * t1, y + 1.2), AncientTheme.alpha(color, 0.22 * a), 1.0, true)
