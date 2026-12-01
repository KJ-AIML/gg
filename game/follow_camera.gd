extends Camera3D

const OFFSET := Vector3(10.2, 24.4, 19.7)
const TITLE_FOCUS := Vector3(-4.2, 0.35, -1.45)
const PLAY_SIZE := 15.4
var focus := TITLE_FOCUS


func _ready() -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL
	size = 23.6
	place()


func follow(target: Vector3, delta: float) -> void:
	var target_focus := target + Vector3(0, 0.3, -1.25)
	focus = focus.lerp(target_focus, 1.0 - exp(-5.5 * delta))
	size = lerpf(size, PLAY_SIZE, 1.0 - exp(-3.0 * delta))
	place()


func place() -> void:
	global_position = focus + OFFSET
	look_at(focus, Vector3.UP)


func screen_right() -> Vector3:
	return Vector3(OFFSET.z, 0.0, -OFFSET.x).normalized()


func screen_down() -> Vector3:
	return Vector3(OFFSET.x, 0.0, OFFSET.z).normalized()
