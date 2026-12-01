@tool
extends RefCounted

const Geo = preload("res://art/geometry.gd")
const Form = preload("res://art/models/model_tools.gd")

const PETROL := Color("#28515c")
const DEEP := Color("#203c47")
const SEA := Color("#47858a")
const COAT := Color("#ed994d")
const RUST := Color("#bc5139")
const CAP := Color("#eb784a")
const CREAM := Color("#ffdfab")
const SOLE := Color("#403940")
const HIDE := Color("#9b6246")
const GOLD := Color("#f1bb69")
const SKIN := Color("#d9956d")
const BLUSH := Color("#bd7157")
const HAIR := Color("#563a39")
const EYE := Color("#283940")

static var _paint: StandardMaterial3D


# Each section gives height, half-width, half-depth and fore/aft shift. The
# cross sections and beveled edges change shape along the garment or face.
static func loft(parent: Node3D, sections: Array[Vector4], color: Color,
		exponent: float = 2.5, sides: int = 12, crown_offset: float = 0.0) -> MeshInstance3D:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var last := sections.size() - 1
	for row in range(sections.size()):
		var shape := sections[row]
		var blend := inverse_lerp(sections[0].x, sections[last].x, shape.x)
		for j in range(sides):
			var angle := TAU * j / sides
			var x := signf(sin(angle)) * pow(absf(sin(angle)), 2.0 / exponent)
			var z := signf(cos(angle)) * pow(absf(cos(angle)), 2.0 / exponent)
			points.append(Vector3(shape.y * x + crown_offset * blend, shape.x, shape.z * z + shape.w))
			var shade := 0.90 + 0.105 * blend + 0.024 * cos(angle * 2.0 - 0.5)
			colors.append(Color(minf(color.r * shade, 1.0), minf(color.g * shade, 1.0), minf(color.b * shade, 1.0)))
	for row in range(sections.size()):
		for j in range(sides):
			var left := row * sides + posmod(j - 1, sides)
			var right := row * sides + (j + 1) % sides
			var above := mini(row + 1, last) * sides + j
			var below := maxi(row - 1, 0) * sides + j
			normals.append((points[right] - points[left]).cross(points[above] - points[below]).normalized())
			if row < last:
				var here := row * sides + j
				indices.append_array(PackedInt32Array([here, here + sides, right, right, here + sides, right + sides]))
	for end in [0, last]:
		var start := points.size()
		var normal := Vector3.DOWN if end == 0 else Vector3.UP
		for j in range(sides):
			points.append(points[end * sides + j])
			normals.append(normal)
			colors.append(colors[end * sides + j])
		for j in range(1, sides - 1):
			if end == 0:
				indices.append_array(PackedInt32Array([start, start + j, start + j + 1]))
			else:
				indices.append_array(PackedInt32Array([start, start + j + 1, start + j]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.93
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _paint
	parent.add_child(part)
	return part


static func pelvis(p: Node3D) -> void:
	loft(p, [Vector4(-0.112, 0.20, 0.17, -0.014), Vector4(-0.078, 0.276, 0.209, -0.016),
		Vector4(0.033, 0.266, 0.201, 0.0), Vector4(0.088, 0.228, 0.16, 0.0)], PETROL, 3.0)
	loft(p, [Vector4(0.012, 0.271, 0.204, -0.004), Vector4(0.025, 0.279, 0.211, -0.004),
		Vector4(0.064, 0.268, 0.198, -0.002)], HIDE, 3.1)
	Geo.box(p, Vector3(0.0, 0.038, 0.209), Vector3(0.116, 0.062, 0.021), GOLD)
	var pouch := Form.group(p, Vector3(0.254, -0.014, -0.060))
	pouch.rotation.z = -0.095
	loft(pouch, [Vector4(-0.115, 0.064, 0.084, 0.0), Vector4(-0.086, 0.086, 0.12, 0.0),
		Vector4(0.047, 0.081, 0.117, 0.0), Vector4(0.073, 0.066, 0.10, 0.0)], HIDE, 3.8, 12)
	loft(pouch, [Vector4(0.002, 0.085, 0.123, 0.0), Vector4(0.024, 0.091, 0.126, 0.0),
		Vector4(0.064, 0.074, 0.11, 0.0)], Color("#c58657"), 3.7)


static func jacket(p: Node3D, scarf: Node3D) -> void:
	loft(p, [Vector4(-0.102, 0.228, 0.158, 0.0), Vector4(-0.058, 0.25, 0.183, -0.008),
		Vector4(0.08, 0.267, 0.199, -0.018), Vector4(0.265, 0.31, 0.215, -0.006),
		Vector4(0.358, 0.304, 0.193, -0.017), Vector4(0.414, 0.217, 0.151, -0.017),
		Vector4(0.425, 0.131, 0.106, -0.012)], COAT, 2.8, 14)
	loft(p, [Vector4(-0.086, 0.239, 0.175, 0.0), Vector4(-0.064, 0.256, 0.193, 0.0),
		Vector4(0.094, 0.271, 0.206, -0.009), Vector4(0.142, 0.279, 0.207, -0.008)], PETROL, 3.0, 14)
	Form.plate(p, [Vector2(-0.218, 0.11), Vector2(-0.185, 0.315), Vector2(-0.127, 0.347),
		Vector2(0.141, 0.338), Vector2(0.202, 0.3), Vector2(0.221, 0.11), Vector2(0.171, -0.031),
		Vector2(-0.168, -0.031)], 0.193, 0.039, PETROL)
	Form.plate(p, [Vector2(-0.127, 0.191), Vector2(0.081, 0.184), Vector2(0.073, 0.076),
		Vector2(-0.004, 0.040), Vector2(-0.111, 0.074)], 0.218, 0.018, SEA)
	Geo.beam(p, Vector3(-0.103, 0.166, 0.232), Vector3(0.063, 0.16, 0.23), 0.008, CREAM, 5)
	for side: float in [-1.0, 1.0]:
		Geo.beam(p, Vector3(side * 0.149, 0.30, 0.204), Vector3(side * 0.201, 0.397, 0.098), 0.046, DEEP, 6)
		Geo.beam(p, Vector3(side * 0.201, 0.397, 0.098), Vector3(side * 0.186, 0.398, -0.109), 0.047, PETROL, 6)
		Geo.beam(p, Vector3(side * 0.186, 0.398, -0.109), Vector3(side * 0.13, 0.205, -0.209), 0.046, PETROL, 6)
		Geo.ellipsoid(p, Vector3(side * 0.152, 0.308, 0.231), Vector3(0.030, 0.033, 0.014), GOLD, 8, 4)
	# The zigzag on the back reads when the player heads for the truck.
	Form.plate(p, [Vector2(-0.193, 0.251), Vector2(-0.003, 0.188), Vector2(0.192, 0.251),
		Vector2(0.184, 0.184), Vector2(0.0, 0.114), Vector2(-0.184, 0.183)], -0.223, 0.019, CREAM)
	loft(p, [Vector4(0.391, 0.115, 0.11, -0.003), Vector4(0.465, 0.139, 0.109, 0.008),
		Vector4(0.518, 0.104, 0.095, 0.007)], SKIN)
	loft(p, [Vector4(0.398, 0.169, 0.141, -0.006), Vector4(0.418, 0.177, 0.143, -0.009),
		Vector4(0.452, 0.135, 0.129, -0.005)], SEA, 2.4)
	Form.plate(scarf, [Vector2(-0.035, 0.025), Vector2(0.074, 0.029), Vector2(0.123, -0.13),
		Vector2(0.066, -0.101), Vector2(0.021, -0.17)], -0.014, 0.029, SEA)


static func face(p: Node3D, eyes: Node3D) -> void:
	loft(p, [Vector4(0.004, 0.111, 0.117, 0.025), Vector4(0.031, 0.178, 0.162, 0.029),
		Vector4(0.094, 0.23, 0.202, 0.023), Vector4(0.170, 0.269, 0.218, 0.011),
		Vector4(0.263, 0.268, 0.215, -0.005), Vector4(0.346, 0.235, 0.195, -0.018),
		Vector4(0.395, 0.153, 0.150, -0.020)], SKIN, 2.85, 16)
	loft(p, [Vector4(0.151, 0.226, 0.145, -0.059), Vector4(0.188, 0.271, 0.162, -0.061),
		Vector4(0.328, 0.266, 0.193, -0.043), Vector4(0.394, 0.196, 0.166, -0.043)], HAIR, 2.5, 14)
	for side: float in [-1.0, 1.0]:
		var ear := Form.group(p, Vector3(side * 0.26, 0.164, -0.014))
		ear.rotation.z = side * -0.17
		Geo.ellipsoid(ear, Vector3.ZERO, Vector3(0.052, 0.074, 0.064), SKIN, 10, 5)
		Geo.ellipsoid(ear, Vector3(side * 0.038, -0.002, 0.001), Vector3(0.015, 0.04, 0.039), BLUSH, 9, 5)
		var hair := Form.group(p, Vector3(side * 0.239, 0.162, 0.071))
		hair.rotation.z = side * 0.13
		loft(hair, [Vector4(-0.008, 0.017, 0.027, -0.006), Vector4(0.04, 0.034, 0.061, 0.0),
			Vector4(0.115, 0.047, 0.073, 0.0), Vector4(0.147, 0.027, 0.05, 0.0)], HAIR, 2.7, 10)
		var eye := Form.group(eyes, Vector3(side * 0.099, 0.0, 0.000))
		eye.rotation.y = side * 0.29
		Geo.ellipsoid(eye, Vector3.ZERO, Vector3(0.065, 0.057, 0.027), Color("#fff0cf"), 12, 6)
		Geo.ellipsoid(eye, Vector3(-side * 0.006, 0.003, 0.022), Vector3(0.038, 0.047, 0.018), EYE, 10, 5)
		Geo.ellipsoid(eye, Vector3(-side * 0.017, 0.019, 0.039), Vector3(0.014, 0.013, 0.005), CREAM, 8, 4)
		Geo.beam(p, Vector3(side * 0.050, 0.280, 0.209), Vector3(side * 0.155, 0.293 - 0.012 * side, 0.174), 0.023, HAIR, 6)
		Geo.ellipsoid(p, Vector3(side * 0.164, 0.142, 0.192), Vector3(0.044, 0.019, 0.011), Color("#d78664"), 8, 4)
	var nose := Form.group(p, Vector3(0.0, 0.122, 0.201))
	loft(nose, [Vector4(0.008, 0.049, 0.038, 0.025), Vector4(0.026, 0.073, 0.049, 0.041),
		Vector4(0.055, 0.068, 0.056, 0.041), Vector4(0.085, 0.039, 0.04, 0.017)], Color("#d98d69"), 2.7, 12)
	Geo.beam(p, Vector3(-0.073, 0.095, 0.202), Vector3(-0.012, 0.078, 0.222), 0.013, HAIR, 7)
	Geo.beam(p, Vector3(-0.012, 0.078, 0.222), Vector3(0.068, 0.089, 0.203), 0.012, HAIR, 7)
	# A wide two-layer upturned bill and the off-center crown give the hat its shape.
	var brim := Form.group(p, Vector3(0.0, 0.326, 0.124))
	brim.rotation.x = -0.19
	loft(brim, [Vector4(-0.010, 0.244, 0.200, -0.004), Vector4(0.002, 0.280, 0.226, 0.0),
		Vector4(0.026, 0.280, 0.225, 0.001)], Color("#77433a"), 3.2, 16)
	loft(brim, [Vector4(0.020, 0.280, 0.224, 0.0), Vector4(0.039, 0.278, 0.22, -0.001),
		Vector4(0.053, 0.246, 0.183, -0.017)], CAP, 3.2, 16)
	loft(p, [Vector4(0.308, 0.245, 0.207, -0.014), Vector4(0.325, 0.296, 0.238, -0.02),
		Vector4(0.378, 0.309, 0.245, -0.02)], RUST, 2.6, 16)
	loft(p, [Vector4(0.357, 0.301, 0.242, -0.024), Vector4(0.387, 0.312, 0.257, -0.030),
		Vector4(0.448, 0.292, 0.253, -0.052), Vector4(0.510, 0.226, 0.206, -0.067),
		Vector4(0.544, 0.128, 0.131, -0.067), Vector4(0.553, 0.065, 0.081, -0.057)], CAP, 2.6, 16, -0.031)
	for side: float in [-1.0, 1.0]:
		Geo.beam(p, Vector3(-0.030, 0.553, -0.014), Vector3(side * 0.117 - 0.018, 0.514, 0.102), 0.007, Color("#f59b65"), 5)
		Geo.beam(p, Vector3(side * 0.117 - 0.018, 0.514, 0.102), Vector3(side * 0.175, 0.399, 0.189), 0.007, Color("#f59b65"), 5)
		Geo.beam(p, Vector3(-0.038, 0.55, -0.104), Vector3(side * 0.135 - 0.026, 0.501, -0.215), 0.009, Color("#cc6347"), 5)
		Geo.beam(p, Vector3(side * 0.135 - 0.026, 0.501, -0.215), Vector3(side * 0.197, 0.398, -0.249), 0.009, Color("#cc6347"), 5)
	Form.plate(p, [Vector2(-0.099,0.373),Vector2(-0.070,0.409),Vector2(0.043,0.409),
		Vector2(0.092,0.374),Vector2(0.079,0.339),Vector2(-0.081,0.339)], -0.283, 0.017, RUST)
	Geo.box(p, Vector3(0.004, 0.357, -0.295), Vector3(0.142, 0.028, 0.016), Color("#99553f"))
	Geo.box(p, Vector3(0.047, 0.358, -0.307), Vector3(0.029, 0.038, 0.011), GOLD)
	Geo.ellipsoid(p, Vector3(-0.032, 0.557, -0.063), Vector3(0.043, 0.020, 0.043), RUST, 9, 4)
	var patch := Form.group(p, Vector3(-0.004, 0.416, 0.214))
	patch.rotation.x = -0.31
	Form.plate(patch, [Vector2(-0.071, 0.029), Vector2(0.0, 0.063), Vector2(0.071, 0.029),
		Vector2(0.058, -0.029), Vector2(0.0, -0.048), Vector2(-0.058, -0.027)], 0, 0.022, CREAM)
	Form.plate(patch, [Vector2(-0.043, 0.006), Vector2(-0.006, 0.021), Vector2(0.040, 0.002),
		Vector2(0.0, -0.014)], 0.015, 0.008, PETROL)


static func leg(thigh: Node3D, calf: Node3D, boot: Node3D, side: float) -> void:
	loft(thigh, [Vector4(-0.387, 0.084, 0.088, 0.002), Vector4(-0.333, 0.114, 0.116, 0.009),
		Vector4(-0.201, 0.133, 0.139, 0.003), Vector4(-0.055, 0.135, 0.151, -0.016),
		Vector4(0.036, 0.108, 0.129, -0.008)], PETROL, 2.9, 12)
	loft(calf, [Vector4(-0.319, 0.087, 0.092, -0.01), Vector4(-0.263, 0.108, 0.104, -0.021),
		Vector4(-0.119, 0.122, 0.125, -0.016), Vector4(-0.016, 0.116, 0.113, 0.009),
		Vector4(0.043, 0.095, 0.097, 0.009)], DEEP, 2.8, 12)
	loft(calf, [Vector4(-0.281, 0.108, 0.109, -0.015), Vector4(-0.262, 0.114, 0.115, -0.014),
		Vector4(-0.205, 0.113, 0.118, -0.012)], SEA, 3.0)
	loft(boot, [Vector4(0.001, 0.108, 0.159, 0.048), Vector4(0.017, 0.143, 0.198, 0.054),
		Vector4(0.052, 0.145, 0.203, 0.054), Vector4(0.063, 0.139, 0.197, 0.054)], SOLE, 3.8, 14)
	loft(boot, [Vector4(0.048, 0.143, 0.201, 0.054), Vector4(0.064, 0.144, 0.2, 0.054),
		Vector4(0.077, 0.138, 0.194, 0.052)], Color("#cb9764"), 3.8, 14)
	loft(boot, [Vector4(0.070, 0.138, 0.191, 0.055), Vector4(0.095, 0.138, 0.192, 0.054),
		Vector4(0.139, 0.129, 0.183, 0.050), Vector4(0.176, 0.103, 0.137, 0.006),
		Vector4(0.239, 0.107, 0.102, -0.036), Vector4(0.261, 0.1, 0.096, -0.036)], HIDE, 3.0, 14)
	Geo.beam(boot, Vector3(-0.057, 0.168, 0.108), Vector3(0.056, 0.164, 0.111), 0.012, CREAM, 6)
	Geo.beam(boot, Vector3(-0.052, 0.188, 0.083), Vector3(0.052, 0.184, 0.086), 0.011, CREAM, 6)
	Geo.box(boot, Vector3(side * 0.098, 0.221, -0.03), Vector3(0.019, 0.048, 0.055), RUST)


static func arm(sleeve: Node3D, elbow: Node3D, hand: Node3D, side: float) -> void:
	loft(sleeve, [Vector4(-0.288, 0.091, 0.097, 0.0), Vector4(-0.246, 0.116, 0.111, 0.0),
		Vector4(-0.119, 0.134, 0.129, -0.009), Vector4(-0.003, 0.120, 0.122, -0.013),
		Vector4(0.044, 0.083, 0.092, -0.009)], COAT, 2.9)
	loft(sleeve, [Vector4(-0.265, 0.105, 0.105, 0.0), Vector4(-0.25, 0.117, 0.113, 0.0),
		Vector4(-0.205, 0.12, 0.12, -0.002)], CREAM, 2.8)
	loft(elbow, [Vector4(-0.255, 0.07, 0.076, 0.0), Vector4(-0.174, 0.089, 0.088, 0.0),
		Vector4(-0.070, 0.098, 0.094, 0.0), Vector4(0.026, 0.078, 0.078, 0.0)], SKIN)
	loft(elbow, [Vector4(-0.253, 0.081, 0.085, 0.0), Vector4(-0.233, 0.098, 0.094, 0.0),
		Vector4(-0.181, 0.092, 0.095, 0.0)], SEA, 3.0)
	loft(hand, [Vector4(-0.076, 0.081, 0.089, 0.024), Vector4(-0.057, 0.109, 0.115, 0.028),
		Vector4(-0.004, 0.119, 0.138, 0.015), Vector4(0.047, 0.11, 0.135, -0.002),
		Vector4(0.072, 0.082, 0.102, -0.020)], GOLD, 3.2, 12)
	var thumb: MeshInstance3D = Geo.ellipsoid(hand, Vector3(-side * 0.091, 0.033, 0.053), Vector3(0.057, 0.063, 0.079), Color("#f1c380"), 10, 5)
	thumb.rotation.z = -side * 0.34
	for j in range(2):
		var x := side * (-0.006 + 0.050 * j)
		Geo.beam(hand, Vector3(x, 0.066, 0.022), Vector3(x + side * 0.005, 0.045, 0.096), 0.005, Color("#c98c50"), 5)
