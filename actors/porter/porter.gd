extends CharacterBody3D

const MoverVisual = preload("res://art/mover_visual.gd")
const WALK_SPEED := 4.9
const SPRINT_SPEED := 7.5
const ACCELERATION := 36.0
const BRAKING := 57.0
const PIVOT_ACCELERATION := 65.0

var facing := Vector3.FORWARD
var view_right := Vector3.RIGHT
var view_down := Vector3.BACK
var ground_velocity := Vector3.ZERO
var _wanted_yaw := 0.0
@onready var model: MoverVisual = $Model


func reset_to(origin: Vector3, heading := Vector3(-0.22, 0.0, -1.0)) -> void:
	global_position = origin
	velocity = Vector3.ZERO
	ground_velocity = Vector3.ZERO
	facing = heading.normalized()
	_wanted_yaw = atan2(facing.x, facing.z)
	model.rotation.y = _wanted_yaw
	model.reset_pose()
	reset_physics_interpolation()


func look_toward(point: Vector3) -> void:
	var offset := point - global_position
	if Vector2(offset.x, offset.z).length_squared() > 0.02:
		_wanted_yaw = atan2(offset.x, offset.z)


func drive(input: Vector2, sprinting: bool, carrying: bool, charge: float, delta: float,
		radius := 0.0, heft := 0.0, aim := Vector3.ZERO, finishing_aim := false) -> void:
	var direction := view_right * input.x + view_down * input.y
	var speed := SPRINT_SPEED if sprinting else WALK_SPEED
	if carrying:
		speed *= lerpf(0.97, 0.81, heft)
	if charge >= 0.0:
		speed *= 0.62
	var target := direction * speed
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	var acceleration := BRAKING
	if direction.length_squared() > 0.0001:
		var detour := maxf(0.0, 1.0 - planar.normalized().dot(direction.normalized())) * 0.5
		acceleration = lerpf(ACCELERATION, PIVOT_ACCELERATION, detour)
		if planar.length_squared() < 0.04:
			acceleration = ACCELERATION
	planar = planar.move_toward(target, acceleration * lerpf(1.0, 0.88, heft) * delta)
	velocity.x = planar.x
	velocity.z = planar.z
	velocity.y = -0.4 if is_on_floor() else velocity.y + get_gravity().y * delta
	move_and_slide()
	var heading := aim if aim.length_squared() > 0.01 else direction
	if heading.length_squared() > 0.001:
		_wanted_yaw = atan2(heading.x, heading.z)
	var previous_yaw := model.rotation.y
	var remaining := angle_difference(previous_yaw, _wanted_yaw)
	var max_turn := 24.0 if finishing_aim else lerpf(17.0, 12.6, heft)
	var response := 42.0 if finishing_aim else 27.0
	var turn := clampf(remaining * (1.0 - exp(-response * delta)), -max_turn * delta, max_turn * delta)
	model.rotation.y = wrapf(previous_yaw + turn, -PI, PI)
	facing = Vector3(sin(model.rotation.y), 0.0, cos(model.rotation.y))

	var measured := get_real_velocity()
	var horizontal := Vector3(measured.x, 0.0, measured.z)
	var acceleration_world := ((horizontal - ground_velocity) / delta).limit_length(65.0)
	ground_velocity = horizontal
	var local_frame := model.global_basis.orthonormalized().inverse()
	var floor_normal := get_floor_normal() if is_on_floor() else Vector3.UP
	model.advance_pose(local_frame * measured, local_frame * acceleration_world, turn / delta,
			carrying, charge, radius, local_frame * floor_normal, delta, is_on_floor())


func hold_point(radius: float) -> Vector3:
	return model.grip_center(radius)


func idle_pose(delta: float) -> void:
	model.advance_pose(Vector3.ZERO, Vector3.ZERO, 0.0, false, -1.0, 0.0, Vector3.UP, delta)
