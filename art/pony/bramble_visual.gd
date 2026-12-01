extends "res://art/courier_visual.gd"
## Pose the imported museum courier and fit its cantle rack to the animated body.

const Geometry = preload("res://art/geometry.gd")
const MODEL_PATH := "res://art/pony/bramble.glb"
const CANTLE := Vector3(0.0, 0.455, -0.55) # In the Body joint's local space.
const LIMBS := ["LF", "RH", "RF", "LH"]
const WALK_PHASE := [0.75, 0.50, 0.25, 0.0]
const TROT_PHASE := [0.0, 0.012, 0.5, 0.512]
const WALK_STRIDE := 1.12
const TROT_STRIDE := 1.94
const WALK_STANCE := 0.62
const TROT_STANCE := 0.42

var saddle_surface: Marker3D
var cargo_support_height := 0.0
var gait: StringName = &"Idle"
var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _attitude: Node3D
var _body: int
var _neck: int
var _head: int
var _tail: int
var _legs: Array[PackedInt32Array] = []
var _rest_soles: Array[Vector3] = []
var _sole_offsets: Array[Vector3] = []
var _planted: Array[bool] = [false, false, false, false]
var _contacts: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _up := Vector3.UP
var _wind := 0.0
var _gesture: StringName = &""
var _gesture_age := 0.0
var _gesture_duration := 1.0
var _effort := 0.0
var _reach_pitch := 0.0
var _reach_yaw := 0.0
var _land := 0.0
var _air := 0.0
var _facing_travel := Vector3.BACK


func _ready() -> void:
	_attitude = Node3D.new()
	_attitude.name = "TerrainPose"
	add_child(_attitude)
	var imported := (load(MODEL_PATH) as PackedScene).instantiate() as Node3D
	_attitude.add_child(imported)
	_skeleton = imported.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_player = imported.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip: StringName in [&"Idle", &"Walk", &"Trot"]:
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_body = _skeleton.find_bone("Body")
	_neck = _skeleton.find_bone("Neck")
	_head = _skeleton.find_bone("Head")
	_tail = _skeleton.find_bone("Tail")
	for limb: String in LIMBS:
		var fore := limb.ends_with("F")
		var first := _skeleton.find_bone(limb + ("Upper" if fore else "Stifle"))
		var knee := _skeleton.find_bone(limb + "Lower")
		var pastern := _skeleton.find_bone(limb + "Pastern")
		_legs.append(PackedInt32Array([first, knee, pastern]))
		var ankle_rest := _skeleton.get_bone_global_rest(pastern).origin
		var sole := Vector3(ankle_rest.x, 0.0, 0.56 if fore else -0.60)
		_rest_soles.append(sole)
		_sole_offsets.append(sole - ankle_rest)
	_build_rack()
	reset_pose()


func _build_rack() -> void:
	saddle_surface = Marker3D.new()
	saddle_surface.name = "SaddleSurface"
	add_child(saddle_surface)
	var oak := Color("#835336")
	var brass := Color("#b38a51")
	var leather := Color("#50372c")
	for i in 4:
		Geometry.box(saddle_surface, Vector3((i - 1.5) * 0.144, -0.021, 0.0),
				Vector3(0.136, 0.042, 0.348), oak.lightened(0.035 * (i % 2)))
	for z: float in [-0.156, 0.156]:
		Geometry.box(saddle_surface, Vector3(0.0, -0.055, z), Vector3(0.59, 0.034, 0.042), brass)
	for side: float in [-1.0, 1.0]:
		Geometry.beam(saddle_surface, Vector3(side * 0.251, -0.060, -0.14),
				Vector3(side * 0.225, -0.160, 0.17), 0.025, leather)
		for z: float in [-0.135, 0.135]:
			Geometry.cylinder(saddle_surface, Vector3(side * 0.256, -0.0018, z),
					0.012, 0.011, 0.005, brass, 9)
	Geometry.batch_static(saddle_surface)


func reset_pose() -> void:
	if _player == null:
		return
	_gesture = &""
	_gesture_age = 0.0
	_wind = 0.0
	_air = 0.0
	_land = 0.0
	_up = Vector3.UP
	_facing_travel = Vector3.BACK
	_attitude.transform = Transform3D.IDENTITY
	_planted.fill(false)
	cargo_support_height = 0.0
	gait = &"Idle"
	_player.speed_scale = 1.0
	_player.play(gait, 0.0)
	_player.seek(0.0, true)
	_update_rack(0.0)


func reach_for(center: Vector3, radius: float, strength: float) -> void:
	gesture(&"lift", strength)
	var local := to_local(center)
	_reach_pitch = lerpf(0.09, 0.48, 1.0 - smoothstep(0.48, 1.82, local.y - radius * 0.24))
	_reach_yaw = clampf(atan2(local.x, maxf(local.z, 0.22)), -0.55, 0.55)


func gesture(action: StringName, strength: float = 1.0) -> void:
	match action:
		&"lift": _gesture_duration = 0.46
		&"throw": _gesture_duration = 0.48
		&"place": _gesture_duration = 0.44
		&"stow": _gesture_duration = 0.54
		&"finish": _gesture_duration = 0.96
		_: return
	_gesture = action
	_gesture_age = 0.0
	_effort = clampf(strength, 0.38, 1.22)
	_reach_pitch = 0.25
	_reach_yaw = 0.0


func grip_center(_radius: float) -> Vector3:
	return saddle_surface.global_position + Vector3.UP * cargo_support_height


func advance_pose(local_velocity: Vector3, local_acceleration: Vector3, turn_rate: float,
		carrying: bool, charge: float, _cargo_radius: float, ground_normal: Vector3, delta: float,
		grounded: bool = true) -> void:
	if delta <= 0.0 or _player == null:
		return
	var surface := ground_normal.normalized() if grounded and ground_normal.y > 0.45 else Vector3.UP
	_up = _up.lerp(surface, 1.0 - exp(-22.0 * delta)).normalized()
	var tangent := local_velocity.slide(surface)
	var speed := tangent.length() if grounded else Vector2(local_velocity.x, local_velocity.z).length()
	var planar := Vector3(local_velocity.x, 0.0, local_velocity.z)
	if planar.length_squared() > 0.035:
		_facing_travel = planar.normalized()
	var step_speed := maxf(speed, minf(2.0, absf(turn_rate) * 0.43))
	if not grounded:
		_air += delta
		step_speed *= exp(-6.0 * _air)
	elif _air > 0.0:
		if _air > 0.06:
			_land = minf(_air * 4.1, 1.0)
			_planted.fill(false)
		_air = 0.0
	_land = move_toward(_land, 0.0, 5.0 * delta)
	_attitude.rotation = Vector3(atan2(_up.z, _up.y), 0.0, -atan2(_up.x, _up.y))
	_play_stride(step_speed, delta)
	_gesture_age += delta
	var weight := _effort * _envelope(_gesture_age / _gesture_duration)
	var wind_goal := 0.12 + clampf(charge, 0.0, 1.0) * 0.88 if carrying and charge >= 0.0 else 0.0
	_wind = lerpf(_wind, wind_goal, 1.0 - exp(-18.0 * delta))
	var neck_pitch := 0.115 * _wind + _land * 0.08
	var head_pitch := 0.13 * _wind
	var head_yaw := 0.0
	var tail_flick := 0.0
	var rack_tip := 0.0
	match _gesture:
		&"lift":
			neck_pitch += _reach_pitch * weight
			head_yaw += _reach_yaw * weight
		&"throw":
			neck_pitch -= 0.245 * weight
			head_pitch -= 0.14 * weight
			tail_flick = 0.32 * weight
			rack_tip = 0.115 * weight
		&"place", &"stow":
			neck_pitch += 0.21 * weight
			head_yaw -= 0.19 * weight
		&"finish":
			neck_pitch -= 0.16 * weight
			head_yaw += 0.23 * weight
			tail_flick = 0.39 * weight
	var body_lean := clampf(local_acceleration.z * 0.0009, -0.045, 0.045)
	_add_rotation(_body, Vector3(body_lean, 0.0, clampf(-turn_rate * speed * 0.0009, -0.032, 0.032)))
	_add_rotation(_neck, Vector3(neck_pitch, head_yaw * 0.48, 0.0))
	_add_rotation(_head, Vector3(head_pitch + neck_pitch * 0.22, head_yaw * 0.52, 0.0))
	_add_rotation(_tail, Vector3(0.0, tail_flick, 0.0))
	_pose_contacts(grounded, speed, turn_rate)
	_update_rack(rack_tip)


static func _envelope(progress: float) -> float:
	return smoothstep(0.0, 0.22, progress) * (1.0 - smoothstep(0.38, 1.0, progress))


func _play_stride(speed: float, delta: float) -> void:
	var next := gait
	if speed < 0.12:
		next = &"Idle"
	elif speed > 2.6:
		next = &"Trot"
	elif gait != &"Trot" or speed < 2.17:
		next = &"Walk"
	if gait != next:
		var phase := _player.current_animation_position / _player.current_animation_length
		_player.play(next, 0.12)
		if next != &"Idle" and gait != &"Idle":
			phase += 0.75 if gait == &"Walk" else -0.75
			_player.seek(fposmod(phase, 1.0) * _player.get_animation(next).length, false)
		gait = next
		_planted.fill(false)
	if gait == &"Idle":
		_player.speed_scale = 1.0
	else:
		var stride := WALK_STRIDE if gait == &"Walk" else TROT_STRIDE
		_player.speed_scale = speed * _player.get_animation(gait).length / stride
	_player.advance(delta)


func _add_rotation(bone: int, angles: Vector3) -> void:
	var key := _skeleton.get_bone_pose_rotation(bone)
	_skeleton.set_bone_pose_rotation(bone, key * Quaternion.from_euler(angles))


func _update_rack(release_tip: float) -> void:
	var anchor := _skeleton.to_global(_skeleton.get_bone_global_pose(_body) * CANTLE)
	# A level pack shelf keeps an exhibit's authored underside in contact while
	# the pony climbs the tilted truck ramp. It tips only after a throw.
	saddle_surface.global_transform = Transform3D(global_basis.orthonormalized().rotated(
			global_basis.x.normalized(), release_tip), anchor)


func _pose_contacts(grounded: bool, speed: float, turn_rate: float) -> void:
	if not grounded or gait == &"Idle":
		_planted.fill(false)
		return
	var walk := gait == &"Walk"
	var phase := _player.current_animation_position / _player.current_animation_length
	for i in _legs.size():
		var bones := _legs[i]
		var pastern := _skeleton.get_bone_global_pose(bones[2])
		var sole := pastern * _sole_offsets[i]
		var travel := _facing_travel if speed > 0.15 else Vector3(signf(turn_rate * _rest_soles[i].z), 0.0, 0.0)
		var forward_offset := sole.z - _rest_soles[i].z
		var target := Vector3(_rest_soles[i].x, sole.y, _rest_soles[i].z) + travel * forward_offset
		var leg_phase := fposmod(phase + (WALK_PHASE[i] if walk else TROT_PHASE[i]), 1.0)
		var stance := leg_phase <= (WALK_STANCE if walk else TROT_STANCE)
		if stance and not _planted[i]:
			_contacts[i] = _skeleton.to_global(target)
			footfall.emit(_contacts[i], clampf(0.19 + 0.073 * speed, 0.22, 0.82))
		if stance:
			var pinned := _skeleton.to_local(_contacts[i])
			target.x = pinned.x
			target.z = pinned.z
		_planted[i] = stance
		_place_ankle(bones, target - pastern.basis * _sole_offsets[i], pastern.basis)


func _place_ankle(bones: PackedInt32Array, target: Vector3, terminal_basis: Basis) -> void:
	var hip := _skeleton.get_bone_global_pose(bones[0]).origin
	var knee := _skeleton.get_bone_global_pose(bones[1]).origin
	var ankle := _skeleton.get_bone_global_pose(bones[2]).origin
	if target.distance_squared_to(ankle) < 0.000001:
		return
	var upper := hip.distance_to(knee)
	var lower := knee.distance_to(ankle)
	var direction := (target - hip).normalized()
	var reach := clampf(hip.distance_to(target), absf(upper - lower) + 0.0002, upper + lower - 0.0002)
	var end := hip + direction * reach
	var along := (upper * upper - lower * lower + reach * reach) / (2.0 * reach)
	var pole := (knee - hip).slide(direction)
	if pole.length_squared() < 0.000001:
		pole = Vector3.BACK.slide(direction)
	var joint := hip + direction * along + pole.normalized() * sqrt(maxf(0.0, upper * upper - along * along))
	_turn_bone(bones[0], knee - hip, joint - hip)
	knee = _skeleton.get_bone_global_pose(bones[1]).origin
	ankle = _skeleton.get_bone_global_pose(bones[2]).origin
	_turn_bone(bones[1], ankle - knee, end - knee)
	_set_global_bone_basis(bones[2], terminal_basis)


func _turn_bone(bone: int, current: Vector3, target: Vector3) -> void:
	var twist := Quaternion(current.normalized(), target.normalized())
	var pose := _skeleton.get_bone_global_pose(bone)
	_set_global_bone_basis(bone, Basis(twist) * pose.basis)


func _set_global_bone_basis(bone: int, world: Basis) -> void:
	var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis
	_skeleton.set_bone_pose_rotation(bone, (parent.inverse() * world).orthonormalized().get_rotation_quaternion())
