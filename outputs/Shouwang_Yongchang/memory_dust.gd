extends Control
var points := PackedVector2Array()
var colors := PackedColorArray()
var elapsed := 0.0
func _ready():
	var img := preload("res://art/gu_face.png").get_image()
	img.resize(75,86,Image.INTERPOLATE_LANCZOS)
	for y in 86:
		for x in 75:
			points.append(Vector2(x,y)*3.05)
			colors.append(img.get_pixel(x,y))
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(dt):
	if visible:
		elapsed+=dt
		queue_redraw()
func _draw():
	var amount := smoothstep(0.0,2.8,elapsed)
	for i in points.size():
		var p := points[i]
		var source := Vector2(sin(i*3.17+elapsed)*250,cos(i*.72+elapsed)*140)
		draw_circle(p+source*(1-amount),1.9,colors[i])
