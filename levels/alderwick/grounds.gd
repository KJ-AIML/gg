@tool
extends "res://levels/alderwick/scenery.gd"


func _ready() -> void:
	_lawns_and_street()
	_loading_court()
	_gardens()
	bake_section()


func _lawns_and_street() -> void:
	block(Vector3(0, -0.225, -1), Vector3(120, 0.30, 96), Color("#9cbd78"))
	solid_box("MuseumAndGrounds", Vector3(0, -0.30, -1), Vector3(120, 0.60, 96))
	for i in range(-5, 6):
		block(Vector3(0, -0.081, i * 7.40 + 1.3), Vector3(120, 0.025, 3.70), Color("#a4c57e"))
	var road := Color("#677780")
	block(Vector3(0, -0.076, -22.3), Vector3(120, 0.12, 5.7), road)
	for x in range(-51, 54, 5):
		block(Vector3(x, -0.013, -22.25), Vector3(2.20, 0.016, 0.11), Color("#f6ce83"))
	for z: float in [-19.44, -25.16]:
		block(Vector3(0, -0.052, z), Vector3(120, 0.12, 0.20), Color("#b6baa5"))
	for z: float in [-18.74, -25.90]:
		block(Vector3(0, -0.067, z), Vector3(120, 0.12, 1.37), Color("#d8caa9"))
		for x in range(-32, 35, 2):
			block(Vector3(x * 1.18, -0.005, z), Vector3(0.024, 0.012, 1.32), Color("#bdb99f"))
	for col in 8:
		block(Vector3(11.8, -0.004, -19.94 - col * 0.66), Vector3(1.97, 0.02, 0.30), Color("#e8dbb7"))
	for x: float in [-20.5, 20.5]:
		block(Vector3(x, -0.067, 0), Vector3(1.64, 0.14, 37.8), Color("#d6c7a1"))
		for z in range(-17, 18, 2):
			block(Vector3(x, 0.006, z), Vector3(1.62, 0.012, 0.024), Color("#b5ad90"))


func _loading_court() -> void:
	block(Vector3(0, -0.069, -5.40), Vector3(32.65, 0.13, 3.00), Color("#beae8c"))
	var pavers: Array[Color] = [Color("#e8d8b4"), Color("#e6d5b1"), Color("#eddfbe")]
	for row in 2:
		for col in 16:
			block(Vector3(-15.30 + col * 2.04, -0.043, -4.71 - row * 1.46), Vector3(2.018, 0.088, 1.43), pavers[(col + row) % 3])
	block(Vector3(0, -0.066, -12.70), Vector3(6.30, 0.14, 12.00), Color("#c2bb9e"))
	block(Vector3(0, -0.052, -12.75), Vector3(5.96, 0.13, 12.14), Color("#c8c4b2"))
	for x: float in [-2.83, 2.83]:
		block(Vector3(x, 0.022, -12.54), Vector3(0.092, 0.024, 11.0), IVORY)
		for z in 10:
			var center := Vector3(x + signf(x) * 0.20, 0.022, -7.40 - z * 1.10)
			stroke(center - Vector3(0.13, 0, -0.11), center + Vector3(0.13, 0, -0.11), 0.10, Color("#e0ad57"))
	for z: float in [-5.05, -5.65, -6.19]:
		floor_mark(0, z, 1.01, 0.40, 0.033, TEAL)
	for x: float in [-3.85, 3.85]:
		column(Vector3(x, 0.08, -6.83), 0.15, 0.13, 0.10, INK, 8)
		column(Vector3(x, 0.35, -6.83), 0.10, 0.10, 0.57, GOLD, 8)
		column(Vector3(x, 0.50, -6.83), 0.104, 0.104, 0.10, DEEP, 8)
		oval(Vector3(x, 0.64, -6.83), Vector3(0.10, 0.08, 0.10), GOLD, 8)
	var sign_pos := Vector3(-5.65, 0, -7.70)
	block(sign_pos + Vector3.UP * 0.17, Vector3(0.80, 0.32, 0.49), LIMESTONE)
	block(sign_pos + Vector3.UP * 0.82, Vector3(0.11, 1.18, 0.12), DEEP)
	block(sign_pos + Vector3.UP * 1.40, Vector3(2.07, 0.55, 0.14), INK)
	block(sign_pos + Vector3(0, 1.69, 0), Vector3(2.11, 0.064, 0.16), BRASS)
	inscription("LOADING BAY", sign_pos + Vector3(-0.14, 1.405, 0.083), 0.32, IVORY)
	var arrow := sign_pos + Vector3(0.79, 1.41, 0.091)
	flat(PackedVector3Array([arrow + Vector3(-0.11, -0.14, 0), arrow + Vector3(0.11, 0, 0), arrow + Vector3(-0.11, 0.14, 0)]), GOLD, Vector3.BACK)


func _gardens() -> void:
	for x: float in [-13.65, 13.7]:
		var bed_z := -8.35
		block(Vector3(x, -0.025, bed_z), Vector3(4.56, 0.13, 1.47), Color("#d4c29a"))
		block(Vector3(x, 0.019, bed_z), Vector3(4.35, 0.08, 1.26), Color("#78966d"))
		for i in 5:
			var center := Vector3(x - 1.52 + i * 0.76, 0.44, bed_z)
			oval(center, Vector3(0.61, 0.47 + 0.05 * (i % 2), 0.57), Color("#628c65") if i % 2 else Color("#759965"), 9)
	var trees := [
		Vector3(-9.0, 0, -12.4), Vector3(10.0, 0, -12.0), Vector3(-17.8, 0, -8.1),
		Vector3(18.9, 0, -8.75), Vector3(-18.1, 0, 2.8), Vector3(18.3, 0, 5.6),
		Vector3(-12.5, 0, 12.5), Vector3(12.6, 0, 13.8), Vector3(-18.9, 0, -28.2),
		Vector3(-6.0, 0, -27.7), Vector3(6.7, 0, -28.4), Vector3(18.6, 0, -27.4),
	]
	for i in trees.size():
		_tree(trees[i], 0.85 + 0.11 * (i % 4), i % 2 == 0)
	for x: float in [-14.0, 8.2, 22.0]:
		_street_light(Vector3(x, 0, -18.13))
	for x: float in [-10.24, 11.6]:
		_bench(Vector3(x, 0, -7.45))
	# A few low shrubs and gold seedheads soften the immediate edge of the galleries.
	for p: Vector2 in [Vector2(-10.8, 10), Vector2(10.8, 10), Vector2(-6.7,-11.4), Vector2(6.7,-10.3), Vector2(-18.3, 8.7)]:
		var c := Vector3(p.x, 0.14, p.y)
		oval(c, Vector3(0.55, 0.26, 0.37), Color("#7f9d60"), 8)
		for i in 3:
			var pos := c + Vector3(-0.29 + i * 0.24, 0.16, -0.02 + (i % 2) * 0.2)
			rod(pos, pos + Vector3(0, 0.23, 0), 0.016, Color("#668363"), 5)
			oval(pos + Vector3(0, 0.24, 0), Vector3(0.077, 0.064, 0.077), GOLD, 6)


func _tree(center: Vector3, size: float, round_top: bool) -> void:
	var trunk := Color("#97764f")
	# A dark turf patch grounds the trunk even where the farthest shadows fall outside the camera.
	var soil := column(center + Vector3.UP * 0.006, 0.76 * size, 0.76 * size, 0.06, Color("#859b67"), 10)
	soil.scale.z *= 0.83
	column(center + Vector3.UP * 0.78 * size, 0.19 * size, 0.12 * size, 1.54 * size, trunk, 7)
	if round_top:
		rod(center + Vector3(0, 0.95, 0) * size, center + Vector3(0.40, 1.78, 0.03) * size, 0.10 * size, trunk, 6)
		oval(center + Vector3(-0.30, 2.13, 0.08) * size, Vector3(0.93, 0.91, 0.82) * size, Color("#5e9269"), 8)
		oval(center + Vector3(0.40, 1.99, 0.23) * size, Vector3(0.79, 0.71, 0.69) * size, Color("#7ca66d"), 8)
		oval(center + Vector3(0.16, 2.77, -0.11) * size, Vector3(0.81, 0.76, 0.79) * size, Color("#8aaf78"), 8)
	else:
		column(center + Vector3.UP * 1.83 * size, 1.03 * size, 0.20 * size, 1.54 * size, Color("#5f926e"), 7)
		column(center + Vector3.UP * 2.60 * size, 0.77 * size, 0.035 * size, 1.59 * size, Color("#81a877"), 7)


func _street_light(p: Vector3) -> void:
	column(p + Vector3.UP * 0.12, 0.21, 0.16, 0.22, DEEP)
	column(p + Vector3.UP * 1.40, 0.063, 0.053, 2.63, DEEP, 8)
	rod(p + Vector3(0, 2.66, 0), p + Vector3(0, 2.84, -0.43), 0.060, DEEP)
	block(p + Vector3(0, 2.84, -0.56), Vector3(0.37, 0.12, 0.52), INK)
	block(p + Vector3(0, 2.77, -0.56), Vector3(0.30, 0.06, 0.42), GOLD)


func _bench(p: Vector3) -> void:
	for x: float in [-0.69, 0.69]:
		block(p + Vector3(x, 0.25, 0), Vector3(0.11, 0.48, 0.40), DEEP)
		block(p + Vector3(x, 0.54, -0.19), Vector3(0.09, 0.69, 0.09), DEEP)
	for z: float in [-0.16, 0, 0.16]:
		block(p + Vector3(0, 0.48, z), Vector3(1.77, 0.074, 0.14), Color("#b78a5a"))
	block(p + Vector3(0, 0.77, -0.21), Vector3(1.76, 0.19, 0.079), Color("#ce9c69"))
