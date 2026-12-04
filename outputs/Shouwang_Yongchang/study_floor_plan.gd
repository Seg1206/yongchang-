extends TextureRect

const BOUNDS := preload("res://study_boundary.gd")
const ROOM_MIN := Vector2(BOUNDS.MINIMUM.x, BOUNDS.MINIMUM.z)
const ROOM_SPAN := Vector2(BOUNDS.MAXIMUM.x, BOUNDS.MAXIMUM.z) - ROOM_MIN
const CANVAS := Vector2(274, 232)
# Inner edges of the playable floor measured on the painting.
const FLOOR := Rect2(24.5, 47.3, 227.8, 130.8)
const ART := preload("res://art/ui/study_painted_map.png")

func _ready() -> void:
	texture = ART
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_SCALE
	mouse_filter = MOUSE_FILTER_IGNORE

func pin(point: Vector2) -> Vector2:
	var uv := ((point-ROOM_MIN)/ROOM_SPAN).clamp(Vector2.ZERO,Vector2.ONE)
	return (FLOOR.position + uv*FLOOR.size) * (size / CANVAS)
