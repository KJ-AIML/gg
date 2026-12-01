@tool
extends RigidBody3D

const Art = preload("res://art/exhibit_art.gd")
const Geometry = preload("res://art/geometry.gd")
enum State { DISPLAY, HELD, LOOSE, LOADED }

var state := State.DISPLAY
var label: String
var radius: float
var body_radius: float
var home: Transform3D
var loose_age := 0.0
var _packing: Tween


func configure(entry: Dictionary) -> void:
	label = entry.label
	radius = entry.radius
	body_radius = clampf(radius * 0.72, 0.23, 0.64)
	position = entry.position
	rotation.y = entry.get("yaw", 0.0)
	home = transform
	var sphere := SphereShape3D.new()
	sphere.radius = body_radius
	$Shape.shape = sphere
	Art.build(entry.kind, $Visual)


func _ready() -> void:
	Geometry.batch_static($Visual)


func available() -> bool:
	return state == State.DISPLAY or state == State.LOOSE


func lift() -> void:
	state = State.HELD
	freeze = true
	collision_layer = 0
	collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


func follow_hand(point: Vector3, direction: Vector3, delta: float) -> void:
	global_position = point
	quaternion = quaternion.slerp(Quaternion(Vector3.UP, atan2(direction.x, direction.z)),
			1.0 - exp(-15.0 * delta))


func release(point: Vector3, launch_velocity: Vector3, spin: Vector3) -> void:
	state = State.LOOSE
	loose_age = 0.0
	global_position = point
	collision_layer = 4
	collision_mask = 1
	freeze = false
	sleeping = false
	linear_velocity = launch_velocity
	angular_velocity = spin


func pack(slot: Vector3, index: int) -> void:
	state = State.LOADED
	freeze = true
	collision_layer = 0
	collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	var packed_scale := minf(0.94, 0.59 / radius)
	var packed_yaw := deg_to_rad(float((index * 31) % 55 - 27))
	_packing = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_packing.tween_property(self, "global_position", slot, 0.32)
	_packing.tween_property(self, "rotation", Vector3(0, packed_yaw, 0), 0.32)
	_packing.tween_property($Visual, "scale", Vector3.ONE * packed_scale, 0.24)


func restore() -> void:
	if _packing != null and _packing.is_valid():
		_packing.kill()
	state = State.DISPLAY
	freeze = true
	collision_layer = 4
	collision_mask = 1
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	loose_age = 0
	transform = home
	$Visual.scale = Vector3.ONE
