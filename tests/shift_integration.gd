extends SceneTree
## Runs a complete shift with real movement, pickup, throw and walk-in truck delivery.

const ShiftScene = preload("res://game/shift.tscn")
const Exhibit = preload("res://actors/cargo/exhibit.gd")
const Art = preload("res://art/exhibit_art.gd")
const Geometry = preload("res://art/geometry.gd")
const HUB := Vector2(0, 2.9)
const APRON := Vector2(0, -6.0)
const BED := Vector2(0, -10.1)
const MOVE_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]

var shift
var profile: String
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failed = true
		push_error(message)
	return condition


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _tap(code: Key) -> void:
	_key(code, true)
	await _ticks(2)
	_key(code, false)
	await _ticks(2)


func _stop_walking() -> void:
	for action in MOVE_ACTIONS:
		Input.action_release(action)


func _walk(goal: Vector2) -> void:
	for i in 340:
		if goal == BED and shift.mode == shift.Mode.RECEIPT:
			_stop_walking()
			return
		var p: Vector3 = shift.porter.global_position
		var offset := goal - Vector2(p.x, p.z)
		if offset.length() < 0.19:
			_stop_walking()
			await _ticks(4)
			return
		var world := Vector3(offset.x, 0, offset.y).normalized()
		var movement := Vector2(world.dot(shift.porter.view_right), world.dot(shift.porter.view_down))
		movement *= clampf(offset.length() * 1.5, 0.48, 1.0)
		var amounts := [-movement.x, movement.x, -movement.y, movement.y]
		for j in MOVE_ACTIONS.size():
			if amounts[j] > 0.001:
				Input.action_press(MOVE_ACTIONS[j], amounts[j])
			else:
				Input.action_release(MOVE_ACTIONS[j])
		await physics_frame
	_stop_walking()
	_check(false, "Porter at %s could not reach %s" % [shift.porter.global_position, goal])


func _route_to(point: Vector3) -> Array[Vector2]:
	var path: Array[Vector2] = []
	if absf(point.x) >= 8:
		var aisle := signf(point.x) * 12.24
		path.assign([Vector2(aisle, 3.8), Vector2(aisle, point.z),
				Vector2(point.x + signf(aisle - point.x) * 1.14, point.z)])
	elif point.z > 8:
		var access_z := 12.72 if point.z > 12 else 9.06
		path.assign([Vector2(0, 8.98), Vector2(2.58, 8.98),
				Vector2(2.58, access_z), Vector2(point.x, access_z)])
	elif point.z < 0:
		path.assign([Vector2(point.x, HUB.y), Vector2(point.x, point.z + 1.22)])
	else:
		path.assign([Vector2(point.x, point.z + 0.65)])
	return path


func _walk_path(path: Array[Vector2]) -> void:
	for point in path:
		await _walk(point)
		if failed:
			return


func _collect_remaining() -> void:
	while shift.loaded < shift.exhibits.size() and not failed:
		var target: Exhibit
		for item: Exhibit in shift.exhibits:
			if item.available():
				target = item
				break
		if not _check(target != null, "The remaining manifest has no available exhibit"):
			return
		await _walk(APRON)
		await _walk(HUB)
		var path := _route_to(target.global_position)
		await _walk_path(path)
		if failed:
			return
		await _tap(KEY_E)
		if not _check(shift.held != null, "Could not pick up %s at %s" % [target.label, target.global_position]):
			return
		var piece: Exhibit = shift.held
		var before: int = shift.loaded
		path.reverse()
		await _walk_path(path)
		if failed:
			return
		await _walk(HUB)
		await _walk(APRON)
		await _walk(BED)
		if not _check(shift.loaded == before + 1 and piece.state == Exhibit.State.LOADED,
				"Walking %s into the truck should deliver it exactly once" % piece.label):
			return


func _face_count(model: Node3D) -> int:
	var corners := 0
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.mesh != null:
			corners += part.mesh.get_faces().size()
	return corners


func _check_art() -> void:
	var skull := Node3D.new()
	root.add_child(skull)
	Art.build("fossil_skull", skull)
	var before := _face_count(skull)
	Geometry.batch_static(skull)
	_check(before > 0 and _face_count(skull) == before, "The full sculpted skull should survive batching")
	skull.free()


func _run() -> void:
	_check_art()
	var temp_profile := FileAccess.create_temp(FileAccess.WRITE, "gallery-haul-test", "cfg", true)
	if not _check(temp_profile != null, "The integration check requires a writable temporary directory"):
		quit(1)
		return
	profile = temp_profile.get_path_absolute()
	temp_profile.close()
	shift = ShiftScene.instantiate()
	shift.profile_path = profile
	root.add_child(shift)
	await _ticks(4)
	_check(shift.mode == shift.Mode.TITLE and shift.exhibits.size() == 30, "The opening shift must have 30 exhibits")
	await _tap(KEY_M)
	_check(shift.muted, "The speaker shortcut should mute the shift")
	await _tap(KEY_ENTER)
	await _ticks(3)
	_check(shift.mode == shift.Mode.PLAY and shift.elapsed > 0.0, "Enter should start the clock")
	await _tap(KEY_TAB)
	_check(shift.guide and shift.located != null, "The locator should identify an outstanding exhibit")
	await _tap(KEY_ESCAPE)
	var paused_at: float = shift.elapsed
	await _ticks(12)
	_check(paused and shift.elapsed == paused_at, "Pause must freeze the clock")
	await _tap(KEY_ENTER)
	_check(not paused and shift.mode == shift.Mode.PLAY, "Enter should resume a paused shift")
	await _tap(KEY_E)
	_check(shift.held != null, "The spawn point should offer a fossil piece")
	if not failed:
		await _walk(Vector2(0, -1.0))
		await _tap(KEY_E)
		await _ticks(52)
		_check(shift.held == null and shift.loaded == 0, "Setting an exhibit down must not count as a delivery")
		await _tap(KEY_E)
		_check(shift.held != null, "A loose piece must be collectible again")
	if not failed:
		await _walk(APRON)
		var piece: Exhibit = shift.held
		_key(KEY_SPACE, true)
		await _ticks(14)
		_check(shift.charge > 0.15, "Holding Space should charge the throw")
		_key(KEY_SPACE, false)
		await _ticks(3)
		_check(piece.state == Exhibit.State.LOOSE, "Releasing Space should launch a physics body")
		await _ticks(85)
		_check(piece.state == Exhibit.State.LOADED and shift.loaded == 1,
				"The thrown exhibit should land in the truck. End position %s" % piece.global_position)
	if not failed:
		Input.action_press("sprint")
		await _collect_remaining()
		Input.action_release("sprint")
	if not failed:
		_check(shift.mode == shift.Mode.RECEIPT and shift.loaded == 30, "The final piece should issue a receipt")
		var saved := ConfigFile.new()
		_check(saved.load(profile) == OK and is_equal_approx(saved.get_value("shift", "best_seconds", 0.0),
				shift.elapsed), "The receipt time should persist")
		await _tap(KEY_ENTER)
		_check(shift.mode == shift.Mode.RECEIPT, "A button during final stow must not skip the receipt")
		await _ticks(54)
		_check(shift.hud.docket.visible, "Show the receipt after the last piece settles")
		await _tap(KEY_ENTER)
		await _ticks(2)
		_check(shift.mode == shift.Mode.PLAY and shift.loaded == 0, "Replay must restart the job")
		for piece: Exhibit in shift.exhibits:
			_check(piece.state == Exhibit.State.DISPLAY and piece.transform.is_equal_approx(piece.home),
					"Replay must restore %s" % piece.label)
		var restored = ShiftScene.instantiate()
		restored.profile_path = profile
		root.add_child(restored)
		_check(is_equal_approx(restored.best, shift.best), "A new game instance should read the best time")
		_check(restored.muted, "A new game instance should read the sound setting")
		restored.queue_free()
	shift.queue_free()
	await _ticks(3)
	if FileAccess.file_exists(profile):
		DirAccess.remove_absolute(profile)
	if not failed:
		print("PASS: 30 exhibits, all gallery routes, throw, ramp delivery, locate, pause, receipt, save and replay")
	quit(1 if failed else 0)
