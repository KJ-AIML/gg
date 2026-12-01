extends Camera3D

const OFFSET := Vector3(10.2, 24.4, 19.7)
const TITLE_FOCUS := Vector3(-4.2, 0.35, -1.45)
const TITLE_SIZE := 23.6
const COURIER_FOV := 33.5
const WALK_SIZE := 12.6
const RUN_SIZE := 14.0
const FRAMING := Vector3(0, 0.46, -0.78)
var focus := TITLE_FOCUS
var _focus_velocity := Vector3.ZERO
var _lead := Vector3.ZERO
var _entering := 0.0
var _framing_courier := false
var _normal_fov := 75.0
var _courier_fill: OmniLight3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_normal_fov = fov
	frame_overview()


func frame_overview() -> void:
	_framing_courier = false
	if _courier_fill:
		_courier_fill.hide()
	_focus_velocity = Vector3.ZERO
	_lead = Vector3.ZERO
	_entering = 0.0
	projection = Camera3D.PROJECTION_ORTHOGONAL
	fov = _normal_fov
	focus = TITLE_FOCUS
	size = TITLE_SIZE
	place()


func frame_courier(subject: Vector3, facing: Vector3, delta: float, snap := false) -> void:
	var heading := Vector3(facing.x,0.0,facing.z).normalized()
	if heading.is_zero_approx():
		heading = Vector3.BACK
	var side := Vector3(-heading.z,0.0,heading.x)
	var vantage := (side * 0.65 + heading * 0.74).normalized()
	var right := Vector3(vantage.z,0.0,-vantage.x)
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(viewport_size.y,1.0)
	var radius := 4.80 * maxf(1.0,1.66 / aspect)
	var width := 2.0 * radius * tan(deg_to_rad(COURIER_FOV) * 0.5) * aspect
	# The dispatch ticket occupies the left third of the viewport.
	var desired := subject + Vector3.UP * 1.06 - right * width * 0.13
	var eye := desired + vantage * radius + Vector3.UP * 1.24
	var blend := 1.0 if snap or not _framing_courier else 1.0 - exp(-7.0 * delta)
	focus = focus.lerp(desired, blend)
	global_position = global_position.lerp(eye, blend)
	fov = COURIER_FOV
	projection = Camera3D.PROJECTION_PERSPECTIVE
	look_at(focus, Vector3.UP)
	if not _courier_fill:
		_courier_fill = OmniLight3D.new()
		_courier_fill.name = "CourierPortraitFill"
		_courier_fill.light_color = Color("#f4eee7")
		_courier_fill.light_energy = 1.32
		_courier_fill.omni_range = 4.0
		_courier_fill.omni_attenuation = 0.83
		add_child(_courier_fill)
	_courier_fill.show()
	_courier_fill.global_position = subject + vantage * 1.85 + right * 0.60 + Vector3.UP * 2.18
	_framing_courier = true


func begin_shift(target: Vector3, from_title: bool) -> void:
	var leaving_preview := _framing_courier
	if leaving_preview:
		_framing_courier = false
		_courier_fill.hide()
		projection = Camera3D.PROJECTION_ORTHOGONAL
		fov = _normal_fov
	_focus_velocity = Vector3.ZERO
	_lead = Vector3.ZERO
	_entering = 1.0 if from_title and not leaving_preview else 0.0
	if not from_title or leaving_preview:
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
