@tool
extends RefCounted

const Geo = preload("res://art/geometry.gd")
const Form = preload("res://art/models/model_tools.gd")
const Sculpt = preload("res://art/models/display_sculpt.gd")
const INK := Color("#263c52")
const GOLD := Color("#d9ab5f")
const CREAM := Color("#f7e5be")
const TEAL := Color("#33989c")


static func build(kind: String, p: Node3D) -> void:
	match kind:
		"space_saturn": _saturn(p)
		"space_rocket": _rocket(p)
		"space_telescope": _telescope(p)
		"space_lander": _lander(p)
		"space_relay": _relay(p)
		"space_orrery": _orrery(p)
		"foyer_globe": _globe(p)


static func _stand(p: Node3D, height: float = 0.45) -> void:
	Geo.cylinder(p, Vector3(0.0, 0.06, 0.0), 0.275, 0.245, 0.12, INK, 12)
	Geo.cylinder(p, Vector3(0.0, height * 0.5 + 0.08, 0.0), 0.052, 0.04, height, GOLD, 9)


static func _saturn(p: Node3D) -> void:
	_stand(p, 0.44)
	var globe := Form.group(p, Vector3(0.0, 0.665, 0.0))
	globe.rotation_degrees.z = -17
	Geo.ellipsoid(globe, Vector3.ZERO, Vector3(0.31, 0.285, 0.31), Color("#e1a968"), 16, 8)
	for h: float in [-0.15, 0.03, 0.14]:
		var radius := 0.31 * sqrt(1.0 - h * h / (0.285 * 0.285))
		Form.ring(globe, Vector3(0.0, h, 0.0), radius, 0.013, CREAM)
	Form.ring(globe, Vector3.ZERO, 0.444, 0.061, Color("#cf9e68")).scale.y = 0.23
	Form.ring(globe, Vector3.ZERO, 0.530, 0.023, Color("#f5db9b")).scale.y = 0.44


static func _rocket(p: Node3D) -> void:
	var red := Color("#cd654f")
	Geo.cylinder(p, Vector3(0.0, 0.24, 0.0), 0.104, 0.15, 0.21, INK)
	Geo.cylinder(p, Vector3(0.0, 0.55, 0.0), 0.16, 0.205, 0.52, CREAM, 12)
	Geo.cylinder(p, Vector3(0.0, 0.82, 0.0), 0.205, 0.173, 0.12, red, 12)
	Geo.cylinder(p, Vector3(0.0, 0.97, 0.0), 0.172, 0.012, 0.19, red, 12)
	for i in range(3):
		var fin := Form.group(p)
		fin.rotation.y = i * TAU / 3.0 + 0.3
		Form.plate(fin, [Vector2(0.115, 0.49), Vector2(0.18, 0.47), Vector2(0.325, 0.22),
			Vector2(0.345, 0.012), Vector2(0.285, 0.01), Vector2(0.19, 0.17), Vector2(0.115, 0.208)], 0.0, 0.048, red)
	var window := Vector3(0.052, 0.65, 0.168)
	Geo.ellipsoid(p, window, Vector3(0.082, 0.082, 0.038), GOLD, 12, 5)
	Geo.ellipsoid(p, window + Vector3(0.0, 0.0, 0.027), Vector3(0.060, 0.060, 0.021), TEAL, 12, 5)
	Geo.ellipsoid(p, window + Vector3(0.012, 0.023, 0.045), Vector3(0.015, 0.012, 0.004), CREAM, 8, 4)


static func _telescope(p: Node3D) -> void:
	var hub := Vector3(0.0, 0.62, 0.0)
	for i in range(3):
		var a := TAU * i / 3.0 + 0.15
		var foot := Vector3(cos(a) * 0.38, 0.025, sin(a) * 0.38)
		Form.taper(p, foot, hub, 0.030, 0.049, Color("#ac7a52"), 7)
		Geo.ellipsoid(p, foot, Vector3(0.052, 0.027, 0.052), INK, 8, 4)
	Geo.ellipsoid(p, hub, Vector3(0.105, 0.085, 0.104), GOLD, 10, 5)
	var a := Vector3(-0.396, 0.595, -0.045)
	var b := Vector3(0.398, 0.995, 0.060)
	var axis := (b - a).normalized()
	Form.taper(p, a, b, 0.082, 0.142, INK, 12)
	for t: float in [0.13, 0.48, 0.91]:
		var at := a.lerp(b, t)
		var radius := lerpf(0.082, 0.142, t) + 0.012
		Form.taper(p, at, at + axis * 0.044, radius, radius, GOLD, 12)
	Form.taper(p, a - axis * 0.095, a, 0.058, 0.06, GOLD, 10)
	Form.taper(p, b, b + axis * 0.018, 0.127, 0.127, TEAL, 12)


static func _lander(p: Node3D) -> void:
	var hull := Sculpt.new()
	var foil := Color("#bd894a")
	var amber := Color("#e0b65a")
	var umber := Color("#89623f")
	var bottom := _lander_ring(0.257, 0.211, 0.096, 0.303)
	var waist := _lander_ring(0.289, 0.241, 0.10, 0.333)
	var deck := _lander_ring(0.277, 0.229, 0.102, 0.493)
	var top := _lander_ring(0.246, 0.205, 0.09, 0.522)
	hull.cap(bottom, Vector3.UP * 0.303, INK, false)
	hull.band(bottom, waist, [umber, foil])
	# Fold the gold blankets with a ridge in each panel; broad facets catch light from the aisle.
	for i in waist.size():
		var j := (i + 1) % waist.size()
		var fold := (waist[i] + waist[j] + deck[i] + deck[j]) * 0.25
		fold += Vector3(fold.x, 0, fold.z).normalized() * 0.018 + Vector3.UP * (0.017 if i % 2 == 0 else - 0.011)
		hull.triangle(waist[i], deck[i], fold, foil)
		hull.triangle(deck[i], deck[j], fold, amber)
		hull.triangle(deck[j], waist[j], fold, Color("#cc9950"))
		hull.triangle(waist[j], waist[i], fold, umber)
	hull.band(deck, top, [Color("#bd9665"), Color("#e0bc76")])
	hull.cap(top, Vector3.UP * 0.522, INK)
	var sill := _lander_ring(0.185, 0.151, 0.052, 0.515)
	var cabin := _lander_ring(0.225, 0.190, 0.061, 0.567)
	var window_base := _lander_ring(0.231, 0.205, 0.056, 0.619)
	var roof := _lander_ring(0.177, 0.120, 0.055, 0.813)
	hull.band(sill, cabin, [Color("#879b99"), Color("#b1c2b6")])
	hull.band(cabin, window_base, [CREAM])
	hull.band(window_base, roof, [Color("#c9cbb4"), CREAM])
	hull.cap(roof, Vector3.UP * 0.813, Color("#dacfb3"))
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * 0.020, 0.648, 0.194)
		var b := Vector3(side * 0.145, 0.642, 0.198)
		var c := Vector3(side * 0.127, 0.757, 0.147)
		var d := Vector3(side * 0.041, 0.779, 0.138)
		if side < 0:
			hull.quad(b, a, d, c, INK)
		else:
			hull.quad(a, b, c, d, INK)
		var center := (a + b + c + d) * 0.25
		var pane := PackedVector3Array()
		for corner: Vector3 in [a, b, c, d]:
			pane.append(center.lerp(corner, 0.76) + Vector3.BACK * 0.003)
		if side < 0:
			hull.quad(pane[1], pane[0], pane[3], pane[2], Color("#3f8186"))
		else:
			hull.quad(pane[0], pane[1], pane[2], pane[3], Color("#4c9092"))
	hull.finish(p, "LunarCabinAndFoil")
	Form.taper(p, Vector3.UP * 0.193, Vector3.UP * 0.31, 0.122, 0.069, INK, 10)
	var hatch := Geo.box(p, Vector3(0, 0.579, 0.202), Vector3(0.113, 0.071, 0.009), INK)
	hatch.rotation.x = -0.18
	Geo.box(p, Vector3(0, 0.580, 0.209), Vector3(0.083, 0.047, 0.007), Color("#a5b7ae"))
	for side: float in [-1.0, 1.0]:
		Geo.beam(p, Vector3(side * 0.052, 0.545, 0.233), Vector3(side * 0.058, 0.132, 0.361), 0.011, INK, 6)
	for i in 4:
		var rung := Vector3(0, 0.545, 0.233).lerp(Vector3(0, 0.132, 0.361), 0.16 + i * 0.225)
		Geo.beam(p, rung + Vector3.LEFT * 0.057, rung + Vector3.RIGHT * 0.057, 0.010, amber, 6)
	for i in range(4):
		var angle := PI * 0.25 + i * PI * 0.5
		var radial := Vector3(cos(angle), 0, sin(angle))
		var tangent := radial.cross(Vector3.UP)
		var ankle := radial * 0.464 + Vector3.UP * 0.059
		var hip := radial * 0.265 + Vector3.UP * 0.46
		var knee := hip.lerp(ankle, 0.58)
		Geo.cylinder(p, radial * 0.464 + Vector3.UP * 0.027, 0.093, 0.076, 0.054, amber, 12)
		Form.taper(p, hip, knee, 0.033, 0.046, foil, 8)
		Form.taper(p, knee, ankle, 0.026, 0.021, INK, 8)
		for side: float in [-1.0, 1.0]:
			Geo.beam(p, radial * 0.164 + tangent * side * 0.071 + Vector3.UP * 0.309, knee, 0.014, INK, 6)
	# A recessed communication dish and antenna distinguish the instrument side of the cabin.
	var dish_base := Vector3(-0.165, 0.924, -0.01)
	var axis := Vector3(-0.5, 0.75, 0.51).normalized()
	Geo.beam(p, Vector3(-0.094, 0.805, -0.045), dish_base, 0.020, INK, 8)
	var dish := Sculpt.new()
	var back := PackedVector3Array()
	var rim := PackedVector3Array()
	var inside := PackedVector3Array()
	var well := PackedVector3Array()
	var right := axis.cross(Vector3.BACK).normalized()
	var forward := right.cross(axis)
	for i in 14:
		var a := i * TAU / 14
		var radial := right * cos(a) + forward * sin(a)
		back.append(dish_base + radial * 0.029)
		rim.append(dish_base + axis * 0.043 + radial * 0.127)
		inside.append(dish_base + axis * 0.045 + radial * 0.112)
		well.append(dish_base + axis * 0.021 + radial * 0.061)
	dish.band(back, rim, [Color("#acb5a9"), CREAM])
	dish.band(rim, inside, [CREAM])
	dish.band(inside, well, [Color("#637f81"), Color("#71908c")])
	dish.cap(well, dish_base + axis * 0.012, Color("#597c7a"))
	dish.finish(p, "DishReflector")
	Geo.beam(p, dish_base + axis * 0.015, dish_base + axis * 0.112, 0.012, INK, 7)
	Geo.ellipsoid(p, dish_base + axis * 0.114, Vector3.ONE * 0.024, amber, 7, 4)
	Geo.cylinder(p, Vector3(0.077, 0.827, -0.015), 0.064, 0.056, 0.029, INK, 10)
	Geo.beam(p, Vector3(0.077, 0.836, -0.015), Vector3(0.10, 1.036, -0.036), 0.009, Color("#ac8a5c"), 6)


static func _lander_ring(x: float, z: float, bevel: float, y: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(x, y, -z + bevel), Vector3(x, y, z - bevel), Vector3(x - bevel, y, z),
		Vector3(-x + bevel, y, z), Vector3(-x, y, z - bevel), Vector3(-x, y, -z + bevel),
		Vector3(-x + bevel, y, -z), Vector3(x - bevel, y, -z)])


static func _relay(p: Node3D) -> void:
	_stand(p, 0.44)
	var craft := Form.group(p, Vector3(0.0, 0.62, 0.0))
	craft.rotation_degrees.z = 14
	Geo.box(craft, Vector3.ZERO, Vector3(0.286, 0.26, 0.27), GOLD)
	Geo.box(craft, Vector3(0.0, 0.025, 0.143), Vector3(0.172, 0.141, 0.025), Color("#77594d"))
	Geo.beam(craft, Vector3(-0.49, 0.0, 0.0), Vector3(0.49, 0.0, 0.0), 0.031, CREAM)
	for side: float in [-1.0, 1.0]:
		var panel := Form.group(craft, Vector3(side * 0.377, 0.0, 0.0))
		panel.rotation_degrees.x = -26
		Geo.box(panel, Vector3.ZERO, Vector3(0.355, 0.258, 0.047), CREAM)
		Geo.box(panel, Vector3(0.0, 0.0, 0.027), Vector3(0.332, 0.237, 0.014), Color("#466c96"))
		for x: float in [-0.08, 0.0, 0.08]:
			Geo.box(panel, Vector3(x, 0.0, 0.039), Vector3(0.009, 0.23, 0.006), Color("#83b1ca"))
		Geo.box(panel, Vector3(0.0, 0.0, 0.040), Vector3(0.328, 0.01, 0.008), Color("#8cbcd0"))
	var dish_a := Vector3(0.0, 0.164, 0.007)
	var dish_b := Vector3(0.046, 0.253, 0.063)
	Form.taper(craft, dish_a, dish_b, 0.026, 0.116, CREAM, 12)
	Form.taper(craft, dish_b, dish_b + Vector3(0.02, 0.076, 0.037), 0.014, 0.009, INK, 7)


static func _orrery(p: Node3D) -> void:
	Geo.cylinder(p, Vector3(0.0, 0.072, 0.0), 0.34, 0.30, 0.144, INK, 12)
	Geo.cylinder(p, Vector3(0.0, 0.202, 0.0), 0.22, 0.142, 0.137, GOLD, 12)
	Geo.cylinder(p, Vector3(0.0, 0.45, 0.0), 0.073, 0.052, 0.39, GOLD, 10)
	var hub := Vector3(0.0, 0.72, 0.0)
	Geo.ellipsoid(p, hub, Vector3.ONE * 0.153, Color("#edac51"), 12, 6)
	var colors: Array[Color] = [TEAL, Color("#d77653"), Color("#78a5c7")]
	var targets: Array[Vector3] = [Vector3(-0.316, 0.64, 0.15), Vector3(0.36, 0.78, -0.095), Vector3(-0.16, 0.91, -0.23)]
	for i in range(3):
		var center := targets[i]
		var low := Vector3(center.x, 0.45 + 0.06 * i, center.z)
		Geo.beam(p, Vector3(0.0, low.y, 0.0), low, 0.024, GOLD, 7)
		Geo.beam(p, low, center, 0.020, GOLD, 7)
		Geo.ellipsoid(p, center, Vector3.ONE * (0.104 - 0.014 * i), colors[i], 10, 5)


static func _globe(p: Node3D) -> void:
	_stand(p, 0.24)
	var world := Form.group(p, Vector3(0.0, 0.649, 0.0))
	world.rotation_degrees.z = -17
	Geo.ellipsoid(world, Vector3.ZERO, Vector3.ONE * 0.309, Color("#518eaa"), 16, 9)
	Form.ring(world, Vector3.ZERO, 0.363, 0.025, GOLD, Vector3(90, 0, 0))
	Geo.beam(world, Vector3(0.0, -0.365, 0.0), Vector3(0.0, 0.38, 0.0), 0.028, GOLD, 8)
	var patches: Array[Vector3] = [Vector3(-0.135, 0.12, 0.235), Vector3(0.105, 0.11, 0.253), Vector3(0.147, -0.033, 0.254), Vector3(-0.14, -0.085, 0.247), Vector3(0.236, 0.024, -0.16)]
	var dims: Array[Vector3] = [Vector3(0.105, 0.072, 0.033), Vector3(0.128, 0.088, 0.027), Vector3(0.072, 0.095, 0.043), Vector3(0.059, 0.083, 0.027), Vector3(0.058, 0.091, 0.085)]
	for i in range(patches.size()):
		var land: MeshInstance3D = Geo.ellipsoid(world, patches[i], dims[i], Color("#82ba89"), 8, 4)
		land.rotation.y = atan2(patches[i].x, patches[i].z)
	Form.ring(world, Vector3.ZERO, 0.307, 0.008, Color("#86c3c5"))
