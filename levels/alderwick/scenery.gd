@tool
extends Node3D
## Shared construction tools for the museum's fixed set pieces.

const Geo = preload("res://art/geometry.gd")
const INK := Color("#253b40")
const DEEP := Color("#234d4c")
const TEAL := Color("#2d796d")
const MINT := Color("#94c7ad")
const IVORY := Color("#f5e9cd")
const LIMESTONE := Color("#dfcda9")
const BRASS := Color("#dea945")
const GOLD := Color("#f2c667")
const OXIDE := Color("#b96040")
const ORANGE := Color("#e97637")

var collision_body: StaticBody3D
var lettering: Font
var generated_meshes: Node3D


func model() -> Node3D:
	if generated_meshes == null:
		generated_meshes = Node3D.new()
		generated_meshes.name = "Model"
		add_child(generated_meshes)
	return generated_meshes


func block(center: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	return Geo.box(model(), center, dimensions, color)


func column(center: Vector3, lower: float, upper: float, height: float, color: Color, sides := 12) -> MeshInstance3D:
	return Geo.cylinder(model(), center, lower, upper, height, color, sides)


func oval(center: Vector3, radii: Vector3, color: Color, sides := 10) -> MeshInstance3D:
	return Geo.ellipsoid(model(), center, radii, color, sides, 5)


func rod(start: Vector3, finish: Vector3, radius: float, color: Color, sides := 8) -> MeshInstance3D:
	return Geo.beam(model(), start, finish, radius, color, sides)


func solid_box(part: String, center: Vector3, dimensions: Vector3, pitch := 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var node := add_shape(part, shape)
	node.position = center
	node.rotation.x = pitch


func add_shape(part: String, shape: Shape3D) -> CollisionShape3D:
	if collision_body == null:
		collision_body = StaticBody3D.new()
		collision_body.name = "WorldCollision"
		collision_body.collision_layer = 1
		collision_body.collision_mask = 0
		add_child(collision_body)
	var node := CollisionShape3D.new()
	node.name = part
	node.shape = shape
	collision_body.add_child(node, true)
	return node


func flat(points: PackedVector3Array, color: Color, normal := Vector3.UP) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Geo.surface(color))
	for i in range(1, points.size() - 1):
		var second := points[i]
		var third := points[i + 1]
		if (second - points[0]).cross(third - points[0]).dot(normal) > 0.0:
			second = points[i + 1]
			third = points[i]
		for point: Vector3 in [points[0], second, third]:
			tool.set_normal(normal)
			tool.set_uv(Vector2.ZERO)
			tool.add_vertex(point)
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	model().add_child(instance)
	return instance


func stroke(start: Vector3, finish: Vector3, width: float, color: Color) -> void:
	var direction := finish - start
	var across := Vector3(-direction.z, 0, direction.x).normalized() * width * 0.5
	flat(PackedVector3Array([start - across, start + across, finish + across, finish - across]), color)


func inscription(words: String, center: Vector3, em: float, color: Color, angles := Vector3.ZERO) -> Label3D:
	if lettering == null:
		var font_path := "res://assets/fonts/BarlowCondensed-Bold.ttf"
		if ResourceLoader.exists(font_path):
			lettering = load(font_path) as Font
	var text := Label3D.new()
	text.name = "Inscription"
	text.text = words
	text.font = lettering if lettering != null else ThemeDB.fallback_font
	text.font_size = 72
	text.pixel_size = em / 72.0
	text.modulate = color
	text.outline_size = 0
	text.double_sided = true
	text.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	text.position = center
	text.rotation = angles
	add_child(text)
	return text


func floor_mark(x: float, z: float, width: float, length: float, y: float, color: Color) -> void:
	var tip := Vector3(x, y, z - length * 0.5)
	var left := Vector3(x - width * 0.5, y, z + length * 0.5)
	var right := Vector3(x + width * 0.5, y, z + length * 0.5)
	stroke(left, tip, length * 0.34, color)
	stroke(tip, right, length * 0.34, color)


## Batch only this builder's generated meshes so editor-authored additions stay editable.
func bake_section() -> void:
	if generated_meshes != null:
		Geo.batch_static(generated_meshes)
