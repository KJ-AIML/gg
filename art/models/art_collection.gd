@tool
extends RefCounted

const Geo = preload("res://art/geometry.gd")
const Form = preload("res://art/models/model_tools.gd")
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
	var clay := Color("#bd5746")
	Geo.cylinder(p, Vector3(0.0, 0.066, 0.0), 0.225, 0.18, 0.132, GOLD)
	Geo.cylinder(p, Vector3(0.0, 0.268, 0.0), 0.145, 0.305, 0.275, clay)
	Geo.ellipsoid(p, Vector3(0.0, 0.49, 0.0), Vector3(0.329, 0.271, 0.329), clay, 14, 7)
	Geo.cylinder(p, Vector3(0.0, 0.735, 0.0), 0.248, 0.123, 0.224, clay)
	Geo.cylinder(p, Vector3(0.0, 0.915, 0.0), 0.126, 0.155, 0.16, clay)
	Form.ring(p, Vector3(0.0, 0.995, 0.0), 0.154, 0.031, GOLD)
	Geo.cylinder(p, Vector3(0.0, 0.991, 0.0), 0.127, 0.127, 0.016, INK)
	for side: float in [-1.0, 1.0]:
		var handle := Form.ring(p, Vector3(side * 0.256, 0.735, 0.0), 0.142, 0.036, clay, Vector3(90.0, 0.0, 0.0))
		handle.scale = Vector3(0.85, 1.0, 1.24)
	Form.ring(p, Vector3(0.0, 0.50, 0.0), 0.323, 0.014, CREAM)
	Form.ring(p, Vector3(0.0, 0.405, 0.0), 0.306, 0.015, CREAM)
	for i in range(12):
		var angle := TAU * i / 12.0
		var mark: MeshInstance3D = Geo.box(p, Vector3(sin(angle) * 0.319, 0.452, cos(angle) * 0.319), Vector3(0.048, 0.053, 0.014), GOLD)
		mark.rotation.y = angle
		mark.rotate_object_local(Vector3.FORWARD, 0.62)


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
