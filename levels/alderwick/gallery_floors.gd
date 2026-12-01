@tool
extends "res://levels/alderwick/scenery.gd"

const EARTH_STANDS := [
	Vector2(-13.8, -2.0), Vector2(-10.4, -2.0), Vector2(-14.5, 2.0),
	Vector2(-10.3, 2.2), Vector2(-14.2, 5.8), Vector2(-10.5, 5.9),
]
const SALON_STANDS := [
	Vector2(10.3, -2.0), Vector2(14.0, -2.0), Vector2(10.4, 2.2),
	Vector2(14.1, 2.2), Vector2(10.3, 5.8), Vector2(14.1, 5.8),
]
const SPACE_STANDS := [
	Vector2(-5.8, 10.4), Vector2(-0.5, 10.5), Vector2(5.4, 10.5),
	Vector2(-5.6, 14.0), Vector2(0.2, 14.0), Vector2(5.4, 14.0),
]


func _ready() -> void:
	_limestone_floor()
	_earth_floor()
	_salon_floor()
	_planetarium()
	_fossil_display()
	for place: Vector2 in EARTH_STANDS:
		_pedestal(place, Color("#598778"), Color("#eaddb1"))
	for place: Vector2 in SALON_STANDS:
		_pedestal(place, Color("#994f49"), Color("#f1dfbf"))
	for place: Vector2 in SPACE_STANDS:
		_pedestal(place, Color("#3d5673"), Color("#bed1d2"))
	for place: Vector2 in [Vector2(-5.8, -2.0), Vector2(5.8, -2.0)]:
		_pedestal(place, DEEP, IVORY)
	bake_section()


func _limestone_floor() -> void:
	block(Vector3(0, -0.13, 2), Vector3(16.05, 0.24, 12.05), Color("#c8b99f"))
	var shades: Array[Color] = [Color("#f5edd7"), Color("#f3e8d0"), Color("#f3ead6"), Color("#efe4cd")]
	for row in 6:
		for col in 8:
			var tile := shades[(col * 7 + row * 13 + row * col) % shades.size()]
			block(Vector3(-7 + col * 2, -0.027, -3 + row * 2), Vector3(1.985, 0.054, 1.985), tile)
	for x: float in [-7.78, 7.78]:
		for z: float in [-2.05, 6.68]:
			block(Vector3(x, 0.005, z), Vector3(0.106, 0.012, 2.45), DEEP)
	for z: float in [-3.67, 7.7]:
		for x: float in [-5.18, 5.18]:
			block(Vector3(x, 0.005, z), Vector3(4.75, 0.012, 0.086), DEEP)
	# A central compass rose is revealed as the last front exhibits leave.
	for end: Vector2 in [Vector2(4.7, 6.75), Vector2(-4.7, 6.75)]:
		var mid := Vector3(end.x, 0.016, end.y)
		flat(PackedVector3Array([mid + Vector3(-0.34, 0, 0), mid + Vector3(0, 0, -0.16), mid + Vector3(0.34, 0, 0), mid + Vector3(0, 0, 0.16)]), Color("#bc9d60"))
	for z: float in [-3.4, -2.85]:
		floor_mark(0, z, 1.05, 0.34, 0.021, Color("#84a79a"))


func _earth_floor() -> void:
	block(Vector3(-12.0, -0.115, 2.0), Vector3(8, 0.22, 12), Color("#89a78f"))
	for row in 8:
		for col in 5:
			var center := Vector3(-15.2 + 1.6 * col, -0.026, -3.25 + 1.5 * row)
			var tint := Color("#c1d4ae") if (col + row) % 2 == 0 else Color("#a9c6a5")
			block(center, Vector3(1.588, 0.052, 1.488), tint)
	for row in 4:
		for col in 2:
			var pos := Vector3(-13.6 + col * 3.2, 0.014, -2.5 + row * 3.0)
			flat(PackedVector3Array([pos + Vector3(-0.14, 0, 0), pos + Vector3(0, 0, -0.14), pos + Vector3(0.14, 0, 0), pos + Vector3(0, 0, 0.14)]), Color("#6c9985"))


func _salon_floor() -> void:
	block(Vector3(12, -0.115, 2), Vector3(8, 0.22, 12), Color("#a16e51"))
	var timber: Array[Color] = [Color("#d5a476"), Color("#ddb083"), Color("#d29c6e"), Color("#e0b186"), Color("#d9a477")]
	for row in 24:
		var left := 8.0
		var joint: float = 8.0 + [1.10, 2.05, 2.78][row % 3]
		var board := 0
		while left < 15.995:
			var right := minf(16.0, joint)
			var center := Vector3((left + right) * 0.5, -0.023, -3.75 + 0.5 * row)
			block(center, Vector3(right - left - 0.014, 0.046, 0.491), timber[(row * 3 + board * 2) % timber.size()])
			left = right
			joint += 2.94
			board += 1
	block(Vector3(12.17, 0.012, 2.1), Vector3(1.26, 0.026, 9.22), Color("#915455"))
	for x: float in [11.67, 12.67]:
		block(Vector3(x, 0.028, 2.1), Vector3(0.034, 0.007, 8.94), Color("#ddb77b"))
	for z: float in [-2.39, 6.59]:
		block(Vector3(12.17, 0.028, z), Vector3(1.03, 0.007, 0.034), Color("#ddb77b"))


func _planetarium() -> void:
	var navy := Color("#26394f")
	block(Vector3(0, -0.115, 12), Vector3(16, 0.23, 8), navy)
	var center := Vector2(-0.15, 12.2)
	for i in 3:
		var rx := 2.2 + i * 1.95
		var rz := 0.93 + i * 0.78
		for j in 48:
			var a := TAU * j / 48.0
			var b := TAU * (j + 1) / 48.0
			var p := Vector3(center.x + rx * cos(a), 0.012, center.y + rz * sin(a))
			var q := Vector3(center.x + rx * cos(b), 0.012, center.y + rz * sin(b))
			stroke(p, q, 0.036, Color("#566c82"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 49171
	for i in 39:
		var center_star := Vector3(rng.randf_range(-7.4, 7.4), 0.024, rng.randf_range(8.5, 15.55))
		var radius := rng.randf_range(0.045, 0.12)
		var color := Color("#e1bc78") if i % 3 == 0 else Color("#9cb6c6")
		flat(PackedVector3Array([center_star + Vector3(-radius, 0, 0), center_star + Vector3(0, 0, -radius * 1.45), center_star + Vector3(radius, 0, 0), center_star + Vector3(0, 0, radius * 1.45)]), color)
		if i % 8 == 0:
			stroke(center_star + Vector3(-0.2, 0.003, 0), center_star + Vector3(0.2, 0.003, 0), 0.027, color)
			stroke(center_star + Vector3(0, 0.003, -0.24), center_star + Vector3(0, 0.003, 0.24), 0.027, color)


func _octagon(w: float, d: float, y: float) -> PackedVector3Array:
	var cut_x := w * 0.36
	var cut_z := d * 0.47
	var points := PackedVector3Array()
	for p: Vector2 in [
		Vector2(-w + cut_x, -d), Vector2(w - cut_x, -d), Vector2(w, -d + cut_z),
		Vector2(w, d - cut_z), Vector2(w - cut_x, d), Vector2(-w + cut_x, d),
		Vector2(-w, d - cut_z), Vector2(-w, -d + cut_z),
	]:
		points.append(Vector3(p.x, y, p.y + 2.0))
	return points


func _fossil_display() -> void:
	var foot := _octagon(5.1, 3.08, -0.025)
	var top := _octagon(4.80, 2.80, 0.12)
	for i in 8:
		var j := (i + 1) % 8
		var normal := (top[j] - top[i]).cross(foot[i] - top[i]).normalized()
		if normal.y < 0:
			normal = -normal
		flat(PackedVector3Array([foot[i], foot[j], top[j], top[i]]), DEEP, normal)
	flat(top, Color("#214f4d"))
	flat(_octagon(4.70, 2.70, 0.123), Color("#c0a96a"))
	flat(_octagon(4.65, 2.65, 0.126), Color("#3b8675"))
	var collider := ConvexPolygonShape3D.new()
	var hull := foot.duplicate()
	hull.append_array(top)
	collider.points = hull
	add_shape("BeveledFossilDisplay", collider)
	var rope_color := Color("#ac5944")
	for x: float in [-3.5, 3.5]:
		for z: float in [-0.60, 4.60]:
			var post_x := x + signf(x) * 0.43
			var post_z := z + signf(z - 2.0) * 0.25
			var a := Vector3(post_x, 0, post_z)
			var b := Vector3(signf(x) * 1.88, 0, post_z)
			_stanchion(a)
			_stanchion(b)
			var middle := (a + b) * 0.5 + Vector3.UP * 0.48
			rod(a + Vector3.UP * 0.64, middle, 0.031, rope_color)
			rod(middle, b + Vector3.UP * 0.64, 0.031, rope_color)
	# The catalogue plaque sits off the player's central approach.
	var plaque := block(Vector3(-4.42, 0.35, 4.46), Vector3(0.75, 0.055, 0.45), BRASS)
	plaque.rotation.x = -0.24
	var print_face := block(Vector3(-4.42, 0.38, 4.47), Vector3(0.65, 0.026, 0.35), IVORY)
	print_face.rotation.x = -0.24
	rod(Vector3(-4.42, 0.04, 4.46), Vector3(-4.42, 0.35, 4.46), 0.048, INK)
	for i in 3:
		block(Vector3(-4.51 + i * 0.02, 0.397 + i * 0.01, 4.42 + i * 0.045), Vector3(0.29 - i * 0.045, 0.008, 0.012), TEAL)


func _stanchion(p: Vector3) -> void:
	column(p + Vector3.UP * 0.065, 0.16, 0.10, 0.10, BRASS)
	column(p + Vector3.UP * 0.36, 0.036, 0.036, 0.55, BRASS, 8)
	oval(p + Vector3.UP * 0.68, Vector3.ONE * 0.085, GOLD, 8)


func _pedestal(at: Vector2, enamel: Color, cap: Color) -> void:
	var p := Vector3(at.x, 0, at.y)
	block(p + Vector3.UP * 0.080, Vector3(1.06, 0.16, 1.02), INK)
	block(p + Vector3.UP * 0.375, Vector3(0.98, 0.48, 0.96), enamel)
	block(p + Vector3.UP * 0.63, Vector3(1.00, 0.07, 0.98), BRASS)
	block(p + Vector3.UP * 0.71, Vector3(1.12, 0.14, 1.08), cap)
	block(p + Vector3(0, 0.425, 0.49), Vector3(0.43, 0.15, 0.022), Color("#ebd99f"))
	block(p + Vector3(-0.055, 0.43, 0.504), Vector3(0.17, 0.023, 0.012), Color("#566854"))
	solid_box("ExhibitPedestal", p + Vector3.UP * 0.39, Vector3(1.08, 0.78, 1.04))
