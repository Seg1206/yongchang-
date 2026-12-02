extends Control
var slots:Array=[]
var elapsed:=0.0
var trial:=-1.0
func _process(dt):
	if visible:
		elapsed+=dt
		if trial>=0:trial+=dt
		queue_redraw()
func _draw():
	if slots.size()!=2:return
	draw_rect(Rect2(0,0,330,168),Color("#493026ee"))
	draw_rect(Rect2(0,0,330,168),Color("#e7bd81"),false,2)
	var pts:=PackedVector2Array()
	for i in 4:
		var h:int=[4,slots[0],slots[1],1][i]
		pts.append(Vector2(29+i*89,136-h*23))
	for i in 3:
		draw_line(pts[i],pts[i+1],Color("#d2af75"),3,true)
	for i in 4:
		draw_circle(pts[i],6,Color("#f3e3b9"))
		draw_line(pts[i]+Vector2(0,6),Vector2(pts[i].x,148),Color("#92775e"),2)
	var t:=fmod(maxf(0,trial)*1.6,3.0)
	var seg:=int(t)
	for i in range(seg+1):
		if pts[i+1].y<=pts[i].y:
			t=minf(t,i)
			break
	if trial>=0:
		var j:=mini(int(t),2)
		draw_circle(pts[j].lerp(pts[j+1],t-j)-Vector2(0,5),5,Color("#a7e9e0"))

