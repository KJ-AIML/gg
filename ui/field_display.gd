extends Control

signal pause_requested
signal mute_requested
signal guide_requested

const Ink = preload("res://ui/dispatch_ink.gd")
const TicketButton = preload("res://ui/dispatch_button.gd")
const NOTICE_SECONDS := 1.75

var loaded := 0
var total := 30
var elapsed := 0.0
var nearby := ""
var held := ""
var charge := -1.0
var guide := false
var muted := false
var gamepad := false
var last_load := ""
var notice_time := 0.0
var target_point := Vector2.ZERO
var target_name := ""
var target_visible := false
var guide_button := TicketButton.new()
var sound_button := TicketButton.new()
var pause_button := TicketButton.new()


func _ready() -> void:
	for button in [guide_button, sound_button, pause_button]:
		add_child(button)
	guide_button.configure("", "locator", "Locate cargo (Tab)")
	sound_button.configure("", "sound", "Mute game sound (M)")
	pause_button.configure("", "pause", "Pause shift (Esc)")
	guide_button.pressed.connect(guide_requested.emit)
	sound_button.pressed.connect(mute_requested.emit)
	pause_button.pressed.connect(pause_requested.emit)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var buttons := [guide_button, sound_button, pause_button]
	for i in range(buttons.size()):
		buttons[i].place(Rect2(size.x-160+i*47, 19, 40, 40))
	queue_redraw()


func update_status(count: int, goal: int, seconds: float, closest: String, carrying: String, power: float, locating: bool, quiet: bool) -> void:
	var dirty := count != loaded or goal != total or floori(seconds*10) != floori(elapsed*10) or closest != nearby or carrying != held or absf(charge-power) > 0.006 or signf(charge) != signf(power)
	loaded = count
	total = goal
	elapsed = seconds
	nearby = closest
	held = carrying
	charge = power
	if guide != locating:
		guide = locating
		guide_button.active = locating
		guide_button.queue_redraw()
	if muted != quiet:
		muted = quiet
		sound_button.configure("", "muted" if quiet else "sound", "Enable game sound (M)" if quiet else "Mute game sound (M)")
	if dirty and visible:
		queue_redraw()


func set_waypoint(at: Vector2, caption: String, active: bool) -> void:
	var changed := target_visible != active or (active and (not target_point.is_equal_approx(at) or target_name != caption))
	target_visible = active
	target_point = at
	target_name = caption
	if visible and changed:
		queue_redraw()


func announce(item_name: String) -> void:
	last_load = item_name
	notice_time = NOTICE_SECONDS
	queue_redraw()


func _process(delta: float) -> void:
	if visible and notice_time > 0.0:
		notice_time = maxf(0.0, notice_time - delta)
		queue_redraw()


func _draw() -> void:
	if target_visible:
		_draw_waypoint()
	_draw_manifest()
	_draw_prompt()
	if notice_time > 0:
		_draw_notice()


func _draw_manifest() -> void:
	var origin := Vector2(19,19)
	Ink.plate(self,Rect2(origin,Vector2(248,83)))
	var emblem := Rect2(origin+Vector2(7,7),Vector2(44,55))
	draw_rect(emblem, Ink.TEAL)
	Ink.icon(self, "crate", emblem.get_center(), 14, Ink.PAPER, Ink.ORANGE)
	Ink.text(self, origin+Vector2(61,24), "TRUCK LOAD", Ink.BODY, 13, Ink.MUTED)
	var pulse := clampf((notice_time - (NOTICE_SECONDS - 0.24)) / 0.24, 0, 1)
	var loaded_value := str(loaded)
	Ink.text(self, origin+Vector2(59,56), loaded_value, Ink.DISPLAY, 36, Ink.INK.lerp(Ink.RED,pulse))
	var digit_width := Ink.DISPLAY.get_string_size(loaded_value, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	Ink.text(self, origin+Vector2(63+digit_width,54), "/ %d" % total, Ink.DISPLAY, 23, Ink.MUTED)
	draw_line(origin+Vector2(150,13),origin+Vector2(150,58),Ink.RULE,1.3)
	Ink.text(self, origin+Vector2(162,24), "SHIFT TIME", Ink.BODY, 13, Ink.MUTED)
	Ink.text(self, origin+Vector2(161,54), Ink.clock_str(elapsed), Ink.DISPLAY, 30)
	var segments := clampi(total,1,40)
	var bar_width := 232.0
	var gap := 1.5
	var step := bar_width / segments
	for i in range(segments):
		var filled := i < roundi(float(loaded) / maxi(total,1) * segments)
		draw_rect(Rect2(origin+Vector2(8+i*step,68),Vector2(step-gap,7)),Ink.RED if filled else Color("#d9d9c2"))


func _draw_prompt() -> void:
	var bottom := size.y - 21.0
	if held.is_empty():
		if nearby.is_empty():
			var card := Rect2((size.x-245)*0.5,bottom-43,245,43)
			Ink.plate(self, card, Ink.INK, Vector2(2,3))
			var p := card.position + Vector2(11,9)
			Ink.key(self, p, "Stick" if gamepad else "WASD", 47, true)
			Ink.text(self, p+Vector2(56,17), "Move", Ink.BODY, 16, Ink.PAPER)
			Ink.key(self, p+Vector2(110,0), "RB" if gamepad else "Tab", 37, true)
			Ink.text(self, p+Vector2(155,17), "Locate", Ink.BODY, 16, Ink.PAPER)
		else:
			var instruction := "Grab " + nearby
			var label_width := Ink.DISPLAY.get_string_size(instruction,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
			var w := clampf(label_width+78,202,460)
			var card := Rect2((size.x-w)*0.5,bottom-49,w,49)
			Ink.plate(self,card)
			Ink.key(self, card.position+Vector2(12,12), "A" if gamepad else "E", 30, true)
			Ink.fit_text(self, card.position+Vector2(56,33), instruction, Ink.DISPLAY, 26, w-68)
		return
	var item_width := Ink.DISPLAY.get_string_size(held,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	var w := clampf(item_width+132,370,460)
	var card := Rect2((size.x-w)*0.5,bottom-82,w,82)
	Ink.plate(self,card)
	var p := card.position
	Ink.text(self,p+Vector2(13,27),"CARRYING",Ink.BODY,13,Ink.TEAL)
	Ink.fit_text(self,p+Vector2(86,29),held,Ink.DISPLAY,26,w-98)
	draw_line(p+Vector2(12,39),p+Vector2(w-12,39),Ink.RULE,1.2)
	if charge >= 0.0:
		Ink.text(self, p+Vector2(12,65), "Release to throw", Ink.BODY, 16)
		var meter := Rect2(p+Vector2(139,53),Vector2(w-151,14))
		draw_rect(meter, Ink.INK)
		draw_rect(meter.grow(-2), Ink.PALE)
		var amount := clampf(charge, 0.0, 1.0)
		if amount > 0.0:
			draw_rect(Rect2(meter.position+Vector2(2,2),Vector2((meter.size.x-4)*amount,10)),Ink.RED if amount > 0.87 else Ink.TEAL)
	else:
		Ink.key(self,p+Vector2(12,48),"X" if gamepad else "Space",46)
		Ink.text(self,p+Vector2(63,65),"Throw",Ink.BODY,16)
		Ink.key(self,p+Vector2(119,48),"R stick" if gamepad else "Click",48)
		Ink.text(self,p+Vector2(172,65),"Aim" if gamepad else "Aim throw",Ink.BODY,16)
		Ink.key(self,p+Vector2(w-103,48),"A" if gamepad else "E",25)
		Ink.text(self,p+Vector2(w-73,65),"Set down",Ink.BODY,16)


func _draw_notice() -> void:
	var opacity := clampf(notice_time/0.23,0,1)
	var arrival := clampf((NOTICE_SECONDS-notice_time)/0.13,0,1)
	var msg := "Loaded • " + last_load
	var w := clampf(Ink.BODY.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+47,140,285)
	var card := Rect2(20-10*(1-arrival),111,w,32)
	draw_rect(Rect2(card.position+Vector2(2,2),card.size),Color(Ink.SHADOW,opacity*0.35))
	draw_rect(card,Color(Ink.TEAL,opacity))
	Ink.icon(self,"check",card.position+Vector2(16,16),8,Color(Ink.PAPER,opacity))
	Ink.fit_text(self,card.position+Vector2(30,22),msg,Ink.BODY,16,w-36,Color(Ink.PAPER,opacity))


func _draw_waypoint() -> void:
	var caption := target_name if not target_name.is_empty() else "Next exhibit"
	var label_width := Ink.BODY.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	var w := clampf(label_width+45,92,236)
	var desired := target_point - Vector2(0,39)
	var center := desired.clamp(Vector2(13+w/2,32),Vector2(size.x-13-w/2,size.y-32))
	var chip := Rect2(center-Vector2(w/2,17),Vector2(w,34))
	if chip.intersects(Rect2(12,12,264,137 if notice_time > 0 else 98)):
		center.y = 170 if notice_time > 0 else 130
	if chip.intersects(Rect2(size.x-166,13,155,50)):
		center.y = 84
	if chip.intersects(Rect2(size.x*0.5-240,size.y-110,480,110)):
		center.y = size.y-126
	chip.position = center-Vector2(w/2,17)
	var dir := (target_point-center).normalized()
	if dir.length_squared() < 0.1:
		dir = Vector2.DOWN
	Ink.plate(self,chip,Ink.TEAL,Vector2(2,2))
	var marker := chip.position+Vector2(19,17)
	draw_circle(marker,10,Ink.PAPER,true,-1,true)
	var tangent := Vector2(-dir.y,dir.x)
	draw_colored_polygon(PackedVector2Array([marker+dir*7,marker-dir*4+tangent*4.6,marker-dir*2,marker-dir*4-tangent*4.6]),Ink.TEAL)
	Ink.fit_text(self,chip.position+Vector2(35,22),caption,Ink.BODY,15,w-43,Ink.PAPER)
	if chip.get_center().distance_to(target_point) < 72 and Rect2(Vector2.ZERO,size).has_point(target_point):
		var edge := center+dir*minf(17/maxf(absf(dir.y),0.001),(w/2)/maxf(absf(dir.x),0.001))
		draw_line(edge,target_point,Ink.INK,3,true)
		draw_line(edge,target_point,Ink.PAPER,1.5,true)
		draw_circle(target_point,3.6,Ink.TEAL,true,-1,true)
		draw_arc(target_point,4.5,0,TAU,18,Ink.PAPER,1.8,true)
