@tool
extends "res://levels/alderwick/scenery.gd"

const ENAMEL := Color("#e87836")
const SUNLIT := Color("#f39242")
const PANEL := Color("#c45b35")
const TYRE := Color("#303c43")
const GLASS := Color("#608d97")
const PLYWOOD := Color("#c8905c")


func _ready() -> void:
	_chassis()
	_box_body()
	_cab()
	_ramp()
	bake_section()


func _chassis() -> void:
	block(Vector3(0, 0.47, -13.25), Vector3(3.36, 0.46, 8.30), INK)
	for z: float in [-10.25, -14.18, -16.76]:
		for side: float in [-1.0, 1.0]:
			_wheel(side, z)
	for side: float in [-1.0, 1.0]:
		block(Vector3(side * 1.84, 0.54, -12.06), Vector3(0.30, 0.39, 2.17), Color("#697d78"))
		for offset: float in [-0.68, 0.68]:
			block(Vector3(side * 2.0, 0.54, -12.06 + offset), Vector3(0.045, 0.40, 0.105), INK)
	block(Vector3(0, 0.54, -9.16), Vector3(4.38, 0.21, 0.27), INK)
	for x: float in [-1.71, 1.71]:
		block(Vector3(x, 0.58, -9.015), Vector3(0.41, 0.15, 0.061), Color("#b94f42"))
		block(Vector3(x + signf(x) * 0.17, 0.58, -8.984), Vector3(0.083, 0.13, 0.015), GOLD)


func _wheel(side: float, z: float) -> void:
	var x := side * 1.88
	var center := Vector3(x, 0.55, z)
	var tire := column(center, 0.54, 0.54, 0.36, TYRE, 14)
	tire.rotation.z = PI * 0.5
	var rim := column(center + Vector3(side * 0.194, 0, 0), 0.31, 0.31, 0.061, Color("#83928d"), 12)
	rim.rotation.z = PI * 0.5
	var hub := column(center + Vector3(side * 0.230, 0, 0), 0.18, 0.18, 0.048, Color("#ccc3a3"), 10)
	hub.rotation.z = PI * 0.5
	for i in 4:
		var a := TAU * i / 4.0 + 0.785
		var bolt := column(center + Vector3(side * 0.262, 0.105 * sin(a), 0.105 * cos(a)), 0.026, 0.026, 0.018, INK, 6)
		bolt.rotation.z = PI * 0.5


func _box_body() -> void:
	const MID := -12.175
	block(Vector3(0, 0.77, MID), Vector3(4.28, 0.30, 6.05), PANEL)
	block(Vector3(0, 0.888, MID), Vector3(4.18, 0.105, 6.05), Color("#8a694e"))
	solid_box("CargoBed", Vector3(0, 0.65, MID), Vector3(4.24, 0.60, 6.05))
	var woods: Array[Color] = [Color("#ca965d"), Color("#dfa76c"), Color("#d7a06a"), Color("#d09a63")]
	for i in 8:
		block(Vector3(-1.80 + i * 0.514, 0.933, MID), Vector3(0.499, 0.034, 6.04), woods[i % 4])
	for z: float in [-14.68, -11.78, -9.65]:
		for x: float in [-1.76, 1.76]:
			column(Vector3(x, 0.957, z), 0.075, 0.075, 0.017, Color("#927e5d"), 8)
	for side: float in [-1.0, 1.0]:
		var x := side * 2.13
		block(Vector3(x, 1.477, MID), Vector3(0.19, 1.10, 6.16), ENAMEL)
		block(Vector3(x - side * 0.106, 1.49, MID), Vector3(0.036, 0.88, 5.96), PLYWOOD)
		block(Vector3(x, 2.048, MID), Vector3(0.254, 0.097, 6.23), SUNLIT)
		block(Vector3(x, 0.976, MID), Vector3(0.245, 0.127, 6.18), INK)
		block(Vector3(x + side * 0.108, 1.56, MID), Vector3(0.032, 0.53, 5.83), IVORY)
		inscription("GALLERY   HAUL", Vector3(x + side * 0.132, 1.586, MID), 0.48, DEEP, Vector3(0, side * PI * 0.5, 0))
		for z: float in [-15.12, -13.20, -11.12, -9.25]:
			block(Vector3(x - side * 0.139, 1.47, z), Vector3(0.067, 1.03, 0.073), Color("#aa784e"))
		for z: float in [-15.12, -9.25]:
			block(Vector3(x, 1.53, z), Vector3(0.25, 1.18, 0.17), PANEL)
			block(Vector3(x, 2.126, z), Vector3(0.27, 0.085, 0.20), GOLD)
		solid_box("TruckSide", Vector3(x, 1.45, MID), Vector3(0.18, 1.20, 6.10))
	# The open rear gives an unobstructed route from the ramp to the entire deck.
	block(Vector3(0, 1.51, -15.20), Vector3(4.35, 1.15, 0.18), ENAMEL)
	block(Vector3(0, 1.48, -15.09), Vector3(4.03, 0.94, 0.045), PLYWOOD)
	block(Vector3(0, 2.10, -15.2), Vector3(4.45, 0.115, 0.24), SUNLIT)
	for x: float in [-1.93, 0, 1.93]:
		block(Vector3(x, 1.51, -15.055), Vector3(0.085, 1.07, 0.035), Color("#a07652"))
	solid_box("TruckFront", Vector3(0, 1.50, -15.2), Vector3(4.32, 1.20, 0.20))


func _cab() -> void:
	block(Vector3(0, 0.98, -16.45), Vector3(3.74, 0.81, 2.47), ENAMEL)
	block(Vector3(0, 1.40, -16.50), Vector3(3.78, 0.20, 2.15), SUNLIT)
	var profile := [
		Vector2(-17.54, 1.47), Vector2(-17.12, 2.51),
		Vector2(-15.52, 2.51), Vector2(-15.48, 1.47),
	]
	for side: float in [-1.0, 1.0]:
		var shell := PackedVector3Array()
		for corner: Vector2 in profile:
			shell.append(Vector3(side * 1.73, corner.y, corner.x))
		flat(shell, ENAMEL, Vector3.RIGHT * side)
		var window := PackedVector3Array([
			Vector3(side * 1.742, 1.68, -17.39), Vector3(side * 1.742, 2.40, -17.07),
			Vector3(side * 1.742, 2.40, -15.76), Vector3(side * 1.742, 1.68, -15.74),
		])
		flat(window, Color("#455e69"), Vector3.RIGHT * side)
		var pane := PackedVector3Array([
			Vector3(side * 1.751, 1.74, -17.28), Vector3(side * 1.751, 2.33, -17.03),
			Vector3(side * 1.751, 2.33, -15.83), Vector3(side * 1.751, 1.74, -15.83),
		])
		flat(pane, GLASS, Vector3.RIGHT * side)
		block(Vector3(side * 1.76, 2.04, -16.12), Vector3(0.025, 0.64, 0.043), ENAMEL)
		block(Vector3(side * 1.88, 1.23, -15.91), Vector3(0.035, 0.055, 0.23), INK)
		block(Vector3(side * 1.98, 0.70, -15.99), Vector3(0.34, 0.105, 0.89), TYRE)
		rod(Vector3(side * 1.72, 1.76, -16.98), Vector3(side * 2.02, 1.92, -17.01), 0.037, TYRE)
		block(Vector3(side * 2.06, 2.00, -17.01), Vector3(0.16, 0.25, 0.29), TYRE)
		block(Vector3(side * 2.06, 2.00, -16.852), Vector3(0.12, 0.19, 0.035), Color("#b1cbc7"))
	var wind_normal := Vector3(0, 0.38, -0.93).normalized()
	flat(PackedVector3Array([
		Vector3(-1.73, 1.47, -17.54), Vector3(-1.73, 2.51, -17.12),
		Vector3(1.73, 2.51, -17.12), Vector3(1.73, 1.47, -17.54),
	]), ENAMEL, wind_normal)
	flat(PackedVector3Array([
		Vector3(-1.57, 1.62, -17.497), Vector3(-1.57, 2.39, -17.186),
		Vector3(1.57, 2.39, -17.186), Vector3(1.57, 1.62, -17.497),
	]), GLASS, wind_normal)
	block(Vector3(0, 1.95, -15.53), Vector3(3.40, 1.07, 0.11), ENAMEL)
	block(Vector3(0, 2.18, -15.467), Vector3(2.40, 0.43, 0.042), Color("#506e77"))
	block(Vector3(0, 2.56, -16.32), Vector3(3.69, 0.17, 1.92), SUNLIT)
	block(Vector3(0, 2.65, -16.32), Vector3(3.42, 0.055, 1.69), Color("#f4a658"))
	block(Vector3(0, 2.69, -16.13), Vector3(1.32, 0.06, 0.76), PANEL)
	block(Vector3(0, 2.732, -16.13), Vector3(1.19, 0.044, 0.62), Color("#df9650"))
	for x: float in [-1.24, 1.24]:
		column(Vector3(x, 2.69, -17.1), 0.099, 0.085, 0.091, GOLD, 8)
		block(Vector3(x, 1.08, -17.70), Vector3(0.63, 0.23, 0.088), IVORY)
	block(Vector3(0, 0.88, -17.72), Vector3(1.63, 0.33, 0.10), INK)
	for y: float in [0.80, 0.90, 1.00]:
		block(Vector3(0, y, -17.779), Vector3(1.33, 0.029, 0.027), Color("#91a09b"))
	block(Vector3(0, 0.65, -17.72), Vector3(3.73, 0.185, 0.28), TYRE)
	solid_box("TruckCab", Vector3(0, 1.30, -16.45), Vector3(3.82, 2.55, 2.52))


func _ramp() -> void:
	var run := 2.80
	var rise := 0.95
	var pitch := atan(rise / run)
	var deck_length := sqrt(run * run + rise * rise)
	var up := Vector3(0, cos(pitch), sin(pitch))
	var center := Vector3(0, rise * 0.5, -7.75)
	var deck_center := center - up * 0.065
	var deck := block(deck_center, Vector3(4.10, 0.13, deck_length), Color("#829399"))
	deck.rotation.x = pitch
	solid_box("WalkInRamp", deck_center, Vector3(4.10, 0.13, deck_length), pitch)
	for side: float in [-1.0, 1.0]:
		var strip := block(center + Vector3(side * 1.994, 0, 0) + up * 0.014, Vector3(0.115, 0.027, deck_length), GOLD)
		strip.rotation.x = pitch
	for i in range(1, 13):
		var t := i / 13.0
		var pos := Vector3(0, rise * t, -6.35 - run * t)
		var ridge := block(pos + up * 0.006, Vector3(3.82, 0.012, 0.036), Color("#b3c1bd"))
		ridge.rotation.x = pitch
