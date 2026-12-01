extends Button

const Ink = preload("res://ui/dispatch_ink.gd")

var caption := ""
var symbol := ""
var primary := false
var active := false


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


func configure(value: String, glyph: String, hint: String, is_primary: bool = false) -> void:
	caption = value
	symbol = glyph
	primary = is_primary
	tooltip_text = hint
	accessibility_name = value if not value.is_empty() else hint
	queue_redraw()


func place(box: Rect2) -> void:
	position = box.position.round()
	size = box.size.round()


func _draw() -> void:
	var state := get_draw_mode()
	var down := state == BaseButton.DRAW_PRESSED or state == BaseButton.DRAW_HOVER_PRESSED
	var hover := state == BaseButton.DRAW_HOVER
	var fill := Ink.RED if primary else (Ink.TEAL if active else Ink.PAPER)
	var fg := Ink.LIGHT if primary or active else Ink.INK
	if hover:
		fill = fill.lightened(0.10) if primary or active else Ink.PALE
	var origin := Vector2(1,2) if down else Vector2.ZERO
	var box := Rect2(origin, size - Vector2(2, 3))
	Ink.plate(self, box, fill, Vector2.ZERO if down else Vector2(2, 3))
	if caption.is_empty():
		Ink.icon(self, symbol, box.get_center(), 12.0, fg)
		return
	if primary:
		Ink.text(self, origin + Vector2(16, size.y * 0.5 + 7), caption, Ink.DISPLAY, 27, fg)
		var cap := Rect2(origin + Vector2(size.x - 52, 9), Vector2(35, size.y - 21))
		draw_rect(cap, Color(fg, 0.17))
		Ink.icon(self, symbol, cap.get_center(), 12, fg)
	else:
		if not symbol.is_empty():
			Ink.icon(self, symbol, origin + Vector2(18, size.y * 0.5 - 1), 9, fg)
		var margin := 34 if not symbol.is_empty() else 10
		Ink.text(self, origin + Vector2(margin, size.y * 0.5 + 4), caption, Ink.BODY, 15, fg)
