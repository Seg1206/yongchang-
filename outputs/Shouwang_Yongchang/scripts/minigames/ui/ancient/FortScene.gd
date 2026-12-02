extends Control
class_name FortScene

## 永昌堡 · 城砖 的背景：江南暮色。
##
## 左：永昌堡城墙、城楼、旗帜、城门拱、散落城砖与灯架。
## 右：水乡屋群、塔楼、石拱桥、河道灯火。
## 上：桃花枝从左上探入；下：水面倒影与底部金色流光。
## 全部矢量绘制，分近景 / 中景 / 远景三层，远景刻意压低对比以免抢棋盘。

const HORIZON := 436.0

## 正式美术素材（插画）。缺失时自动退回下面的矢量场景，保证任何环境都能跑
const TEX_PATH := "res://art/minigames/bg_fort.jpg"

var _time := 0.0
var _tex: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(TEX_PATH):
		_tex = load(TEX_PATH) as Texture2D
	set_process(_tex == null)


func _process(delta: float) -> void:
	# 只有矢量版的水面反光需要逐帧重绘
	_time += delta
	queue_redraw()


func _draw() -> void:
	var s := size
	if s.x < 10.0:
		return

	if _tex != null:
		_draw_photo(s)
		return

	_draw_sky(s)
	_draw_mountains(s)
	_draw_town(s)
	_draw_water(s)
	_draw_bridge(s)
	_draw_wall(s)
	_draw_ground(s)
	_draw_debris(s)
	SceneKit.lantern(self, Vector2(84.0, s.y * 0.66), 26.0, AncientTheme.LAMP, true)
	_draw_branch(s)
	SceneKit.vignette(self, Rect2(Vector2.ZERO, s), 0.62)
	SceneKit.gold_horizon(self, s.y - 10.0, s.x, AncientTheme.CHAMPAGNE)


## 贴图背景：cover 裁切 + 上下压暗，保证标题与按钮的对比度
func _draw_photo(s: Vector2) -> void:
	var ts := _tex.get_size()
	var k := maxf(s.x / ts.x, s.y / ts.y)
	var ds := ts * k
	draw_texture_rect(_tex, Rect2((s - ds) * 0.5, ds), false)
	AncientDecor.vgrad(self, Rect2(0.0, 0.0, s.x, 74.0), Color(0.07, 0.05, 0.10, 0.62), Color(0, 0, 0, 0))
	AncientDecor.vgrad(self, Rect2(0.0, s.y - 60.0, s.x, 60.0), Color(0, 0, 0, 0), Color(0.07, 0.05, 0.10, 0.42))
	SceneKit.vignette(self, Rect2(Vector2.ZERO, s), 0.55)


# ---------------------------------------------------------------- 天与山

func _draw_sky(s: Vector2) -> void:
	var rect := Rect2(Vector2.ZERO, Vector2(s.x, HORIZON + 30.0))
	SceneKit.sky(self, rect, [
		Color("#221C34"),
		Color("#3A2D4C"),
		Color("#63486A"),
		Color("#A2727E"),
		Color("#DCA285"),
	])
	SceneKit.stars(self, Rect2(Vector2.ZERO, Vector2(s.x, HORIZON * 0.7)), 46, 20261201)
	# 地平线上一团夕照余晖，压在水乡背后
	AncientDecor.soft_glow(self, Vector2(s.x * 0.62, HORIZON - 26.0), s.x * 0.34, Color(1.0, 0.72, 0.48), 16, 0.014)


func _draw_mountains(s: Vector2) -> void:
	SceneKit.ridge(self, HORIZON - 6.0, s.x, 74.0, AncientTheme.alpha(AncientTheme.DUSK, 0.55), 771, 0.62)
	SceneKit.ridge(self, HORIZON + 2.0, s.x, 52.0, AncientTheme.alpha(AncientTheme.HAZE, 0.42), 772, 0.45)
	SceneKit.mist_band(self, Rect2(0.0, HORIZON - 44.0, s.x, 64.0), AncientTheme.BLUSH, 0.55)


# ---------------------------------------------------------------- 右侧水乡

func _draw_town(s: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242

	# 远处的塔：三层飞檐，压在右上
	var tower := Vector2(s.x * 0.90, HORIZON - 118.0)
	for i in range(3):
		var w := 40.0 - float(i) * 8.0
		var y := tower.y + float(i) * 26.0
		SceneKit.white_wall(self, Rect2(tower.x - w * 0.5, y, w, 24.0), Color(0.52, 0.42, 0.56))
		SceneKit.tile_roof(self, Rect2(tower.x - w * 0.72, y - 8.0, w * 1.44, 9.0), AncientTheme.alpha(AncientTheme.DUSK_DEEP, 0.92), 1)
		if i == 1:
			SceneKit.lit_window(self, Rect2(tower.x - 3.0, y + 8.0, 6.0, 8.0), AncientTheme.LAMP)

	# 屋群：越靠右越近，越高
	var x := s.x * 0.62
	var idx := 0
	while x < s.x + 20.0:
		var w := rng.randf_range(54.0, 86.0)
		var h := rng.randf_range(44.0, 88.0) * (0.75 + 0.55 * clampf((x - s.x * 0.62) / (s.x * 0.38), 0.0, 1.0))
		var base_y := HORIZON + rng.randf_range(-4.0, 6.0)
		var wall_rect := Rect2(x, base_y - h, w, h)
		var tone := Color(0.42, 0.34, 0.46).lerp(Color(0.66, 0.55, 0.62), rng.randf())

		SceneKit.white_wall(self, wall_rect, tone)
		# 马头墙：两侧翘起的短墙
		SceneKit.white_wall(self, Rect2(wall_rect.position.x - 3.0, wall_rect.position.y + 6.0, 6.0, h - 6.0), tone.darkened(0.06))
		SceneKit.white_wall(self, Rect2(wall_rect.end.x - 3.0, wall_rect.position.y + 6.0, 6.0, h - 6.0), tone.darkened(0.06))

		# 屋顶
		SceneKit.tile_roof(self, Rect2(wall_rect.position.x - 6.0, wall_rect.position.y - 10.0, w + 12.0, 11.0), AncientTheme.alpha(AncientTheme.DUSK_DEEP, 0.95), 2)

		# 窗：一栋一到两扇，亮着的才有生气
		var win_count := rng.randi_range(1, 2)
		for k in range(win_count):
			var wr := Rect2(
				wall_rect.position.x + 10.0 + float(k) * (w - 26.0) / maxf(1.0, float(win_count)),
				wall_rect.position.y + h * rng.randf_range(0.30, 0.52),
				10.0,
				12.0
			)
			if rng.randf() < 0.78:
				SceneKit.lit_window(self, wr, AncientTheme.LAMP)
			else:
				draw_rect(wr, AncientTheme.alpha(AncientTheme.DUSK_DEEP, 0.75), true)

		# 门口挂的小灯
		if rng.randf() < 0.55:
			draw_circle(Vector2(wall_rect.position.x + w * 0.5, wall_rect.end.y - h * 0.22), 2.0, AncientTheme.alpha(AncientTheme.LAMP, 0.85))
			AncientDecor.soft_glow(self, Vector2(wall_rect.position.x + w * 0.5, wall_rect.end.y - h * 0.22), 12.0, AncientTheme.LAMP, 6, 0.030)

		x += w + rng.randf_range(-6.0, 10.0)
		idx += 1
		if idx > 8:
			break


func _draw_water(s: Vector2) -> void:
	var rect := Rect2(0.0, HORIZON, s.x, s.y - HORIZON)
	SceneKit.water(self, rect, Color("#2A2338"), Color(1.0, 0.74, 0.46), 99887)

	# 水面上的浮光：随时间轻微呼吸，只画几条，避免整屏闪
	for i in range(5):
		var y := HORIZON + 20.0 + float(i) * 26.0
		var w := s.x * (0.18 + 0.05 * float(i))
		var x := s.x * 0.42 + sin(_time * 0.6 + float(i)) * 12.0
		var a := 0.05 + 0.03 * sin(_time * 0.9 + float(i) * 1.7)
		draw_line(Vector2(x, y), Vector2(x + w, y), Color(1.0, 0.84, 0.62, a), 1.2, true)


func _draw_bridge(s: Vector2) -> void:
	SceneKit.arch_bridge(self, Vector2(s.x * 0.735, HORIZON + 2.0), 210.0, 64.0, AncientTheme.alpha(Color(0.30, 0.25, 0.36), 0.92))
	# 桥洞里的水面反光
	draw_arc(Vector2(s.x * 0.735, HORIZON + 2.0), 62.0, PI, TAU, 20, AncientTheme.alpha(AncientTheme.LAMP, 0.22), 2.0, true)


# ---------------------------------------------------------------- 左侧城墙

func _draw_wall(s: Vector2) -> void:
	var top := 168.0
	var bottom := HORIZON + 6.0
	var right := s.x * 0.30

	# 墙体：左侧压深，右侧受夕照
	AncientDecor.hgrad(self, Rect2(0.0, top, right, bottom - top), Color(0.16, 0.13, 0.20), Color(0.27, 0.22, 0.29))

	# 砖缝：横平竖直，错缝，越靠下越密（透视）
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var y := top + 6.0
	var row := 0
	while y < bottom:
		var a := 0.16 + 0.10 * (0.5 + 0.5 * sin(float(row) * 0.7))
		draw_line(Vector2(0.0, y), Vector2(right - float(row % 3) * 6.0, y), Color(0.05, 0.04, 0.07, a), 1.0)
		var seg := 26.0 + (y - top) * 0.06
		var bx := seg * (0.5 if row % 2 == 0 else 0.0)
		while bx < right:
			draw_line(Vector2(bx, y), Vector2(bx, minf(y + seg * 0.55, bottom)), Color(0.05, 0.04, 0.07, a * 0.9), 1.0)
			bx += seg
		y += seg * 0.55
		row += 1

	# 墙面受光：右侧一条暖边
	AncientDecor.hgrad(self, Rect2(right - 26.0, top, 26.0, bottom - top), Color(0, 0, 0, 0), Color(1.0, 0.72, 0.48, 0.10))

	# 墙顶垛口
	var merlon_w := 22.0
	var mx := -6.0
	while mx < right:
		draw_rect(Rect2(mx, top - 12.0, merlon_w, 13.0), Color(0.20, 0.16, 0.24), true)
		draw_line(Vector2(mx, top - 12.0), Vector2(mx + merlon_w, top - 12.0), Color(1.0, 0.80, 0.58, 0.16), 1.4)
		mx += merlon_w + 8.0

	# 墙顶受光的一条线
	draw_line(Vector2(0.0, top), Vector2(right, top), Color(1.0, 0.80, 0.58, 0.20), 1.6)

	# 城楼：墙顶的小楼，带飞檐
	var hall := Rect2(s.x * 0.045, top - 78.0, 128.0, 66.0)
	SceneKit.white_wall(self, hall, Color(0.28, 0.23, 0.31))
	# 飞檐：两端上翘
	var eave := PackedVector2Array([
		hall.position + Vector2(-16.0, -4.0),
		hall.position + Vector2(10.0, -16.0),
		hall.position + Vector2(hall.size.x * 0.5, -22.0),
		hall.position + Vector2(hall.size.x - 10.0, -16.0),
		hall.position + Vector2(hall.size.x + 16.0, -4.0),
		hall.position + Vector2(hall.size.x + 12.0, 4.0),
		hall.position + Vector2(-12.0, 4.0),
	])
	draw_colored_polygon(eave, Color(0.12, 0.10, 0.16))
	draw_polyline(PackedVector2Array([eave[0], eave[1], eave[2], eave[3], eave[4]]), Color(1.0, 0.80, 0.58, 0.22), 1.4, true)
	# 楼上的窗
	for i in range(3):
		SceneKit.lit_window(self, Rect2(hall.position.x + 18.0 + float(i) * 38.0, hall.position.y + 20.0, 12.0, 16.0), AncientTheme.LAMP)

	# 旗帜：两根旗杆，旗面带风
	_flag(Vector2(s.x * 0.20, top - 10.0), 74.0, 0.0)
	_flag(Vector2(s.x * 0.27, top - 6.0), 52.0, 0.6)

	# 城门拱
	var gate := Rect2(s.x * 0.135, bottom - 96.0, 84.0, 96.0)
	draw_rect(gate, Color(0.06, 0.05, 0.09), true)
	draw_arc(Vector2(gate.get_center().x, gate.position.y), gate.size.x * 0.5, PI, TAU, 24, Color(0.10, 0.08, 0.13), 6.0, true)
	draw_arc(Vector2(gate.get_center().x, gate.position.y), gate.size.x * 0.5 + 4.0, PI, TAU, 24, Color(1.0, 0.78, 0.54, 0.20), 1.6, true)
	# 门洞里透出的暖光
	AncientDecor.soft_glow(self, Vector2(gate.get_center().x, gate.end.y - 26.0), 46.0, Color(1.0, 0.72, 0.44), 10, 0.020)


func _flag(base: Vector2, height: float, phase: float) -> void:
	draw_line(base, base + Vector2(0, -height), AncientTheme.alpha(AncientTheme.INK_BROWN.lightened(0.25), 0.9), 2.0)
	var tip := base + Vector2(0, -height)
	var wave := sin(_time * 1.6 + phase) * 4.0
	var flag := PackedVector2Array([
		tip + Vector2(0, 2.0),
		tip + Vector2(30.0, 6.0 + wave),
		tip + Vector2(26.0, 22.0 + wave * 0.6),
		tip + Vector2(0, 26.0),
	])
	draw_colored_polygon(flag, Color(0.55, 0.20, 0.24, 0.88))
	draw_polyline(PackedVector2Array([flag[0], flag[1], flag[2], flag[3]]), Color(1.0, 0.72, 0.50, 0.20), 1.0, true)


# ---------------------------------------------------------------- 前景

func _draw_ground(s: Vector2) -> void:
	# 左下石阶：三级，压在水面之前
	var base_y := s.y - 40.0
	for i in range(3):
		var y := base_y + float(i) * 16.0
		var w := 300.0 - float(i) * 34.0
		draw_rect(Rect2(0.0, y, w, 16.0), Color(0.19, 0.15, 0.22, 0.92), true)
		draw_line(Vector2(0.0, y), Vector2(w, y), Color(1.0, 0.80, 0.58, 0.12), 1.2)
	# 石阶边缘的苔痕
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	for _i in range(26):
		var p := Vector2(rng.randf_range(0.0, 280.0), rng.randf_range(base_y, s.y))
		draw_circle(p, rng.randf_range(1.0, 3.0), Color(0.32, 0.38, 0.30, rng.randf_range(0.10, 0.26)))


func _draw_debris(s: Vector2) -> void:
	# 散落的城砖：几块歪斜的砖，呼应"修城墙"的主题
	var rng := RandomNumberGenerator.new()
	rng.seed = 9898
	var spots := [
		Vector2(46.0, s.y - 74.0),
		Vector2(104.0, s.y - 46.0),
		Vector2(168.0, s.y - 86.0),
		Vector2(214.0, s.y - 40.0),
		Vector2(92.0, s.y - 108.0),
	]
	for i in range(spots.size()):
		var c: Vector2 = spots[i]
		var w := rng.randf_range(30.0, 44.0)
		var h := rng.randf_range(15.0, 20.0)
		var rot := rng.randf_range(-0.35, 0.35)
		_brick_quad(c, Vector2(w, h), rot, Color(0.30, 0.25, 0.30, 0.95))


func _brick_quad(center: Vector2, size: Vector2, rot: float, color: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var cs := cos(rot)
	var sn := sin(rot)
	var pts := PackedVector2Array()
	for corner in [Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy)]:
		var p: Vector2 = corner
		pts.append(center + Vector2(p.x * cs - p.y * sn, p.x * sn + p.y * cs))
	draw_colored_polygon(pts, color)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color(0.08, 0.06, 0.10, 0.55), 1.0, true)
	# 顶面受光
	draw_line(pts[0], pts[1], Color(1.0, 0.84, 0.62, 0.20), 1.4)


func _draw_branch(s: Vector2) -> void:
	SceneKit.plum_branch(self, Vector2(-8.0, s.y * 0.02), Vector2(0.95, 0.30), s.x * 0.30, 5.5, AncientTheme.BLUSH, 3131)
	SceneKit.plum_branch(self, Vector2(-6.0, s.y * 0.16), Vector2(0.86, 0.50), s.x * 0.20, 3.4, AncientTheme.BLUSH.lerp(Color(1, 0.9, 0.92), 0.3), 3132)
