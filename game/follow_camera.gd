extends Camera3D

const OFFSET := Vector3(10.2, 24.4, 19.7)
const TITLE_FOCUS := Vector3(-4.2, 0.35, -1.45)
const WALK_SIZE := 12.6
const RUN_SIZE := 14.0
const FRAMING := Vector3(0, 0.46, -0.78)
var focus := TITLE_FOCUS
var _focus_velocity := Vector3.ZERO
var _lead := Vector3.ZERO
var _entering := 0.0


func _ready() -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL
	size = 23.6
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	place()


func begin_shift(target: Vector3, from_title: bool) -> void:
	_focus_velocity = Vector3.ZERO
	_lead = Vector3.ZERO
	_entering = 1.0 if from_title else 0.0
	if not from_title:
		focus = target + FRAMING
		size = WALK_SIZE
		place()


func follow(target: Vector3, delta: float, travel := Vector3.ZERO, aim_lead := Vector3.ZERO) -> void:
	var desired_lead := (travel * 0.16).limit_length(1.12) + aim_lead
	_lead = _lead.lerp(desired_lead, 1.0 - exp(-5.7 * delta))
	var gait := smoothstep(3.8, 7.4, travel.length())
	var framing_size := lerpf(WALK_SIZE, RUN_SIZE, gait)
	framing_size = maxf(framing_size, WALK_SIZE + minf(1.0, aim_lead.length()))
	var frequency := lerpf(13.5, 6.0, _entering)
	_entering = move_toward(_entering, 0.0, delta * 1.5)
	_track(target + FRAMING + _lead, frequency, delta)
	size = lerpf(size, framing_size, 1.0 - exp(-3.8 * delta))
	place()


func frame_finish(porter_position: Vector3, delta: float) -> void:
	_track(porter_position.lerp(Vector3(0.0, 0.9, -12.0), 0.54) + Vector3.UP * 0.45, 6.4, delta)
	size = lerpf(size, 15.0, 1.0 - exp(-2.4 * delta))
	place()


func _track(target: Vector3, frequency: float, delta: float) -> void:
	# Exact critically damped spring step for the current render interval.
	var offset := focus - target
	var step := (_focus_velocity + offset * frequency) * delta
	var decay := exp(-frequency * delta)
	focus = target + (offset + step) * decay
	_focus_velocity = (_focus_velocity - step * frequency) * decay


func place() -> void:
	global_position = focus + OFFSET
	look_at(focus, Vector3.UP)


func screen_right() -> Vector3:
	return Vector3(OFFSET.z, 0.0, -OFFSET.x).normalized()


func screen_down() -> Vector3:
	return Vector3(OFFSET.x, 0.0, OFFSET.z).normalized()
