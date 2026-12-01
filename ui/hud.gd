extends CanvasLayer

signal start_requested
signal pause_requested
signal resume_requested
signal retry_requested
signal mute_requested
signal guide_requested
signal courier_requested

const Docket = preload("res://ui/shift_docket.gd")
const Field = preload("res://ui/field_display.gd")

@onready var frame: Control = $Frame
@onready var stage: Control = $Frame/Stage
@onready var field: Field = $Frame/Stage/Field
@onready var docket: Docket = $Frame/Stage/Docket


func _ready() -> void:
	docket.start_requested.connect(start_requested.emit)
	docket.resume_requested.connect(resume_requested.emit)
	docket.retry_requested.connect(retry_requested.emit)
	docket.mute_requested.connect(mute_requested.emit)
	docket.courier_requested.connect(courier_requested.emit)
	field.pause_requested.connect(pause_requested.emit)
	field.mute_requested.connect(mute_requested.emit)
	field.guide_requested.connect(guide_requested.emit)
	frame.resized.connect(_resize)
	get_viewport().size_changed.connect(_resize)
	_resize()


func _resize() -> void:
	var window_size := Vector2(get_window().size)
	var display_scale := minf(window_size.x / maxf(1,frame.size.x), window_size.y / maxf(1,frame.size.y))
	var small_window_boost := clampf(1.0 / sqrt(maxf(0.05,display_scale)),1.0,1.24)
	var fit := minf(frame.size.x / 1000.0,frame.size.y / 550.0)
	var factor := clampf(minf(fit,small_window_boost),0.35,1.24)
	stage.scale = Vector2.ONE * factor
	stage.size = frame.size / factor


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_set_gamepad(true)
		if event.button_index == JOY_BUTTON_Y and docket.visible and docket.page == Docket.Page.TITLE:
			courier_requested.emit()
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.38:
		_set_gamepad(true)
	elif event is InputEventKey and event.pressed and not event.echo:
		_set_gamepad(false)
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if key in [KEY_C, KEY_Y] and docket.visible and docket.page == Docket.Page.TITLE:
			courier_requested.emit()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_M:
			mute_requested.emit()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_R and docket.visible and docket.page == Docket.Page.PAUSE:
			retry_requested.emit()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		_set_gamepad(false)


func _set_gamepad(enabled: bool) -> void:
	if field.gamepad == enabled:
		return
	field.gamepad = enabled
	field.queue_redraw()
	docket.set_gamepad(enabled)


func show_title(total: int, best: float) -> void:
	field.hide()
	field.notice_time = 0.0
	docket.total = total
	docket.best = best
	docket.open(Docket.Page.TITLE)


func set_courier(use_pony: bool) -> void:
	docket.set_courier(use_pony)


func show_play() -> void:
	docket.hide()
	field.show()
	field.queue_redraw()


func show_pause(muted: bool) -> void:
	field.hide()
	docket.total = field.total
	docket.loaded = field.loaded
	docket.elapsed = field.elapsed
	docket.muted = muted
	docket.open(Docket.Page.PAUSE)


func show_results(seconds: float, best: float, record: bool, total: int) -> void:
	field.hide()
	field.notice_time = 0.0
	docket.elapsed = seconds
	docket.total = total
	docket.best = best
	docket.record = record
	docket.open(Docket.Page.RECEIPT)


func set_status(loaded: int, total: int, elapsed: float, nearby: String, held: String, charge: float, guide: bool, muted: bool) -> void:
	if loaded == 0 and field.loaded > 0:
		field.notice_time = 0.0
	field.update_status(loaded, total, elapsed, nearby, held, charge, guide, muted)
	if docket.visible and docket.muted != muted:
		docket.set_muted(muted)


func announce_load(item_name: String) -> void:
	field.announce(item_name)


func set_waypoint(screen_pos: Vector2, caption: String, active: bool) -> void:
	field.set_waypoint(screen_pos / stage.scale, caption, active)
