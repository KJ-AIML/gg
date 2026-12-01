@tool
extends RefCounted

const Geo = preload("res://art/geometry.gd")
const Form = preload("res://art/models/model_tools.gd")

const BONE := Color("#f3dfb5")
const LIGHT := Color("#fff0cb")
const JOINT := Color("#ceb58d")
const ROOT := Color("#b89e78")
const MODEL_SCALE := 1.18

# The full skeleton is sculpted in one coordinate system. Each cargo origin
# recenters its fragment, so adjacent joints meet exactly on the display.
const CENTERS := {
	"fossil_skull": Vector3(2.14, 2.61, 0.0),
	"fossil_neck": Vector3(1.19, 2.43, 0.0),
	"fossil_shoulders": Vector3(0.59, 1.89, 0.0),
	"fossil_ribs": Vector3(-0.02, 1.88, 0.0),
	"fossil_pelvis": Vector3(-0.71, 1.98, 0.0),
	"fossil_forelimbs": Vector3(0.91, 1.59, 0.0),
	"fossil_left_leg": Vector3(-0.70, 1.03, -0.48),
	"fossil_right_leg": Vector3(-0.26, 1.05, 0.50),
	"fossil_tail_base": Vector3(-1.50, 2.03, -0.04),
	"fossil_tail_tip": Vector3(-3.04, 1.59, -0.19),
}


static func build(kind: String, parent: Node3D) -> void:
	var part := Form.group(parent, -Vector3(CENTERS[kind]) * MODEL_SCALE)
	part.scale = Vector3.ONE * MODEL_SCALE
	match kind:
		"fossil_skull": _skull(part)
		"fossil_neck": _neck(part)
		"fossil_shoulders": _shoulders(part)
		"fossil_ribs": _ribs(part)
		"fossil_pelvis": _pelvis(part)
		"fossil_forelimbs": _forelimbs(part)
		"fossil_left_leg": _leg(part, -1.0)
		"fossil_right_leg": _leg(part, 1.0)
		"fossil_tail_base": _tail(part, false)
		"fossil_tail_tip": _tail(part, true)


static func _skull(p: Node3D) -> void:
	# Separate cheek, brow, and tooth-bearing bars leave real eye and nasal sockets.
	for side: float in [-1.0, 1.0]:
		var z := side * 0.195
		Form.plate(p, [
			Vector2(1.45, 2.63), Vector2(1.47, 2.86), Vector2(1.64, 2.99),
			Vector2(1.86, 3.01), Vector2(2.07, 2.87), Vector2(2.32, 2.84),
			Vector2(2.63, 2.82), Vector2(2.82, 2.72), Vector2(2.80, 2.56),
			Vector2(2.68, 2.53), Vector2(2.64, 2.69), Vector2(2.33, 2.72),
			Vector2(2.12, 2.76), Vector2(1.86, 2.86), Vector2(1.66, 2.86),
			Vector2(1.56, 2.62)], z, 0.095, LIGHT)
		Form.plate(p, [
			Vector2(1.52, 2.68), Vector2(1.72, 2.58), Vector2(1.90, 2.61),
			Vector2(2.01, 2.78), Vector2(2.12, 2.78), Vector2(2.04, 2.59),
			Vector2(2.30, 2.61), Vector2(2.36, 2.75), Vector2(2.44, 2.74),
			Vector2(2.42, 2.60), Vector2(2.70, 2.63), Vector2(2.79, 2.64),
			Vector2(2.78, 2.54), Vector2(2.40, 2.49), Vector2(1.97, 2.50),
			Vector2(1.70, 2.47), Vector2(1.49, 2.58)], z, 0.105, BONE)
		Form.plate(p, [
			Vector2(1.50, 2.66), Vector2(1.61, 2.64), Vector2(1.76, 2.40),
			Vector2(2.05, 2.35), Vector2(2.69, 2.34), Vector2(2.75, 2.38),
			Vector2(2.74, 2.29), Vector2(2.59, 2.25), Vector2(1.95, 2.25),
			Vector2(1.67, 2.31), Vector2(1.45, 2.56)], z * 0.83, 0.08, BONE)
		for tooth in range(7):
			var x := 1.96 + tooth * 0.123
			var y := 2.51 + tooth * 0.008
			var length := 0.155 if tooth in [1, 4] else 0.105
			Form.taper(p, Vector3(x, y, z), Vector3(x - 0.025, y - length, z), 0.041, 0.005, LIGHT, 5)
		for tooth in range(4):
			var x := 2.12 + tooth * 0.16
			Form.taper(p, Vector3(x, 2.337, z * 0.83), Vector3(x - 0.012, 2.403, z * 0.83), 0.026, 0.002, LIGHT, 5)
		Geo.ellipsoid(p, Vector3(1.53, 2.63, z), Vector3(0.12, 0.11, 0.08), JOINT, 8, 4)
	Geo.ellipsoid(p, Vector3(1.61, 2.82, 0.0), Vector3(0.21, 0.16, 0.235), BONE, 9, 5)
	Geo.ellipsoid(p, Vector3(2.50, 2.78, 0.0), Vector3(0.27, 0.072, 0.20), BONE, 8, 4)
	Geo.beam(p, Vector3(2.66, 2.30, -0.16), Vector3(2.66, 2.30, 0.16), 0.047, BONE)


static func _segment(p: Node3D, a: Vector3, b: Vector3, radius: float) -> void:
	var inset_a := a.lerp(b, 0.13)
	var inset_b := a.lerp(b, 0.88)
	Form.taper(p, inset_a, inset_b, radius * 0.66, radius * 0.58, BONE)
	Geo.ellipsoid(p, a, Vector3(radius, radius * 0.81, radius), JOINT, 8, 4)
	Geo.ellipsoid(p, b, Vector3(radius * 0.86, radius * 0.73, radius * 0.91), LIGHT, 8, 4)


static func _vertebra(p: Node3D, at: Vector3, width: float, height: float, length: float) -> void:
	Geo.ellipsoid(p, at, Vector3(length, height, width), BONE, 8, 4)
	Form.taper(p, at + Vector3(0.0, height * 0.55, 0.0), at + Vector3(-length * 0.46, height * 2.65, 0.0), width * 0.32, width * 0.10, JOINT, 6)
	for side: float in [-1.0, 1.0]:
		var tip := at + Vector3(-length * 0.26, height * 0.19, side * width * 1.48)
		Form.taper(p, at, tip, height * 0.62, height * 0.24, LIGHT, 6)


static func _neck(p: Node3D) -> void:
	var points: Array[Vector3] = [
		Vector3(0.82, 2.18, 0.0), Vector3(0.99, 2.26, 0.0),
		Vector3(1.10, 2.40, 0.0), Vector3(1.22, 2.54, 0.0),
		Vector3(1.35, 2.66, 0.0), Vector3(1.49, 2.71, 0.0)]
	for i in range(points.size()):
		var pt := points[i]
		if i + 1 < points.size():
			Geo.beam(p, pt, points[i + 1], 0.074, ROOT)
		_vertebra(p, pt, 0.107, 0.068, 0.104)
		for side: float in [-1.0, 1.0]:
			var root := pt + Vector3(0.0, -0.032, side * 0.045)
			Form.taper(p, root, root + Vector3(-0.15, -0.15, side * 0.095), 0.035, 0.014, BONE, 6)


static func _rib(p: Node3D, x: float, width: float, depth: float) -> void:
	var top := Vector3(x, 2.17, 0.0)
	_vertebra(p, top, 0.13, 0.085, 0.092)
	for side: float in [-1.0, 1.0]:
		var a := top + Vector3(0.0, -0.03, side * 0.07)
		var b := top + Vector3(0.015, -0.16, side * width * 0.82)
		var c := top + Vector3(-0.015, -depth * 0.61, side * width)
		var d := top + Vector3(-0.105, -depth, side * width * 0.55)
		Form.taper(p, a, b, 0.064, 0.053, JOINT)
		Form.taper(p, b, c, 0.054, 0.042, LIGHT)
		Form.taper(p, c, d, 0.044, 0.018, BONE)


static func _ribs(p: Node3D) -> void:
	Geo.beam(p, Vector3(-0.45, 2.17, 0.0), Vector3(0.295, 2.17, 0.0), 0.07, ROOT)
	for i in range(4):
		_rib(p, -0.35 + i * 0.18, 0.36 + sin(i * 0.65) * 0.12, 0.50 + i * 0.064)


static func _shoulders(p: Node3D) -> void:
	Geo.beam(p, Vector3(0.285, 2.17, 0.0), Vector3(0.83, 2.18, 0.0), 0.073, ROOT)
	for i in range(3):
		_rib(p, 0.36 + i * 0.173, 0.46 - i * 0.044, 0.67 - i * 0.079)
	for side: float in [-1.0, 1.0]:
		Form.plate(p, [
			Vector2(0.14, 2.00), Vector2(0.20, 2.10), Vector2(0.63, 1.98),
			Vector2(0.77, 1.83), Vector2(0.72, 1.76), Vector2(0.59, 1.87)],
			side * 0.35, 0.068, BONE)


static func _pelvis(p: Node3D) -> void:
	Geo.ellipsoid(p, Vector3(-0.72, 2.14, 0.0), Vector3(0.36, 0.16, 0.27), BONE, 10, 5)
	for i in range(3):
		_vertebra(p, Vector3(-0.89 + i * 0.20, 2.17, 0.0), 0.15, 0.09, 0.104)
	for side: float in [-1.0, 1.0]:
		Form.plate(p, [
			Vector2(-1.17, 2.10), Vector2(-1.04, 2.24), Vector2(-0.78, 2.29),
			Vector2(-0.40, 2.24), Vector2(-0.22, 2.11), Vector2(-0.44, 2.08),
			Vector2(-0.60, 1.99), Vector2(-0.72, 1.90), Vector2(-0.91, 2.02)],
			side * 0.24, 0.13, LIGHT)
		_segment(p, Vector3(-0.53, 2.02, side * 0.25), Vector3(-0.22, 1.57, side * 0.16), 0.09)
		Form.taper(p, Vector3(-0.85, 2.02, side * 0.24), Vector3(-1.12, 1.70, side * 0.20), 0.08, 0.033, BONE)


static func _forelimbs(p: Node3D) -> void:
	Geo.beam(p, Vector3(0.73, 1.85, -0.29), Vector3(0.73, 1.85, 0.29), 0.052, JOINT)
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(0.71, 1.85, side * 0.31)
		var elbow := Vector3(0.66, 1.51, side * 0.45)
		var wrist := Vector3(1.02, 1.48, side * 0.55)
		_segment(p, shoulder, elbow, 0.082)
		_segment(p, elbow, wrist, 0.055)
		for digit: float in [-1.0, 1.0]:
			var knuckle := wrist + Vector3(0.14, -0.055, digit * 0.055)
			Geo.beam(p, wrist, knuckle, 0.035, BONE, 6)
			Form.taper(p, knuckle, knuckle + Vector3(0.053, -0.094, 0.0), 0.034, 0.004, JOINT, 6)


static func _leg(p: Node3D, side: float) -> void:
	var stride := 0.18 if side > 0.0 else -0.29
	var hip := Vector3(-0.69, 1.99, side * 0.32)
	var knee := Vector3(-0.18 + stride, 1.34, side * 0.48)
	var heel := Vector3(-0.73 + stride, 0.70, side * 0.56)
	var ball := Vector3(-0.57 + stride, 0.223, side * 0.56)
	_segment(p, hip, knee, 0.152)
	_segment(p, knee, heel, 0.113)
	Geo.beam(p, knee + Vector3(-0.072, -0.055, side * 0.062), heel + Vector3(0.02, 0.026, side * 0.06), 0.042, BONE, 7)
	_segment(p, heel, ball, 0.081)
	for toe: float in [-1.0, 0.0, 1.0]:
		var middle := ball + Vector3(0.21, -0.043, toe * 0.11)
		var tip := middle + Vector3(0.17 - absf(toe) * 0.04, -0.008, toe * 0.095)
		Geo.beam(p, ball, middle, 0.051, BONE, 7)
		Form.taper(p, middle, tip, 0.05, 0.025, LIGHT, 7)
		Form.taper(p, tip, tip + Vector3(0.071, -0.031, toe * 0.018), 0.028, 0.002, JOINT, 6)


static func _tail(p: Node3D, tip: bool) -> void:
	var a := Vector3(-2.18, 1.90, -0.08) if tip else Vector3(-1.00, 2.13, 0.0)
	var b := Vector3(-3.95, 1.24, -0.31) if tip else Vector3(-2.18, 1.90, -0.08)
	var inner := 0.09 if tip else 0.15
	var outer := 0.027 if tip else 0.09
	var count := 9 if tip else 6
	Form.taper(p, a, b, inner * 0.64, outer * 0.65, ROOT)
	for i in range(count):
		var t := (i + 0.49) / count
		var at := a.lerp(b, t)
		var size := lerpf(inner, outer, t)
		_vertebra(p, at, size * 1.13, size * 0.76, lerpf(0.12, 0.07, t) if tip else 0.125)
		if i % 2 == 0:
			Form.taper(p, at, at + Vector3(-size, -size * 2.45, 0.0), size * 0.36, size * 0.07, BONE, 6)
