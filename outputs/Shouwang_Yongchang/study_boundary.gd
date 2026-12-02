extends RefCounted

# Faces of the playable room. Window and camera rays use separate masks.
const MINIMUM := Vector3(-8.46, -.075, -3.76)
const MAXIMUM := Vector3(8.46, 4.80, 6.19)
const COLLISION_LAYER := 8
const THICKNESS := .26


static func build(parent: Node3D) -> void:
	var shell := StaticBody3D.new()
	shell.name = "StudyBoundary"
	shell.collision_layer = COLLISION_LAYER
	shell.collision_mask = 0
	parent.add_child(shell)
	for axis in 3:
		for side in [-1.0, 1.0]:
			var size := MAXIMUM - MINIMUM + Vector3.ONE * THICKNESS
			size[axis] = THICKNESS
			var center := (MINIMUM + MAXIMUM) * .5
			center[axis] = (MINIMUM[axis] if side < 0 else MAXIMUM[axis]) + side * THICKNESS * .5
			var collider := CollisionShape3D.new()
			var wall := BoxShape3D.new()
			wall.size = size
			collider.shape = wall
			collider.position = center
			shell.add_child(collider)
