@tool
extends Node3D

const Geo = preload("res://art/geometry.gd")
const Form = preload("res://art/models/model_tools.gd")

const DENIM := Color("#31596b")
const DENIM_DARK := Color("#243e50")
const SHIRT := Color("#ef9c46")
const CAP := Color("#ed7642")
const SKIN := Color("#ca865d")
const SKIN_LIGHT := Color("#dea579")
const HAIR := Color("#493f43")
const ECRU := Color("#ffdfac")
const LEATHER := Color("#845943")
const GLOVE := Color("#f2c07e")
const TEAL := Color("#52a8a1")

var _torso: Node3D
var _head: Node3D
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _shoulders: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _phase := 0.0
var _breath := 0.0
var _stride := 0.0
var _grip := 0.0


func _ready() -> void:
	_torso = Form.group(self)
	for side: float in [-1.0, 1.0]:
		_make_leg(side)
	_make_uniform()
	_make_face()
	for side: float in [-1.0, 1.0]:
		_make_arm(side)


func _make_uniform() -> void:
	Geo.ellipsoid(_torso, Vector3(0.0, 0.718, 0.0), Vector3(0.268, 0.155, 0.202), DENIM, 12, 6)
	var torso: MeshInstance3D = Geo.cylinder(_torso, Vector3(0.0, 0.969, -0.005), 0.245, 0.302, 0.46, SHIRT, 12)
	torso.scale.z *= 0.75
	Geo.ellipsoid(_torso, Vector3(0.0, 1.163, -0.001), Vector3(0.317, 0.129, 0.214), SHIRT, 12, 6)
	Geo.box(_torso, Vector3(0.0, 0.949, 0.192), Vector3(0.344, 0.307, 0.051), DENIM)
	for side: float in [-1.0, 1.0]:
		Geo.beam(_torso, Vector3(side * 0.121, 1.070, 0.212), Vector3(side * 0.19, 1.233, 0.105), 0.043, DENIM, 6)
		Geo.beam(_torso, Vector3(side * 0.19, 1.233, 0.105), Vector3(side * 0.173, 1.227, -0.135), 0.044, DENIM_DARK, 6)
		Geo.beam(_torso, Vector3(side * 0.173, 1.227, -0.135), Vector3(-side * 0.15, 0.843, -0.17), 0.040, DENIM, 6)
		Geo.ellipsoid(_torso, Vector3(side * 0.126, 1.075, 0.235), Vector3.ONE * 0.026, ECRU, 7, 4)
	Geo.box(_torso, Vector3(0.0, 0.93, 0.227), Vector3(0.184, 0.103, 0.023), DENIM_DARK)
	Geo.box(_torso, Vector3(-0.035, 0.951, 0.242), Vector3(0.050, 0.022, 0.013), ECRU)
	var belt: MeshInstance3D = Geo.cylinder(_torso, Vector3(0.0, 0.777, 0.0), 0.26, 0.262, 0.066, LEATHER, 12)
	belt.scale.z *= 0.80
	Geo.box(_torso, Vector3(0.0, 0.775, 0.215), Vector3(0.084, 0.067, 0.037), Color("#e6bc73"))
	Geo.box(_torso, Vector3(-0.26, 0.738, -0.018), Vector3(0.093, 0.12, 0.151), LEATHER)
	Geo.box(_torso, Vector3(-0.293, 0.761, -0.005), Vector3(0.047, 0.050, 0.121), Color("#bb8260"))
	Geo.cylinder(_torso, Vector3(0.0, 1.254, 0.0), 0.124, 0.129, 0.16, SKIN, 10)
	var kerchief: MeshInstance3D = Geo.cylinder(_torso, Vector3(0.0, 1.241, 0.003), 0.165, 0.143, 0.071, TEAL, 10)
	kerchief.scale.z *= 0.84
	Form.plate(_torso, [Vector2(-0.10, 1.254), Vector2(0.065, 1.255), Vector2(0.043, 1.128)], 0.123, 0.031, TEAL)


func _make_face() -> void:
	_head = Form.group(_torso, Vector3(0.0, 1.467, 0.012))
	Geo.ellipsoid(_head, Vector3(0.0, 0.005, -0.003), Vector3(0.268, 0.248, 0.226), SKIN_LIGHT, 12, 7)
	Geo.ellipsoid(_head, Vector3(0.0, 0.079, -0.048), Vector3(0.269, 0.194, 0.222), HAIR, 12, 6)
	for side: float in [-1.0, 1.0]:
		Geo.ellipsoid(_head, Vector3(side * 0.252, -0.009, 0.0), Vector3(0.054, 0.073, 0.055), SKIN, 9, 5)
		Geo.ellipsoid(_head, Vector3(side * 0.234, 0.036, 0.046), Vector3(0.04, 0.080, 0.066), HAIR, 8, 5)
		Geo.ellipsoid(_head, Vector3(side * 0.091, 0.017, 0.198), Vector3(0.029, 0.036, 0.021), HAIR, 8, 5)
		Geo.ellipsoid(_head, Vector3(side * 0.087, 0.024, 0.214), Vector3.ONE * 0.008, ECRU, 6, 4)
		Geo.beam(_head, Vector3(side * 0.055, 0.074, 0.199), Vector3(side * 0.121, 0.084, 0.17), 0.015, HAIR, 6)
	Geo.ellipsoid(_head, Vector3(0.0, -0.026, 0.224), Vector3(0.064, 0.053, 0.055), SKIN, 10, 5)
	Geo.beam(_head, Vector3(-0.049, -0.104, 0.181), Vector3(0.0, -0.112, 0.198), 0.011, HAIR, 6)
	Geo.beam(_head, Vector3(0.0, -0.112, 0.198), Vector3(0.042, -0.10, 0.185), 0.011, HAIR, 6)
	Geo.ellipsoid(_head, Vector3(0.0, 0.171, -0.019), Vector3(0.292, 0.16, 0.25), CAP, 12, 6)
	var cap_band: MeshInstance3D = Geo.cylinder(_head, Vector3(0.0, 0.103, -0.008), 0.267, 0.276, 0.055, Color("#b85338"), 12)
	cap_band.scale.z *= 0.88
	var brim: MeshInstance3D = Geo.ellipsoid(_head, Vector3(0.0, 0.107, 0.211), Vector3(0.235, 0.030, 0.162), CAP, 12, 4)
	brim.rotation.x = 0.058
	Geo.ellipsoid(_head, Vector3(0.0, 0.185, 0.211), Vector3(0.056, 0.046, 0.019), ECRU, 8, 4)
	Geo.ellipsoid(_head, Vector3(0.0, 0.320, -0.025), Vector3(0.038, 0.021, 0.038), Color("#a34435"), 8, 4)


func _make_leg(side: float) -> void:
	var hip := Form.group(self, Vector3(side * 0.144, 0.690, 0.0))
	var knee := Form.group(hip, Vector3(0.0, -0.282, 0.0))
	_hips.append(hip)
	_knees.append(knee)
	Geo.ellipsoid(hip, Vector3(0.0, -0.129, 0.0), Vector3(0.127, 0.194, 0.139), DENIM, 10, 5)
	Geo.cylinder(knee, Vector3(0.0, -0.118, 0.0), 0.098, 0.121, 0.264, DENIM_DARK, 9)
	Geo.cylinder(knee, Vector3(0.0, -0.205, 0.0), 0.113, 0.116, 0.066, DENIM, 9)
	Geo.ellipsoid(knee, Vector3(0.0, -0.286, 0.046), Vector3(0.127, 0.102, 0.178), LEATHER, 10, 5)
	Geo.box(knee, Vector3(0.0, -0.362, 0.06), Vector3(0.232, 0.060, 0.292), Color("#4f4140"))
	Geo.beam(knee, Vector3(-0.058, -0.241, 0.142), Vector3(0.055, -0.247, 0.145), 0.014, ECRU, 6)


func _make_arm(side: float) -> void:
	var shoulder := Form.group(_torso, Vector3(side * 0.278, 1.162, 0.0))
	var elbow := Form.group(shoulder, Vector3(0.0, -0.224, 0.0))
	_shoulders.append(shoulder)
	_elbows.append(elbow)
	Geo.ellipsoid(shoulder, Vector3(0.0, -0.081, 0.0), Vector3(0.117, 0.151, 0.13), SHIRT, 10, 5)
	Geo.cylinder(shoulder, Vector3(0.0, -0.176, 0.0), 0.095, 0.105, 0.077, Color("#e98a40"), 9)
	Geo.ellipsoid(elbow, Vector3(0.0, -0.107, 0.0), Vector3(0.080, 0.151, 0.085), SKIN_LIGHT, 9, 5)
	Geo.cylinder(elbow, Vector3(0.0, -0.166, 0.0), 0.093, 0.087, 0.059, TEAL, 9)
	Geo.ellipsoid(elbow, Vector3(0.0, -0.252, 0.018), Vector3(0.105, 0.112, 0.102), GLOVE, 9, 5)
	Geo.ellipsoid(elbow, Vector3(-side * 0.069, -0.230, 0.065), Vector3(0.052, 0.064, 0.050), GLOVE, 8, 4)


func set_pose(speed_fraction: float, carrying: bool, charge: float, delta: float) -> void:
	if not is_instance_valid(_torso):
		return
	var approach := 1.0 - exp(-12.0 * delta)
	_stride = lerpf(_stride, clampf(speed_fraction, 0.0, 1.25), approach)
	_grip = lerpf(_grip, 1.0 if carrying else 0.0, approach)
	_breath = fmod(_breath + delta * 2.6, TAU)
	_phase = fmod(_phase + delta * (4.4 + _stride * 7.0), TAU)
	var charge_amount := clampf(charge, 0.0, 1.0)
	var step := sin(_phase) * _stride
	var lift := absf(cos(_phase)) * 0.038 * _stride
	_torso.position.y = lift + sin(_breath) * 0.009 - _grip * charge_amount * 0.042
	_torso.rotation.z = step * 0.044
	_torso.rotation.x = -_stride * 0.046 + _grip * charge_amount * 0.074
	_head.rotation.y = -step * 0.047
	_head.rotation.x = sin(_breath + 0.6) * 0.016 - _grip * charge_amount * 0.055
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var wave := step * side
		_hips[i].rotation.x = wave * 0.64 - 0.045
		_knees[i].rotation.x = maxf(0.0, -wave) * 0.52 + 0.075
		_shoulders[i].rotation.x = lerpf(-wave * 0.51 - 0.07, -1.04 - charge_amount * 0.23, _grip)
		_shoulders[i].rotation.z = side * lerpf(0.116, -0.11, _grip)
		_elbows[i].rotation.x = lerpf(-0.18 - maxf(0.0, wave) * 0.22, -0.83 - charge_amount * 0.12, _grip)
