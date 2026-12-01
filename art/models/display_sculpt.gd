@tool
extends RefCounted

## Painted facets share one surface, including the faces inside rims and dishes.
static var _paint: StandardMaterial3D
var _surface := SurfaceTool.new()


func _init() -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func triangle(a: Vector3, b: Vector3, c: Vector3, paint: Color) -> void:
	var normal := (b - a).cross(c - a).normalized()
	_surface.set_normal(normal)
	_surface.set_color(paint)
	_surface.add_vertex(a)
	_surface.add_vertex(c)
	_surface.add_vertex(b)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, paint: Color) -> void:
	triangle(a, b, c, paint)
	triangle(a, c, d, paint)


static func ring(at: Vector3, radii: Vector2, sides: int, phase: float = 0.0) -> PackedVector3Array:
	var rim := PackedVector3Array()
	for i in sides:
		var angle := phase + TAU * i / sides
		rim.append(at + Vector3(cos(angle) * radii.x, 0, sin(angle) * radii.y))
	return rim


func band(lower: PackedVector3Array, upper: PackedVector3Array, palette: Array[Color]) -> void:
	for i in lower.size():
		var j := (i + 1) % lower.size()
		quad(lower[i], upper[i], upper[j], lower[j], palette[i % palette.size()])


func cap(rim: PackedVector3Array, center: Vector3, paint: Color, top := true) -> void:
	for i in rim.size():
		var j := (i + 1) % rim.size()
		if top:
			triangle(center, rim[j], rim[i], paint)
		else:
			triangle(center, rim[i], rim[j], paint)


func finish(parent: Node3D, title: String) -> void:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.83
	var model := MeshInstance3D.new()
	model.name = title
	model.mesh = _surface.commit()
	model.material_override = _paint
	parent.add_child(model)
