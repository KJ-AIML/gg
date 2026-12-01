@tool
extends RefCounted

const Geo = preload("res://art/geometry.gd")
const Form = preload("res://art/models/model_tools.gd")
const Sculpt = preload("res://art/models/display_sculpt.gd")
const INK := Color("#293842")
const GOLD := Color("#dbaf60")
const CREAM := Color("#f7e3b9")


static func build(kind: String, p: Node3D) -> void:
	match kind:
		"art_amphora": _amphora(p)
		"art_bust": _bust(p)
		"art_crane": _crane(p)
		"art_print": _print(p)
		"art_mobile": _mobile(p)
		"art_mask": _mask(p)
		"foyer_lion": _lion(p)


static func _amphora(p: Node3D) -> void:
	var pot := Sculpt.new()
	var clay := Color("#bd6049")
	var umber := Color("#6e433c")
	var black_slip := Color("#413b41")
	var ochre := Color("#d69664")
	# The contour turns back down inside the mouth, leaving a real rolled lip.
	var profile: Array[Vector2] = [
		Vector2(0.202, 0), Vector2(0.222, 0.023), Vector2(0.219, 0.055), Vector2(0.174, 0.076),
		Vector2(0.13, 0.105), Vector2(0.123, 0.142), Vector2(0.154, 0.192), Vector2(0.255, 0.293),
		Vector2(0.312, 0.374), Vector2(0.325, 0.40), Vector2(0.33, 0.421), Vector2(0.33, 0.55),
		Vector2(0.328, 0.569), Vector2(0.318, 0.59), Vector2(0.305, 0.621), Vector2(0.275, 0.681),
		Vector2(0.222, 0.735), Vector2(0.157, 0.777), Vector2(0.125, 0.805), Vector2(0.115, 0.848),
		Vector2(0.119, 0.907), Vector2(0.139, 0.941), Vector2(0.169, 0.953), Vector2(0.183, 0.971),
		Vector2(0.181, 0.994), Vector2(0.165, 1.013), Vector2(0.133, 1.013), Vector2(0.117, 0.996),
		Vector2(0.103, 0.959), Vector2(0.085, 0.892)]
	var bands: Array[Color] = [umber, black_slip, ochre, umber, clay, ochre, clay, clay, black_slip,
		CREAM, black_slip, CREAM, black_slip, clay, clay, clay, clay, ochre, clay, clay,
		clay, umber, ochre, clay, ochre, CREAM, ochre, umber, black_slip]
	var previous := Sculpt.ring(Vector3.ZERO, Vector2.ONE * profile[0].x, 24)
	pot.cap(previous, Vector3.ZERO, umber, false)
	for i in range(1, profile.size()):
		var ring := Sculpt.ring(Vector3.UP * profile[i].y, Vector2.ONE * profile[i].x, 24)
		pot.band(previous, ring, [bands[i - 1]])
		previous = ring
	pot.cap(previous, Vector3.UP * 0.892, black_slip)
	# Each lozenge straddles two facets of the belly's painted band.
	for i in 8:
		var angle := TAU * i / 8.0
		var step := TAU / 24.0
		var center := Vector3(cos(angle) * 0.3315, 0.4855, sin(angle) * 0.3315)
		var left := Vector3(cos(angle - step) * 0.3315, 0.4855, sin(angle - step) * 0.3315)
		var right := Vector3(cos(angle + step) * 0.3315, 0.4855, sin(angle + step) * 0.3315)
		var high := center + Vector3.UP * 0.054
		var low := center - Vector3.UP * 0.054
		pot.triangle(left, high, low, ochre)
		pot.triangle(low, high, right, CREAM)
	for side: float in [-1.0, 1.0]:
		_amphora_handle(pot, side, clay)
	pot.finish(p, "PaintedAmphora")


static func _amphora_handle(pot: Sculpt, side: float, clay: Color) -> void:
	var profile: Array[Vector2] = [Vector2(0.12, 0.918), Vector2(0.205, 0.945), Vector2(0.282, 0.937),
		Vector2(0.345, 0.902), Vector2(0.385, 0.854), Vector2(0.396, 0.803), Vector2(0.377, 0.751),
		Vector2(0.324, 0.704), Vector2(0.249, 0.66)]
	var previous := PackedVector3Array()
	for i in profile.size():
		var center := Vector3(side * profile[i].x, profile[i].y, 0)
		var tangent := profile[mini(i + 1, profile.size() - 1)] - profile[maxi(0, i - 1)]
		var normal := Vector3(tangent.y, -side * tangent.x, 0).normalized()
		var ring := PackedVector3Array()
		for j in 8:
			var angle := j * TAU / 8
			ring.append(center + normal * (cos(angle) * 0.027) + Vector3.BACK * (sin(angle) * 0.047))
		if i > 0:
			pot.band(previous, ring, [clay, clay, Color("#c8805b"), clay, clay, clay, Color("#95513f"), clay])
		previous = ring


static func _bust(p: Node3D) -> void:
	var patina := Color("#499186")
	var shadow := Color("#387b76")
	Geo.box(p, Vector3(0.0, 0.075, 0.0), Vector3(0.55, 0.15, 0.40), INK)
	Geo.box(p, Vector3(0.0, 0.17, 0.0), Vector3(0.38, 0.055, 0.30), GOLD)
	Geo.ellipsoid(p, Vector3(0.0, 0.345, -0.015), Vector3(0.36, 0.195, 0.203), shadow, 9, 5)
	Geo.cylinder(p, Vector3(0.025, 0.53, 0.0), 0.147, 0.13, 0.25, patina, 8)
	var head := Form.group(p, Vector3(0.03, 0.78, 0.015))
	head.rotation_degrees.y = -20
	Geo.ellipsoid(head, Vector3.ZERO, Vector3(0.215, 0.275, 0.192), patina, 9, 6)
	Geo.ellipsoid(head, Vector3(-0.012, 0.12, -0.025), Vector3(0.219, 0.18, 0.188), shadow, 9, 5)
	Form.taper(head, Vector3(0.0, 0.08, 0.155), Vector3(-0.015, -0.01, 0.264), 0.072, 0.026, patina, 4)
	for side: float in [-1.0, 1.0]:
		Geo.beam(head, Vector3(side * 0.039, 0.065, 0.171), Vector3(side * 0.143, 0.08, 0.128), 0.028, shadow, 6)
	Geo.beam(head, Vector3(-0.068, -0.115, 0.162), Vector3(0.057, -0.11, 0.171), 0.013, GOLD, 6)


static func _crane(p: Node3D) -> void:
	Geo.cylinder(p, Vector3(0.0, 0.064, 0.0), 0.34, 0.32, 0.128, INK, 10)
	var gold := Color("#d9a648")
	for side: float in [-1.0, 1.0]:
		Geo.beam(p, Vector3(-0.04 + side * 0.06, 0.13, side * 0.07), Vector3(0.025, 0.49, side * 0.08), 0.027, gold, 6)
	var body: MeshInstance3D = Geo.ellipsoid(p, Vector3(-0.09, 0.57, 0.0), Vector3(0.32, 0.125, 0.115), Color("#eecb6f"), 7, 4)
	body.rotation.z = 0.13
	Form.taper(p, Vector3(0.09, 0.58, 0.0), Vector3(0.235, 0.74, 0.0), 0.084, 0.058, gold, 6)
	Form.taper(p, Vector3(0.235, 0.74, 0.0), Vector3(0.178, 0.94, -0.005), 0.056, 0.037, gold, 6)
	Geo.ellipsoid(p, Vector3(0.225, 0.958, 0.0), Vector3(0.099, 0.065, 0.057), Color("#edc870"), 8, 4)
	Form.taper(p, Vector3(0.275, 0.955, 0.008), Vector3(0.48, 0.915, 0.012), 0.041, 0.003, Color("#a16839"), 5)
	for side: float in [-1.0, 1.0]:
		var wing := Form.group(p, Vector3(0.0, 0.0, side * 0.078))
		wing.rotation.x = side * 0.25
		Form.plate(wing, [Vector2(0.07, 0.60), Vector2(-0.13, 0.83), Vector2(-0.48, 1.04), Vector2(-0.40, 0.82), Vector2(-0.48, 0.87), Vector2(-0.34, 0.69), Vector2(-0.44, 0.72), Vector2(-0.28, 0.56)], 0.0, 0.042, Color("#f3d388") if side > 0 else gold)


static func _print(p: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		Geo.beam(p, Vector3(side * 0.36, 0.028, 0.13), Vector3(side * 0.17, 0.88, -0.08), 0.038, Color("#916b4c"), 6)
	Geo.beam(p, Vector3(0.0, 0.027, -0.27), Vector3(0.0, 0.87, -0.05), 0.034, Color("#805b49"), 6)
	var canvas := Form.group(p, Vector3(0.0, 0.615, 0.0))
	canvas.rotation_degrees.x = -9.0
	Geo.box(canvas, Vector3.ZERO, Vector3(1.02, 0.67, 0.085), GOLD)
	Geo.box(canvas, Vector3(0.0, 0.0, 0.049), Vector3(0.93, 0.58, 0.025), Color("#f4ccb0"))
	Geo.ellipsoid(canvas, Vector3(0.214, 0.105, 0.068), Vector3(0.09, 0.09, 0.009), Color("#dc7754"), 16, 6)
	Form.plate(canvas, [Vector2(-0.457, -0.065), Vector2(-0.31, 0.10), Vector2(-0.15, 0.025),
		Vector2(0.005, 0.14), Vector2(0.19, -0.04), Vector2(0.35, 0.006), Vector2(0.456, -0.04), Vector2(0.456, -0.27), Vector2(-0.457, -0.27)], 0.072, 0.008, Color("#688c91"))
	Form.plate(canvas, [Vector2(-0.457, -0.11), Vector2(-0.235, -0.055), Vector2(-0.055, -0.13),
		Vector2(0.16, -0.15), Vector2(0.38, -0.069), Vector2(0.456, -0.105), Vector2(0.456, -0.27), Vector2(-0.457, -0.27)], 0.082, 0.007, Color("#387883"))
	Geo.box(canvas, Vector3(-0.235, -0.174, 0.092), Vector3(0.23, 0.018, 0.008), CREAM)
	Geo.box(canvas, Vector3(0.19, -0.21, 0.092), Vector3(0.14, 0.012, 0.008), CREAM)


static func _mobile(p: Node3D) -> void:
	Geo.box(p, Vector3(0.0, 0.063, 0.0), Vector3(0.57, 0.126, 0.40), Color("#e1d0af"))
	var post := Vector3(0.01, 0.66, 0.0)
	Geo.beam(p, Vector3(0.0, 0.12, 0.0), post, 0.033, INK, 8)
	var red := Form.ring(p, Vector3(-0.105, 0.57, 0.0), 0.245, 0.071, Color("#d45d4c"), Vector3(73, -13, -22))
	red.scale = Vector3(0.91, 1.0, 1.24)
	Form.ring(p, Vector3(0.117, 0.78, 0.01), 0.205, 0.057, Color("#31928d"), Vector3(52, 47, 16))
	Geo.ellipsoid(p, Vector3(0.16, 0.967, 0.014), Vector3(0.087, 0.075, 0.066), GOLD, 9, 5)


static func _mask(p: Node3D) -> void:
	Geo.cylinder(p, Vector3(0.0, 0.055, 0.0), 0.31, 0.28, 0.11, INK, 10)
	Geo.cylinder(p, Vector3(0.0, 0.31, -0.05), 0.044, 0.037, 0.44, GOLD)
	var face := Form.group(p, Vector3(0.0, 0.665, 0.0))
	face.rotation_degrees.x = -12.0
	Form.plate(face, [Vector2(-0.27, 0.23), Vector2(-0.15, 0.32), Vector2(0.0, 0.27),
		Vector2(0.15, 0.32), Vector2(0.27, 0.23), Vector2(0.32, 0.05), Vector2(0.22, -0.16), Vector2(0.0, -0.33), Vector2(-0.22, -0.16), Vector2(-0.32, 0.05)], 0.005, 0.12, Color("#c76c4f"))
	for side: float in [-1.0, 1.0]:
		Form.plate(face, [Vector2(side * 0.03, 0.06), Vector2(side * 0.23, 0.16),
			Vector2(side * 0.25, 0.055), Vector2(side * 0.12, 0.003)], 0.075, 0.02, INK)
		Geo.beam(face, Vector3(side * 0.08, 0.105, 0.10), Vector3(side * 0.242, 0.177, 0.083), 0.028, CREAM, 6)
		for i in range(3):
			Geo.beam(face, Vector3(side * (0.12 + 0.038 * i), -0.15 + i * 0.029, 0.082), Vector3(side * (0.17 + 0.038 * i), -0.113 + i * 0.029, 0.082), 0.012, CREAM, 5)
	Form.taper(face, Vector3(0.0, 0.115, 0.080), Vector3(0.0, -0.092, 0.16), 0.070, 0.04, GOLD, 4)
	Geo.box(face, Vector3(0.0, -0.185, 0.082), Vector3(0.084, 0.034, 0.018), INK)
	for i in range(5):
		var x := (i - 2) * 0.094
		Form.taper(face, Vector3(x, 0.226, -0.018), Vector3(x * 1.32, 0.438 - absf(x) * 0.41, -0.02), 0.052, 0.003, GOLD if i % 2 == 0 else Color("#4f9890"), 5)


static func _lion(p: Node3D) -> void:
	var ochre := Color("#d6a152")
	var mane := Color("#a96540")
	Geo.box(p, Vector3(0.0, 0.067, 0.0), Vector3(0.66, 0.134, 0.62), INK)
	Geo.ellipsoid(p, Vector3(0.0, 0.39, -0.03), Vector3(0.25, 0.29, 0.265), ochre, 9, 5)
	for side: float in [-1.0, 1.0]:
		Geo.ellipsoid(p, Vector3(side * 0.133, 0.32, 0.14), Vector3(0.085, 0.194, 0.08), ochre, 8, 4)
		Geo.ellipsoid(p, Vector3(side * 0.135, 0.19, 0.19), Vector3(0.105, 0.066, 0.137), Color("#edc77e"), 8, 4)
	for i in range(9):
		var a := TAU * i / 9.0
		Geo.ellipsoid(p, Vector3(cos(a) * 0.228, 0.766 + sin(a) * 0.225, 0.105), Vector3(0.105, 0.13, 0.12), mane, 7, 4)
	Geo.ellipsoid(p, Vector3(0.0, 0.77, 0.16), Vector3(0.238, 0.242, 0.194), ochre, 9, 5)
	for side: float in [-1.0, 1.0]:
		Geo.ellipsoid(p, Vector3(side * 0.095, 0.788, 0.335), Vector3(0.029, 0.029, 0.022), INK, 7, 4)
		Geo.ellipsoid(p, Vector3(side * 0.059, 0.701, 0.338), Vector3(0.075, 0.062, 0.07), CREAM, 8, 4)
	Geo.ellipsoid(p, Vector3(0.0, 0.736, 0.383), Vector3(0.043, 0.031, 0.04), INK, 7, 4)
