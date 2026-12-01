extends CharacterBody3D

const MoverVisual = preload("res://art/mover_visual.gd")
const WALK_SPEED := 5.2
const SPRINT_SPEED := 7.6

var facing := Vector3.FORWARD
var view_right := Vector3.RIGHT
var view_down := Vector3.BACK
@onready var model: MoverVisual = $Model


func reset_to(origin: Vector3) -> void:
	global_position = origin
	velocity = Vector3.ZERO
	facing = Vector3(-0.22, 0, -1).normalized()
	model.rotation.y = atan2(facing.x, facing.z)


func drive(input: Vector2, sprinting: bool, carrying: bool, charge: float, delta: float) -> void:
	var direction := view_right * input.x + view_down * input.y
	var speed := SPRINT_SPEED if sprinting else WALK_SPEED
	if carrying:
		speed *= 0.87
	if charge >= 0.0:
		speed *= 0.67
	var target := direction * speed
	var acceleration := 32.0 if input.length_squared() > 0.001 else 49.0
	var planar := Vector2(velocity.x, velocity.z).move_toward(
			Vector2(target.x, target.z), acceleration * delta)
	velocity.x = planar.x
	velocity.z = planar.y
	velocity.y = -0.4 if is_on_floor() else velocity.y + get_gravity().y * delta
	move_and_slide()
	if direction.length_squared() > 0.015:
		facing = direction.normalized()
		model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z),
				1.0 - exp(-18.0 * delta))
	model.set_pose(planar.length() / SPRINT_SPEED, carrying, maxf(0.0, charge), delta)


func hold_point(radius: float) -> Vector3:
	return global_position + facing * (0.52 + radius * 0.20) + Vector3.UP * (1.2 + radius * 0.34)
