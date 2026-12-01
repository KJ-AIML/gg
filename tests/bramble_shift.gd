extends "res://tests/shift_integration.gd"
## Exercise the alternate courier from the real opening docket through a 30-piece replay.
## godot --headless --fixed-fps 60 --script res://tests/bramble_shift.gd

const OLD_BEST := 9000.0
var hoof_contacts := 0


func _pony_skeleton() -> Skeleton3D:
	for skeleton: Skeleton3D in shift.porter.find_children("*", "Skeleton3D", true, false):
		if skeleton.is_visible_in_tree() and skeleton.find_bone("Head") >= 0 and skeleton.find_bone("Body") >= 0:
			return skeleton
	return null


func _select_and_start() -> void:
	_check(shift.mode == shift.Mode.TITLE and shift.exhibits.size() == 30, "Open the actual 30-piece museum docket")
	_check(not shift.porter.is_pony and _pony_skeleton() == null, "The first docket should show the original porter")
	_check(is_equal_approx(shift.best, OLD_BEST) and shift.muted, "Read the record and sound setting from an older dispatch.cfg")
	await _tap(KEY_C)
	_check(shift.mode == shift.Mode.TITLE and shift.porter.is_pony and _pony_skeleton() != null,
			"C should preview the visible, rigged pony in the opening museum")
	await _tap(KEY_C)
	_check(not shift.porter.is_pony and _pony_skeleton() == null, "Switching back should restore the human preview")
	await _tap(KEY_C)
	await _tap(KEY_ENTER)
	await _ticks(5)
	_check(shift.mode == shift.Mode.PLAY and shift.elapsed > 0.0 and shift.porter.is_pony, "Enter should start Bramble's shift")
	await _tap(KEY_C)
	_check(shift.porter.is_pony, "The docket shortcut must not replace the courier during play")


func _check_cargo() -> void:
	await _tap(KEY_E)
	var piece: Exhibit = shift.held
	if not _check(piece != null, "Bramble must be able to pick up the starting exhibit with E"):
		return
	await _walk(Vector2(0, -1.0))
	if failed:
		return
	await _ticks(22)
	var start_position: Vector3 = shift.porter.global_position
	var start_heading: Vector3 = shift.porter.facing
	var rack: Marker3D = shift.porter.model.saddle_surface
	var rack_before := rack.global_position
	_check(absf(piece.underside_y() - rack_before.y) < .055,
			"The actual cargo hull should rest on the visible rack after pickup")
	Input.action_press("aim_right")
	await _ticks(30)
	Input.action_release("aim_right")
	var facing: Vector3 = shift.porter.facing
	_check(facing.dot(shift.porter.view_right) > .98 and start_heading.dot(facing) < .85,
			"The selected pony should visibly turn toward independently aimed cargo")
	_check(start_position.distance_to(shift.porter.global_position) < .03,
			"Aiming should turn Bramble in place")
	_check(piece.global_position.distance_to(shift.porter.hold_point(piece.radius)) < .035,
			"The carried mesh must follow the moving rack after Bramble turns")
	_check(rack_before.distance_to(rack.global_position) > .18
			and absf(piece.underside_y() - rack.global_position.y) < .055,
			"The saddle and the cargo underside should turn together in contact")
	await _tap(KEY_E)
	await _ticks(65)
	_check(shift.held == null and piece.state == Exhibit.State.LOOSE and shift.loaded == 0,
			"Setting the exhibit down on the museum floor must leave it loose and uncredited")
	await _tap(KEY_E)
	if not _check(shift.held == piece, "Bramble should pick the same dropped exhibit back up"):
		return
	await _walk(APRON)
	if failed:
		return
	_key(KEY_SPACE, true)
	await _ticks(14)
	_check(shift.charge > .15, "The pony must be able to charge a throw while carrying from the saddle")
	var before_release: Vector3 = piece.global_position
	var throw_heading: Vector3 = shift.porter.facing
	_key(KEY_SPACE, false)
	await _ticks(3)
	_check(shift.held == null and piece.state == Exhibit.State.LOOSE,
			"Releasing Space should launch the exhibit from the pony")
	_check(piece.linear_velocity.dot(throw_heading) > 2.0 and before_release.distance_to(piece.global_position) < 1.1,
			"The exhibit should leave the visible saddle in the facing direction")
	await _ticks(115)
	if not _check(piece.state == Exhibit.State.LOADED and shift.loaded == 1,
			"The museum truck should accept the charged throw once. Landing position %s" % piece.global_position):
		return
	shift._deliver(piece)
	shift._deliver(piece)
	_check(shift.loaded == 1, "Late delivery callbacks for the same cargo must not advance the manifest")
	_check(hoof_contacts > 1, "Trotting across the museum should produce step events from the selected courier")


func _verify_receipt() -> void:
	_check(shift.mode == shift.Mode.RECEIPT and shift.loaded == 30,
			"The original complete museum route must issue a 30-piece receipt with Bramble")
	await _ticks(57)
	_check(shift.hud.docket.visible, "The receipt should appear after the last exhibit settles")
	await _tap(KEY_C)
	_check(shift.mode == shift.Mode.RECEIPT and shift.porter.is_pony,
			"Courier selection belongs to the opening docket")
	var result_time: float = shift.elapsed
	var saved := ConfigFile.new()
	_check(saved.load(profile) == OK and is_equal_approx(float(saved.get_value("shift", "best_seconds", 0.0)), result_time)
			and bool(saved.get_value("audio", "muted", false)), "Save the finished shift using the existing record and sound keys")
	await _tap(KEY_ENTER)
	_check(shift.mode == shift.Mode.PLAY and shift.loaded == 0 and shift.held == null
			and shift.porter.is_pony and _pony_skeleton() != null, "Replay should keep Bramble and reset the shift")
	for piece: Exhibit in shift.exhibits:
		_check(piece.state == Exhibit.State.DISPLAY and piece.transform.is_equal_approx(piece.home),
				"Replay should restore %s to its original placement" % piece.label)
	var next_session = ShiftScene.instantiate()
	next_session.profile_path = profile
	root.add_child(next_session)
	_check(next_session.muted and is_equal_approx(next_session.best, result_time)
			and not next_session.porter.is_pony, "A new session should read the old-format profile and offer the original porter")
	next_session.queue_free()


func _footfall(_point: Vector3, _strength: float) -> void:
	hoof_contacts += 1


func _run() -> void:
	var temporary := FileAccess.create_temp(FileAccess.WRITE, "gallery-haul-bramble", "cfg", true)
	if not _check(temporary != null, "The courier test requires a temporary profile"):
		quit(1)
		return
	profile = temporary.get_path_absolute()
	temporary.close()
	var old := ConfigFile.new()
	old.set_value("shift", "best_seconds", OLD_BEST)
	old.set_value("audio", "muted", true)
	if _check(old.save(profile) == OK, "Create the earlier two-key test profile"):
		shift = ShiftScene.instantiate()
		shift.profile_path = profile
		root.add_child(shift)
		await _ticks(4)
		shift.porter.footfall.connect(_footfall)
		await _select_and_start()
		if not failed:
			await _check_cargo()
		if not failed:
			Input.action_press("sprint")
			await _collect_remaining()
			Input.action_release("sprint")
		if not failed:
			await _verify_receipt()
		_stop_walking()
		shift.queue_free()
		await _ticks(3)
	if FileAccess.file_exists(profile):
		DirAccess.remove_absolute(profile)
	if not failed:
		print("PASS Bramble: docket selection, saddle carry, aim, drop, throw, 30 deliveries, receipt, save and replay")
	quit(1 if failed else 0)
