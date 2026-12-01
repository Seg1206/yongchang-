extends RefCounted
class_name AncientDecor

## 古风界面绘制笔法库。
##
## 所有函数都是「往某个 CanvasItem 上画」，不做节点，方便面板 / 按钮 /
## 棋盘各自在自己 _draw 里组合。风格约束：细、克制、留白，
## 金色只用于边框和高光，绝不整块铺满。

# ---------------------------------------------------------------- 路径

## 切角矩形：中式窗棂 / 匾额的常见轮廓
static func cut_rect(rect: Rect2, cut: float) -> PackedVector2Array:
	var c := minf(cut, minf(rect.size.x, rect.size.y) * 0.5)
	return PackedVector2Array([
		rect.position + Vector2(c, 0.0),
		rect.position + Vector2(rect.size.x - c, 0.0),
		rect.position + Vector2(rect.size.x, c),
		rect.position + Vector2(rect.size.x, rect.size.y - c),
		rect.position + Vector2(rect.size.x - c, rect.size.y),
		rect.position + Vector2(c, rect.size.y),
		rect.position + Vector2(0.0, rect.size.y - c),
		rect.position + Vector2(0.0, c),
	])


## 切角 + 四边微微外弧（比直线柔和，像磨过边的木框）
static func soft_cut_rect(rect: Rect2, cut: float, bulge: float = 1.6) -> PackedVector2Array:
	var c := minf(cut, minf(rect.size.x, rect.size.y) * 0.5)
	var b := bulge
	var pts := PackedVector2Array()
	# 上边
	pts.append(rect.position + Vector2(c, 0.0))
	pts.append(rect.position + Vector2(rect.size.x * 0.5, -b))
	pts.append(rect.position + Vector2(rect.size.x - c, 0.0))
	# 右上切角
	pts.append(rect.position + Vector2(rect.size.x, c))
	# 右边
	pts.append(rect.position + Vector2(rect.size.x + b, rect.size.y * 0.5))
	pts.append(rect.position + Vector2(rect.size.x, rect.size.y - c))
	# 右下
	pts.append(rect.position + Vector2(rect.size.x - c, rect.size.y))
	# 下边
	pts.append(rect.position + Vector2(rect.size.x * 0.5, rect.size.y + b))
	pts.append(rect.position + Vector2(c, rect.size.y))
	# 左下
	pts.append(rect.position + Vector2(0.0, rect.size.y - c))
	# 左边
	pts.append(rect.position + Vector2(-b, rect.size.y * 0.5))
	pts.append(rect.position + Vector2(0.0, c))
	return pts


# ---------------------------------------------------------------- 面板

## 切角面板：半透明暮紫底 + 香槟金细边 + 内侧第二道细线
static func cut_panel(
	canvas: CanvasItem,
	rect: Rect2,
	fill: Color,
	border: Color,
	cut: float = AncientTheme.CUT,
	border_w: float = 1.0,
	glow: float = 0.0
) -> void:
	var pts := cut_rect(rect, cut)

	# 外发光：几层向外扩张的低透明度轮廓，只用于强调态
	if glow > 0.001:
		for i in range(4):
			var pad := 1.6 * float(i + 1)
			var g := cut_rect(rect.grow(pad), cut + pad)
			var closed_g := g.duplicate()
			closed_g.append(g[0])
			canvas.draw_polyline(closed_g, AncientTheme.alpha(border, glow * 0.10 * (1.0 - float(i) / 4.0)), 1.4, true)

	canvas.draw_colored_polygon(pts, fill)

	var closed := pts.duplicate()
	closed.append(pts[0])
	canvas.draw_polyline(closed, border, border_w, true)

	# 第二道线：双金边，内层更淡
	var inner := rect.grow(-3.0)
	if inner.size.x > 8.0 and inner.size.y > 8.0:
		var ipts := cut_rect(inner, maxf(2.0, cut - 2.5))
		var iclosed := ipts.duplicate()
		iclosed.append(ipts[0])
		canvas.draw_polyline(iclosed, AncientTheme.alpha(border, 0.34), 1.0, true)


## 回纹角饰：三层「回」字折线，压在面板四角
static func fret_corner(canvas: CanvasItem, corner: Vector2, size: float, diag: Vector2, color: Color, width: float = 1.0) -> void:
	for i in range(3):
		var inset := 2.4 * float(i)
		var s := size - inset * 1.7
		if s <= 3.5:
			return
		var c := corner + diag * inset
		var h_end := c + Vector2(diag.x * s, 0.0)
		var v_end := c + Vector2(0.0, diag.y * s)
		canvas.draw_polyline(PackedVector2Array([h_end, c, v_end]), color, width, true)
		var hook := 3.0
		canvas.draw_line(h_end, h_end + Vector2(0.0, diag.y * hook), color, width, true)
		canvas.draw_line(v_end, v_end + Vector2(diag.x * hook, 0.0), color, width, true)


## 四角回纹（面板通用）
static func fret_corners(canvas: CanvasItem, rect: Rect2, size: float, color: Color, inset: float = 4.0, width: float = 1.0) -> void:
	var r := rect.grow(-inset)
	fret_corner(canvas, r.position, size, Vector2(1, 1), color, width)
	fret_corner(canvas, Vector2(r.end.x, r.position.y), size, Vector2(-1, 1), color, width)
	fret_corner(canvas, r.end, size, Vector2(-1, -1), color, width)
	fret_corner(canvas, Vector2(r.position.x, r.end.y), size, Vector2(1, -1), color, width)


# ---------------------------------------------------------------- 光

## 柔光：多层同心圆叠加，替代生硬的 radial gradient
static func soft_glow(canvas: CanvasItem, center: Vector2, radius: float, color: Color, layers: int = 16, strength: float = 0.028) -> void:
	for i in range(layers):
		var t := 1.0 - float(i) / float(layers)
		canvas.draw_circle(center, radius * t, AncientTheme.alpha(color, strength))


## 竖向渐变填充（矩形）
static func vgrad(canvas: CanvasItem, rect: Rect2, top: Color, bottom: Color) -> void:
	canvas.draw_polygon(
		PackedVector2Array([
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y),
		]),
		PackedColorArray([top, top, bottom, bottom])
	)


## 横向渐变填充（矩形）
static func hgrad(canvas: CanvasItem, rect: Rect2, left: Color, right: Color) -> void:
	canvas.draw_polygon(
		PackedVector2Array([
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y),
		]),
		PackedColorArray([left, right, right, left])
	)


## 描边流光：一段沿矩形边框滑过的光尾，phase 取 0..1 循环
static func flow_edge(canvas: CanvasItem, rect: Rect2, phase: float, color: Color, tail: float = 0.16, width: float = 1.4) -> void:
	var total := (rect.size.x + rect.size.y) * 2.0
	if total <= 1.0:
		return
	var head := fposmod(phase, 1.0) * total
	var span := tail * total
	var steps := 22
	for i in range(steps):
		var t0 := head - span * (1.0 - float(i) / float(steps))
		var t1 := head - span * (1.0 - float(i + 1) / float(steps))
		var k := float(i + 1) / float(steps)
		canvas.draw_line(
			_point_on_rect(rect, fposmod(t0, total)),
			_point_on_rect(rect, fposmod(t1, total)),
			AncientTheme.alpha(color, 0.5 * k * k),
			width,
			true
		)


static func _point_on_rect(rect: Rect2, t: float) -> Vector2:
	var w := rect.size.x
	var h := rect.size.y
	if t < w:
		return rect.position + Vector2(t, 0.0)
	t -= w
	if t < h:
		return Vector2(rect.end.x, rect.position.y + t)
	t -= h
	if t < w:
		return Vector2(rect.end.x - t, rect.end.y)
	t -= w
	return Vector2(rect.position.x, rect.end.y - t)


# ---------------------------------------------------------------- 小玩意

## 朱砂印
static func seal(canvas: CanvasItem, pos: Vector2, side: float, color: Color, alpha: float = 0.62) -> void:
	canvas.draw_rect(Rect2(pos, Vector2(side, side)), AncientTheme.alpha(color, alpha), false, 1.4)
	canvas.draw_rect(Rect2(pos + Vector2(3.0, 3.0), Vector2(side - 6.0, side - 6.0)), AncientTheme.alpha(color, alpha * 0.55), true)


## 虚线框（幽灵落点用）
static func dashed_rect(canvas: CanvasItem, rect: Rect2, color: Color, dash: float = 3.5, gap: float = 3.0) -> void:
	var corners := [
		[rect.position, Vector2(rect.end.x, rect.position.y)],
		[Vector2(rect.end.x, rect.position.y), rect.end],
		[rect.end, Vector2(rect.position.x, rect.end.y)],
		[Vector2(rect.position.x, rect.end.y), rect.position],
	]
	for pair in corners:
		var from: Vector2 = pair[0]
		var to: Vector2 = pair[1]
		var total := from.distance_to(to)
		if total <= 0.01:
			continue
		var dir := (to - from) / total
		var p := 0.0
		while p < total:
			var seg := minf(dash, total - p)
			canvas.draw_line(from + dir * p, from + dir * (p + seg), color, 1.0)
			p += dash + gap


## 一段卷云纹：用于标题两侧与面板转角
static func cloud_scroll(canvas: CanvasItem, origin: Vector2, size: float, dir: float, color: Color, width: float = 1.0) -> void:
	var pts := PackedVector2Array()
	var steps := 14
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var a := PI * 0.15 + t * PI * 1.05
		pts.append(origin + Vector2(cos(a) * size * dir, sin(a) * size * 0.62 - size * 0.12 * t))
	canvas.draw_polyline(pts, color, width, true)
	# 云头的小回勾
	canvas.draw_arc(origin + Vector2(-size * 0.30 * dir, -size * 0.10), size * 0.20, PI * 0.2, PI * 1.6, 10, color, width, true)


## 桃花：五瓣 + 金蕊，装饰用，比卡面上的简化
static func blossom(canvas: CanvasItem, center: Vector2, r: float, petal: Color, core: Color) -> void:
	for i in range(5):
		var a := -PI * 0.5 + TAU * float(i) / 5.0
		var p := center + Vector2(cos(a), sin(a)) * r * 0.55
		canvas.draw_circle(p, r * 0.46, AncientTheme.alpha(petal, 0.88))
	canvas.draw_circle(center, r * 0.24, AncientTheme.alpha(core, 0.95))


## 标题下的细金分隔线：中间一点朱砂，两端渐隐
static func divider(canvas: CanvasItem, center: Vector2, half_width: float, color: Color) -> void:
	var steps := 16
	for i in range(steps):
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var a0 := center.x - half_width + 2.0 * half_width * t0
		var a1 := center.x - half_width + 2.0 * half_width * t1
		var fade: float = pow(sin(PI * t0), 1.4)
		canvas.draw_line(Vector2(a0, center.y), Vector2(a1, center.y), AncientTheme.alpha(color, 0.55 * fade), 1.0, true)
	canvas.draw_circle(center, 1.8, AncientTheme.alpha(AncientTheme.ROUGE, 0.85))
