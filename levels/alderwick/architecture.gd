@tool
extends "res://levels/alderwick/scenery.gd"

const OCEAN := Color("#446d78")
const PAPER := Color("#fff1cc")
const MULBERRY := Color("#814f53")

var _entry_materials: Array[StandardMaterial3D] = []
var _entry_legend: Label3D
var _entry_opacity := 1.0


func _ready() -> void:
	_shell()
	_entry()
	_gallery_sign(-12.08, -3.78, 1.34, 3.1, "EARTH STUDIES", DEEP)
	_gallery_sign(11.91, -3.78, 1.34, 2.62, "THE SALON", MULBERRY)
	_gallery_sign(-5.38, 8.20, 1.00, 3.44, "ORBIT GALLERY", Color("#405875"))
	_mineral_chart(-15.16)
	_mineral_chart(-9.08)
	_art_panel(9.11, 0)
	_art_panel(14.53, 1)
	_field_window(-5.79)
	_field_window(5.79)
	_star_chart(5.35, 8.17)
	_banner(-7.84, 5.65, Color("#588b73"), 0)
	_banner(7.78, 5.65, MULBERRY, 1)
	for x: float in [-15.45, 15.46]:
		_planter(Vector3(x, 0, -3.17))
	for x: float in [-7.50, 7.48]:
		_planter(Vector3(x, 0, 15.45))
	bake_section()


func _shell() -> void:
	for ends: Vector2 in [Vector2(-16.0, -2.85), Vector2(2.85, 16.0)]:
		_wall_z(ends.x, ends.y, -4.0, 1.58, LIMESTONE)
	for ends: Vector2 in [Vector2(-16.0, -8.0), Vector2(8.0, 16.0)]:
		_wall_z(ends.x, ends.y, 8.0, 0.43, Color("#d8c299"))
	for ends: Vector2 in [Vector2(-8.0, -2.88), Vector2(2.88, 8.0)]:
		_wall_z(ends.x, ends.y, 8.0, 1.21, Color("#a3b7b1"))
	_wall_z(-8.0, 8.0, 16.0, 0.41, Color("#98a9ae"))
	_wall_x(-16.0, -4.0, 8.0, 1.26, Color("#d8c6a5"))
	_wall_x(16.0, -4.0, 8.0, 0.58, Color("#dec49f"))
	for x: float in [-8.0, 8.0]:
		_wall_x(x, -4.0, 0.0, 1.16, LIMESTONE)
		_wall_x(x, 5.4, 8.0, 0.67, LIMESTONE)
		_wall_x(x, 8.0, 16.0, 0.64 if x > 0.0 else 0.91, Color("#a2b3b0"))
	for x: float in [-16.0, -8.0, 8.0, 16.0]:
		_pilaster(x, -4.0, 1.76)
		_pilaster(x, 8.0, 0.73)
	for x: float in [-8.0, 8.0]:
		_pilaster(x, 0, 1.28)
		_pilaster(x, 5.4, 0.82)
		_pilaster(x, 16.0, 0.60)
	# Flush stone thresholds make each gallery entrance legible in the cutaway.
	for x: float in [-8.0, 8.0]:
		block(Vector3(x, 0.012, 2.7), Vector3(0.31, 0.025, 5.25), Color("#d3bd90"))
	block(Vector3(0, 0.012, 8), Vector3(5.6, 0.025, 0.30), Color("#c0aa79"))


func _wall_z(x1: float, x2: float, z: float, h: float, stone: Color) -> void:
	var x := (x1 + x2) * 0.5
	var length := x2 - x1
	block(Vector3(x, h * 0.5, z), Vector3(length, h, 0.26), stone)
	block(Vector3(x, 0.082, z), Vector3(length, 0.164, 0.32), DEEP)
	block(Vector3(x, h - 0.005, z), Vector3(length, 0.105, 0.34), IVORY)
	block(Vector3(x, h - 0.093, z), Vector3(length, 0.045, 0.29), Color("#b8996c"))
	solid_box("GalleryWall", Vector3(x, h * 0.5, z), Vector3(length, h, 0.28))


func _wall_x(x: float, z1: float, z2: float, h: float, stone: Color) -> void:
	var z := (z1 + z2) * 0.5
	var length := z2 - z1
	block(Vector3(x, h * 0.5, z), Vector3(0.26, h, length), stone)
	block(Vector3(x, 0.082, z), Vector3(0.32, 0.164, length), DEEP)
	block(Vector3(x, h - 0.005, z), Vector3(0.34, 0.105, length), IVORY)
	block(Vector3(x, h - 0.093, z), Vector3(0.29, 0.045, length), Color("#b8996c"))
	solid_box("GalleryWall", Vector3(x, h * 0.5, z), Vector3(0.28, h, length))


func _pilaster(x: float, z: float, h: float) -> void:
	block(Vector3(x, 0.16, z), Vector3(0.55, 0.32, 0.53), Color("#b8a884"))
	block(Vector3(x, h * 0.52, z), Vector3(0.41, h, 0.41), IVORY)
	block(Vector3(x, h - 0.07, z), Vector3(0.48, 0.09, 0.48), LIMESTONE)
	block(Vector3(x, h + 0.025, z), Vector3(0.62, 0.13, 0.58), IVORY)


func _entry() -> void:
	for x: float in [-3.02, 3.02]:
		block(Vector3(x, 0.15, -4), Vector3(0.68, 0.30, 0.70), DEEP)
		block(Vector3(x, 1.24, -4), Vector3(0.44, 2.24, 0.45), IVORY)
		for offset: float in [-0.105, 0.105]:
			block(Vector3(x + offset, 1.19, -3.766), Vector3(0.026, 1.61, 0.025), LIMESTONE)
		block(Vector3(x, 2.16, -4), Vector3(0.60, 0.12, 0.58), BRASS)
		block(Vector3(x, 2.28, -4), Vector3(0.67, 0.13, 0.68), IVORY)
		solid_box("PorticoPier", Vector3(x, 1.1, -4.0), Vector3(0.44, 2.2, 0.46))
	_movable_span(block(Vector3(0, 2.39, -4.0), Vector3(6.70, 0.37, 0.43), INK))
	_movable_span(block(Vector3(0, 2.62, -4.0), Vector3(6.90, 0.12, 0.56), Color("#e7b760")))
	_movable_span(block(Vector3(0, 2.195, -4.0), Vector3(6.55, 0.048, 0.46), BRASS))
	_entry_legend = inscription("ALDERWICK  MUSEUM", Vector3(0, 2.407, -3.768), 0.42, PAPER)
	for x: float in [-2.68, 2.68]:
		var p := Vector3(x, 2.41, -3.762)
		_movable_span(flat(PackedVector3Array([p + Vector3(-0.10, 0, 0), p + Vector3(0, 0.10, 0),
				p + Vector3(0.10, 0, 0), p + Vector3(0, -0.10, 0)]), GOLD, Vector3.BACK))
	block(Vector3(0, 0.01, -4), Vector3(5.65, 0.026, 0.30), Color("#b2a081"))


func _movable_span(part: MeshInstance3D) -> void:
	# Keep the lintel independent of the static wall mesh and its shared palette.
	part.reparent(self, false)
	var material := part.get_active_material(0).duplicate() as StandardMaterial3D
	part.material_override = material
	_entry_materials.append(material)


func _entry_overlap(center: Vector3, extent: float, toward_camera: Vector3) -> float:
	var depth_z := -4.0 - center.z
	var crossing := center + toward_camera * (depth_z / toward_camera.z)
	var behind := smoothstep(-0.4 - extent * 0.65, 0.03, depth_z)
	var height := absf(crossing.y - 2.41)
	var width := absf(crossing.x)
	return behind * (1.0 - smoothstep(extent * 0.48, extent + 0.5, height)) * (1.0 - smoothstep(3.0, 3.35 + extent * 0.5, width))


func clear_view(foot: Vector3, toward_camera: Vector3, delta: float,
		cargo_center := Vector3.ZERO, cargo_extent := 0.0) -> void:
	if toward_camera.z < 0.01:
		return
	var overlap := _entry_overlap(foot + Vector3.UP * 1.08, 0.98, toward_camera)
	if cargo_extent > 0.0:
		overlap = maxf(overlap, _entry_overlap(cargo_center, cargo_extent, toward_camera))
	var opacity := lerpf(1.0, 0.12, overlap)
	var next := move_toward(_entry_opacity, opacity, delta * 8.0)
	if is_equal_approx(next, _entry_opacity):
		return
	_entry_opacity = next
	var faded := next < 0.999
	for material in _entry_materials:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if faded else BaseMaterial3D.TRANSPARENCY_DISABLED
		material.albedo_color.a = next
	_entry_legend.alpha_cut = Label3D.ALPHA_CUT_DISABLED if faded else Label3D.ALPHA_CUT_DISCARD
	_entry_legend.modulate.a = next


func _gallery_sign(x: float, z: float, h: float, width: float, words: String, color: Color) -> void:
	block(Vector3(x, h, z), Vector3(width + 0.09, 0.40, 0.073), BRASS)
	block(Vector3(x, h, z + 0.044), Vector3(width, 0.315, 0.040), color)
	inscription(words, Vector3(x, h + 0.004, z + 0.070), 0.33, Color("#fff1cf"))


func _field_window(x: float) -> void:
	var z := -3.835
	block(Vector3(x, 0.94, z), Vector3(3.39, 0.94, 0.075), IVORY)
	block(Vector3(x, 0.94, z + 0.045), Vector3(3.26, 0.81, 0.03), Color("#8ca4a1"))
	block(Vector3(x, 0.93, z + 0.068), Vector3(3.15, 0.68, 0.032), Color("#b5d2ca"))
	var pane := Vector3(x, 0.96, z + 0.087)
	for offset: float in [-1.03, 0.25, 0.9]:
		var c := pane + Vector3(offset, 0, 0)
		flat(PackedVector3Array([c + Vector3(-0.37, -0.29, 0), c + Vector3(0.09, 0.29, 0), c + Vector3(0.31, 0.29, 0), c + Vector3(-0.15, -0.29, 0)]), Color("#d7e4d7"), Vector3.BACK)
	for offset: float in [-1.56, -0.54, 0.54, 1.56]:
		block(Vector3(x + offset, 0.94, z + 0.097), Vector3(0.052, 0.76, 0.038), IVORY)
	block(Vector3(x, 0.60, z + 0.11), Vector3(3.38, 0.085, 0.18), IVORY)


func _mineral_chart(x: float) -> void:
	var z := -3.82
	block(Vector3(x, 0.99, z), Vector3(1.16, 0.86, 0.08), DEEP)
	block(Vector3(x, 0.99, z + 0.05), Vector3(1.06, 0.76, 0.036), Color("#eddfb8"))
	var center := Vector3(x - 0.09, 1.03, z + 0.075)
	for i in 3:
		var dx := -0.24 + i * 0.21
		var p := center + Vector3(dx, 0, 0)
		var height := 0.11 + 0.047 * ((i + 2) % 3)
		flat(PackedVector3Array([p + Vector3(-0.09, -0.17, 0), p + Vector3(-0.088, height, 0), p + Vector3(0, height + 0.10, 0), p + Vector3(0.09, height, 0), p + Vector3(0.07, -0.17, 0)]), Color("#5b8a77") if i != 1 else Color("#b77e52"), Vector3.BACK)
	for i in 2:
		block(Vector3(x, 0.73 + 0.05 * i, z + 0.07), Vector3(0.52 - 0.10 * i, 0.016, 0.016), Color("#947952"))


func _art_panel(x: float, style: int) -> void:
	var z := -3.82
	var y := 0.99
	block(Vector3(x, y, z), Vector3(1.58, 0.98, 0.10), Color("#684f43"))
	block(Vector3(x, y, z + 0.061), Vector3(1.47, 0.87, 0.050), BRASS)
	block(Vector3(x, y, z + 0.096), Vector3(1.38, 0.78, 0.036), IVORY)
	var p := Vector3(x, y, z + 0.126)
	if style == 0:
		block(p, Vector3(1.20, 0.62, 0.015), Color("#b4c5b2"))
		var sun := column(p + Vector3(0.27, 0.10, 0.015), 0.13, 0.13, 0.013, Color("#df9c58"))
		sun.rotation.x = PI * 0.5
		flat(PackedVector3Array([p + Vector3(-0.6, -0.30, 0.02), p + Vector3(-0.31, 0.078, 0.02), p + Vector3(-0.10, -0.035, 0.02), p + Vector3(0.10, 0.10, 0.02), p + Vector3(0.58, -0.30, 0.02)]), Color("#628579"), Vector3.BACK)
		flat(PackedVector3Array([p + Vector3(-0.59, -0.30, 0.03), p + Vector3(-0.02, -0.07, 0.03), p + Vector3(0.59, -0.23, 0.03), p + Vector3(0.59, -0.30, 0.03)]), Color("#406b6b"), Vector3.BACK)
	else:
		block(p, Vector3(1.20, 0.62, 0.015), Color("#e9c89b"))
		var disk := column(p + Vector3(-0.13, 0.06, 0.018), 0.20, 0.20, 0.014, Color("#c17452"), 16)
		disk.rotation.x = PI * 0.5
		block(p + Vector3(0.15, -0.14, 0.026), Vector3(0.70, 0.11, 0.019), Color("#5e7379"))
		block(p + Vector3(0.23, 0.05, 0.030), Vector3(0.18, 0.29, 0.017), Color("#856367"))
		block(p + Vector3(-0.35, -0.22, 0.036), Vector3(0.40, 0.07, 0.017), Color("#638c79"))


func _star_chart(x: float, z: float) -> void:
	block(Vector3(x, 0.75, z), Vector3(2.48, 0.75, 0.065), BRASS)
	block(Vector3(x, 0.75, z + 0.043), Vector3(2.39, 0.65, 0.035), Color("#344b65"))
	var stars := [Vector2(-1.0, -0.03), Vector2(-0.49, 0.18), Vector2(-0.14, -0.13), Vector2(0.40, 0.05), Vector2(0.84, -0.04)]
	for i in stars.size():
		var a: Vector2 = stars[i]
		var v := Vector3(x + a.x, 0.75 + a.y, z + 0.073)
		oval(v, Vector3(0.042, 0.042, 0.017), GOLD)
		if i + 1 < stars.size():
			var b: Vector2 = stars[i + 1]
			rod(v, Vector3(x + b.x, 0.75 + b.y, z + 0.073), 0.012, Color("#9aaeb5"), 5)


func _banner(x: float, z: float, color: Color, style: int) -> void:
	column(Vector3(x, 0.10, z), 0.17, 0.11, 0.16, INK)
	rod(Vector3(x, 0.12, z), Vector3(x, 1.83, z), 0.043, BRASS)
	var sign_dir := -1.0 if x < 0 else 1.0
	var ctr := x + sign_dir * 0.43
	rod(Vector3(x, 1.76, z), Vector3(x + sign_dir * 0.93, 1.76, z), 0.04, DEEP)
	var left := ctr - 0.34
	var right := ctr + 0.34
	flat(PackedVector3Array([Vector3(left, 1.71, z), Vector3(right, 1.71, z), Vector3(right, 0.95, z), Vector3(ctr, 0.80, z), Vector3(left, 0.95, z)]), color, Vector3.BACK)
	var p := Vector3(ctr, 1.30, z + 0.009)
	if style == 0:
		flat(PackedVector3Array([p + Vector3(-0.18, -0.13, 0), p + Vector3(-0.02, 0.14, 0), p + Vector3(0.16, -0.13, 0)]), GOLD, Vector3.BACK)
	else:
		flat(PackedVector3Array([p + Vector3(-0.14, 0, 0), p + Vector3(0, 0.16, 0), p + Vector3(0.14, 0, 0), p + Vector3(0, -0.16, 0)]), GOLD, Vector3.BACK)


func _planter(base: Vector3) -> void:
	column(base + Vector3.UP * 0.24, 0.27, 0.36, 0.45, Color("#b77c55"), 8)
	column(base + Vector3.UP * 0.465, 0.37, 0.37, 0.07, Color("#d99e6b"), 8)
	column(base + Vector3.UP * 0.505, 0.30, 0.30, 0.028, Color("#645a47"), 8)
	for i in 6:
		var a := TAU * i / 6.0
		var middle := base + Vector3(0.14 * cos(a), 0.69 + 0.05 * (i % 2), 0.14 * sin(a))
		var tip := base + Vector3(0.39 * cos(a), 0.84 + 0.08 * (i % 2), 0.39 * sin(a))
		var right := Vector3(-sin(a), 0, cos(a)) * 0.13
		var color := Color("#578c72") if i % 2 == 0 else Color("#769e77")
		flat(PackedVector3Array([base + Vector3.UP * 0.51, middle + right, tip, middle - right]), color)
