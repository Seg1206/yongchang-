extends RefCounted

# World coordinates follow the original walkable furniture surfaces.
const DESK_TOPS := [Vector3(-1.87,1.28,1.10),Vector3(1.04,1.28,1.10)]
const DESK_FACE := 1.33
const DAYBED_FACE := -.99
const DAYBED_TOP := .79

func nearby(foot:Vector3) -> Array[Vector3]:
	var best: Array[Vector3] = []
	var distance := .255
	var candidates: Array[Array] = []
	for deck:Vector3 in DESK_TOPS:
		candidates.append([Vector3(deck.x,foot.y,DESK_FACE),deck])
	if foot.x>=2.26 and foot.x<=4.54:
		var x:=clampf(foot.x,2.44,4.32)
		candidates.append([Vector3(x,foot.y,DAYBED_FACE),Vector3(x,DAYBED_TOP,-1.25)])
	for entry in candidates:
		var start:Vector3=entry[0]
		var top:Vector3=entry[1]
		var gap:=foot.distance_to(start)
		if gap>=distance or foot.y>top.y-.095 or foot.z<start.z-.045:continue
		distance=gap
		var above:=Vector3(start.x,top.y+.075,start.z)
		best.assign([start,above,Vector3(top.x,above.y,top.z),top+Vector3.UP*.007])
	return best
