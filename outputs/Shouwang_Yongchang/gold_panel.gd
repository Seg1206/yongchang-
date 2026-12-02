extends ColorRect
func _draw():
	var gold:=Color("#d2a26d")
	draw_rect(Rect2(Vector2(3,3),size-Vector2(6,6)),gold,false,1)
	draw_rect(Rect2(Vector2(8,8),size-Vector2(16,16)),Color("#977248"),false,1)
	for x in [17.0,size.x-17]:
		for y in [17.0,size.y-17]:
			var c:=Vector2(x,y)
			for i in 5:
				draw_circle(c+Vector2.from_angle(i*TAU/5)*4,3,Color("#ecc1a1"))
			draw_circle(c,2,gold)
