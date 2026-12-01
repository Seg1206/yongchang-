extends Node2D
class_name AmbientParticles

## 环境粒子：飘落桃花、浮尘、灯笼旁的微光。
##
## 用 CPUParticles2D + 程序生成的纹理，不依赖外部美术素材；
## 纹理只生成一次并缓存，密度刻意压低，且绝不接收鼠标输入。

enum Kind { PETALS, DUST, MOTES }

var kind: Kind = Kind.PETALS
var area := Rect2(Vector2.ZERO, Vector2(1080, 608))
var density := 1.0
var tint := AncientTheme.BLUSH

static var _petal_tex: ImageTexture
static var _dot_tex: ImageTexture


func _ready() -> void:
	var p := CPUParticles2D.new()
	p.position = area.get_center()
	p.amount = maxi(4, int(_base_amount() * density))
	p.lifetime = _base_lifetime()
	p.preprocess = p.lifetime * 0.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = area.size * 0.5
	p.local_coords = false
	p.z_index = -1

	match kind:
		Kind.PETALS:
			p.texture = _petal_texture()
			p.direction = Vector2(0.35, 1.0)
			p.spread = 32.0
			p.gravity = Vector2(9.0, 17.0)
			p.initial_velocity_min = 5.0
			p.initial_velocity_max = 18.0
			p.angular_velocity_min = -26.0
			p.angular_velocity_max = 26.0
			p.scale_amount_min = 0.55
			p.scale_amount_max = 1.15
			p.color = AncientTheme.alpha(tint, 0.80)
		Kind.DUST:
			p.texture = _dot_texture()
			p.direction = Vector2(0.2, -1.0)
			p.spread = 60.0
			p.gravity = Vector2(2.0, -3.0)
			p.initial_velocity_min = 2.0
			p.initial_velocity_max = 7.0
			p.scale_amount_min = 0.25
			p.scale_amount_max = 0.65
			p.color = AncientTheme.alpha(AncientTheme.LAMP, 0.34)
		Kind.MOTES:
			p.texture = _dot_texture()
			p.direction = Vector2(0.0, -1.0)
			p.spread = 180.0
			p.gravity = Vector2(0.0, -4.0)
			p.initial_velocity_min = 3.0
			p.initial_velocity_max = 11.0
			p.scale_amount_min = 0.4
			p.scale_amount_max = 1.0
			p.color = AncientTheme.alpha(AncientTheme.LAMP, 0.55)

	add_child(p)


func _base_amount() -> int:
	match kind:
		Kind.PETALS:
			return 16
		Kind.DUST:
			return 34
		_:
			return 12


func _base_lifetime() -> float:
	match kind:
		Kind.PETALS:
			return 13.0
		Kind.DUST:
			return 9.0
		_:
			return 7.0


# ---------------------------------------------------------------- 纹理

static func _petal_texture() -> ImageTexture:
	if _petal_tex != null:
		return _petal_tex
	var s := 26
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	for y in range(s):
		for x in range(s):
			# 花瓣：一个压扁的椭圆，右下角收个尖
			var dx := (float(x) + 0.5 - c) / (c * 0.82)
			var dy := (float(y) + 0.5 - c) / (c * 0.94)
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf((1.0 - d) * 2.6, 0.0, 1.0)
			if a <= 0.0:
				continue
			# 靠近下缘略微透，像薄花瓣
			a *= clampf(1.0 - maxf(0.0, dy) * 0.35, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.92, 0.94, a))
	_petal_tex = ImageTexture.create_from_image(img)
	return _petal_tex


static func _dot_texture() -> ImageTexture:
	if _dot_tex != null:
		return _dot_tex
	var s := 16
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s) * 0.5
	for y in range(s):
		for x in range(s):
			var dx := (float(x) + 0.5 - c) / c
			var dy := (float(y) + 0.5 - c) / c
			var d := clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
			var a := pow(1.0 - d, 2.2)
			if a <= 0.002:
				continue
			img.set_pixel(x, y, Color(1.0, 0.96, 0.88, a))
	_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex
