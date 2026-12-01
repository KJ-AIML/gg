@tool
extends RefCounted

const Geo = preload("res://art/geometry.gd")
const Form = preload("res://art/models/model_tools.gd")
const Cast = preload("res://art/models/cast_forms.gd")

const BONE := Color("#d7b581")
const CROWN := Color("#ead09b")
const SHADE := Color("#bd9869")
const ROOT := Color("#886d50")
const TOOTH := Color("#f8e7b9")
const MODEL_SCALE := 1.18

## Fragments share the pose's coordinates. Moving their root separates the matching joints.
const CENTERS := {
	"fossil_skull": Vector3(2.32, 2.80, 0.09),
	"fossil_neck": Vector3(1.17, 2.59, 0),
	"fossil_shoulders": Vector3(0.55, 1.95, 0),
	"fossil_ribs": Vector3(-0.09, 1.87, 0),
	"fossil_pelvis": Vector3(-0.73, 2.04, 0),
	"fossil_forelimbs": Vector3(0.93, 1.57, 0.03),
	"fossil_left_leg": Vector3(-0.88, 1.09, -0.53),
	"fossil_right_leg": Vector3(-0.24, 1.11, 0.57),
	"fossil_tail_base": Vector3(-1.59, 2.16, -0.12),
	"fossil_tail_tip": Vector3(-3.11, 1.69, -0.01),
}


static func build(kind: String, parent: Node3D) -> void:
	var cast := Form.group(parent, -Vector3(CENTERS[kind]) * MODEL_SCALE)
	cast.scale = Vector3.ONE * MODEL_SCALE
	match kind:
		"fossil_skull": _skull(cast)
		"fossil_neck": _neck(cast)
		"fossil_shoulders": _thorax(cast, true)
		"fossil_ribs": _thorax(cast, false)
		"fossil_pelvis": _pelvis(cast)
		"fossil_forelimbs": _forelimbs(cast)
		"fossil_left_leg": _leg(cast, -1.0)
		"fossil_right_leg": _leg(cast, 1.0)
		"fossil_tail_base": _tail(cast, false)
		"fossil_tail_tip": _tail(cast, true)


static func _strap(p: Node3D, path: Array[Vector3], depth: float, widths: Array[float], color: Color) -> void:
	var sizes: Array[Vector2] = []
	for width in widths:
		sizes.append(Vector2(minf(depth, width * 1.7), width))
	Cast.sweep(p, path, sizes, color)


## The muzzle turns toward the aisle. The orbit and nasal openings are through-holes between
## the cheek arches; the palate and a recessed braincase give them depth in an overhead view.
static func _face_pt(x: float, y: float, side: float, breadth: float) -> Vector3:
	return Vector3(x, y, (x - 1.53) * 0.15 + side * breadth)


static func _skull(p: Node3D) -> void:
	Cast.sweep(p, [
		_face_pt(1.37, 2.99, 0, 0), _face_pt(1.53, 3.12, 0, 0), _face_pt(1.77, 3.19, 0, 0),
		_face_pt(2.02, 3.20, 0, 0), _face_pt(2.28, 3.14, 0, 0), _face_pt(2.66, 3.09, 0, 0),
		_face_pt(2.93, 3.05, 0, 0), _face_pt(3.12, 2.99, 0, 0),
	], [Vector2(0.15, 0.11), Vector2(0.25, 0.20), Vector2(0.105, 0.13),
		Vector2(0.10, 0.095), Vector2(0.16, 0.095), Vector2(0.108, 0.070),
		Vector2(0.13, 0.088), Vector2(0.165, 0.12)], CROWN, Vector3.BACK, 12)
	Cast.sweep(p, [_face_pt(1.43, 2.84, 0, 0), _face_pt(1.59, 2.89, 0, 0), _face_pt(1.79, 2.88, 0, 0)],
		[Vector2(0.14, 0.13), Vector2(0.19, 0.165), Vector2(0.05, 0.060)], ROOT)
	# The palate bridges the left and right maxilla behind the upper front teeth.
	Cast.sweep(p, [_face_pt(2.05, 2.76, 0, 0), _face_pt(2.58, 2.80, 0, 0), _face_pt(3.06, 2.79, 0, 0)],
		[Vector2(0.16, 0.05), Vector2(0.21, 0.066), Vector2(0.22, 0.066)], SHADE)
	for side: float in [-1.0, 1.0]:
		# Two upper temporal windows and slender nasal clefts read from the overhead game camera.
		for x: float in [1.54, 2.06]:
			Cast.sweep(p, [_face_pt(x, 3.18, side, 0.055), _face_pt(x + 0.020, 3.21, side, 0.21),
				_face_pt(x + 0.046, 3.19, side, 0.35)], [Vector2(0.080, 0.070),
				Vector2(0.066, 0.067), Vector2(0.080, 0.071)], BONE, Vector3.RIGHT, 9)
		_strap(p, [_face_pt(2.17, 3.14, side, 0.24), _face_pt(2.48, 3.09, side, 0.245),
			_face_pt(2.75, 3.09, side, 0.24), _face_pt(2.97, 3.07, side, 0.23),
			_face_pt(3.13, 2.99, side, 0.16)], 0.055, [0.053, 0.05, 0.061, 0.047, 0.079], BONE)
		_strap(p, [_face_pt(1.64, 3.30, side, 0.36), _face_pt(1.756, 3.40, side, 0.39),
			_face_pt(1.96, 3.29, side, 0.37)], 0.075, [0.064, 0.077, 0.052], CROWN)
		_strap(p, [_face_pt(1.51, 2.77, side, 0.29), _face_pt(1.48, 3.00, side, 0.32),
			_face_pt(1.63, 3.22, side, 0.38), _face_pt(1.84, 3.28, side, 0.39),
			_face_pt(2.06, 3.20, side, 0.34), _face_pt(2.26, 3.13, side, 0.24)],
			0.10, [0.10, 0.145, 0.15, 0.12, 0.095, 0.075], CROWN)
		_strap(p, [_face_pt(1.52, 2.81, side, 0.28), _face_pt(1.75, 2.70, side, 0.32),
			_face_pt(2.02, 2.74, side, 0.32), _face_pt(2.33, 2.78, side, 0.28),
			_face_pt(2.65, 2.74, side, 0.26), _face_pt(2.94, 2.76, side, 0.26),
			_face_pt(3.12, 2.83, side, 0.20), _face_pt(3.13, 3.00, side, 0.16)],
			0.12, [0.11, 0.098, 0.09, 0.11, 0.10, 0.12, 0.105, 0.08], BONE)
		_strap(p, [_face_pt(2.08, 3.18, side, 0.34), _face_pt(2.10, 3.04, side, 0.36),
			_face_pt(2.01, 2.80, side, 0.34)], 0.084, [0.094, 0.065, 0.085], CROWN)
		_strap(p, [_face_pt(2.39, 2.80, side, 0.28), _face_pt(2.61, 2.96, side, 0.26),
			_face_pt(2.74, 3.08, side, 0.22)], 0.062, [0.075, 0.055, 0.082], BONE)
		# The jaw opens away from the face and curves inward toward the mandibular symphysis.
		_strap(p, [_face_pt(1.49, 2.78, side, 0.28), _face_pt(1.60, 2.57, side, 0.33),
			_face_pt(1.85, 2.43, side, 0.32), _face_pt(2.14, 2.38, side, 0.29),
			_face_pt(2.48, 2.32, side, 0.245), _face_pt(2.82, 2.28, side, 0.19),
			_face_pt(3.01, 2.31, side, 0.09)], 0.105, [0.13, 0.16, 0.12, 0.092, 0.083, 0.075, 0.055], BONE)
		_strap(p, [_face_pt(1.67, 2.68, side, 0.39), _face_pt(1.82, 2.55, side, 0.396),
			_face_pt(2.05, 2.49, side, 0.36)], 0.024, [0.046, 0.035, 0.012], SHADE)
		for k in 4:
			var foramen := _face_pt(2.22 + k * 0.21, 2.783 - 0.025 * (k % 2), side, 0.382)
			Geo.ellipsoid(p, foramen, Vector3(0.025, 0.019, 0.010), ROOT, 7, 4)
		for k in 7:
			var x := 2.04 + k * 0.151
			var root := _face_pt(x, 2.70, side, 0.262)
			_tooth(p, root, 0.24 if k in [1, 4] else 0.16 + 0.027 * (k % 2), 0.068, false)
		for k in 5:
			var x := 2.13 + k * 0.185
			_tooth(p, _face_pt(x, 2.43 - k * 0.021, side, 0.265 - 0.024 * k), 0.11 + 0.034 * (k % 2), 0.043, true)
	Geo.ellipsoid(p, _face_pt(2.97, 2.30, 0, 0), Vector3(0.13, 0.067, 0.14), BONE, 10, 5)


static func _tooth(p: Node3D, root: Vector3, length: float, width: float, upward: bool) -> void:
	var v := Vector3.UP if upward else Vector3.DOWN
	Cast.sweep(p, [root, root + v * length * 0.32, root + v * length * 0.72 + Vector3.LEFT * length * 0.10,
		root + v * length + Vector3.LEFT * length * 0.30],
		[Vector2(width * 0.70, width), Vector2(width * 0.62, width * 0.84),
		Vector2(width * 0.36, width * 0.43), Vector2(0.005, 0.005)], TOOTH, Vector3.BACK, 7)


## Expanded ends, paired condyles and a bowed cortex make the long bones legible in silhouette.
static func _bone(p: Node3D, a: Vector3, b: Vector3, size: float, bow: Vector3, color := BONE) -> void:
	Cast.sweep(p, [a, a.lerp(b, 0.10), a.lerp(b, 0.23) + bow * 0.57,
		a.lerp(b, 0.56) + bow, a.lerp(b, 0.81) + bow * 0.47, a.lerp(b, 0.93), b],
		[Vector2(0.82, 0.80) * size, Vector2(1.08, 1.01) * size,
		Vector2(0.76, 0.81) * size, Vector2(0.55, 0.64) * size,
		Vector2(0.63, 0.78) * size, Vector2(1.08, 0.99) * size, Vector2(0.91, 0.79) * size], color)
	for side: float in [-1.0, 1.0]:
		Geo.ellipsoid(p, b + Vector3.BACK * side * size * 0.43, Vector3(0.69, 0.64, 0.55) * size, SHADE if side < 0 else color, 9, 5)


static func _vertebra(p: Node3D, center: Vector3, w: float, h: float, dx: float, spine: float) -> void:
	var axis := Vector3.RIGHT * dx
	Cast.sweep(p, [center - axis, center - axis * 0.61, center, center + axis * 0.63, center + axis],
		[Vector2(w * 0.79, h * 0.92), Vector2(w, h), Vector2(w * 0.76, h * 0.77), Vector2(w, h), Vector2(w * 0.82, h * 0.93)], BONE, Vector3.BACK, 8)
	_strap(p, [center + Vector3.UP * h * 0.7, center + Vector3(-dx * 0.22, h + spine * 0.58, 0),
		center + Vector3(-dx * 0.47, h + spine, 0)], w * 0.25, [dx * 0.75, dx * 0.50, dx * 0.23], CROWN)
	for s: float in [-1.0, 1.0]:
		var z := s * w
		Form.taper(p, center + Vector3(0, h * 0.25, z * 0.52),
			center + Vector3(-dx * 0.36, h * 0.50, z * 1.58), h * 0.55, h * 0.27, SHADE, 7)


static func _neck(p: Node3D) -> void:
	var pts := [Vector3(0.78, 2.28, 0), Vector3(0.93, 2.38, 0), Vector3(1.05, 2.53, 0),
		Vector3(1.15, 2.70, 0.01), Vector3(1.28, 2.85, 0.01), Vector3(1.46, 2.96, 0.02)]
	for i in pts.size():
		var point: Vector3 = pts[i]
		if i + 1 < pts.size():
			Geo.beam(p, point, pts[i + 1], 0.112, ROOT)
		_vertebra(p, point, 0.175 - 0.009 * i, 0.115, 0.126, 0.16 - 0.015 * i)
		for side: float in [-1.0, 1.0]:
			_strap(p, [point + Vector3(0, -0.016, side * 0.086), point + Vector3(-0.091, -0.14, side * 0.16),
				point + Vector3(-0.222, -0.20, side * 0.14)], 0.040, [0.051, 0.041, 0.013], BONE)


static func _thorax(p: Node3D, front: bool) -> void:
	var first := 4 if front else 0
	var end := 7 if front else 4
	for i in range(first, end):
		var x := -0.45 + i * 0.202
		var width := 0.47 + 0.21 * sin((i + 0.35) * PI / 7.0)
		var depth := 0.66 + 0.31 * sin((i + 0.28) * PI / 8.0)
		var back := Vector3(x, 2.35 - i * 0.013, 0)
		_vertebra(p, back, 0.19, 0.12, 0.108, 0.23 - i * 0.009)
		for s: float in [-1.0, 1.0]:
			# A continuous arc curls around and under the body. Distal ends are blade-thin.
			Cast.sweep(p, [back + Vector3(0, 0, s * 0.075), back + Vector3(0.042, -0.075, s * width * 0.52),
				back + Vector3(0.023, -depth * 0.29, s * width * 0.91), back + Vector3(-0.048, -depth * 0.54, s * width),
				back + Vector3(-0.14, -depth * 0.79, s * width * 0.84), back + Vector3(-0.23, -depth, s * width * 0.42),
				back + Vector3(-0.25, -depth * 1.02, s * width * 0.24)],
				[Vector2(0.087, 0.092), Vector2(0.089, 0.084), Vector2(0.081, 0.067),
				Vector2(0.067, 0.059), Vector2(0.052, 0.047), Vector2(0.036, 0.030), Vector2(0.014, 0.010)], CROWN if i % 3 == 1 else BONE, Vector3.RIGHT, 9)
			if i in [1, 3, 5]:
				_strap(p, [back + Vector3(-0.145, -depth * 0.89, s * width * 0.67),
					back + Vector3(-0.223, -depth * 1.045, s * width * 0.37),
					back + Vector3(-0.056, -depth * 1.09, s * 0.026)], 0.027, [0.042, 0.032, 0.015], SHADE)
	if front:
		for s: float in [-1.0, 1.0]:
			_strap(p, [Vector3(0.02, 2.13, s * 0.48), Vector3(0.20, 2.18, s * 0.57),
				Vector3(0.48, 2.07, s * 0.63), Vector3(0.69, 1.90, s * 0.55), Vector3(0.78, 1.86, s * 0.45)],
				0.074, [0.075, 0.14, 0.115, 0.13, 0.115], SHADE)
			_strap(p, [Vector3(0.02, 2.17, s * 0.54), Vector3(0.19, 2.24, s * 0.63),
				Vector3(0.44, 2.14, s * 0.68)], 0.038, [0.043, 0.055, 0.035], CROWN)


static func _pelvis(p: Node3D) -> void:
	for i in 3:
		_vertebra(p, Vector3(-0.99 + i * 0.18, 2.35, 0), 0.22, 0.137, 0.111, 0.24)
	for side: float in [-1.0, 1.0]:
		var z := side * 0.34
		_strap(p, [Vector3(-1.34, 2.22, z * 0.84), Vector3(-1.16, 2.38, z),
			Vector3(-0.93, 2.43, z * 1.08), Vector3(-0.66, 2.39, z * 1.13),
			Vector3(-0.44, 2.30, z), Vector3(-0.28, 2.21, z * 0.81)],
			0.12, [0.051, 0.14, 0.18, 0.175, 0.13, 0.053], CROWN)
		_strap(p, [Vector3(-1.14, 2.29, z), Vector3(-0.97, 2.07, z * 1.04), Vector3(-0.83, 1.98, z * 1.04),
			Vector3(-0.62, 2.00, z * 1.08), Vector3(-0.46, 2.20, z)], 0.095, [0.085, 0.12, 0.083, 0.09, 0.105], BONE)
		_bone(p, Vector3(-0.55, 2.09, z), Vector3(-0.17, 1.53, side * 0.20), 0.098, Vector3(0.02, 0, side * 0.04), SHADE)
		_strap(p, [Vector3(-0.82, 2.05, z), Vector3(-1.03, 1.84, z * 0.88), Vector3(-1.29, 1.72, z * 0.68)],
			0.062, [0.10, 0.078, 0.027], BONE)


static func _forelimbs(p: Node3D) -> void:
	Geo.beam(p, Vector3(0.71, 1.86, -0.43), Vector3(0.71, 1.86, 0.43), 0.070, SHADE)
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(0.72, 1.90, side * 0.48)
		var elbow := Vector3(0.64, 1.51, side * 0.63)
		var wrist := Vector3(1.06, 1.49, side * 0.72)
		_bone(p, shoulder, elbow, 0.10, Vector3(-0.04, 0.014, side * 0.038))
		_bone(p, elbow, wrist, 0.070, Vector3(0.01, -0.03, side * 0.01))
		for digit: float in [-1.0, 1.0]:
			var k := wrist + Vector3(0.15, -0.050, digit * 0.075)
			Form.taper(p, wrist, k, 0.056, 0.040, BONE, 8)
			_strap(p, [k, k + Vector3(0.068, -0.038, digit * 0.023), k + Vector3(0.076, -0.17, digit * 0.04)],
				0.038, [0.046, 0.039, 0.005], SHADE)


static func _leg(p: Node3D, side: float) -> void:
	var stride := 0.31 if side > 0 else -0.37
	var hip := Vector3(-0.72, 2.14, side * 0.40)
	var knee := Vector3(-0.20 + stride, 1.34, side * 0.60)
	var heel := Vector3(-0.74 + stride, 0.64, side * 0.64)
	var ball := Vector3(-0.51 + stride, 0.22, side * 0.65)
	_bone(p, hip, knee, 0.202, Vector3(0.042, 0.02, side * 0.054))
	_bone(p, knee, heel, 0.145, Vector3(-0.02, 0.007, side * 0.018))
	_strap(p, [knee + Vector3(-0.05, -0.02, side * 0.11), knee.lerp(heel, 0.36) + Vector3(-0.10, 0, side * 0.12),
		heel + Vector3(0.02, 0.05, side * 0.083)], 0.045, [0.076, 0.046, 0.051], SHADE)
	_bone(p, heel, ball, 0.107, Vector3(0.02, 0, side * 0.02))
	for toe: float in [-1.0, 0.0, 1.0]:
		var k := ball + Vector3(0.22, -0.035, toe * 0.15)
		var t := k + Vector3(0.18 - absf(toe) * 0.035, -0.02, toe * 0.092)
		_bone(p, ball, k, 0.073, Vector3(0, 0.02, 0))
		Form.taper(p, k, t, 0.060, 0.044, CROWN, 8)
		_strap(p, [t, t + Vector3(0.061, 0.012, toe * 0.023),
			t + Vector3(0.147, -0.035, toe * 0.052)], 0.040, [0.047, 0.038, 0.005], SHADE)


static func _tail_point(t: float) -> Vector3:
	return Vector3(-1.10 - 3.03 * t, 2.35 - 0.86 * t + 0.065 * sin(TAU * t),
		-0.25 * sin(PI * 1.3 * t) + 0.18 * t * t)


static func _tail(p: Node3D, tip: bool) -> void:
	var first := 6 if tip else 0
	var last := 16 if tip else 6
	for i in range(first, last):
		var t := (i + 0.45) / 16.0
		var pt := _tail_point(t)
		var extent := lerpf(0.175, 0.037, t)
		var h := extent * 0.82
		var next := _tail_point((i + 1.0) / 16.0)
		Form.taper(p, _tail_point(i / 16.0), next, extent * 0.71, extent * 0.65, ROOT, 8)
		_vertebra(p, pt, extent * 1.19, h, lerpf(0.115, 0.084, t), lerpf(0.20, 0.027, t))
		if i < 13:
			_strap(p, [pt + Vector3.DOWN * h * 0.55, pt + Vector3(-0.035, -extent * 1.65, 0),
				pt + Vector3(-extent * 0.64, -extent * 2.15, 0)], extent * 0.28,
				[extent * 0.38, extent * 0.32, extent * 0.12], SHADE)
