extends SkeletonModifier3D

const BONES := ["Spine", "Chest", "Neck", "Head", "Arm.L", "Arm.R", "Forearm.L", "Forearm.R",
	"Hand.L", "Hand.R", "Thigh.L", "Thigh.R", "Shin.L", "Shin.R", "Foot.L", "Foot.R",
	"Hair", "SilkRibbon.L", "SilkRibbon.R", "Skirt.L", "Skirt.R"]
const SIDES := [".L", ".R"]
const LIFT_DELAY := 0.24
const OPEN_END := 0.62

var joints := {}
var axes := {}
var arms: Array[Vector2] = []
var strength := 0.0
var wind := Vector3.ZERO
var target_strength := 0.0
var target_wind := Vector3.ZERO
var descent := -1.0
var flight := -1.0
var touchdown := -1.0
var palms := Vector3.ZERO

var phase := 0.0
var flight_blend := 0.0
var last_flight := 0.0
var pelvis := -1

func _ready() -> void:
	var skeleton := get_skeleton()
	pelvis = skeleton.find_bone("Pelvis")
	for bone in BONES:
		var index := skeleton.find_bone(bone)
		if index >= 0:
			joints[bone] = index
			axes[bone] = skeleton.get_bone_global_rest(index).basis.orthonormalized().get_rotation_quaternion()
	for suffix in SIDES:
		var shoulder := skeleton.get_bone_global_rest(joints["Arm" + suffix]).origin
		var elbow := skeleton.get_bone_global_rest(joints["Forearm" + suffix]).origin
		var wrist := skeleton.get_bone_global_rest(joints["Hand" + suffix]).origin
		arms.append(Vector2(shoulder.distance_to(elbow), elbow.distance_to(wrist)))

func clear() -> void:
	strength = 0.0
	target_strength = 0.0
	wind = Vector3.ZERO
	target_wind = Vector3.ZERO
	descent = -1.0
	flight = -1.0
	touchdown = -1.0
	flight_blend = 0.0
	last_flight = 0.0

func _process_modification_with_delta(delta: float) -> void:
	strength = lerpf(strength, target_strength, 1.0 - exp(-delta * 12.0))
	wind = wind.lerp(target_wind, 1.0 - exp(-delta * 7.0))
	flight_blend = lerpf(flight_blend, 1.0 if flight >= 0.0 else 0.0, 1.0 - exp(-delta * 16.0))
	if flight >= 0.0:
		last_flight = flight
	phase += delta
	var fall := maxf(
		smoothstep(0.73, 0.80, descent) * (1.0 - smoothstep(0.81, 0.98, descent)),
		smoothstep(0.0, 0.17, touchdown) * (1.0 - smoothstep(0.21, 0.88, touchdown)))
	var sweep := smoothstep(0.84, 0.92, descent) * (1.0 - smoothstep(0.93, 1.0, descent))
	sweep = maxf(sweep, smoothstep(0.34, 0.60, touchdown) * (1.0 - smoothstep(0.64, 1.0, touchdown)))
	var lift := smoothstep(0.0, LIFT_DELAY, last_flight) * flight_blend
	var unfold := smoothstep(LIFT_DELAY * 0.72, OPEN_END, last_flight)
	var gather := lift * (1.0 - unfold)
	var speed := clampf(Vector2(wind.x, wind.z).length() / 0.27, 0.0, 1.0)
	var glide := speed * flight_blend * unfold
	var weight := maxf(strength, maxf(fall, maxf(sweep, lift)))
	if weight < 0.002:
		return
	var breeze := sin(phase * 4.9)
	var drift := clampf(-wind.x * 28.0, -7.5, 7.5)
	var climb := clampf(wind.y * 19.0, -14.0, 12.0)
	var t := descent
	var incline := 12.0 * glide + 5.0 * gather + 15.0 * fall
	incline += 8.0 * smoothstep(0.42, 0.70, t) * (1.0 - smoothstep(0.72, 0.85, t))
	_pose("Spine", Vector3(incline * 0.46, -3.0 * fall, drift * 0.37 - 5.0 * fall), weight)
	_pose("Chest", Vector3(incline * 0.54 - 5.0 * lift * unfold, breeze * 2.1 + 5.0 * sweep, drift * 0.5), weight)
	_pose("Neck", Vector3(3.0 * fall + 4.0 * gather - 6.0 * glide, -breeze, -drift * 0.48), weight)
	_pose("Head", Vector3(4.5 * fall + 8.0 * gather - 7.0 * lift * unfold, -5.0 * breeze * strength + 9.0 * sweep,
		-1.8 - drift * 0.45), weight)
	_pose("Hair", Vector3(-7.0 - climb * 0.95 - 10.0 * glide + 6.0 * sin(phase * 6.3 - 0.5),
		drift * 0.7 + breeze * 3.1, drift + 4.5 * sin(phase * 5.2 - 0.6)), maxf(strength, fall * 0.41))
	if pelvis >= 0:
		var skeleton := get_skeleton()
		var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(pelvis)).basis
		var soft_step := Vector3(0.014, -0.082, 0.018) * fall
		skeleton.set_bone_pose_position(pelvis, skeleton.get_bone_pose_position(pelvis) + parent.inverse() * soft_step)

	for i in SIDES.size():
		var suffix: String = SIDES[i]
		var side := 1.0 if i == 0 else -1.0
		var flutter := sin(phase * 6.5 + side * 1.23)
		_pose("SilkRibbon" + suffix, Vector3(-12.0 - climb * 0.84 - 12.0 * glide + 14.6 * flutter,
			drift * 0.83 + side * flutter * 8.2, side * 13.0 + drift + 8.8 * sin(phase * 8.0 + side * 0.8)),
			maxf(strength, sweep * 0.60))
		_pose("Skirt" + suffix, Vector3(-4.0 - climb * 0.65 - 14.0 * glide + 4.3 * sin(phase * 6.3 - side * 0.68),
			-side * (2.0 + 3.0 * flutter), side * (6.2 + 3.2 * flutter) + drift * 0.46),
			maxf(strength, fall * 0.30))
		var knee := (19.0 if side < 0 else 12.0) * fall
		_pose("Thigh" + suffix, Vector3(-3.0 + side * 4.0 + flutter * strength * 3.2 - knee - 7.0 * glide, 0, 0), weight)
		_pose("Shin" + suffix, Vector3(3.8 + flutter * strength * 3.2 + knee * 1.52 + 9.0 * glide, 0, 0), weight)
		_pose("Foot" + suffix, Vector3(-3.4 - 2.0 * flutter * strength - knee * 0.44 - 3.0 * glide, 0, 0), weight)
		_gesture(i, suffix, side, fall, sweep, unfold, glide, weight)
	var skeleton := get_skeleton()
	palms = skeleton.to_global((_joint_origin("Hand.L") + _joint_origin("Hand.R")) * 0.5 + Vector3(0, 0.006, 0.042))

func _gesture(index: int, suffix: String, side: float, dip: float, sweep: float, unfold: float,
		glide: float, weight: float) -> void:
	var first_hand := side < 0.0
	var delay := 0.0 if first_hand else 0.045
	var float_wrist := Vector3(side * 0.244, 0.567 + 0.011 * side, 0.094)
	var gathered := Vector3(side * 0.050, 0.635 + 0.024 * side, 0.176)
	var opened := Vector3(side * (0.310 if first_hand else 0.293), 0.671 - 0.023 * side, 0.084 - 0.027 * side)
	var leading := Vector3(side * 0.200, 0.700, 0.232) if first_hand else Vector3(side * 0.264, 0.607, -0.087)
	var low := Vector3(side * (0.158 if first_hand else 0.233), 0.409 if first_hand else 0.478, 0.154)
	var salute := Vector3(side * 0.202, 0.779, 0.159) if first_hand else float_wrist
	var palm := float_wrist
	var twist := Vector3(4, 6.0 * side, -5.0 * side)
	if descent >= 0.0:
		var tuck := smoothstep(0.06 + delay, 0.34 + delay, descent)
		var open_sleeve := smoothstep(0.31 + delay, 0.62 + delay, descent)
		palm = float_wrist.lerp(gathered, tuck).lerp(opened, open_sleeve)
		twist = Vector3(-9.0, 14.0 * side, -18.0 * side).lerp(Vector3(5, -8.0 * side, 10.0 * side), open_sleeve)
	else:
		var flying := gathered.lerp(opened, unfold).lerp(leading, glide)
		palm = float_wrist.lerp(flying, flight_blend)
		twist = twist.lerp(Vector3(-6.0, 13.0 * side, -15.0 * side), flight_blend * (1.0 - unfold))
	palm = palm.lerp(low, dip).lerp(salute, sweep * (0.85 if first_hand else 0.35))
	palm.y += sin(phase * 4.6 + side) * 0.012 * strength * (1.0 - dip)
	var amount := weight * (1.0 - smoothstep(0.95, 1.0, descent))
	_reach(index, suffix, palm, amount)
	_pose("Hand" + suffix, twist + Vector3(-13.0 * sweep, 0, 4.0 * dip), amount)

func _reach(index: int, suffix: String, target: Vector3, amount: float) -> void:
	var shoulder := _joint_origin("Arm" + suffix)
	var wrist := _joint_origin("Hand" + suffix)
	var aim := wrist.lerp(target, amount) - shoulder
	var direction := aim.normalized()
	var lengths := arms[index]
	var distance := clampf(aim.length(), absf(lengths.x - lengths.y) + 0.008, lengths.x + lengths.y - 0.006)
	var elbow_out := Vector3(0.67 if index == 0 else -0.67, -0.83, -0.04)
	elbow_out = (elbow_out - direction * elbow_out.dot(direction)).normalized()
	var along := (distance * distance + lengths.x * lengths.x - lengths.y * lengths.y) / (2.0 * distance)
	var bend := sqrt(maxf(0.0, lengths.x * lengths.x - along * along))
	_aim_joint("Arm" + suffix, "Forearm" + suffix, shoulder + direction * along + elbow_out * bend, amount)
	_aim_joint("Forearm" + suffix, "Hand" + suffix, shoulder + direction * distance, amount)

func _joint_origin(name: String) -> Vector3:
	return get_skeleton().get_bone_global_pose(joints[name]).origin

func _aim_joint(name: String, next_joint: String, target: Vector3, amount: float) -> void:
	var skeleton := get_skeleton()
	var index: int = joints[name]
	var joint := skeleton.get_bone_global_pose(index)
	var direction := (_joint_origin(next_joint) - joint.origin).normalized()
	var aim := (target - joint.origin).normalized()
	var change := Quaternion(direction, aim)
	var current := joint.basis.orthonormalized().get_rotation_quaternion()
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(index)).basis.orthonormalized().get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(index, parent.inverse() * Quaternion.IDENTITY.slerp(change, amount) * current)

func _pose(name: String, degrees: Vector3, amount: float) -> void:
	var skeleton := get_skeleton()
	var index: int = joints[name]
	var basis: Quaternion = axes[name]
	var delta := Quaternion.from_euler(degrees * (PI / 180.0))
	var desired := skeleton.get_bone_rest(index).basis.get_rotation_quaternion() * basis.inverse() * delta * basis
	skeleton.set_bone_pose_rotation(index, skeleton.get_bone_pose_rotation(index).slerp(desired, amount))
