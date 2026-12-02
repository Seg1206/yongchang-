extends SkeletonModifier3D

const BONES := ["Spine","Chest","Neck","Head","Arm.L","Arm.R","Forearm.L","Forearm.R",
	"Hand.L","Hand.R","Thigh.L","Thigh.R","Shin.L","Shin.R","Foot.L","Foot.R",
	"Hair","SilkRibbon.L","SilkRibbon.R","Skirt.L","Skirt.R"]

var joints := {}
var axes := {}
var strength := 0.0
var wind := Vector3.ZERO
var target_strength := 0.0
var target_wind := Vector3.ZERO
var landing := 0.0
var descent := -1.0
var phase := 0.0


func _ready() -> void:
	var skeleton := get_skeleton()
	for bone in BONES:
		var index := skeleton.find_bone(bone)
		if index >= 0:
			joints[bone] = index
			axes[bone] = skeleton.get_bone_global_rest(index).basis.orthonormalized().get_rotation_quaternion()


func _process_modification_with_delta(delta: float) -> void:
	strength = lerpf(strength, target_strength, 1.0 - exp(-delta * 12.0))
	wind = wind.lerp(target_wind, 1.0 - exp(-delta * 6.0))
	phase += delta
	if strength < .002 and landing < .002:
		return
	var breeze := sin(phase * 6.1)
	var glide := clampf(wind.z * 16.0, -7.0, 7.0)
	var drift := clampf(wind.x * 21.0, -7.0, 7.0)
	var lift := clampf(wind.y * 9.2, -9.5, 11.0)
	_pose("Spine", Vector3(-glide*.55+landing*4.0, 0, drift*.31), maxf(strength, landing))
	_pose("Chest", Vector3(-2.2-glide*.35+landing*4.5, breeze*1.1, drift*.34), maxf(strength, landing))
	_pose("Neck", Vector3(2.5+glide*.3, -breeze*.9, -drift*.29), strength)
	_pose("Head", Vector3(2.0+landing*3.5, -breeze*1.75, -drift*.34), maxf(strength, landing))
	_pose("Hair", Vector3(-5.0-lift*.57 + 4.2*sin(phase*6.8-.45), drift*.54+breeze*2.3, drift+3.4*sin(phase*5.4)), strength)
	for suffix in [".L",".R"]:
		var side := 1.0 if suffix == ".L" else -1.0
		var flutter := sin(phase * 7.5 + side * 1.18)
		_pose("SilkRibbon"+suffix, Vector3(-10.0-lift*.56+11.2*flutter, drift*.96+side*flutter*4.0,
			side*9.5+drift*.93+7.2*sin(phase*9.0+side*.82)), strength)
		_pose("Skirt"+suffix, Vector3(-3.0-lift*.41 + 3.2*sin(phase*6.7 - side*.55),
			-side*(2.0+2.4*flutter), side*(4.6+2.6*flutter)+drift*.39), strength)
		if descent >= 0.0:
			_descent_gesture(suffix, side, descent)
		else:
			_pose("Arm"+suffix, Vector3(-8.0+2.8*flutter, 0, side*(16.0+4.4*flutter)), strength)
			_pose("Forearm"+suffix, Vector3(10.0+3.4*flutter, side*2.6, side*2.0), strength)
			_pose("Hand"+suffix, Vector3(3.3*flutter, side*2.0, side*4.0), strength)
		_pose("Thigh"+suffix, Vector3(-2.8+side*3.2+2.8*flutter+landing*3.8, 0, 0), maxf(strength, landing))
		_pose("Shin"+suffix, Vector3(3.4+2.9*flutter+landing*6.0, 0, 0), maxf(strength, landing))
		_pose("Foot"+suffix, Vector3(-2.6-2.2*flutter-landing*3.4, 0, 0), maxf(strength, landing))


func _descent_gesture(suffix: String, side: float, t: float) -> void:
	# One hand leads the descent, while the other opens outward for balance.
	var leading := suffix == ".R"
	var delay := 0.0 if leading else .085
	var lift_hand := smoothstep(.02 + delay, .25 + delay, t)
	var extend := smoothstep(.30 + delay, .60 + delay, t)
	var lower := smoothstep(.66 + delay*.40, .96 + delay*.22, t)
	var arm := Vector3(-19.0, side*4.0, side*12.0) if leading else Vector3(-7.0, 0, side*17.0)
	var reach := Vector3(-30.0, side*3.5, side*13.5) if leading else Vector3(-9.0, 0, side*26.0)
	var elbow := Vector3(-47.0, -side*9.0, -side*9.0) if leading else Vector3(-29.0, -side*5.0, -side*6.0)
	var stretched_elbow := Vector3(-17.0, side*3.0, -side*5.0) if leading else Vector3(-21.0, side*4.0, side*4.0)
	var wrist := Vector3(9.0, side*10.0, -side*11.0)
	var opened_wrist := Vector3(-11.0, -side*9.0, side*7.0) if leading else Vector3(-6.0, side*7.0, side*11.0)
	var weight := lift_hand * (1.0 - lower)
	_pose("Arm"+suffix, arm.lerp(reach, extend), weight)
	_pose("Forearm"+suffix, elbow.lerp(stretched_elbow, extend), weight)
	_pose("Hand"+suffix, wrist.lerp(opened_wrist, extend), weight)


func _pose(name: String, degrees: Vector3, amount: float) -> void:
	if not joints.has(name):
		return
	var skeleton := get_skeleton()
	var index: int = joints[name]
	var basis: Quaternion = axes[name]
	var delta := Quaternion.from_euler(degrees * (PI/180.0))
	var desired := skeleton.get_bone_rest(index).basis.get_rotation_quaternion() * basis.inverse() * delta * basis
	var original := skeleton.get_bone_pose_rotation(index)
	skeleton.set_bone_pose_rotation(index, original.slerp(desired, amount))
