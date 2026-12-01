extends RefCounted

const DISPLAY = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const BODY = preload("res://assets/fonts/Barlow-SemiBold.ttf")

const INK = Color("#183236")
const PAPER = Color("#fff4db")
const LIGHT = Color("#fff9e9")
const TEAL = Color("#07655f")
const PALE = Color("#d1e7d8")
const RED = Color("#b64127")
const ORANGE = Color("#ec7949")
const GOLD = Color("#f4bd59")
const RULE = Color("#b7b7a1")
const MUTED = Color("#526460")
const SHADOW = Color(0.045, 0.10, 0.11, 0.36)


static func text(c: CanvasItem, at: Vector2, value: String, font: Font, pixels: int, color: Color = INK, width: float = -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	c.draw_string(font, at, value, align, width, pixels, color)


static func fit_text(c: CanvasItem, at: Vector2, value: String, font: Font, pixels: int, width: float, color: Color = INK) -> void:
	if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x <= width:
		text(c, at, value, font, pixels, color)
		return
	var cut := value.length()
	while cut > 1 and font.get_string_size(value.left(cut) + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > width:
		cut -= 1
	text(c, at, value.left(cut).strip_edges() + "…", font, pixels, color)


static func plate(c: CanvasItem, box: Rect2, color: Color = PAPER, drop := Vector2(3, 4)) -> void:
	if drop != Vector2.ZERO:
		c.draw_rect(Rect2(box.position + drop, box.size), SHADOW)
	c.draw_rect(box, INK)
	c.draw_rect(box.grow(-1.8), color)


static func perforate(c: CanvasItem, start: Vector2, length: float) -> void:
	c.draw_dashed_line(start, start + Vector2(length, 0), MUTED, 1.4, 5.0, true)


static func clock_str(seconds: float) -> String:
	var tenths := maxi(0, floori(seconds * 10.0 + 0.0001))
	return "%d:%02d.%d" % [floori(tenths / 600.0), floori(tenths / 10.0) % 60, tenths % 10]


static func key(c: CanvasItem, at: Vector2, caption: String, width: float, dark := false) -> void:
	var fg := PAPER if dark else INK
	var bg := INK if dark else LIGHT
	c.draw_rect(Rect2(at + Vector2(0, 2), Vector2(width, 22)), fg)
	c.draw_rect(Rect2(at, Vector2(width, 22)), fg)
	c.draw_rect(Rect2(at + Vector2.ONE, Vector2(width - 2, 20)), bg)
	text(c, at + Vector2(0, 16), caption, BODY, 13, fg, width, HORIZONTAL_ALIGNMENT_CENTER)


static func icon(c: CanvasItem, which: String, p: Vector2, r: float, col: Color, accent: Color = Color.TRANSPARENT) -> void:
	var w := maxf(1.7, r * 0.16)
	match which:
		"crate":
			var top := p + Vector2(0, -r)
			var left := p + Vector2(-r * 0.88, -r * 0.51)
			var right := p + Vector2(r * 0.88, -r * 0.51)
			var left_base := left + Vector2(0, r * 0.96)
			var right_base := right + Vector2(0, r * 0.96)
			var tip := p + Vector2(0, r)
			if accent.a > 0:
				c.draw_colored_polygon(PackedVector2Array([top, right, p, left]), accent)
			c.draw_polyline(PackedVector2Array([top, right, right_base, tip, left_base, left, top]), col, w, true)
			c.draw_polyline(PackedVector2Array([left, p, right]), col, w, true)
			c.draw_line(p, tip, col, w, true)
			c.draw_line(top.lerp(left, 0.5), p.lerp(right, 0.5), col, w * 0.75, true)
		"museum":
			c.draw_polyline(PackedVector2Array([p + Vector2(-r, -r * 0.27), p + Vector2(0, -r * 0.88), p + Vector2(r, -r * 0.27), p + Vector2(-r, -r * 0.27)]), col, w, true)
			for x in [-0.58, 0.0, 0.58]:
				c.draw_line(p + Vector2(x * r, 0), p + Vector2(x * r, r * 0.58), col, w, true)
			c.draw_line(p + Vector2(-r * 0.94, r * 0.76), p + Vector2(r * 0.94, r * 0.76), col, w, true)
		"locator":
			c.draw_arc(p, r * 0.84, 0, TAU, 26, col, w, true)
			var tip := p + Vector2(0.43, -0.58) * r
			var tail := p - Vector2(0.43, -0.58) * r
			c.draw_colored_polygon(PackedVector2Array([tip, p + Vector2(0.18, 0.11) * r, tail, p - Vector2(0.18, 0.11) * r]), col)
		"pause":
			for x in [-0.60, 0.18]:
				c.draw_rect(Rect2(p + Vector2(x * r, -r * 0.74), Vector2(r * 0.42, r * 1.48)), col)
		"sound", "muted":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-0.93,-0.3)*r, p + Vector2(-0.52,-0.3)*r, p + Vector2(0.03,-0.80)*r, p + Vector2(0.03,0.80)*r, p + Vector2(-0.52,0.3)*r, p + Vector2(-0.93,0.3)*r]), col)
			if which == "sound":
				c.draw_arc(p + Vector2(-0.11, 0)*r, r*0.59, -0.95, 0.95, 12, col, w, true)
				c.draw_arc(p + Vector2(-0.11, 0)*r, r*0.96, -0.87, 0.87, 14, col, w, true)
			else:
				c.draw_line(p + Vector2(0.34, -0.31)*r, p + Vector2(0.92, 0.31)*r, col, w, true)
				c.draw_line(p + Vector2(0.34, 0.31)*r, p + Vector2(0.92, -0.31)*r, col, w, true)
		"enter":
			c.draw_polyline(PackedVector2Array([p + Vector2(0.76,-0.62)*r, p + Vector2(0.76,0.19)*r, p + Vector2(-0.68,0.19)*r]), col, w, true)
			c.draw_polyline(PackedVector2Array([p + Vector2(-0.22,-0.25)*r, p + Vector2(-0.68,0.19)*r, p + Vector2(-0.22,0.65)*r]), col, w, true)
		"accept":
			c.draw_arc(p, r*0.91, 0, TAU, 26, col, w, true)
			text(c, p + Vector2(-r, r*0.45), "A", BODY, roundi(r*1.2), col, r*2, HORIZONTAL_ALIGNMENT_CENTER)
		"check":
			c.draw_polyline(PackedVector2Array([p + Vector2(-0.77,0)*r, p + Vector2(-0.18,0.55)*r, p + Vector2(0.86,-0.62)*r]), col, w*1.4, true)
		"time":
			c.draw_arc(p, r * 0.83, 0, TAU, 26, col, w, true)
			c.draw_polyline(PackedVector2Array([p + Vector2(0,-0.50)*r, p, p + Vector2(0.42,0.22)*r]), col, w, true)
