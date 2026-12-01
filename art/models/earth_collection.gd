@tool
extends RefCounted

const Geo = preload("res://art/geometry.gd")
const Form = preload("res://art/models/model_tools.gd")
const Sculpt = preload("res://art/models/display_sculpt.gd")
const INK := Color("#293d48")
const BRASS := Color("#dcaa55")
const CREAM := Color("#f3dcb7")


static func build(kind: String, p: Node3D) -> void:
	match kind:
		"earth_ammonite": _ammonite(p)
		"earth_amethyst": _amethyst(p)
		"earth_scarab": _scarab(p)
		"earth_tusk": _tusk(p)
		"earth_moth": _moth(p)
		"earth_coral": _coral(p)


static func _ammonite(p: Node3D) -> void:
	Geo.box(p, Vector3(0.0, 0.058, 0.0), Vector3(0.75, 0.116, 0.43), INK)
	Geo.box(p, Vector3(0.0, 0.13, 0.0), Vector3(0.45, 0.06, 0.34), BRASS)
	var center := Vector3(0.0, 0.58, 0.0)
	Geo.ellipsoid(p, center, Vector3(0.47, 0.43, 0.19), Color("#b77648"), 16, 7)
	var last := center + Vector3(0.016, 0.0, 0.201)
	for i in range(1, 45):
		var t := i / 44.0
		var angle := t * TAU * 1.66
		var radius := 0.016 + t * t * 0.42
		var where := center + Vector3(cos(angle) * radius, sin(angle) * radius * 0.93, 0.20 - t * 0.055)
		Geo.beam(p, last, where, 0.009 + t * 0.020, Color("#ffe1a1"), 6)
		if i > 23 and i % 2 == 0:
			var rib := Vector3(cos(angle + 0.12), sin(angle + 0.12) * 0.93, 0.0) * radius * 0.39
			Geo.beam(p, where - rib, where, 0.012, Color("#df9c62"), 6)
		last = where


static func _amethyst(p: Node3D) -> void:
	var stone := Sculpt.new()
	var bed := Sculpt.ring(Vector3.ZERO, Vector2(0.40, 0.28), 9, 0.18)
	var rind := Sculpt.ring(Vector3.UP * 0.095, Vector2(0.49, 0.37), 9, 0.18)
	var vein := Sculpt.ring(Vector3.UP * 0.147, Vector2(0.47, 0.352), 9, 0.18)
	var crown := Sculpt.ring(Vector3.UP * 0.196, Vector2(0.432, 0.31), 9, 0.18)
	for i in rind.size():
		var fracture := 0.025 * sin(2.7 * i)
		rind[i].y += fracture
		vein[i].y += fracture * 0.86
		crown[i].y += fracture * 0.54
	stone.cap(bed, Vector3.ZERO, Color("#354254"), false)
	stone.band(bed, rind, [Color("#364058"), Color("#4b465a"), Color("#414d5d")])
	stone.band(rind, vein, [Color("#99899e"), Color("#80778d"), Color("#ada1a5")])
	stone.band(vein, crown, [Color("#594563"), Color("#74516f")])
	stone.cap(crown, Vector3.UP * 0.205, Color("#785d85"))
	_crystal(stone, Vector3(-0.10, 0.14, -0.08), Vector3(-0.12, 1.13, -0.155), 0.163, 0.35)
	_crystal(stone, Vector3(0.115, 0.16, -0.10), Vector3(0.316, 0.89, -0.20), 0.138, 1.38)
	_crystal(stone, Vector3(-0.214, 0.145, 0.025), Vector3(-0.424, 0.68, 0.015), 0.116, 2.78)
	_crystal(stone, Vector3(0.16, 0.155, 0.045), Vector3(0.404, 0.56, 0.13), 0.104, 3.48)
	_crystal(stone, Vector3(-0.11, 0.14, 0.147), Vector3(-0.20, 0.46, 0.269), 0.09, 0.81)
	_crystal(stone, Vector3(0.035, 0.15, 0.118), Vector3(0.111, 0.72, 0.244), 0.13, 2.21)
	stone.finish(p, "AmethystAndMatrix")


static func _crystal(stone: Sculpt, foot: Vector3, tip: Vector3, width: float, phase: float) -> void:
	var axis := (tip - foot).normalized()
	var across := axis.cross(Vector3.BACK).normalized()
	var forward := across.cross(axis)
	var root := PackedVector3Array()
	var zone := PackedVector3Array()
	var shoulder := PackedVector3Array()
	var lower: Array[Color] = []
	var upper: Array[Color] = []
	var purple := Color("#744aab").lerp(Color("#a676c9"), (sin(phase) + 1.0) * 0.5)
	for i in 6:
		var angle := i * TAU / 6 + phase
		var radial := (cos(angle) * across + sin(angle) * forward) * width
		root.append(foot + radial * 0.80)
		zone.append(foot.lerp(tip, 0.35 + sin(angle) * 0.045) + radial)
		shoulder.append(foot.lerp(tip, 0.71 + 0.105 * cos(angle - phase * 0.35)) + radial)
		var light := (cos(angle - 0.8) + 1.0) * 0.5
		upper.append(purple.lerp(Color("#d7bfed"), 0.59 * light * light))
		lower.append(Color("#57416f").lerp(purple, 0.39 + 0.49 * light))
	stone.band(root, zone, lower)
	stone.band(zone, shoulder, upper)
	var apex := tip + across * (0.13 * width)
	for i in 6:
		stone.triangle(shoulder[i], apex, shoulder[(i + 1) % 6], upper[i].lerp(Color("#efe4f8"), 0.23 + 0.20 * (i % 2)))


static func _scarab(p: Node3D) -> void:
	Geo.cylinder(p, Vector3(0.0, 0.055, 0.0), 0.31, 0.28, 0.11, INK, 10)
	Geo.cylinder(p, Vector3(0.0, 0.23, -0.045), 0.053, 0.045, 0.30, BRASS, 8)
	var beetle := Form.group(p, Vector3(0.0, 0.64, 0.0))
	beetle.rotation_degrees.x = -19.0
	Geo.ellipsoid(beetle, Vector3(0.0, -0.035, 0.0), Vector3(0.30, 0.33, 0.12), BRASS, 12, 6)
	for side: float in [-1.0, 1.0]:
		var shell: MeshInstance3D = Geo.ellipsoid(beetle, Vector3(side * 0.137, -0.07, 0.074), Vector3(0.151, 0.255, 0.106), Color("#279a89"), 10, 5)
		shell.rotation.z = -side * 0.13
		for i in range(3):
			var y := -0.14 + 0.15 * i
			var kink := Vector3(side * (0.34 + 0.035 * (1 - i)), y + (i - 1) * 0.045, -0.005)
			Geo.beam(beetle, Vector3(side * 0.18, y, 0.0), kink, 0.030, BRASS, 6)
			Form.taper(beetle, kink, kink + Vector3(side * 0.057, (i - 1.2) * 0.095, 0.027), 0.027, 0.008, BRASS, 6)
	Geo.ellipsoid(beetle, Vector3(0.0, 0.175, 0.07), Vector3(0.215, 0.105, 0.12), Color("#21635e"), 10, 5)
	Geo.ellipsoid(beetle, Vector3(0.0, 0.283, 0.043), Vector3(0.13, 0.10, 0.11), Color("#197268"), 9, 4)


static func _tusk(p: Node3D) -> void:
	Geo.box(p, Vector3(0.0, 0.06, 0.0), Vector3(0.88, 0.12, 0.41), Color("#405b60"))
	for x: float in [-0.26, 0.22]:
		Geo.cylinder(p, Vector3(x, 0.255, 0.0), 0.038, 0.032, 0.32, BRASS, 8)
	var points: Array[Vector3] = [
		Vector3(-0.38, 0.97, -0.045), Vector3(-0.40, 0.78, -0.03),
		Vector3(-0.34, 0.58, -0.01), Vector3(-0.19, 0.45, 0.0),
		Vector3(0.045, 0.41, 0.0), Vector3(0.25, 0.48, 0.015),
		Vector3(0.40, 0.63, 0.03), Vector3(0.475, 0.83, 0.04)]
	var radii: Array[float] = [0.166, 0.16, 0.139, 0.117, 0.087, 0.06, 0.034, 0.004]
	for i in range(points.size() - 1):
		Form.taper(p, points[i], points[i + 1], radii[i], radii[i + 1], CREAM.lerp(Color("#fff0cf"), i / 8.0), 10)
	Form.taper(p, points[0], points[0].lerp(points[1], 0.20), 0.168, 0.169, Color("#9d6542"), 10)


static func _moth(p: Node3D) -> void:
	Geo.box(p, Vector3(0.0, 0.055, 0.0), Vector3(0.66, 0.11, 0.38), INK)
	Geo.cylinder(p, Vector3(0.0, 0.30, -0.035), 0.025, 0.025, 0.43, BRASS, 7)
	var display := Form.group(p, Vector3(0.0, 0.63, 0.0))
	display.rotation_degrees.x = -17.0
	for side: float in [-1.0, 1.0]:
		Form.plate(display, [Vector2(0.024 * side, 0.025), Vector2(0.21 * side, 0.28),
			Vector2(0.48 * side, 0.39), Vector2(0.54 * side, 0.31),
			Vector2(0.46 * side, 0.07), Vector2(0.27 * side, -0.06),
			Vector2(0.38 * side, -0.15), Vector2(0.27 * side, -0.30),
			Vector2(0.12 * side, -0.26), Vector2(0.025 * side, -0.12)], 0.0, 0.055, INK)
		Form.plate(display, [Vector2(0.05 * side, 0.02), Vector2(0.23 * side, 0.255),
			Vector2(0.456 * side, 0.33), Vector2(0.391 * side, 0.10), Vector2(0.21 * side, 0.005)], 0.036, 0.018, Color("#48bccc"))
		Form.plate(display, [Vector2(0.06 * side, -0.06), Vector2(0.23 * side, -0.084),
			Vector2(0.30 * side, -0.16), Vector2(0.24 * side, -0.246), Vector2(0.12 * side, -0.19)], 0.036, 0.018, Color("#4d82af"))
		Geo.ellipsoid(display, Vector3(side * 0.37, 0.21, 0.051), Vector3(0.044, 0.047, 0.018), CREAM, 8, 4)
		Geo.beam(display, Vector3(side * 0.013, 0.17, 0.01), Vector3(side * 0.09, 0.30, 0.0), 0.014, INK, 6)
	Geo.ellipsoid(display, Vector3.ZERO, Vector3(0.044, 0.204, 0.055), Color("#513f43"), 9, 5)


static func _coral(p: Node3D) -> void:
	Geo.ellipsoid(p, Vector3(0.0, 0.10, 0.0), Vector3(0.41, 0.105, 0.29), Color("#3f6871"), 10, 5)
	var start := Vector3(0.0, 0.12, 0.0)
	var crown := Vector3(-0.01, 0.40, 0.0)
	var red := Color("#da6d59")
	Form.taper(p, start, crown, 0.114, 0.083, red)
	for i in range(5):
		var spread := (i - 2) * 0.194
		var branch := crown + Vector3(spread * 0.68, 0.16 + 0.035 * (i % 2), 0.075 * sin(i * 2.3))
		var bend := Vector3(spread, 0.80 - absf(spread) * 0.26, 0.125 * sin(i * 1.7))
		var tip := bend + Vector3(spread * 0.19, 0.13 + 0.035 * (i % 3), 0.015)
		Form.taper(p, crown, branch, 0.075, 0.055, red)
		Form.taper(p, branch, bend, 0.059, 0.043, Color("#ed8061"))
		Form.taper(p, bend, tip, 0.043, 0.021, Color("#f59877"))
		var twig := branch.lerp(bend, 0.47)
		var twig_tip := twig + Vector3(0.076 if i % 2 == 0 else -0.082, 0.20, 0.095)
		Form.taper(p, twig, twig_tip, 0.035, 0.014, Color("#f69473"), 7)
		Geo.ellipsoid(p, tip, Vector3.ONE * 0.027, CREAM, 7, 4)
