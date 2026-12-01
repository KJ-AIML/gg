@tool
extends RefCounted

const Geo = preload("res://art/geometry.gd")


static func group(parent: Node3D, at: Vector3 = Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


static func taper(parent: Node3D, a: Vector3, b: Vector3, r_a: float, r_b: float, color: Color, sides: int = 8) -> MeshInstance3D:
	var axis := b - a
	var body: MeshInstance3D = Geo.cylinder(parent, (a + b) * 0.5, r_a, r_b, axis.length(), color, sides)
	var y_axis := axis.normalized()
	var reference := Vector3.RIGHT if absf(y_axis.x) < 0.9 else Vector3.FORWARD
	var z_axis := reference.cross(y_axis).normalized()
	var x_axis := y_axis.cross(z_axis)
	var dimensions := body.scale
	body.basis = Basis(x_axis * dimensions.x, y_axis * dimensions.y, z_axis * dimensions.z)
	return body


static func ring(parent: Node3D, at: Vector3, radius: float, tube: float, color: Color, angles: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - tube
	mesh.outer_radius = radius + tube
	mesh.rings = 28
	mesh.ring_segments = 6
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Geo.surface(color)
	node.position = at
	node.rotation_degrees = angles
	parent.add_child(node)
	return node


## Extrudes a hand-drawn silhouette in the XY plane; +Z is its display face.
static func plate(parent: Node3D, outline: Array[Vector2], z: float, depth: float, color: Color) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var packed := PackedVector2Array(outline)
	var faces := Geometry2D.triangulate_polygon(packed)
	var winding := -1.0 if Geometry2D.is_polygon_clockwise(packed) else 1.0
	for index in range(0, faces.size(), 3):
		var p := outline[faces[index]]
		var q := outline[faces[index + 1]]
		var r := outline[faces[index + 2]]
		for side: float in [-1.0, 1.0]:
			var plane := z + side * depth * 0.5
			_triangle(surface, Vector3(p.x, p.y, plane), Vector3(q.x, q.y, plane), Vector3(r.x, r.y, plane), Vector3.BACK * side)
	for index in range(outline.size()):
		var a := outline[index]
		var b := outline[(index + 1) % outline.size()]
		var normal := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized() * winding
		var af := Vector3(a.x, a.y, z + depth * 0.5)
		var bf := Vector3(b.x, b.y, z + depth * 0.5)
		var ab := Vector3(a.x, a.y, z - depth * 0.5)
		var bb := Vector3(b.x, b.y, z - depth * 0.5)
		_triangle(surface, af, bf, bb, normal)
		_triangle(surface, af, bb, ab, normal)
	var node := MeshInstance3D.new()
	node.mesh = surface.commit()
	node.material_override = Geo.surface(color)
	parent.add_child(node)
	return node


static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	surface.set_normal(normal)
	surface.add_vertex(a)
	if (b - a).cross(c - a).dot(normal) > 0.0:
		surface.set_normal(normal)
		surface.add_vertex(c)
		surface.set_normal(normal)
		surface.add_vertex(b)
	else:
		surface.set_normal(normal)
		surface.add_vertex(b)
		surface.set_normal(normal)
		surface.add_vertex(c)
