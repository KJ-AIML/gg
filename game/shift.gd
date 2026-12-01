extends Node3D

const Exhibit = preload("res://actors/cargo/exhibit.gd")
const BAY_MARK := Vector3(0, 1.25, -9.7)
const THROW_SECONDS := 0.72
enum Mode { TITLE, PLAY, PAUSE, RECEIPT }

@onready var porter = $World/Porter
@onready var spawn_position: Vector3 = $World/Porter.global_position
@onready var camera = $Camera
@onready var effects = $World/Effects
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


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		get_window().min_size = Vector2i(800, 450)
	_read_profile()
	audio.set_muted(muted)
	exhibits = $World/Exhibits.pieces
	porter.view_right = camera.screen_right()
	porter.view_down = camera.screen_down()
	porter.reset_to(spawn_position)
	hud.start_requested.connect(start_shift)
	hud.retry_requested.connect(start_shift)
	hud.pause_requested.connect(pause_shift)
	hud.resume_requested.connect(resume_shift)
	hud.mute_requested.connect(toggle_sound)
	hud.guide_requested.connect(toggle_guide)
	hud.show_title(exhibits.size(), best)


func _input(event: InputEvent) -> void:
	if event.is_echo() or not is_node_ready():
		return
	if event.is_action_pressed("pause_shift"):
		if mode == Mode.PAUSE:
			resume_shift()
		elif mode == Mode.PLAY:
			pause_shift()
		else:
			return
	elif event.is_action_pressed("accept_shift") and mode in [Mode.TITLE, Mode.RECEIPT]:
		start_shift()
	elif event.is_action_pressed("accept_shift") and mode == Mode.PAUSE:
		resume_shift()
	elif event.is_action_pressed("locator") and mode == Mode.PLAY:
		toggle_guide()
	else:
		return
	get_viewport().set_input_as_handled()


func start_shift() -> void:
	get_tree().paused = false
	held = null
	nearby = null
	located = null
	loaded = 0
	elapsed = 0.0
	charge = -1.0
	guide = false
	_skip_actions = true
	for exhibit in exhibits:
		exhibit.restore()
	porter.reset_to(spawn_position)
	mode = Mode.PLAY
	hud.show_play()
	audio.play_cue("start")
	_update_hud()


func pause_shift() -> void:
	if mode != Mode.PLAY:
		return
	mode = Mode.PAUSE
	charge = -1.0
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
	if mode != Mode.PLAY:
		return
	elapsed += delta
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	porter.drive(movement, Input.is_action_pressed("sprint"), held != null, charge, delta)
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
	if mode == Mode.PLAY:
		camera.follow(porter.global_position, delta)
		_update_hud()


func _handle_cargo_input(delta: float) -> void:
	if Input.is_action_just_pressed("grab"):
		if held != null:
			_release(false)
		elif nearby != null:
			held = nearby
			nearby = null
			held.lift()
			audio.play_cue("pickup")
	if held == null:
		return
	if Input.is_action_just_pressed("throw_item"):
		charge = 0.0
	if charge >= 0.0:
		if Input.is_action_just_released("throw_item"):
			_release(true)
		elif Input.is_action_pressed("throw_item"):
			charge = minf(1.0, charge + delta / THROW_SECONDS)


func _safe_hand() -> Vector3:
	var point: Vector3 = porter.hold_point(held.radius)
	var direction: Vector3 = porter.facing
	var start := Vector3(porter.global_position.x, point.y, porter.global_position.z)
	var query := PhysicsRayQueryParameters3D.create(start, point + direction * held.body_radius, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return hit.position - direction * (held.body_radius + 0.03)
	return point


func _throw_velocity() -> Vector3:
	var power := maxf(0.0, charge)
	return porter.facing * lerpf(5.6, 10.8, power) + Vector3.UP * lerpf(4.4, 6.6, power)


func _release(throwing: bool) -> void:
	var origin := _safe_hand()
	var velocity: Vector3 = _throw_velocity() if throwing else porter.facing * 0.8
	var spin: Vector3 = (Vector3.UP + porter.facing.cross(Vector3.UP) * 2.4) if throwing else Vector3.ZERO
	held.release(origin, velocity, spin)
	held = null
	charge = -1.0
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
		if _over_bed(point) and point.y >= 0.70 and point.y <= 3.0 and exhibit.linear_velocity.y <= 0.8:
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
		charge = -1.0
	var index := loaded
	var row := floori(index / 3.0) % 5
	var layer := floori(index / 15.0)
	var slot := Vector3((index % 3 - 1) * 1.13, 1.0 + minf(0.51, exhibit.radius) + layer * 0.91,
			-14.48 + row * 1.12)
	exhibit.pack(slot, index)
	loaded += 1
	hud.announce_load(exhibit.label)
	effects.celebrate(BAY_MARK + Vector3.UP * 0.55)
	audio.play_cue("load")
	if loaded == exhibits.size():
		var record := best <= 0.0 or elapsed < best
		if record:
			best = elapsed
			_write_profile()
		mode = Mode.RECEIPT
		effects.point_to(Vector3.ZERO, 0.0, false, elapsed)
		effects.draw_arc(Vector3.ZERO, Vector3.ZERO, 0.0, false)
		hud.show_results(elapsed, best, record, loaded)
		audio.play_cue("complete")


func _update_feedback() -> void:
	var focus: Exhibit = nearby if nearby != null else located
	if focus != null and held == null:
		effects.point_to(focus.global_position, focus.radius, true, elapsed)
	else:
		effects.point_to(Vector3.ZERO, 0.0, false, elapsed)
	if held != null:
		effects.draw_arc(held.global_position, _throw_velocity(), held.body_radius, true, held.linear_damp)
	else:
		effects.draw_arc(Vector3.ZERO, Vector3.ZERO, 0.0, false)


func _update_hud() -> void:
	hud.set_status(loaded, exhibits.size(), elapsed, nearby.label if nearby != null else "",
			held.label if held != null else "", charge, guide, muted)
	if held != null:
		hud.set_waypoint(camera.unproject_position(BAY_MARK), "Truck", true)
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
