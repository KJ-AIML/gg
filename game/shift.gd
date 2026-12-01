extends Node3D

const Exhibit = preload("res://actors/cargo/exhibit.gd")
const BAY_MARK := Vector3(0, 1.25, -9.7)
const THROW_SECONDS := 0.72
const RELEASE_ALIGNMENT := 0.997  # About four degrees between the grip and the clicked heading.
const GRAB_BUFFER := 0.12
const DECK_HEIGHT := 0.95
const STACK_COLUMNS := 3
const STACK_CELLS := 15
enum Mode { TITLE, PLAY, PAUSE, RECEIPT }

@onready var porter = $World/Porter
@onready var spawn_position: Vector3 = $World/Porter.global_position
@onready var camera = $Camera
@onready var effects = $World/Effects
@onready var truck = $World/Museum/LoadingTruck
@onready var architecture = $World/Museum/MuseumArchitecture
@onready var hud = $HUD
@onready var audio = $Audio

var mode := Mode.TITLE
var exhibits: Array[Exhibit] = []
var held: Exhibit
var nearby: Exhibit
var located: Exhibit
var loaded := 0
var elapsed := 0.0
var best := 0.0
var muted := false
var guide := false
var charge := -1.0
var profile_path := "user://dispatch.cfg"
var _skip_actions := false
var _grab_buffer := 0.0
var _mouse_aim := false
var _mouse_released := false
var _pointer := Vector2.ZERO
var _release_heading := Vector3.ZERO
var _stack_heights := PackedFloat32Array()
var _receipt_delay := -1.0
var _new_record := false


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		get_window().min_size = Vector2i(800, 450)
	get_window().focus_exited.connect(_clear_action_input)
	_read_profile()
	audio.set_muted(muted)
	exhibits = $World/Exhibits.pieces
	for exhibit in exhibits:
		exhibit.landed.connect(_on_landed)
		exhibit.stowed.connect(_on_stowed)
	porter.footfall.connect(_on_footfall)
	_stack_heights.resize(STACK_CELLS)
	porter.view_right = camera.screen_right()
	porter.view_down = camera.screen_down()
	porter.reset_to(spawn_position, Vector3(0.86, 0.0, 0.52))
	hud.start_requested.connect(start_shift)
	hud.courier_requested.connect(_change_courier)
	hud.retry_requested.connect(start_shift)
	hud.pause_requested.connect(pause_shift)
	hud.resume_requested.connect(resume_shift)
	hud.mute_requested.connect(toggle_sound)
	hud.guide_requested.connect(toggle_guide)
	hud.show_title(exhibits.size(), best)
	hud.set_courier(porter.is_pony)


func _change_courier() -> void:
	if mode != Mode.TITLE:
		return
	porter.set_courier(not porter.is_pony)
	hud.set_courier(porter.is_pony)
	if porter.is_pony:
		camera.frame_courier(porter.global_position, porter.facing, 0.0, true)
	else:
		camera.frame_overview()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_action_input()


func _input(event: InputEvent) -> void:
	if event.is_echo() or not is_node_ready():
		return
	if _mouse_aim:
		if event is InputEventMouseMotion:
			_pointer = event.position
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_pointer = event.position
			_release_heading = _aim_direction()
			if _release_heading.is_zero_approx():
				_release_heading = porter.facing
			_mouse_released = true
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("pause_shift"):
		if mode == Mode.PAUSE:
			resume_shift()
		elif mode == Mode.PLAY:
			pause_shift()
		else:
			return
	elif event.is_action_pressed("accept_shift") and (mode == Mode.TITLE or (mode == Mode.RECEIPT and hud.docket.visible)):
		start_shift()
	elif event.is_action_pressed("accept_shift") and mode == Mode.PAUSE:
		resume_shift()
	elif event.is_action_pressed("locator") and mode == Mode.PLAY:
		toggle_guide()
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	# Field clicks first pass the HUD so its pause, locator and sound buttons keep their usual behavior.
	if mode != Mode.PLAY or held == null or _mouse_released:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_mouse_aim = true
		_mouse_released = false
		_pointer = event.position
		charge = maxf(0.0, charge)
		get_viewport().set_input_as_handled()


func _clear_action_input() -> void:
	charge = -1.0
	_grab_buffer = 0.0
	_mouse_aim = false
	_mouse_released = false
	_release_heading = Vector3.ZERO


func start_shift() -> void:
	var from_title := mode == Mode.TITLE
	get_tree().paused = false
	held = null
	nearby = null
	located = null
	loaded = 0
	elapsed = 0.0
	_clear_action_input()
	guide = false
	_skip_actions = true
	_receipt_delay = -1.0
	_stack_heights.fill(0.0)
	truck.reset_load_motion()
	effects.reset_feedback()
	for exhibit in exhibits:
		exhibit.restore()
	var start_heading: Vector3 = porter.facing if from_title else Vector3(-0.22, 0.0, -1.0)
	porter.reset_to(spawn_position, start_heading)
	architecture.clear_view(spawn_position, camera.global_basis.z, 1.0)
	porter.look_toward(spawn_position + Vector3(-0.22, 0.0, -1.0))
	camera.begin_shift(spawn_position, from_title)
	mode = Mode.PLAY
	hud.show_play()
	audio.play_cue("start")
	_update_hud()


func pause_shift() -> void:
	if mode != Mode.PLAY:
		return
	mode = Mode.PAUSE
	_clear_action_input()
	get_tree().paused = true
	hud.show_pause(muted)
	audio.play_cue("pause")


func resume_shift() -> void:
	if mode != Mode.PAUSE:
		return
	get_tree().paused = false
	mode = Mode.PLAY
	_skip_actions = true
	hud.show_play()
	_update_hud()


func toggle_guide() -> void:
	if mode == Mode.PLAY:
		guide = not guide
		audio.play_cue("guide")


func toggle_sound() -> void:
	muted = not muted
	audio.set_muted(muted)
	_write_profile()
	if mode == Mode.PAUSE:
		hud.show_pause(muted)
	elif mode == Mode.PLAY:
		_update_hud()


func _physics_process(delta: float) -> void:
	if mode == Mode.TITLE or mode == Mode.RECEIPT:
		porter.idle_pose(delta)
		if _receipt_delay > 0.0:
			_receipt_delay -= delta
			if _receipt_delay <= 0.0:
				hud.show_results(elapsed, best, _new_record, loaded)
				audio.play_cue("complete")
		return
	if mode != Mode.PLAY:
		return
	elapsed += delta
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	porter.drive(movement, Input.is_action_pressed("sprint"), held != null, charge, delta,
			held.radius if held != null else 0.0, held.heft if held != null else 0.0, _aim_direction(), _mouse_released)
	if porter.global_position.y < -3.0:
		porter.reset_to(spawn_position)
	nearby = _select_nearest(true) if held == null else null
	if not _skip_actions:
		_handle_cargo_input(delta)
	_skip_actions = false
	if held != null:
		held.follow_hand(_safe_hand(), porter.facing, delta)
		if _over_bed(porter.global_position) and porter.global_position.y > 0.6:
			_deliver(held)
	_update_loose(delta)
	if mode != Mode.PLAY:
		return
	located = _select_nearest(false) if guide and held == null else null
	_update_feedback()


func _process(delta: float) -> void:
	if mode == Mode.TITLE and porter.is_pony:
		camera.frame_courier(porter.global_position, porter.facing, delta)
	elif mode == Mode.PLAY:
		var foot: Vector3 = porter.get_global_transform_interpolated().origin
		var lead: Vector3 = porter.facing * (0.46 + 0.48 * charge) if charge >= 0.0 else Vector3.ZERO
		camera.follow(foot, delta, porter.ground_velocity, lead)
		var cargo_center := held.get_global_transform_interpolated().origin if held != null else Vector3.ZERO
		architecture.clear_view(foot, camera.global_basis.z, delta, cargo_center,
				maxf(held.radius, held.body_radius) if held != null else 0.0)
		_update_hud()
	elif mode == Mode.RECEIPT:
		camera.frame_finish(porter.get_global_transform_interpolated().origin, delta)


func _aim_direction() -> Vector3:
	if held == null:
		return Vector3.ZERO
	if _mouse_released:
		return _release_heading
	if _mouse_aim:
		var floor_plane := Plane(Vector3.UP, porter.global_position.y)
		var hit: Variant = floor_plane.intersects_ray(camera.project_ray_origin(_pointer),
				camera.project_ray_normal(_pointer))
		if hit != null:
			var offset: Vector3 = hit - porter.global_position
			if offset.length_squared() > 0.16:
				return offset.normalized()
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length_squared() > 0.02:
		return (Vector3(porter.view_right) * stick.x + Vector3(porter.view_down) * stick.y).normalized()
	return Vector3.ZERO


func _handle_cargo_input(delta: float) -> void:
	if Input.is_action_just_pressed("grab"):
		if held != null:
			_release(false)
		else:
			_grab_buffer = GRAB_BUFFER
	if _grab_buffer > 0.0 and nearby != null and held == null:
		held = nearby
		nearby = null
		_grab_buffer = 0.0
		porter.look_toward(held.global_position)
		porter.set_cargo_support(held.carry_support_height)
		porter.model.reach_for(held.global_position, held.radius, held.heft)
		held.lift()
		audio.play_cue("pickup")
	_grab_buffer = maxf(0.0, _grab_buffer - delta)
	if held == null:
		return
	if not _mouse_aim and Input.is_action_just_pressed("throw_item"):
		charge = 0.0
	if charge >= 0.0:
		if _mouse_released:
			if porter.facing.dot(_release_heading) >= RELEASE_ALIGNMENT:
				_release(true)
		elif not _mouse_aim and Input.is_action_just_released("throw_item"):
			_release(true)
		elif _mouse_aim or Input.is_action_pressed("throw_item"):
			charge = minf(1.0, charge + delta / THROW_SECONDS)


func _safe_hand() -> Vector3:
	var point: Vector3 = porter.hold_point(held.radius)
	var start := Vector3(porter.global_position.x, point.y, porter.global_position.z)
	var reach := point - start
	if reach.length_squared() < 0.0001:
		return point
	var direction := reach.normalized()
	var clearance := minf(0.64, held.body_radius)
	var query := PhysicsRayQueryParameters3D.create(start, point + direction * clearance, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return start + direction * maxf(0.0, start.distance_to(hit.position) - clearance - 0.025)
	return point


func _throw_velocity() -> Vector3:
	var power := maxf(0.0, charge)
	var reach := lerpf(6.0, 11.4, power) * lerpf(1.04, 0.91, held.heft)
	var lift := lerpf(4.45, 6.8, power) * lerpf(1.025, 0.96, held.heft)
	var momentum: Vector3 = (porter.ground_velocity * 0.24).limit_length(1.55)
	return porter.facing * reach + Vector3.UP * lift + momentum


func _release(throwing: bool) -> void:
	var origin := _safe_hand()
	var velocity: Vector3 = porter.ground_velocity * 0.42 + porter.facing * 0.34 + Vector3.DOWN * 0.68
	var spin := Vector3.ZERO
	if throwing:
		velocity = _throw_velocity()
		spin = Vector3.UP * 0.42 + porter.facing.cross(Vector3.UP) * lerpf(2.5, 4.3, maxf(0.0, charge))
		porter.model.gesture(&"throw", 0.48 + maxf(0.0, charge) * 0.52)
	else:
		porter.model.gesture(&"place", held.heft)
	held.release(origin, velocity, spin)
	held = null
	_clear_action_input()
	audio.play_cue("throw" if throwing else "drop")


func _select_nearest(in_reach: bool) -> Exhibit:
	var chosen: Exhibit
	var lowest := INF
	for exhibit in exhibits:
		if not exhibit.available():
			continue
		var delta := exhibit.global_position - Vector3(porter.global_position)
		var flat := Vector3(delta.x, 0.0, delta.z)
		var distance := flat.length()
		if in_reach and (distance > 1.92 + minf(exhibit.radius, 1.1) * 0.28 or absf(delta.y - 1.1) > 2.9):
			continue
		var score: float = distance - flat.normalized().dot(porter.facing) * 0.28
		if score >= lowest:
			continue
		if in_reach and not _can_reach(exhibit):
			continue
		chosen = exhibit
		lowest = score
	return chosen


func _can_reach(exhibit: Exhibit) -> bool:
	var start: Vector3 = porter.global_position + Vector3.UP * 1.14
	var end := exhibit.global_position
	var query := PhysicsRayQueryParameters3D.create(start, end, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or end.distance_to(hit.position) < exhibit.body_radius + 0.11


func _over_bed(point: Vector3) -> bool:
	return absf(point.x) <= 1.89 and point.z <= -9.14 and point.z >= -15.12


func _update_loose(delta: float) -> void:
	for exhibit in exhibits:
		if exhibit.state != Exhibit.State.LOOSE:
			continue
		exhibit.loose_age += delta
		var point := exhibit.global_position
		if _over_bed(point) and point.y >= 0.70 and exhibit.linear_velocity.y <= 0.8 and exhibit.underside_y() <= DECK_HEIGHT + 0.075:
			_deliver(exhibit)
		elif point.y < -2.5 or (exhibit.loose_age > 1.0 and _outside_job(point)):
			exhibit.restore()


func _outside_job(point: Vector3) -> bool:
	if absf(point.x) > 16.0 or point.z < -16.0 or point.z > 16.0:
		return true
	return point.z > 8.1 and absf(point.x) > 8.1


func _deliver(exhibit: Exhibit) -> void:
	if exhibit.state == Exhibit.State.LOADED:
		return
	if exhibit == held:
		held = null
		_clear_action_input()
		porter.model.gesture(&"stow", exhibit.heft)
	var index := loaded
	var cell := index % STACK_CELLS
	var row := floori(float(cell) / STACK_COLUMNS)
	var slot := Vector3((cell % STACK_COLUMNS - 1) * 1.13,
			DECK_HEIGHT + _stack_heights[cell], -14.48 + row * 1.12)
	_stack_heights[cell] += exhibit.packed_height(index)
	exhibit.pack(slot, index)
	loaded += 1
	hud.announce_load(exhibit.label)
	if loaded == exhibits.size():
		_new_record = best <= 0.0 or elapsed < best
		if _new_record:
			best = elapsed
			_write_profile()
		mode = Mode.RECEIPT
		_receipt_delay = 0.86
		porter.model.gesture(&"finish")
		effects.point_to(Vector3.ZERO, 0.0, false, elapsed)
		effects.draw_arc(Vector3.ZERO, Vector3.ZERO, 0.0, false)
		_update_hud()
		hud.set_waypoint(Vector2.ZERO, "", false)


func _on_stowed(point: Vector3, strength: float) -> void:
	truck.react_to_load(strength)
	effects.celebrate(point + Vector3.UP * 0.3)
	audio.play_cue("load")


func _on_landed(point: Vector3, strength: float) -> void:
	if mode == Mode.PLAY:
		audio.play_surface(_floor_finish(point), strength, true)
		effects.contact(point, strength)


func _on_footfall(point: Vector3, strength: float) -> void:
	if mode != Mode.PLAY or not porter.is_on_floor():
		return
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.11, point + Vector3.DOWN * 0.15, 1)
	var support := get_world_3d().direct_space_state.intersect_ray(query)
	if not support.is_empty() and support.normal.y > 0.5:
		audio.play_surface(_floor_finish(support.position), strength, false)


func _floor_finish(point: Vector3) -> StringName:
	if absf(point.x) < 2.12 and point.z < -6.35 and point.z > -15.18:
		return &"ramp" if point.z > -9.15 else &"wood"
	if point.x > 8.0 and point.z > -4.0 and point.z < 8.0:
		return &"wood"
	if (absf(point.x) < 4.6 and absf(point.z - 2.0) < 2.6) or point.z > 8.0:
		return &"felt"
	return &"stone"


func _update_feedback() -> void:
	var focus: Exhibit = nearby if nearby != null else located
	if focus != null and held == null:
		effects.point_to(focus.global_position, focus.radius, true, elapsed)
	else:
		effects.point_to(Vector3.ZERO, 0.0, false, elapsed)
	if held != null:
		var origin := held.launch_origin(_safe_hand())
		var support := maxf(0.06, held.global_position.y - held.underside_y())
		effects.draw_arc(origin, _throw_velocity(), support, true, held.linear_damp)
	else:
		effects.draw_arc(Vector3.ZERO, Vector3.ZERO, 0.0, false)


func _update_hud() -> void:
	hud.set_status(loaded, exhibits.size(), elapsed, nearby.label if nearby != null else "",
			held.label if held != null else "", charge, guide, muted)
	if held != null:
		var marker: Vector2 = camera.unproject_position(BAY_MARK)
		var beside_truck: bool = porter.global_position.distance_squared_to(BAY_MARK) < 38.4
		var bay_in_view := get_viewport().get_visible_rect().grow(-72.0).has_point(marker)
		hud.set_waypoint(marker, "Truck", guide or not (beside_truck and bay_in_view))
	elif guide and located != null:
		hud.set_waypoint(camera.unproject_position(located.global_position + Vector3.UP * located.radius),
				located.label, true)
	else:
		hud.set_waypoint(Vector2.ZERO, "", false)


func _read_profile() -> void:
	var config := ConfigFile.new()
	if config.load(profile_path) == OK:
		var time := float(config.get_value("shift", "best_seconds", 0.0))
		best = time if is_finite(time) and time > 0.0 else 0.0
		muted = bool(config.get_value("audio", "muted", false))


func _write_profile() -> void:
	var config := ConfigFile.new()
	config.set_value("shift", "best_seconds", best)
	config.set_value("audio", "muted", muted)
	var error := config.save(profile_path)
	if error != OK:
		push_warning("Could not save the shift record (%s)." % error_string(error))
