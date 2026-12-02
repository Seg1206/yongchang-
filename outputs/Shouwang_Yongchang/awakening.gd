extends RefCounted

const NAMES:=["Wake_Up","Sit_Up","Stretch","Rub_Eyes","Look_Around"]
const LENGTHS:=[2.6,3.2,2.9,2.5,3.8]
const BONES:=["Spine","Chest","Neck","Head","Hair","Arm.L","Arm.R","Clavicle.L","Clavicle.R","Forearm.L","Forearm.R","Hand.L","Hand.R","Thigh.L","Thigh.R","Shin.L","Shin.R","Skirt.L","Skirt.R"]

func pose(clip:int,u:float,bone:String)->Vector3:
	var sit:=1.0 if clip>1 else (smoothstep(.06,.94,u) if clip==1 else 0.0)
	var pulse:=sin(PI*u)**2
	var reach:=pulse if clip==2 else 0.0
	var rub:=pulse if clip==3 else 0.0
	var brace:=pulse if clip==1 else 0.0
	var stir:=pulse if clip==0 else 0.0
	var side:=1.0 if bone.ends_with(".L") else -1.0
	var look:=0.0
	var down:=0.0
	if clip==4:
		look=28*smoothstep(0,.23,u)-55*smoothstep(.34,.64,u)+27*smoothstep(.74,.98,u)
		down=18*smoothstep(.73,1,u)
	match bone.get_slice(".",0):
		"Spine":return Vector3(8+15*brace-13*reach,0,4*(1-sit))
		"Chest":return Vector3(4+7*brace-8*reach,look*.17,-6*brace)
		"Head":return Vector3(3+down-7*stir,look*.65,4*stir+6*rub)
		"Neck":return Vector3(down*.28,look*.22,-5*brace)
		"Hair":return Vector3(-down*.5+9*sin(TAU*u)*pulse, -look*.32,6*brace)
		"Thigh":return Vector3(-22-61*sit,side*7,side*16)
		"Shin":return Vector3(29+9*sit,0,0)
		"Skirt":return Vector3(12+21*sit+5*sin(TAU*u)*pulse,0,side*8)
		"Clavicle":return Vector3(0,0,side*(9*reach+3*brace))
		"Arm":return Vector3(12-30*brace+32*reach+(55*rub if side<0 else 0),0,side*(9+137*reach+19*brace))
		"Forearm":return Vector3(28-22*brace+12*reach+(78*rub if side<0 else 0),side*8,0)
		"Hand":return Vector3(6*stir+20*brace+8*rub*sin(TAU*u*2),side*7*stir,0)
	return Vector3.ZERO

func install(player:AnimationPlayer,skel:Skeleton3D):
	var lib:=AnimationLibrary.new()
	var path:=player.get_node(player.root_node).get_path_to(skel)
	for c in NAMES.size():
		var a:=Animation.new()
		a.length=LENGTHS[c]
		for name in BONES:
			var id:=skel.find_bone(name)
			if id<0:continue
			var rest:=skel.get_bone_rest(id).basis.get_rotation_quaternion()
			var global_rest:=skel.get_bone_global_rest(id).basis.orthonormalized().get_rotation_quaternion()
			var track:=a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(track,NodePath(str(path)+":"+name))
			for k in 49:
				var u:=k/48.0
				var delta:=Quaternion.from_euler(pose(c,u,name)*PI/180)
				a.rotation_track_insert_key(track,u*a.length,rest*global_rest.inverse()*delta*global_rest)
		lib.add_animation(NAMES[c],a)
	player.add_animation_library("Awakening",lib)

