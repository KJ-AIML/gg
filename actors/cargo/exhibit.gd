@tool
extends RigidBody3D

signal landed(point: Vector3, strength: float)
signal stowed(point: Vector3, strength: float)

const Art = preload("res://art/exhibit_art.gd")
const Geometry = preload("res://art/geometry.gd")
const CargoGeometry = preload("res://actors/cargo/cargo_geometry.gd")
enum State { DISPLAY, HELD, LOOSE, LOADED }

var state := State.DISPLAY
var label: String
var radius: float
var body_radius: float
var carry_support_height := 0.0
var heft := 0.5
var home: Transform3D
var loose_age := 0.0

var _kind := ""
var _geometry := CargoGeometry.new()
var _lift_origin := Vector3.ZERO
var _lift_time := 0.0
var _lift_duration := 0.0
var _packing: Tween
var _impact_cooldown := 0.0
var _incoming_velocity := Vector3.ZERO
var _incoming_spin := Vector3.ZERO


func configure(entry: Dictionary) -> void:
	_kind = entry.kind
	label = entry.label
	radius = entry.radius
	position = entry.position
	rotation.y = entry.get("yaw", 0.0)
	home = transform
	Art.build(_kind, $Visual)
	if is_node_ready():
		_prepare_geometry()


func _ready() -> void:
	if not _kind.is_empty():
		_prepare_geometry()


func _prepare_geometry() -> void:
	Geometry.batch_static($Visual)
	_geometry.measure($Visual, _kind)
	$Shape.shape = _geometry.hull
	heft = _geometry.heft
	mass = lerpf(0.65, 5.0, heft)
	var carry_bounds := _geometry.rotated_bounds(_geometry.carry_tilt)
	body_radius = maxf(0.13, maxf(-carry_bounds.position.z, carry_bounds.end.z))
	carry_support_height = -carry_bounds.position.y
	reset_physics_interpolation()


func available() -> bool:
	return state == State.DISPLAY or state == State.LOOSE


func lift() -> void:
	if not available():
		return
	state = State.HELD
	_lift_origin = global_position
	_lift_time = 0.0
	_lift_duration = lerpf(0.19, 0.30, heft)
	_make_kinematic()


func follow_hand(point: Vector3, direction: Vector3, delta: float) -> void:
	if state != State.HELD:
		return
	var heading := Quaternion(Vector3.UP, atan2(direction.x, direction.z))
	var grip := heading * _geometry.carry_tilt
	var previous := smoothstep(0.0, _lift_duration, _lift_time)
	_lift_time = minf(_lift_time + delta, _lift_duration)
	if _lift_time >= _lift_duration:
		global_transform = Transform3D(Basis(grip), point)
		return
	var progress := smoothstep(0.0, _lift_duration, _lift_time)
	var arch := 4.0 * progress * (1.0 - progress)
	var clearance := clampf(_lift_origin.distance_to(point) * 0.13, 0.045, 0.25)
	var lifted := _lift_origin.lerp(point, progress) + Vector3.UP * clearance * arch
	# Step from the current rotation so turning through 180 degrees during a lift
	# cannot flip the exhibit to the other side of its starting orientation.
	var step_weight := clampf((progress - previous) / maxf(1.0 - previous, 0.00001), 0.0, 1.0)
	var orientation := global_basis.get_rotation_quaternion().slerp(grip, step_weight)
	global_transform = Transform3D(Basis(orientation), lifted)


func launch_origin(safe_hand: Vector3) -> Vector3:
	if state == State.HELD and _lift_time < _lift_duration:
		return global_position
	return safe_hand


func release(point: Vector3, launch_velocity: Vector3, spin: Vector3) -> void:
	if state == State.LOADED:
		return
	global_position = launch_origin(point)
	state = State.LOOSE
	loose_age = 0.0
	_lift_time = _lift_duration
	_impact_cooldown = 0.0
	collision_layer = 4
	collision_mask = 1
	freeze = false
	sleeping = false
	linear_velocity = launch_velocity
	angular_velocity = spin * lerpf(1.22, 0.70, heft)
	_incoming_velocity = linear_velocity
	_incoming_spin = angular_velocity


func _integrate_forces(body: PhysicsDirectBodyState3D) -> void:
	if state != State.LOOSE:
		return
	_impact_cooldown = maxf(0.0, _impact_cooldown - body.step)
	var strongest_speed := 0.0
	var contact_point := Vector3.ZERO
	for i in body.get_contact_count():
		var point := body.get_contact_collider_position(i)
		var normal := body.get_contact_local_normal(i)
		var lever := point - (body.transform.origin + body.center_of_mass)
		var approach := _incoming_velocity + _incoming_spin.cross(lever) - body.get_contact_collider_velocity_at_position(i)
		var speed := maxf(-approach.dot(normal), body.get_contact_impulse(i).length() / mass)
		if speed > strongest_speed:
			strongest_speed = speed
			contact_point = point
	_incoming_velocity = body.linear_velocity
	_incoming_spin = body.angular_velocity
	# A resting contact only supports gravity for one tick. Save impacts for real strikes.
	if strongest_speed > 1.20 and _impact_cooldown <= 0.0:
		_impact_cooldown = 0.17
		var strength := clampf(strongest_speed / 8.0 * lerpf(0.72, 1.1, heft), 0.14, 1.0)
		landed.emit(contact_point, strength)


func underside_y() -> float:
	var world_up_local := global_basis.transposed() * Vector3.UP
	var bottom := INF
	for point in _geometry.hull.points:
		bottom = minf(bottom, world_up_local.dot(point))
	return global_position.y + bottom * $Visual.scale.y


func packed_height(index: int) -> float:
	var bounds := _geometry.rotated_bounds(_geometry.packed_orientation(index))
	return bounds.size.y * _geometry.packed_scale(bounds)


func pack(slot_floor: Vector3, index: int) -> void:
	if state == State.LOADED:
		return
	state = State.LOADED
	_make_kinematic()
	var orientation := _geometry.packed_orientation(index)
	var bounds := _geometry.rotated_bounds(orientation)
	var factor := _geometry.packed_scale(bounds)
	var center := bounds.get_center()
	var destination := slot_floor - Vector3(center.x, bounds.position.y, center.z) * factor
	var origin := global_transform
	var distance := origin.origin.distance_to(destination)
	var peak := clampf(0.16 + distance * 0.15, 0.17, 0.83)
	var duration := clampf(0.29 + distance * 0.055 + 0.06 * heft, 0.30, 0.68)
	_packing = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_packing.tween_method(_stow_step.bind(origin, orientation, destination, factor, peak), 0.0, 1.0, duration)
	var impact_strength := clampf(0.31 + 0.53 * heft + distance * 0.025, 0.32, 1.0)
	_packing.tween_callback(stowed.emit.bind(slot_floor, impact_strength))


func _stow_step(time: float, origin: Transform3D, target_rotation: Quaternion, destination: Vector3, factor: float, peak: float) -> void:
	var progress := smoothstep(0.0, 1.0, time)
	var arc := 4.0 * progress * (1.0 - progress)
	var point := origin.origin.lerp(destination, progress) + Vector3.UP * peak * arc
	var facing := origin.basis.get_rotation_quaternion().slerp(target_rotation, progress)
	global_transform = Transform3D(Basis(facing), point)
	$Visual.scale = Vector3.ONE * lerpf(1.0, factor, progress)


func _make_kinematic() -> void:
	freeze = true
	collision_layer = 0
	collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


func restore() -> void:
	if _packing != null and _packing.is_valid():
		_packing.kill()
	_packing = null
	state = State.DISPLAY
	_make_kinematic()
	collision_layer = 4
	collision_mask = 1
	_lift_time = 0.0
	_lift_duration = 0.0
	_impact_cooldown = 0.0
	_incoming_velocity = Vector3.ZERO
	_incoming_spin = Vector3.ZERO
	loose_age = 0.0
	transform = home
	$Visual.scale = Vector3.ONE
	reset_physics_interpolation()
