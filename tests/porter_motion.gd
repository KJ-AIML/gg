extends SceneTree
## Exercises the shift's real physics loop and viewport input, including interrupted gestures.

const Shift = preload("res://game/shift.tscn")
const Exhibit = preload("res://actors/cargo/exhibit.gd")
const MOVE_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]
var shift
var steps := 0
var airborne_steps := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _ticks(frames: int) -> void:
	for i in frames:
		await physics_frame


func _walk(direction: Vector3) -> void:
	var horizontal := direction.dot(shift.porter.view_right)
	var vertical := direction.dot(shift.porter.view_down)
	var axes := [-horizontal, horizontal, -vertical, vertical]
	for i in MOVE_ACTIONS.size():
		if axes[i] > 0.001:
			Input.action_press(MOVE_ACTIONS[i], axes[i])
		else:
			Input.action_release(MOVE_ACTIONS[i])


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	root.push_input(event, true)


func _run() -> void:
	shift = Shift.instantiate()
	# This check never completes a shift or changes the saved audio preference.
	shift.profile_path = "res://.godot/porter-motion-test.cfg"
	root.add_child(shift)
	shift.audio.set_muted(true)
	shift.porter.model.footfall.connect(_on_step)
	shift.hud.start_requested.emit()
	await _ticks(4)
	_check_pickup_heights()
	await _check_steering()
	await _check_ramp_edge()
	await _check_grip_and_aim()
	if failures == 0:
		print("PASS: sprint, braking, turning, wall contact, interrupted pickup, grip, independent aim, quick reversal, focus loss, pause and replay")
	shift.queue_free()
	await _ticks(3)
	quit(1 if failures else 0)


func _on_step(_point: Vector3, _strength: float) -> void:
	steps += 1
	if not shift.porter.is_on_floor():
		airborne_steps += 1


func _check_pickup_heights() -> void:
	var visual := preload("res://art/mover_visual.gd").new()
	root.add_child(visual)
	var heights := PackedFloat32Array()
	for elevation: float in [0.42, 2.0]:
		visual.reset_pose()
		visual.reach_for(Vector3(0.08, elevation, 1.2), 0.46, 0.85)
		for frame in 7:
			visual.advance_pose(Vector3.ZERO, Vector3.ZERO, 0.0, true, -1.0, 0.46, Vector3.UP, 1.0 / 60.0)
		heights.append(visual.grip_center(0.46).y)
	_check(heights[1] - heights[0] > 0.38, "The gloves should reach higher for a mounted exhibit than for one on the floor")
	visual.free()


func _check_steering() -> void:
	var porter = shift.porter
	porter.reset_to(Vector3(-2.0, 0.14, 3.5), Vector3.RIGHT)
	_walk(Vector3.RIGHT)
	Input.action_press("sprint")
	await _ticks(28)
	var speed: float = porter.ground_velocity.length()
	_check(speed > 7.2 and speed < 7.7, "The porter should reach a sprint on the clear dais")
	_walk(Vector3.ZERO)
	var at_release: Vector3 = porter.global_position
	await _ticks(14)
	var stop_distance := at_release.distance_to(porter.global_position)
	_check(stop_distance > 0.2 and stop_distance < 0.65 and porter.ground_velocity.length() < 0.01,
			"Sprint braking distance was %.3f m" % stop_distance)
	Input.action_release("sprint")
	_walk(Vector3.RIGHT)
	await _ticks(12)
	_walk(Vector3.LEFT)
	var biggest_turn := 0.0
	var yaw: float = porter.model.rotation.y
	for i in 26:
		await physics_frame
		biggest_turn = maxf(biggest_turn, absf(angle_difference(yaw, porter.model.rotation.y)))
		yaw = porter.model.rotation.y
		_check(porter.facing.dot(porter.model.global_basis.z) > 0.999, "The launch heading diverged from the model")
	_check(biggest_turn > 0.13 and biggest_turn < 0.29 and porter.facing.dot(Vector3.LEFT) > 0.99,
			"Reversing input should turn continuously and finish facing the new direction")
	porter.reset_to(Vector3(7.0, 0.06, -2.7), Vector3.RIGHT)
	_walk(Vector3.RIGHT)
	await _ticks(44)
	var blocked_steps := steps
	var wall_position: Vector3 = porter.global_position
	await _ticks(28)
	_check(wall_position.distance_to(porter.global_position) < 0.01 and porter.ground_velocity.length() < 0.01,
			"The gallery wall should bring the moving body to rest")
	_check(steps == blocked_steps, "The boots should stay planted while pushing against a wall")
	_walk(Vector3.ZERO)
	print("Sprint %.2f m/s, stop %.3f m, maximum turn %.2f degrees/tick" % [speed, stop_distance, rad_to_deg(biggest_turn)])


func _check_ramp_edge() -> void:
	var porter = shift.porter
	porter.reset_to(Vector3(0.8, 0.87, -8.77), Vector3.RIGHT)
	await _ticks(18)
	Input.action_press("sprint")
	_walk(Vector3.RIGHT)
	var in_flight := 0
	for frame in 42:
		await physics_frame
		if not porter.is_on_floor():
			in_flight += 1
	_walk(Vector3.ZERO)
	Input.action_release("sprint")
	await _ticks(16)
	_check(in_flight > 6 and porter.is_on_floor(), "The sprint must leave the ramp edge and land on the apron")
	_check(airborne_steps == 0, "A boot should only sound a tread when the porter has ground contact")


func _check_grip_and_aim() -> void:
	shift.hud.retry_requested.emit()
	await _ticks(4)
	var piece: Exhibit = shift.nearby
	if piece == null:
		_check(false, "The spawn display should have a reachable exhibit")
		return
	var start := piece.global_position
	var full_reach := start.distance_to(shift.porter.hold_point(piece.radius))
	_key(KEY_E, true)
	await _ticks(2)
	_key(KEY_E, false)
	_check(shift.held == piece and start.distance_to(piece.global_position) < full_reach * 0.35,
			"A pickup should start at the displayed mesh")
	_key(KEY_SPACE, true)
	await _ticks(2)
	var visible_origin := piece.global_position
	_key(KEY_SPACE, false)
	await _ticks(2)
	_check(piece.state == Exhibit.State.LOOSE and piece.global_position.distance_to(visible_origin) < 0.48,
			"A quick release should leave from the visible, partly lifted piece")

	shift.hud.retry_requested.emit()
	await _ticks(4)
	_key(KEY_E, true)
	await _ticks(2)
	_key(KEY_E, false)
	await _ticks(28)
	if shift.held == null:
		_check(false, "Replay must clear the interrupted lift and allow pickup")
		return
	piece = shift.held
	var position_before_aim: Vector3 = shift.porter.global_position
	Input.action_press("aim_right")
	await _ticks(28)
	Input.action_release("aim_right")
	_check(shift.porter.facing.dot(shift.porter.view_right) > 0.99, "The right stick should turn the porter in place")
	_check(position_before_aim.distance_to(shift.porter.global_position) < 0.01, "Independent aim should preserve position")
	_check(piece.global_position.distance_to(shift.porter.hold_point(piece.radius)) < 0.035,
			"A held exhibit must track its animated grip through a turn")

	var aim: Vector3 = -shift.porter.view_right
	var point: Vector2 = shift.camera.unproject_position(position_before_aim + aim * 3.5)
	_mouse(point, true)
	await _ticks(28)
	_check(shift.charge > 0.45 and shift.porter.facing.dot(aim) > 0.91, "A field click should charge and turn toward the cursor")
	_key(KEY_ESCAPE, true)
	await _ticks(2)
	_key(KEY_ESCAPE, false)
	var paused_grip := piece.global_transform
	_mouse(point, false)
	await _ticks(6)
	_check(paused and shift.charge < 0.0 and piece.global_transform.is_equal_approx(paused_grip), "Pause should cancel and freeze a charged gesture")
	shift.hud.resume_requested.emit()
	await _ticks(4)
	_check(shift.held == piece, "Releasing the mouse while paused should keep the piece in hand")
	point = shift.camera.unproject_position(position_before_aim + aim * 3.5)
	_mouse(point, true)
	await _ticks(24)
	shift.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_mouse(point, false)
	await _ticks(2)
	_check(shift.charge < 0.0 and shift.held == piece, "Losing focus should cancel the click and keep the piece")

	# A click behind the porter can be shorter than a 180-degree body turn.
	aim = -shift.porter.facing
	point = shift.camera.unproject_position(position_before_aim + aim * 3.5)
	_mouse(point, true)
	await _ticks(2)
	_mouse(point, false)
	for i in 16:
		await physics_frame
		if piece.state == Exhibit.State.LOOSE:
			break
	var planar := Vector3(piece.linear_velocity.x, 0.0, piece.linear_velocity.z)
	_check(piece.state == Exhibit.State.LOOSE and planar.length() > 5.2 and planar.normalized().dot(aim) > 0.987,
			"A quick backward click should complete the pivot and throw to the clicked side")
