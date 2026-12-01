extends Control
class_name StudyScene

## 灯下旧事 的背景：深夜书房。
##
## 左：雕花木窗、悬挂的暖灯、书案上的古书 / 砚台 / 瓷瓶 / 桃花枝。
## 右：月洞窗，窗外暮色江南、远处灯火与水面。
## 整体比室外场景更暗、更暖，中央刻意压暗，让 4×4 卡牌成为视觉主体。

## 正式美术素材（插画）。缺失时自动退回矢量书房
const TEX_PATH := "res://art/minigames/bg_study.jpg"

var _time := 0.0
var _tex: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(TEX_PATH):
		_tex = load(TEX_PATH) as Texture2D
	set_process(_tex == null)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var s := size
	if s.x < 10.0:
		return

	if _tex != null:
		_draw_photo(s)
		return

	_draw_wall(s)
	_draw_left_window(s)
	_draw_moon_window(s)
	_draw_desk(s)
	_draw_objects(s)
	_draw_hanging_lantern(s)
	# 中央压暗：卡牌区必须干净
	var veil := Rect2(s.x * 0.16, 0.0, s.x * 0.62, s.y)
	AncientDecor.hgrad(self, veil, Color(0.09, 0.07, 0.13, 0.0), Color(0.09, 0.07, 0.13, 0.28))
	SceneKit.vignette(self, Rect2(Vector2.ZERO, s), 0.72)


## 贴图背景：cover 裁切 + 中央压暗（卡牌区要干净）
func _draw_photo(s: Vector2) -> void:
	var ts := _tex.get_size()
	var k := maxf(s.x / ts.x, s.y / ts.y)
	var ds := ts * k
	draw_texture_rect(_tex, Rect2((s - ds) * 0.5, ds), false)
	# 中央一块很淡的暗影，让 4×4 卡牌浮出来
	var veil := Rect2(s.x * 0.20, 40.0, s.x * 0.58, s.y - 96.0)
	AncientDecor.vgrad(self, Rect2(veil.position, Vector2(veil.size.x, 26.0)), Color(0.05, 0.04, 0.08, 0.30), Color(0.05, 0.04, 0.08, 0.34))
	draw_rect(Rect2(veil.position + Vector2(0, 26.0), Vector2(veil.size.x, veil.size.y - 52.0)), Color(0.05, 0.04, 0.08, 0.34), true)
	AncientDecor.vgrad(self, Rect2(Vector2(veil.position.x, veil.end.y - 26.0), Vector2(veil.size.x, 26.0)), Color(0.05, 0.04, 0.08, 0.34), Color(0.05, 0.04, 0.08, 0.30))
	SceneKit.vignette(self, Rect2(Vector2.ZERO, s), 0.62)


# ---------------------------------------------------------------- 墙

func _draw_wall(s: Vector2) -> void:
	SceneKit.sky(self, Rect2(Vector2.ZERO, s), [
		Color("#241D2E"),
		Color("#2E2536"),
		Color("#3A2E3C"),
	])
	# 墙面受灯笼影响的暖区：左上角一片，越远越冷
	AncientDecor.soft_glow(self, Vector2(s.x * 0.10, s.y * 0.16), s.x * 0.34, Color(1.0, 0.72, 0.42), 18, 0.012)
	# 木梁：顶部横梁 + 两根立柱，把画面框住
	draw_rect(Rect2(0.0, 0.0, s.x, 26.0), Color(0.16, 0.12, 0.15, 0.95), true)
	draw_line(Vector2(0.0, 26.0), Vector2(s.x, 26.0), Color(1.0, 0.80, 0.56, 0.12), 1.2)
	draw_rect(Rect2(0.0, 0.0, 16.0, s.y), Color(0.14, 0.11, 0.14, 0.9), true)
	draw_rect(Rect2(s.x - 16.0, 0.0, 16.0, s.y), Color(0.14, 0.11, 0.14, 0.9), true)

	# 墙上的斑驳：稀疏的低透明度色块，避免大面积纯色
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202
	for _i in range(26):
		var p := Vector2(rng.randf_range(0.0, s.x), rng.randf_range(40.0, s.y * 0.8))
		var r := rng.randf_range(18.0, 70.0)
		draw_circle(p, r, Color(0.30, 0.24, 0.30, rng.randf_range(0.03, 0.07)))


# ---------------------------------------------------------------- 左窗

func _draw_left_window(s: Vector2) -> void:
	var rect := Rect2(34.0, 78.0, 150.0, 196.0)
	# 窗洞：外暗内亮的夜色
	draw_rect(rect, Color(0.12, 0.11, 0.18, 0.96), true)
	# 窗外的夜色与一点点微光
	AncientDecor.vgrad(self, rect.grow(-3.0), Color(0.20, 0.17, 0.28, 0.9), Color(0.12, 0.10, 0.16, 0.95))
	AncientDecor.soft_glow(self, rect.get_center() + Vector2(10.0, 30.0), 46.0, Color(0.62, 0.50, 0.72), 10, 0.012)
	# 窗棂
	SceneKit.lattice(self, rect.grow(-3.0), Color(0.30, 0.22, 0.20, 0.92), 3, 4)
	# 木框：双层
	draw_rect(rect, Color(0.26, 0.19, 0.17), false, 5.0)
	draw_rect(rect.grow(4.0), Color(0.18, 0.13, 0.12), false, 2.0)
	draw_rect(rect.grow(4.0), Color(1.0, 0.80, 0.56, 0.10), false, 1.0)

	# 窗下的木台与一只小香炉
	draw_rect(Rect2(26.0, rect.end.y + 6.0, 166.0, 9.0), Color(0.22, 0.16, 0.14, 0.95), true)
	draw_circle(Vector2(96.0, rect.end.y + 1.0), 9.0, Color(0.24, 0.18, 0.16, 0.95))
	draw_line(Vector2(96.0, rect.end.y - 10.0), Vector2(96.0, rect.end.y - 22.0), Color(0.86, 0.82, 0.74, 0.16), 1.4, true)


# ---------------------------------------------------------------- 月洞窗

func _draw_moon_window(s: Vector2) -> void:
	var center := Vector2(s.x * 0.845, s.y * 0.42)
	var r := 142.0

	# 窗洞：先挖出一个暗色的圆，再在里面画窗外
	draw_circle(center, r, Color(0.10, 0.09, 0.14, 0.98))

	# 窗外：暮色渐变（裁在圆里靠多层同心圆近似，边缘用外框压住）
	var sky_top := Color("#3A2E4C")
	var sky_mid := Color("#7A566E")
	var sky_low := Color("#C98F86")
	for i in range(26):
		var t := float(i) / 26.0
		var rr := r * (1.0 - t)
		var col := sky_top.lerp(sky_mid, minf(1.0, t * 2.0)) if t < 0.5 else sky_mid.lerp(sky_low, (t - 0.5) * 2.0)
		draw_circle(center + Vector2(0, -r * 0.28), rr, AncientTheme.alpha(col, 0.95))

	# 远处山影
	var ridge_y := center.y + r * 0.18
	var pts := PackedVector2Array()
	pts.append(center + Vector2(-r, r))
	pts.append(center + Vector2(-r, 6.0))
	for i in range(9):
		var t := float(i) / 8.0
		pts.append(center + Vector2(-r + 2.0 * r * t, -8.0 - sin(t * PI * 1.7) * 18.0))
	pts.append(center + Vector2(r, 6.0))
	pts.append(center + Vector2(r, r))
	draw_colored_polygon(pts, Color(0.24, 0.19, 0.30, 0.75))

	# 水乡剪影 + 灯火
	var rng := RandomNumberGenerator.new()
	rng.seed = 8181
	var bx := center.x - r * 0.8
	while bx < center.x + r * 0.8:
		var w := rng.randf_range(16.0, 30.0)
		var h := rng.randf_range(14.0, 30.0)
		var base_y := ridge_y + rng.randf_range(-2.0, 8.0)
		draw_rect(Rect2(bx, base_y - h, w, h), Color(0.20, 0.16, 0.25, 0.85), true)
		draw_rect(Rect2(bx - 2.0, base_y - h - 4.0, w + 4.0, 4.0), Color(0.14, 0.11, 0.17, 0.9), true)
		if rng.randf() < 0.7:
			var wp := Vector2(bx + w * 0.5, base_y - h * 0.5)
			draw_circle(wp, 1.6, AncientTheme.alpha(AncientTheme.LAMP, 0.9))
			AncientDecor.soft_glow(self, wp, 10.0, AncientTheme.LAMP, 5, 0.030)
		bx += w + rng.randf_range(2.0, 6.0)

	# 水面：半圆底部一块，带倒影竖条
	var water_rect := Rect2(center.x - r, ridge_y + 16.0, r * 2.0, r * 1.1)
	draw_rect(water_rect, Color(0.16, 0.14, 0.22, 0.9), true)
	for i in range(9):
		var ry := water_rect.position.y + 4.0 + float(i) * 7.0
		var w := rng.randf_range(20.0, 70.0)
		var x := center.x - rng.randf_range(0.0, r * 1.4)
		draw_line(Vector2(x, ry), Vector2(x + w, ry), AncientTheme.alpha(AncientTheme.LAMP, rng.randf_range(0.06, 0.18)), 1.2, true)

	# 窗框：内圈木边 + 外圈木雕 + 一圈极细金线
	draw_arc(center, r, 0.0, TAU, 72, Color(0.28, 0.20, 0.18), 7.0, true)
	draw_arc(center, r + 4.0, 0.0, TAU, 72, Color(0.18, 0.13, 0.12), 3.0, true)
	draw_arc(center, r + 6.0, 0.0, TAU, 72, Color(1.0, 0.80, 0.56, 0.16), 1.2, true)
	# 木雕花格：沿圆周均布的小卷云
	for i in range(12):
		var a := TAU * float(i) / 12.0
		var p := center + Vector2(cos(a), sin(a)) * (r + 12.0)
		AncientDecor.cloud_scroll(self, p, 7.0, 1.0, Color(0.34, 0.25, 0.22, 0.85), 1.0)

	# 窗下的一张窄案，摆一只小瓶
	var ledge := Rect2(center.x - r * 0.72, center.y + r + 16.0, r * 1.44, 8.0)
	draw_rect(ledge, Color(0.22, 0.16, 0.14, 0.95), true)
	draw_line(Vector2(ledge.position.x, ledge.position.y), Vector2(ledge.end.x, ledge.position.y), Color(1.0, 0.80, 0.56, 0.10), 1.2)


# ---------------------------------------------------------------- 书案

func _draw_desk(s: Vector2) -> void:
	var top_y := s.y * 0.80
	# 案面：一条厚木，受灯光影响左亮右暗
	AncientDecor.hgrad(self, Rect2(0.0, top_y, s.x * 0.46, 14.0), Color(0.34, 0.24, 0.19, 0.96), Color(0.24, 0.17, 0.14, 0.96))
	draw_line(Vector2(0.0, top_y), Vector2(s.x * 0.46, top_y), Color(1.0, 0.82, 0.58, 0.18), 1.4)
	draw_rect(Rect2(0.0, top_y + 14.0, s.x * 0.46, s.y - top_y - 14.0), Color(0.16, 0.12, 0.11, 0.96), true)
	# 案沿的木纹
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	for _i in range(16):
		var y := top_y + rng.randf_range(1.0, 12.0)
		var x := rng.randf_range(0.0, s.x * 0.4)
		draw_line(Vector2(x, y), Vector2(x + rng.randf_range(20.0, 80.0), y), Color(0.10, 0.07, 0.06, 0.25), 1.0)


func _draw_objects(s: Vector2) -> void:
	var top_y := s.y * 0.80

	# 摊开的书：两页 + 书脊 + 几行墨字
	var book_c := Vector2(s.x * 0.19, top_y - 6.0)
	var bw := 118.0
	var bh := 44.0
	for side in [-1.0, 1.0]:
		var page := Rect2(book_c.x + (0.0 if side < 0 else 0.0) - bw * 0.5 + (0.0 if side < 0 else bw * 0.5), book_c.y - bh * 0.5, bw * 0.5, bh)
		draw_colored_polygon(PackedVector2Array([
			page.position + Vector2(0, 2.0),
			page.position + Vector2(page.size.x, 0.0),
			page.position + Vector2(page.size.x, page.size.y),
			page.position + Vector2(0, page.size.y - 2.0),
		]), Color(0.86, 0.80, 0.70, 0.92))
		# 版框与竖排字
		var inner := page.grow(-5.0)
		draw_rect(inner, Color(0.42, 0.30, 0.26, 0.22), false, 0.8)
		for c in range(3):
			var x := inner.position.x + inner.size.x * (0.24 + 0.26 * float(c))
			draw_line(Vector2(x, inner.position.y + 3.0), Vector2(x, inner.end.y - 4.0), Color(0.28, 0.20, 0.20, 0.30), 1.2)
	# 书脊阴影
	draw_line(Vector2(book_c.x, book_c.y - bh * 0.5), Vector2(book_c.x, book_c.y + bh * 0.5), Color(0.30, 0.22, 0.18, 0.55), 3.0)

	# 砚台：一方深色石砚，墨池里有一点反光
	var ink := Vector2(s.x * 0.33, top_y - 4.0)
	draw_rect(Rect2(ink.x - 24.0, ink.y - 12.0, 48.0, 22.0), Color(0.16, 0.14, 0.15, 0.96), true)
	draw_rect(Rect2(ink.x - 24.0, ink.y - 12.0, 48.0, 22.0), Color(1.0, 0.84, 0.60, 0.12), false, 1.0)
	draw_circle(Vector2(ink.x + 4.0, ink.y - 2.0), 8.0, Color(0.08, 0.07, 0.09, 0.95))
	draw_arc(Vector2(ink.x + 4.0, ink.y - 2.0), 8.0, PI * 1.05, PI * 1.5, 8, Color(1.0, 0.90, 0.70, 0.20), 1.2, true)
	# 搁在砚边的笔
	draw_line(Vector2(ink.x - 30.0, ink.y - 14.0), Vector2(ink.x - 6.0, ink.y - 20.0), Color(0.36, 0.26, 0.20, 0.95), 3.0)
	draw_line(Vector2(ink.x - 6.0, ink.y - 20.0), Vector2(ink.x + 2.0, ink.y - 22.0), Color(0.14, 0.11, 0.10, 0.95), 2.0)

	# 瓷瓶 + 一枝桃花
	var vase := Vector2(s.x * 0.055, top_y - 4.0)
	_vase(vase, 30.0)
	SceneKit.plum_branch(self, vase + Vector2(0, -30.0), Vector2(0.55, -0.84), 62.0, 2.2, AncientTheme.BLUSH, 4444)
	SceneKit.plum_branch(self, vase + Vector2(0, -30.0), Vector2(-0.42, -0.90), 48.0, 1.8, AncientTheme.BLUSH, 4445)


func _vase(at: Vector2, h: float) -> void:
	var w := 15.0
	var pts := PackedVector2Array([
		at + Vector2(-w * 0.30, 0),
		at + Vector2(w * 0.30, 0),
		at + Vector2(w * 0.42, -h * 0.34),
		at + Vector2(w * 0.50, -h * 0.62),
		at + Vector2(w * 0.30, -h * 0.82),
		at + Vector2(w * 0.34, -h),
		at + Vector2(-w * 0.34, -h),
		at + Vector2(-w * 0.30, -h * 0.82),
		at + Vector2(-w * 0.50, -h * 0.62),
		at + Vector2(-w * 0.42, -h * 0.34),
	])
	draw_colored_polygon(pts, Color(0.52, 0.56, 0.54, 0.90))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color(0.86, 0.90, 0.86, 0.35), 1.0, true)
	# 高光
	draw_line(at + Vector2(-w * 0.22, -h * 0.30), at + Vector2(-w * 0.22, -h * 0.74), Color(1, 1, 1, 0.22), 2.0)


# ---------------------------------------------------------------- 挂灯

func _draw_hanging_lantern(s: Vector2) -> void:
	var c := Vector2(s.x * 0.115, s.y * 0.20)
	# 吊绳
	draw_line(Vector2(c.x, 26.0), Vector2(c.x, c.y - 34.0), Color(0.28, 0.22, 0.20, 0.9), 1.6)
	SceneKit.lantern(self, c, 22.0, AncientTheme.LAMP, false)
	# 灯下的一圈暖光落在墙上
	AncientDecor.soft_glow(self, c + Vector2(0, 20.0), 90.0, Color(1.0, 0.74, 0.44), 12, 0.010)
