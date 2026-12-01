extends Control

signal start_requested
signal resume_requested
signal retry_requested
signal mute_requested
signal courier_requested

const Ink = preload("res://ui/dispatch_ink.gd")
const TicketButton = preload("res://ui/dispatch_button.gd")
enum Page { TITLE, PAUSE, RECEIPT }

var page := Page.TITLE
var total := 30
var loaded := 0
var elapsed := 0.0
var best := 0.0
var record := false
var muted := false
var gamepad := false
var is_pony := false
var primary_button := TicketButton.new()
var porter_button := TicketButton.new()
var pony_button := TicketButton.new()
var restart_button := TicketButton.new()
var sound_button := TicketButton.new()


func _ready() -> void:
	for button in [primary_button, porter_button, pony_button, restart_button, sound_button]:
		add_child(button)
	primary_button.pressed.connect(_primary_pressed)
	porter_button.pressed.connect(_choose_courier.bind(false))
	pony_button.pressed.connect(_choose_courier.bind(true))
	restart_button.pressed.connect(retry_requested.emit)
	sound_button.pressed.connect(mute_requested.emit)
	resized.connect(_layout)
	_layout()


func open(new_page: Page) -> void:
	page = new_page
	visible = true
	_layout()


func set_muted(value: bool) -> void:
	muted = value
	sound_button.configure("Sound off" if muted else "Sound on", "muted" if muted else "sound", "Toggle game sound (M)")


func set_gamepad(value: bool) -> void:
	if gamepad != value:
		gamepad = value
		_layout()


func set_courier(value: bool) -> void:
	is_pony = value
	_layout()


func _choose_courier(value: bool) -> void:
	if visible and page == Page.TITLE and is_pony != value:
		courier_requested.emit()


func _primary_pressed() -> void:
	match page:
		Page.TITLE: start_requested.emit()
		Page.PAUSE: resume_requested.emit()
		Page.RECEIPT: retry_requested.emit()


func _card() -> Rect2:
	var card_size := Vector2(372, 520)
	if page == Page.PAUSE:
		card_size = Vector2(342, 330)
	elif page == Page.RECEIPT:
		card_size = Vector2(362, 409)
	var at := ((size - card_size) * 0.5).round()
	if page == Page.TITLE:
		at.x = roundf(clampf(size.x * 0.036, 24, 54))
	return Rect2(at, card_size)


func _layout() -> void:
	var card := _card()
	restart_button.visible = page == Page.PAUSE
	sound_button.visible = page == Page.PAUSE
	pony_button.visible = page == Page.TITLE
	porter_button.visible = page == Page.TITLE
	var top := 448.0
	var confirm_glyph := "accept" if gamepad else "enter"
	match page:
		Page.TITLE:
			primary_button.configure("START SHIFT", confirm_glyph, "Start shift (Enter)", true)
			porter_button.active = not is_pony
			pony_button.active = is_pony
			porter_button.configure("Museum porter", "check" if not is_pony else "", "Choose the museum porter")
			pony_button.configure("Bramble the pony", "check" if is_pony else "", "Choose Bramble, the chestnut courier pony")
			porter_button.place(Rect2(card.position + Vector2(22,304),Vector2(159,34)))
			pony_button.place(Rect2(card.position + Vector2(189,304),Vector2(161,34)))
		Page.PAUSE:
			top = 190.0
			primary_button.configure("BACK TO WORK", confirm_glyph, "Resume shift (Esc)", true)
			restart_button.configure("Restart shift", "", "Restart with an empty truck (R)")
			set_muted(muted)
			restart_button.place(Rect2(card.position + Vector2(22, 256), Vector2(143, 42)))
			sound_button.place(Rect2(card.position + Vector2(177, 256), Vector2(143, 42)))
		Page.RECEIPT:
			top = 324.0
			primary_button.configure("PLAY AGAIN", confirm_glyph, "Start another shift (Enter)", true)
	primary_button.place(Rect2(card.position + Vector2(22, top), Vector2(card.size.x - 44, 49)))
	queue_redraw()


func _draw() -> void:
	var card := _card()
	if page == Page.TITLE:
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.64, 0), Vector2(size.x * 0.64, size.y), Vector2(0,size.y)]), PackedColorArray([Color(Ink.INK,0.25), Color(Ink.INK,0), Color(Ink.INK,0), Color(Ink.INK,0.25)]))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Ink.INK, 0.48))
	draw_set_transform(card.position, 0.0, Vector2.ONE)
	var seam_y := 216.0 if page == Page.TITLE else (169.0 if page == Page.PAUSE else 149.0)
	_draw_paper(card.size, seam_y, page == Page.RECEIPT)
	var band := Ink.INK if page == Page.PAUSE else Ink.TEAL
	draw_rect(Rect2(2, 2, card.size.x - 4, 36), band)
	Ink.icon(self, "museum", Vector2(26, 20), 10, Ink.PAPER)
	Ink.text(self, Vector2(47, 26), "ALDERWICK MUSEUM", Ink.BODY, 16, Ink.PAPER)
	for i in range(3):
		var offset := card.size.x - 53 + i * 9
		draw_line(Vector2(offset, 26), Vector2(offset + 8, 15), Ink.GOLD, 3, true)
	Ink.perforate(self, Vector2(14, seam_y), card.size.x - 28)
	match page:
		Page.TITLE: _draw_title()
		Page.PAUSE: _draw_pause()
		Page.RECEIPT: _draw_receipt(card.size.x)


func _draw_paper(card_size: Vector2, seam_y: float, torn: bool) -> void:
	var width := card_size.x
	var height := card_size.y
	var outline := PackedVector2Array([Vector2.ZERO, Vector2(width,0), Vector2(width,seam_y-7), Vector2(width-7,seam_y), Vector2(width,seam_y+7), Vector2(width,height)])
	if torn:
		var teeth := 26
		for i in range(teeth,0,-1):
			outline.append(Vector2((i-0.5)*width/teeth,height-4))
			outline.append(Vector2((i-1.0)*width/teeth,height))
	else:
		outline.append(Vector2(0,height))
	outline.append_array(PackedVector2Array([Vector2(0,seam_y+7), Vector2(7,seam_y), Vector2(0,seam_y-7)]))
	var shadow := PackedVector2Array()
	for point in outline:
		shadow.append(point + Vector2(5, 6))
	draw_colored_polygon(shadow, Ink.SHADOW)
	draw_colored_polygon(outline, Ink.PAPER)
	outline.append(outline[0])
	draw_polyline(outline, Ink.INK, 2.6, true)


func _draw_title() -> void:
	Ink.text(self, Vector2(20, 106), "GALLERY", Ink.DISPLAY, 79)
	Ink.text(self, Vector2(20, 171), "HAUL", Ink.DISPLAY, 87, Ink.RED)
	_draw_shipping_mark(Vector2(303, 135))
	Ink.text(self, Vector2(23, 198), "Get every exhibit onto the waiting truck.", Ink.BODY, 17)
	Ink.text(self, Vector2(23, 241), "CARGO", Ink.BODY, 13, Ink.MUTED)
	Ink.text(self, Vector2(23, 267), "%d exhibits" % total, Ink.DISPLAY, 29)
	draw_line(Vector2(183, 233), Vector2(183, 267), Ink.RULE, 1.2)
	Ink.text(self, Vector2(202, 241), "BEST SHIFT", Ink.BODY, 13, Ink.MUTED)
	Ink.text(self, Vector2(202, 267), Ink.clock_str(best) if best > 0 else "—", Ink.DISPLAY, 29)
	draw_line(Vector2(23, 280), Vector2(348, 280), Ink.RULE, 1.2)
	Ink.text(self, Vector2(23, 299), "CHOOSE COURIER", Ink.BODY, 13, Ink.MUTED)
	Ink.text(self, Vector2(204, 299), "Y  ·  Switch" if gamepad else "C  ·  Switch", Ink.BODY, 13, Ink.MUTED,143,HORIZONTAL_ALIGNMENT_RIGHT)
	_control_hint(Vector2(23, 347), "Stick" if gamepad else "WASD", 50, "Move")
	_control_hint(Vector2(198, 347), "LB" if gamepad else "Shift", 42, "Sprint")
	_control_hint(Vector2(23, 380), "A" if gamepad else "E", 27, "Grab / set down")
	_control_hint(Vector2(198, 380), "X" if gamepad else "Space", 49, "Hold to throw")
	_control_hint(Vector2(23, 413), "RB" if gamepad else "Tab", 37, "Locate cargo")
	_control_hint(Vector2(198, 413), "Menu" if gamepad else "Esc", 42, "Pause")


func _control_hint(at: Vector2, key_name: String, width: float, instruction: String) -> void:
	Ink.key(self, at, key_name, width)
	Ink.text(self, at + Vector2(width + 8, 16), instruction, Ink.BODY, 15)


func _draw_shipping_mark(center: Vector2) -> void:
	draw_circle(center, 39, Ink.TEAL, true, -1, true)
	draw_arc(center, 34.5, 0, TAU, 58, Ink.PALE, 1.5, true)
	Ink.icon(self, "crate", center + Vector2(4, 0), 18, Ink.LIGHT, Ink.ORANGE)
	for i in range(3):
		var x := center.x - (24 if i == 1 else 20)
		var y := center.y + (i-1) * 5
		draw_line(Vector2(x,y), Vector2(center.x-13,y), Ink.GOLD, 2.1, true)


func _draw_pause() -> void:
	Ink.text(self, Vector2(21, 98), "SHIFT PAUSED", Ink.DISPLAY, 58)
	Ink.text(self, Vector2(23, 123), "EXHIBITS LOADED", Ink.BODY, 13, Ink.MUTED)
	Ink.text(self, Vector2(23, 151), "%d / %d" % [loaded, total], Ink.DISPLAY, 29)
	Ink.text(self, Vector2(182, 123), "SHIFT TIME", Ink.BODY, 13, Ink.MUTED)
	Ink.text(self, Vector2(182, 151), Ink.clock_str(elapsed), Ink.DISPLAY, 29)


func _draw_receipt(width: float) -> void:
	Ink.text(self, Vector2(21, 102), "JOB COMPLETE", Ink.DISPLAY, 58)
	Ink.text(self, Vector2(23, 128), "All %d exhibits are aboard." % total, Ink.BODY, 18)
	Ink.text(self, Vector2(23, 179), "YOUR SHIFT", Ink.BODY, 15, Ink.MUTED)
	Ink.text(self, Vector2(20, 243), Ink.clock_str(elapsed), Ink.DISPLAY, 76, Ink.TEAL)
	draw_line(Vector2(23, 256), Vector2(width-23, 256), Ink.RULE, 1.2)
	Ink.text(self, Vector2(23, 283), "BEST SHIFT", Ink.BODY, 14, Ink.MUTED)
	Ink.text(self, Vector2(23, 307), Ink.clock_str(best), Ink.DISPLAY, 29)
	if record:
		var stamp := Rect2(width-149, 270, 125, 33)
		draw_rect(stamp, Ink.PALE)
		draw_rect(stamp, Ink.TEAL, false, 2)
		Ink.icon(self, "check", stamp.position + Vector2(16, 17), 8, Ink.TEAL)
		Ink.text(self, stamp.position + Vector2(31,23), "NEW BEST", Ink.DISPLAY, 22, Ink.TEAL)
