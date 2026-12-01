@tool
extends "res://levels/alderwick/scenery.gd"

const Cast = preload("res://art/models/cast_forms.gd")
const ENAMEL := Color("#de7037")
const SUNLIT := Color("#f39b4f")
const PANEL := Color("#b95331")
const TYRE := Color("#303c43")
const GLASS := Color("#7babad")
const PLYWOOD := Color("#c8905c")
const SPRING_REST := Vector3(0, 0.61, -13.2)

var sprung_body: Node3D
var suspension_position := 0.0
var suspension_speed := 0.0


func _ready() -> void:
	# The axles, deployed ramp and every collision shape stay at their surveyed height.
	_chassis()
	_ramp()
	bake_section()
	generated_meshes = null
	sprung_body = Node3D.new()
	sprung_body.name = "SprungBody"
	sprung_body.position = SPRING_REST
	add_child(sprung_body)
	var body_mesh := model()
	body_mesh.name = "Coachwork"
	body_mesh.reparent(sprung_body, true)
	_box_body()
	_cab()
	bake_section()
	set_physics_process(false)


func react_to_load(strength: float) -> void:
	if not is_instance_valid(sprung_body) or strength <= 0.0:
		return
	suspension_speed = maxf(-1.22, suspension_speed - clampf(strength, 0.15, 1.3) * 0.94)
	set_physics_process(true)


func reset_load_motion() -> void:
	suspension_position = 0.0
	suspension_speed = 0.0
	if is_instance_valid(sprung_body):
		sprung_body.position = SPRING_REST
		sprung_body.rotation = Vector3.ZERO
		sprung_body.reset_physics_interpolation()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	# Exact damped-spring solution retains the previous velocity on rapid successive loads.
	var decay := exp(-6.0 * delta)
	var angle := 12.8 * delta
	var a := suspension_position
	var b := (suspension_speed + 6.0 * a) / 12.8
	var envelope := a * cos(angle) + b * sin(angle)
	suspension_position = decay * envelope
	suspension_speed = decay * (12.8 * (b * cos(angle) - a * sin(angle)) - 6.0 * envelope)
	sprung_body.position.y = SPRING_REST.y + suspension_position
	sprung_body.rotation.x = -suspension_position * 0.15
	if absf(suspension_position) < 0.0006 and absf(suspension_speed) < 0.008:
		reset_load_motion()


func _casting(at: Vector3, size: Vector3, corner: float, bevel: float, color: Color) -> MeshInstance3D:
	return Cast.bevel_box(model(), at, size, corner, bevel, color)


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
	_casting(Vector3(0, 0.77, MID), Vector3(4.28, 0.30, 6.05), 0.15, 0.055, PANEL)
	block(Vector3(0, 0.888, MID), Vector3(4.18, 0.105, 6.05), Color("#8a694e"))
	solid_box("CargoBed", Vector3(0, 0.65, MID), Vector3(4.24, 0.60, 6.05))
	var woods: Array[Color] = [Color("#ca965d"), Color("#dfa76c"), Color("#d7a06a"), Color("#d09a63")]
	for i in 8:
		var plank_x := -1.80 + i * 0.514
		block(Vector3(plank_x, 0.933, MID), Vector3(0.499, 0.034, 6.04), woods[i % 4])
		_grain(plank_x, MID - 1.35 + 0.41 * (i % 5), i)
	for z: float in [-14.68, -11.78, -9.65]:
		for x: float in [-1.76, 1.76]:
			column(Vector3(x, 0.957, z), 0.075, 0.075, 0.017, Color("#927e5d"), 8)
	for side: float in [-1.0, 1.0]:
		var x := side * 2.13
		_casting(Vector3(x, 1.477, MID), Vector3(0.21, 1.10, 6.16), 0.10, 0.06, ENAMEL)
		_casting(Vector3(x - side * 0.108, 1.50, MID), Vector3(0.043, 0.86, 5.96), 0.02, 0.016, PLYWOOD)
		for h: float in [1.35, 1.66]:
			block(Vector3(x - side * 0.136, h, MID), Vector3(0.010, 0.019, 5.89), Color("#aa764d"))
		_casting(Vector3(x, 2.045, MID), Vector3(0.277, 0.151, 6.24), 0.13, 0.040, SUNLIT)
		_casting(Vector3(x, 0.982, MID), Vector3(0.274, 0.16, 6.19), 0.11, 0.045, INK)
		_casting(Vector3(x + side * 0.114, 1.55, MID), Vector3(0.032, 0.53, 5.81), 0.015, 0.006, IVORY)
		var company := inscription("GALLERY   HAUL", Vector3(x + side * 0.136, 1.575, MID), 0.50, DEEP, Vector3(0, side * PI * 0.5, 0))
		company.reparent(model(), true)
		for z: float in [-10.25, -14.18]:
			_casting(Vector3(side * 1.90, 1.045, z), Vector3(0.52, 0.205, 1.16), 0.16, 0.075, Color("#af7950"))
		_livery_marks(side, x)
		for z: float in [-15.12, -13.20, -11.12, -9.25]:
			block(Vector3(x - side * 0.139, 1.47, z), Vector3(0.067, 1.03, 0.073), Color("#aa784e"))
		for z: float in [-15.12, -9.25]:
			block(Vector3(x, 1.53, z), Vector3(0.25, 1.18, 0.17), PANEL)
			block(Vector3(x, 2.126, z), Vector3(0.27, 0.085, 0.20), GOLD)
		solid_box("TruckSide", Vector3(x, 1.45, MID), Vector3(0.18, 1.20, 6.10))
	# The open rear gives an unobstructed route from the ramp to the entire deck.
	_casting(Vector3(0, 1.51, -15.20), Vector3(4.35, 1.15, 0.18), 0.078, 0.065, ENAMEL)
	block(Vector3(0, 1.48, -15.09), Vector3(4.03, 0.94, 0.045), PLYWOOD)
	_casting(Vector3(0, 2.10, -15.2), Vector3(4.45, 0.145, 0.24), 0.112, 0.040, SUNLIT)
	for x: float in [-1.93, 0, 1.93]:
		block(Vector3(x, 1.51, -15.055), Vector3(0.085, 1.07, 0.035), Color("#a07652"))
	solid_box("TruckFront", Vector3(0, 1.50, -15.2), Vector3(4.32, 1.20, 0.20))


func _grain(x: float, z: float, board: int) -> void:
	var color := Color("#b88757")
	var middle := Vector3(x - 0.08 + 0.053 * (board % 3), 0.956, z)
	var length := 0.48 + 0.13 * (board % 4)
	var left := middle - Vector3(0.039, 0, 0.08)
	var right := middle + Vector3(0.031, 0, 0.04)
	var start := middle + Vector3(0.02, 0, -length)
	var end := middle + Vector3(-0.024, 0, length)
	stroke(start, left, 0.013, color)
	stroke(left, end, 0.014, color)
	stroke(middle - Vector3(0, 0, 0.29), right, 0.013, color)
	stroke(right, middle + Vector3(0, 0, 0.24), 0.012, color)


func _livery_marks(side: float, x: float) -> void:
	var surface_x := x + side * 0.138
	for mirror: float in [-1.0, 1.0]:
		for i in 2:
			var z := -12.175 + mirror * (1.99 + i * 0.23)
			var shift := mirror * 0.19
			flat(PackedVector3Array([Vector3(surface_x, 1.335, z), Vector3(surface_x, 1.755, z + shift),
				Vector3(surface_x, 1.755, z + shift + mirror * 0.12), Vector3(surface_x, 1.335, z + mirror * 0.12)]), PANEL, Vector3.RIGHT * side)
	for z: float in [-14.84, -9.52]:
		var latch_x := x + side * 0.142
		_casting(Vector3(latch_x, 1.14, z), Vector3(0.056, 0.19, 0.26), 0.024, 0.012, TYRE)
		rod(Vector3(latch_x + side * 0.046, 1.10, z - 0.065), Vector3(latch_x + side * 0.046, 1.10, z + 0.065), 0.020, GOLD)
		_casting(Vector3(latch_x, 1.85, z), Vector3(0.065, 0.082, 0.24), 0.03, 0.016, GOLD)


func _cab() -> void:
	# A pressed-steel belt, a wraparound windshield, and a separately crowned roof give the
	# short cab its step-sided silhouette. Deck sections narrow to turn each corner in 3D.
	Cast.coach(model(), [
		Vector4(1.64, 0.57, -17.78, -15.42), Vector4(1.80, 0.66, -17.88, -15.34),
		Vector4(1.88, 0.86, -17.99, -15.31), Vector4(1.91, 1.25, -18.00, -15.31),
		Vector4(1.86, 1.47, -17.91, -15.34), Vector4(1.76, 1.57, -17.78, -15.38),
	], 0.37, ENAMEL)
	Cast.coach(model(), [
		Vector4(1.87, 1.34, -17.96, -15.32), Vector4(1.905, 1.39, -17.97, -15.32),
		Vector4(1.85, 1.45, -17.92, -15.35)], 0.365, Color("#f4bb78"))
	Cast.coach(model(), [
		Vector4(1.78, 1.54, -17.79, -15.43), Vector4(1.81, 1.61, -17.80, -15.41),
		Vector4(1.64, 2.47, -17.34, -15.47), Vector4(1.61, 2.52, -17.27, -15.51)], 0.31, Color("#334f57"))
	Cast.coach(model(), [
		Vector4(1.804, 1.65, -17.782, -15.402), Vector4(1.69, 2.24, -17.48, -15.435),
		Vector4(1.65, 2.431, -17.371, -15.455)], 0.31, GLASS)
	for side: float in [-1.0, 1.0]:
		var dir := Vector3.RIGHT * side
		# The dusty blue reflection lies on the angled outer face of the window.
		flat(PackedVector3Array([Vector3(side * 1.785, 1.78, -16.91),
			Vector3(side * 1.663, 2.41, -16.49), Vector3(side * 1.663, 2.41, -16.20),
			Vector3(side * 1.785, 1.78, -16.66)]), Color("#96beb9"), dir)
		for z: float in [-17.03, -15.69]:
			var a := Vector3(side * 1.79, 1.56, z)
			var b := Vector3(side * 1.63, 2.48, z + (0.19 if z < -16 else -0.015))
			rod(a, b, 0.060 if z < -16 else 0.078, ENAMEL)
		var front := Vector3(side * 1.72, 1.72, -16.94)
		rod(front, front + Vector3(side * 0.43, 0.19, -0.07), 0.04, TYRE)
		_casting(front + Vector3(side * 0.46, 0.28, -0.07), Vector3(0.19, 0.36, 0.255), 0.084, 0.057, TYRE)
		_casting(front + Vector3(side * 0.46, 0.28, 0.054), Vector3(0.16, 0.28, 0.035), 0.014, 0.012, Color("#a3c5c1"))
		_casting(Vector3(side * 1.896, 1.23, -15.87), Vector3(0.075, 0.058, 0.24), 0.034, 0.020, TYRE)
		_casting(Vector3(side * 1.94, 0.66, -15.85), Vector3(0.40, 0.11, 0.77), 0.09, 0.035, INK)
		for x_offset: float in [0.01, 0.12]:
			block(Vector3(side * (1.96 + x_offset), 0.725, -15.85), Vector3(0.022, 0.013, 0.56), Color("#96a5a1"))
		_fender(side, -16.76)
		var door := Vector3(side * 1.926, 1.12, -16.23)
		for k in 3:
			var z := -0.15 + k * 0.11
			flat(PackedVector3Array([door + Vector3(0, -0.075, z), door + Vector3(0, 0.081, z - 0.08),
				door + Vector3(0, 0.081, z - 0.025), door + Vector3(0, -0.075, z + 0.055)]), IVORY, dir)
	# Rounded body-colored columns divide the rear and front glass from the side lights.
	for side: float in [-1.0, 1.0]:
		rod(Vector3(side * 1.51, 1.56, -15.43), Vector3(side * 1.42, 2.52, -15.49), 0.069, ENAMEL)
		rod(Vector3(side * 1.52, 1.57, -17.77), Vector3(side * 1.40, 2.50, -17.33), 0.070, ENAMEL)
		var a := Vector3(side * 0.22, 1.64, -17.811)
		rod(a, a + Vector3(side * 0.78, 0.15, 0.076), 0.022, INK, 6)
	Cast.coach(model(), [
		Vector4(1.68, 2.45, -17.36, -15.44), Vector4(1.78, 2.50, -17.47, -15.37),
		Vector4(1.79, 2.61, -17.48, -15.36), Vector4(1.70, 2.73, -17.38, -15.46),
		Vector4(1.49, 2.79, -17.22, -15.63)], 0.42, SUNLIT)
	_casting(Vector3(0, 2.797, -16.28), Vector3(1.02, 0.07, 0.67), 0.175, 0.027, Color("#cc7944"))
	for x: float in [-1.18, -0.89, 0.89, 1.18]:
		_casting(Vector3(x, 2.802, -16.34), Vector3(0.067, 0.047, 1.08), 0.029, 0.019, Color("#f6b56d"))
	for x: float in [-1.17, 1.17]:
		_casting(Vector3(x, 2.795, -16.99), Vector3(0.34, 0.10, 0.19), 0.081, 0.029, TYRE)
		_casting(Vector3(x, 2.852, -16.99), Vector3(0.28, 0.13, 0.153), 0.067, 0.046, GOLD)
		_casting(Vector3(x, 1.19, -17.98), Vector3(0.51, 0.24, 0.10), 0.042, 0.045, TYRE)
		_casting(Vector3(x, 1.19, -18.03), Vector3(0.423, 0.166, 0.055), 0.023, 0.023, IVORY)
	_casting(Vector3(0, 1.035, -18.005), Vector3(1.40, 0.31, 0.13), 0.057, 0.043, INK)
	for y: float in [0.97, 1.055, 1.14]:
		_casting(Vector3(0, y, -18.074), Vector3(1.12, 0.032, 0.034), 0.012, 0.009, Color("#9ca9a3"))
	_casting(Vector3(0, 0.742, -17.96), Vector3(3.64, 0.21, 0.36), 0.162, 0.063, INK)
	solid_box("TruckCab", Vector3(0, 1.30, -16.63), Vector3(3.82, 2.55, 2.88))


func _fender(side: float, z: float) -> void:
	var path: Array[Vector3] = []
	var radii: Array[Vector2] = []
	for i in 9:
		var a := -0.08 + i * (PI + 0.16) / 8.0
		path.append(Vector3(side * 1.84, 0.53 + 0.626 * sin(a), z + 0.64 * cos(a)))
		radii.append(Vector2(0.18, 0.075))
	Cast.sweep(model(), path, radii, PANEL, Vector3.RIGHT, 8)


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
