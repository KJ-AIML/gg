@tool
extends Node3D
## Animates in the porter's local +Z heading. Every stance sole is anchored in
## world space, so a player can steer, backpedal, or turn while holding cargo.

signal footfall(point: Vector3, strength: float)

const Sculpt = preload("res://art/porter/sculpt.gd")
const THIGH_LENGTH := 0.38
const SHIN_LENGTH := 0.34
const UPPER_ARM := 0.28
const FOREARM := 0.25
const REST_HIP := 0.728
const HIP_WIDTH := 0.16
const SHOULDER := Vector3(0.303, 0.338, 0.000)
const ANKLE := Vector3(0.0, 0.194, -0.032)
const LAND_SETTLE := 0.28

var _pelvis: Node3D
var _chest: Node3D
var _head: Node3D
var _eyes: Node3D
var _scarf: Node3D
var _thighs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _boots: Array[Node3D] = []
var _sleeves: Array[Node3D] = []
var _forearms: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _grips: Array[Marker3D] = []

var _planted: Array[bool] = [true, true]
var _anchors: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _swing_offsets: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _sole_world: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _pivoting := false
var _pivot_turn := 0.0
var _pivot_phase := 0.0
var _pivot_swing := 0
var _pivot_pin := Vector3.ZERO
var _pivot_from := Vector3.ZERO
var _phase := 0.0
var _stepping := false
var _travel := Vector3.BACK
var _ground_up := Vector3.UP
var _takeoff: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _trailing_at_touchdown := Transform3D.IDENTITY
var _flight_time := 0.0
var _fall_speed := 0.0
var _air_blend := 0.0
var _landing_age := LAND_SETTLE
var _landing_strength := 0.0
var _compression := 0.0
var _lead_boot := 0
var _touchdown := false
var _breath := 0.0
var _motion := 0.0
var _grasp := 0.0
var _wind := 0.0
var _lean := Vector2.ZERO
var _turn := 0.0
var _action: StringName = &""
var _action_time := 0.0
var _action_length := 1.0
var _force := 0.0
var _lift := 0.0
var _reach_center := Vector3.INF
var _low_reach := 0.67
var _release := 0.0
var _place := 0.0
var _stow := 0.0
var _finish := 0.0


func _ready() -> void:
	_pelvis = _joint(self, "Pelvis")
	_chest = _joint(_pelvis, "Chest", Vector3(0.0, 0.105, 0.0))
	_head = _joint(_chest, "Head", Vector3(0.0, 0.461, 0.003))
	_eyes = _joint(_head, "Eyes", Vector3(0.0, 0.219, 0.202))
	_scarf = _joint(_chest, "ScarfKnot", Vector3(-0.103, 0.421, -0.13))
	Sculpt.pelvis(_pelvis)
	Sculpt.jacket(_chest, _scarf)
	Sculpt.face(_head, _eyes)
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var suffix := "Left" if i == 0 else "Right"
		var thigh := _joint(self, "Thigh" + suffix)
		var shin := _joint(self, "Shin" + suffix)
		var boot := _joint(self, "Boot" + suffix)
		var sleeve := _joint(self, "Sleeve" + suffix)
		var forearm := _joint(self, "Forearm" + suffix)
		var hand := _joint(self, "Glove" + suffix)
		Sculpt.leg(thigh, shin, boot, side)
		Sculpt.arm(sleeve, forearm, hand, side)
		var grip := Marker3D.new()
		grip.name = "Palm"
		grip.position = Vector3(-side * 0.066, 0.046, 0.064)
		hand.add_child(grip)
		_thighs.append(thigh)
		_shins.append(shin)
		_boots.append(boot)
		_sleeves.append(sleeve)
		_forearms.append(forearm)
		_hands.append(hand)
		_grips.append(grip)
	reset_pose()


static func _joint(parent: Node3D, title: String, at := Vector3.ZERO) -> Node3D:
	var joint := Node3D.new()
	joint.name = title
	joint.position = at
	parent.add_child(joint)
	return joint


func reset_pose() -> void:
	if _boots.size() != 2:
		return
	_phase = 0.0
	_breath = 0.0
	_motion = 0.0
	_grasp = 0.0
	_wind = 0.0
	_lean = Vector2.ZERO
	_turn = 0.0
	_travel = Vector3.BACK
	_ground_up = Vector3.UP
	_flight_time = 0.0
	_fall_speed = 0.0
	_air_blend = 0.0
	_landing_age = LAND_SETTLE
	_landing_strength = 0.0
	_compression = 0.0
	_touchdown = false
	_stepping = false
	_pivoting = false
	_pivot_turn = 0.0
	_action = &""
	_reach_center = Vector3.INF
	_low_reach = 0.67
	_action_time = 0.0
	_force = 0.0
	_set_gesture_weights(0.0)
	for i in range(2):
		_boots[i].transform = Transform3D(Basis.IDENTITY, _rest_foot(i))
		_anchors[i] = _boots[i].global_position
		_sole_world[i] = _anchors[i]
		_planted[i] = true
		_swing_offsets[i] = Vector3.ZERO
	_body_pose()
	_pose_legs(0.0, 0.0, 1.3, 0.54, 0.0)
	_pose_arms(0.46)


func gesture(action: StringName, strength: float = 1.0) -> void:
	match action:
		&"lift": _action_length = 0.44
		&"throw": _action_length = 0.47
		&"place": _action_length = 0.42
		&"stow": _action_length = 0.56
		&"finish": _action_length = 0.95
		_: return
	_action = action
	_reach_center = Vector3.INF
	_low_reach = 0.67
	_action_time = 0.0
	# Even a tapped throw has a short follow-through.
	_force = clampf(strength, 0.55 if action == &"throw" else 0.35, 1.25)


func reach_for(center: Vector3, radius: float, strength: float) -> void:
	gesture(&"lift", strength)
	_reach_center = center
	var palm_height := to_local(center).y - radius * 0.48
	_low_reach = 1.0 - smoothstep(0.42, 1.50, palm_height)


func set_pose(speed_fraction: float, carrying: bool, charge: float, delta: float) -> void:
	advance_pose(Vector3.BACK * maxf(0.0, speed_fraction) * 7.6, Vector3.ZERO, 0.0,
			carrying, charge if charge > 0.0 else -1.0, 0.46, Vector3.UP, delta)


func advance_pose(local_velocity: Vector3, local_acceleration: Vector3, turn_rate: float,
		carrying: bool, charge: float, cargo_radius: float, ground_normal: Vector3, delta: float,
		grounded: bool = true) -> void:
	if _boots.size() != 2 or delta <= 0.0:
		return
	var planar := Vector3(local_velocity.x, 0.0, local_velocity.z)
	var speed := planar.length()
	var run := smoothstep(2.2, 7.35, speed)
	var smoothing := 1.0 - exp(-15.0 * delta)
	_motion = lerpf(_motion, smoothstep(0.0, 2.35, speed), smoothing)
	_grasp = lerpf(_grasp, 1.0 if carrying else 0.0, 1.0 - exp(-16.5 * delta))
	var target_wind := 0.15 + 0.85 * clampf(charge, 0.0, 1.0) if carrying and charge >= 0.0 else 0.0
	_wind = lerpf(_wind, target_wind, 1.0 - exp(-14.0 * delta))
	_turn = lerpf(_turn, clampf(turn_rate / 6.7, -1.0, 1.0), smoothing)
	var side_lean := clampf(local_acceleration.x / 78.0 + _turn * speed * 0.013, -0.29, 0.29)
	var fore_lean := clampf(local_acceleration.z / 89.0 + local_velocity.z * 0.013, -0.25, 0.30)
	_lean = _lean.lerp(Vector2(side_lean, fore_lean), 1.0 - exp(-10.0 * delta))
	var surface_up := ground_normal.normalized() if ground_normal.y > 0.35 else Vector3.UP
	if grounded and _flight_time > 0.05:
		_ground_up = surface_up
	else:
		_ground_up = _ground_up.lerp(surface_up, 1.0 - exp(-22.0 * delta)).normalized()
	_update_support(grounded, local_velocity.y, speed, delta)
	_update_pivot(grounded, speed, turn_rate, delta)
	_breath = fmod(_breath + delta, 12.6)
	_set_gesture_weights(delta)
	# A greater flight fraction gives a sprint a longer stride while the
	# support leg still only reaches as far as its actual bones allow.
	var stride := lerpf(1.27, 2.51, smoothstep(0.25, 7.35, speed))
	var stance := lerpf(0.54, 0.32, run)
	if not grounded:
		if speed > 0.10:
			_travel = planar / speed
	elif speed > 0.10:
		if not _stepping:
			_phase = 0.0
			for i in range(2):
				_anchors[i] = _boots[i].global_position
				_planted[i] = true
		_stepping = true
		_travel = planar / speed
		_phase = fposmod(_phase + speed * delta / stride, 1.0)
	else:
		_stepping = false
	_body_pose()
	_pose_legs(speed, run, stride, stance, delta)
	_pose_arms(clampf(cargo_radius, 0.18, 0.9))


func _update_support(grounded: bool, vertical_speed: float, speed: float, delta: float) -> void:
	_touchdown = false
	if not grounded:
		if _flight_time == 0.0:
			_takeoff[0] = _boots[0].transform
			_takeoff[1] = _boots[1].transform
			_lead_boot = 0 if _boots[0].position.dot(_travel) > _boots[1].position.dot(_travel) else 1
		_flight_time += delta
		_fall_speed = maxf(_fall_speed, -vertical_speed)
		_air_blend = smoothstep(0.0, 0.16, _flight_time)
	elif _flight_time > 0.0:
		# A one-tick loss of floor contact at a ramp seam keeps the old stride.
		if _flight_time > 0.05 and _fall_speed > 1.05:
			_touchdown = true
			_landing_age = 0.0
			_landing_strength = clampf((_fall_speed - 0.5) / 5.0, 0.15, 1.0)
			_trailing_at_touchdown = _boots[1 - _lead_boot].transform
			_phase = 0.0 if _lead_boot == 0 else 0.5
			_stepping = speed > 0.10
			for i in range(2):
				var sole := _boots[i].position
				sole.y = _floor_height(sole)
				_anchors[i] = to_global(sole)
				_planted[i] = true
		_flight_time = 0.0
		_fall_speed = 0.0
	if grounded:
		_air_blend *= exp(-18.0 * delta)
	_landing_age = minf(LAND_SETTLE, _landing_age + delta)
	_compression = _landing_strength * _pulse(_landing_age / LAND_SETTLE, 0.22, 0.36)


func _update_pivot(grounded: bool, speed: float, turn_rate: float, delta: float) -> void:
	if not grounded or speed > 0.10 or _landing_age < 0.085:
		_pivoting = false
		_pivot_turn = 0.0
		return
	var turn := turn_rate * delta
	_pivot_turn += turn
	if _pivoting and _pivot_phase >= 1.0:
		var next := 1 - _pivot_swing
		var offset := to_local(_sole_world[next]) - _rest_foot(next)
		if absf(_pivot_turn) > 0.14 or Vector2(offset.x, offset.z).length() > 0.075:
			_begin_pivot(next)
		else:
			_pivoting = false
	if not _pivoting:
		if absf(_pivot_turn) <= 0.14:
			if absf(turn_rate) < 0.35:
				_pivot_turn = move_toward(_pivot_turn, 0.0, delta * 0.45)
			return
		_begin_pivot(0 if _pivot_turn > 0.0 else 1)
	_pivot_phase = minf(1.0, _pivot_phase + maxf(delta / 0.14, absf(turn) / 0.98))


func _begin_pivot(swing_foot: int) -> void:
	_pivoting = true
	_pivot_swing = swing_foot
	_pivot_phase = 0.0
	_pivot_turn = 0.0
	_pivot_from = _sole_world[swing_foot]
	_pivot_pin = _sole_world[1 - swing_foot]


func grip_center(radius: float) -> Vector3:
	if _grips.size() != 2:
		return to_global(Vector3(0.0, 1.12 + radius * 0.48, 0.46 + radius * 0.20))
	var left := _grips[0].global_position
	var right := _grips[1].global_position
	var r := maxf(radius, 0.12)
	var span := minf(left.distance_to(right) * 0.5, r * 0.86)
	var depth := sqrt(maxf(0.0, r * r - span * span))
	var up_and_out := Vector3(0.0, 0.87, 0.49).normalized()
	return (left + right) * 0.5 + global_basis.orthonormalized() * up_and_out * depth


static func _pulse(progress: float, peak: float, sustain: float) -> float:
	return smoothstep(0.0, peak, progress) * (1.0 - smoothstep(sustain, 1.0, progress))


func _set_gesture_weights(delta: float) -> void:
	_action_time += delta
	var t := minf(_action_time / _action_length, 1.0)
	_lift = _pulse(t, 0.22, 0.34) * _force if _action == &"lift" else 0.0
	_release = _pulse(t, 0.16, 0.35) * _force if _action == &"throw" else 0.0
	_place = _pulse(t, 0.27, 0.47) * _force if _action == &"place" else 0.0
	_stow = _pulse(t, 0.22, 0.39) * _force if _action == &"stow" else 0.0
	_finish = _pulse(t, 0.24, 0.57) * _force if _action == &"finish" else 0.0
	if t >= 1.0:
		_action = &""


func _body_pose() -> void:
	var stride_weight := _motion * (1.0 - _air_blend)
	var weight_side := sin(_phase * TAU) * stride_weight
	var step_wave := cos(_phase * TAU) * stride_weight
	var rise := sin(_phase * TAU) * sin(_phase * TAU) * stride_weight
	var wind := _wind * (1.0 - _release)
	var crouch := _lift * lerpf(0.046, 0.215, _low_reach) + _place * 0.184 + _stow * 0.056 + wind * 0.085 + _grasp * 0.023
	crouch += 0.037 * _air_blend + 0.167 * _compression
	var bob := stride_weight * -0.022 + rise * 0.055
	_pelvis.position = Vector3(-weight_side * 0.035 - wind * 0.044 + _release * 0.055,
		REST_HIP + bob - crouch + _finish * 0.029, -wind * 0.075 + _release * 0.068)
	if _pivoting:
		_pelvis.position.x += (0.042 if _pivot_swing == 0 else -0.042) * sin(PI * _pivot_phase)
	_pelvis.rotation = Vector3(0.0, step_wave * 0.096 + wind * 0.13, weight_side * 0.040)
	_chest.position = Vector3(0.0, 0.105 + sin(_breath * 2.65) * 0.009, 0.0)
	_chest.rotation = Vector3(_lean.y + _lift * lerpf(0.02, 0.47, _low_reach) + _place * 0.36 - wind * 0.17 + _release * 0.32 + _stow * 0.14 - _finish * 0.09,
		-step_wave * lerpf(0.20, 0.075, _grasp) + _turn * 0.12 + wind * 0.38 - _release * 0.36,
		-_lean.x - weight_side * 0.055 - wind * 0.11 + _finish * 0.13)
	_chest.rotation.x += _air_blend * 0.08 + _compression * 0.21
	_head.rotation = Vector3(-0.105 - _chest.rotation.x * 0.50 + _lift * lerpf(-0.26, 0.43, _low_reach) + _place * 0.29 + _stow * 0.20 - _finish * 0.12,
		_chest.rotation.y * -0.48 + _turn * 0.19 + _finish * 0.30, -_chest.rotation.z * 0.40 + _finish * 0.11)
	var blink := fposmod(_breath + 0.7, 4.2)
	_eyes.scale.y = 0.12 + 0.88 * smoothstep(0.0, 0.078, absf(blink - 2.85))
	_scarf.rotation = Vector3(-0.15 - _motion * (0.20 + rise * 0.45) + _lean.y * 0.3,
		_turn * 0.47 + step_wave * 0.13, _turn * -0.32 + step_wave * 0.12)


func _rest_foot(i: int) -> Vector3:
	var side := -1.0 if i == 0 else 1.0
	return Vector3(side * (0.176 + _grasp * 0.021), 0.0, side * 0.035)


func _pose_legs(speed: float, run: float, stride: float, stance: float, delta: float) -> void:
	var pelvis_frame := _pelvis.transform
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		if _flight_time > 0.0:
			_air_boot(i)
			_fit_leg(i, pelvis_frame * Vector3(side * HIP_WIDTH, 0.0, 0.0), side)
			continue
		var rest := _rest_foot(i)
		if _stepping:
			rest.x += side * absf(_travel.x) * _motion * 0.10
		var phase := fposmod(_phase + i * 0.5, 1.0)
		var landed := false
		var sole: Vector3
		var pitch := 0.0
		var lift := 0.0
		var lead := _travel * stride * stance * 0.5
		if _pivoting:
			if i == _pivot_swing:
				sole = to_local(_pivot_from).lerp(rest, smoothstep(0.0, 1.0, _pivot_phase))
				lift = 0.113 * sin(PI * _pivot_phase)
				pitch = 0.11 * sin(TAU * _pivot_phase)
			else:
				sole = to_local(_pivot_pin)
			_planted[i] = i != _pivot_swing or _pivot_phase >= 1.0
		elif not _stepping:
			sole = _boots[i].position.lerp(rest, 1.0 - exp(-18.0 * delta))
			lift = maxf(0.0, sole.y - _floor_height(sole)) * exp(-16.0 * delta)
			_planted[i] = true
		elif phase < stance:
			landed = not _planted[i]
			if landed:
				var heel := rest + lead - _travel * stride * phase
				heel.y = _floor_height(heel)
				_anchors[i] = to_global(heel)
			sole = to_local(_anchors[i])
			# A planted boot can pivot under the pelvis during a sharp reversal.
			var displacement := Vector2(sole.x - rest.x, sole.z - rest.z).limit_length(0.59)
			sole.x = rest.x + displacement.x
			sole.z = rest.z + displacement.y
			var u := phase / stance
			pitch = -0.165 * (1.0 - smoothstep(0.0, 0.29, u)) + 0.31 * smoothstep(0.65, 1.0, u)
			_planted[i] = true
		else:
			var u := (phase - stance) / (1.0 - stance)
			if _planted[i]:
				_swing_offsets[i] = _boots[i].position - (rest - lead)
				_swing_offsets[i].y = 0.0
			var ease := smoothstep(0.0, 1.0, u)
			sole = rest + lead + _travel * stride * (ease - phase) + _swing_offsets[i] * (1.0 - ease)
			var arc := sin(PI * u)
			lift = arc * lerpf(0.150, 0.295, run)
			pitch = lerpf(0.31, -0.165, ease) + 0.24 * sin(TAU * u) * arc
			_planted[i] = false
		if _touchdown and i == _lead_boot:
			sole = to_local(_anchors[i])
			lift = 0.0
			pitch = -0.09
		sole.x = side * maxf(0.065, side * sole.x)
		sole.y = _floor_height(sole) + lift
		var contact := _place_boot(i, sole, pitch)
		_sole_world[i] = to_global(sole)
		if i != _lead_boot and _landing_age < 0.085:
			_boots[i].transform = _trailing_at_touchdown.interpolate_with(_boots[i].transform, smoothstep(0.0, 0.085, _landing_age))
		_fit_leg(i, pelvis_frame * Vector3(side * HIP_WIDTH, 0.0, 0.0), side)
		if _touchdown and i == _lead_boot:
			footfall.emit(to_global(contact), 0.26 + 0.74 * _landing_strength)
		elif landed and speed > 0.34 and _landing_age >= 0.085:
			footfall.emit(to_global(contact), clampf(0.27 + speed * 0.071 + _grasp * 0.13, 0.27, 1.0))


func _air_boot(i: int) -> void:
	var side := -1.0 if i == 0 else 1.0
	var leading := i == _lead_boot
	# Gather the trailing boot first, then reach down with the leading heel
	# as the measured descent increases.
	var extend := smoothstep(1.5, 4.9, _fall_speed)
	var reach := 0.11 + extend * 0.11 if leading else -0.16 + extend * 0.07
	var foot := _rest_foot(i) + _travel * reach
	foot.x = side * maxf(0.078, side * foot.x)
	foot.y = lerpf(0.205, 0.014, extend) if leading else lerpf(0.30, 0.081, extend)
	var pitch := lerpf(-0.23, -0.12, extend) if leading else lerpf(0.39, 0.14, extend)
	var target := Transform3D(Basis(Vector3.RIGHT, pitch), foot)
	_boots[i].transform = _takeoff[i].interpolate_with(target, smoothstep(0.0, 0.138, _flight_time))


func _fit_leg(i: int, hip: Vector3, side: float) -> void:
	var ankle := _boots[i].transform * ANKLE
	var knee := _bend(hip, ankle, Vector3(side * 0.17, 0.03, 1.0), THIGH_LENGTH, SHIN_LENGTH)
	_fit_segment(_thighs[i], hip, knee, THIGH_LENGTH)
	_fit_segment(_shins[i], knee, ankle, SHIN_LENGTH)


func _floor_height(point: Vector3) -> float:
	return -(_ground_up.x * point.x + _ground_up.z * point.z) / maxf(0.35, _ground_up.y)


func _place_boot(i: int, sole: Vector3, pitch: float) -> Vector3:
	var forward := Vector3.BACK.slide(_ground_up).normalized()
	var aligned := Basis(_ground_up.cross(forward).normalized(), _ground_up, forward)
	# Rotate around the loaded edge instead of pushing the toe through the floor.
	var edge := Vector3(0.0, 0.0, 0.245 if pitch >= 0.0 else -0.135)
	var rolled := aligned * Basis(Vector3.RIGHT, pitch)
	var boot := _boots[i]
	boot.transform = Transform3D(rolled, sole + aligned * edge - rolled * edge)
	return boot.transform * edge


func _pose_arms(radius: float) -> void:
	var torso := _pelvis.transform * _chest.transform
	var reaching := _lift > 0.0 and _reach_center.is_finite()
	var source := to_local(_reach_center) if reaching else Vector3.ZERO
	var step := cos(_phase * TAU) * _motion * (1.0 - _air_blend)
	var wind := _wind * (1.0 - _release)
	var carry_width := 0.174 + radius * 0.34
	var chest_lift := _pelvis.position.y - REST_HIP
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var shoulder := torso * Vector3(side * SHOULDER.x, SHOULDER.y, SHOULDER.z)
		var rhythm := step * side
		var rest := Vector3(side * (0.359 + _motion * 0.025), 0.711 + 0.12 * absf(rhythm),
			0.14 + rhythm * 0.285) + Vector3(0.0, chest_lift * 0.6, _lean.y * 0.16)
		rest += Vector3(side * 0.106, 0.186, 0.065) * _air_blend
		var hand_target := Vector3(side * carry_width + wind * 0.41, 1.042 + chest_lift * 0.6 + wind * 0.185,
			0.433 + radius * 0.11 - wind * 0.175 + side * wind * -0.068)
		hand_target.y -= _lift * 0.235
		hand_target += Vector3(0.0, 0.055, -0.043) * _air_blend
		hand_target.z += _lift * 0.074
		var at := rest.lerp(hand_target, _grasp)
		if reaching:
			var palm := Vector3(clampf(source.x, -0.26, 0.26) + side * carry_width,
					clampf(source.y - radius * 0.48, 0.38, 1.67), clampf(source.z - radius * 0.38, 0.30, 0.70))
			palm = shoulder + (palm - shoulder).limit_length(UPPER_ARM + FOREARM + 0.07)
			at = at.lerp(palm, minf(1.0, _lift * 1.65))
		at = at.lerp(Vector3(side * 0.31 - 0.035, 1.31 + chest_lift, 0.595), _release)
		at = at.lerp(Vector3(side * carry_width, 0.754 + chest_lift, 0.53), _place)
		at = at.lerp(Vector3(side * 0.273, 1.04 + chest_lift, 0.586), _stow)
		var cheer := Vector3(0.264, 1.652, 0.266) if side > 0.0 else Vector3(-0.334, 0.85, 0.082)
		at = at.lerp(cheer, _finish)
		var hand := _hands[i]
		var palm_angle := lerpf(0.92 - rhythm * 0.32, -0.18 + wind * 0.28, _grasp)
		hand.rotation = Vector3(palm_angle - _release * 0.44 + _place * 0.49 - _finish * 0.58,
			-side * (0.13 + 0.36 * _grasp) + wind * 0.30, -side * (_grasp * 0.15 + _finish * 0.29))
		hand.position = at
		var wrist := hand.transform * Vector3(0.0, 0.017, -0.100)
		var pole := Vector3(side * (0.40 + 0.31 * _grasp), -0.13 - _grasp * 0.65, -0.68)
		var elbow := _bend(shoulder, wrist, pole, UPPER_ARM, FOREARM)
		_fit_segment(_sleeves[i], shoulder, elbow, UPPER_ARM)
		_fit_segment(_forearms[i], elbow, wrist, FOREARM)


## Analytic two-link solution. The pole gives knees and elbows a stable bend
## direction and both end points remain attached through extreme reach poses.
static func _bend(start: Vector3, end: Vector3, pole: Vector3, first: float, second: float) -> Vector3:
	var line := end - start
	var distance := maxf(line.length(), 0.001)
	var axis := line / distance
	var forward := pole.slide(axis)
	if forward.length_squared() < 0.001:
		forward = Vector3.UP.slide(axis)
	var chord := clampf(distance, absf(first - second) + 0.001, first + second - 0.001)
	var along := (first * first - second * second + chord * chord) / (2.0 * chord)
	var arc := sqrt(maxf(0.0, first * first - along * along))
	return start + axis * (along * distance / chord) + forward.normalized() * arc


static func _fit_segment(bone: Node3D, start: Vector3, end: Vector3, rest_length: float) -> void:
	var segment := start - end
	var length := maxf(segment.length(), 0.001)
	var up := segment / length
	var side := Vector3.RIGHT.slide(up)
	if side.length_squared() < 0.003:
		side = Vector3.BACK.cross(up)
	side = side.normalized()
	bone.transform = Transform3D(Basis(side, up * length / rest_length, side.cross(up).normalized()), start)
