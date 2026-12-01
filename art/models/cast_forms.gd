@tool
extends RefCounted
## Profile lofts used for the museum's carved specimens, cast metal and coachwork.

static var paint: StandardMaterial3D


## The first radius follows the supplied reference; the second is perpendicular to it.
static func sweep(parent: Node3D, path: Array[Vector3], radii: Array[Vector2], tint: Color,
		reference := Vector3.BACK, sides := 10) -> MeshInstance3D:
	var rings: Array[PackedVector3Array] = []
	for i in path.size():
		var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]).normalized()
		var guide := reference if absf(tangent.dot(reference)) < 0.985 else Vector3.RIGHT
		if absf(tangent.dot(guide)) > 0.985:
			guide = Vector3.UP
		var u := (guide - tangent * guide.dot(tangent)).normalized()
		var v := u.cross(tangent).normalized()
		var ring := PackedVector3Array()
		for j in sides:
			var angle := TAU * j / sides
			ring.append(path[i] + u * (radii[i].x * cos(angle)) + v * (radii[i].y * sin(angle)))
		rings.append(ring)
	return _loft(parent, rings, path, tint)


## Each deck section gives half-width, elevation, minimum Z and maximum Z.
static func coach(parent: Node3D, sections: Array[Vector4], corner: float, tint: Color) -> MeshInstance3D:
	var rings: Array[PackedVector3Array] = []
	var centers: Array[Vector3] = []
	for spec: Vector4 in sections:
		var z := (spec.z + spec.w) * 0.5
		var radius := minf(corner, minf(spec.x, (spec.w - spec.z) * 0.5) * 0.93)
		var ring := PackedVector3Array()
		for arc in 4:
			var x_dir := 1 if arc == 0 or arc == 3 else -1
			var z_dir := 1 if arc < 2 else -1
			var c := Vector3(x_dir * (spec.x - radius), spec.y, (spec.w - radius) if z_dir > 0 else (spec.z + radius))
			for j in 5:
				var a := (arc + j / 4.0) * PI * 0.5
				ring.append(c + Vector3(cos(a) * radius, 0, sin(a) * radius))
		rings.append(ring)
		centers.append(Vector3(0, spec.y, z))
	return _loft(parent, rings, centers, tint)


static func bevel_box(parent: Node3D, center: Vector3, size: Vector3, corner: float, bevel: float,
		tint: Color) -> MeshInstance3D:
	var half := size * 0.5
	var cut := minf(bevel, minf(half.y * 0.7, minf(half.x, half.z) * 0.6))
	var result := coach(parent, [
		Vector4(half.x - cut, -half.y, -half.z + cut, half.z - cut),
		Vector4(half.x, -half.y + cut, -half.z, half.z),
		Vector4(half.x, half.y - cut, -half.z, half.z),
		Vector4(half.x - cut, half.y, -half.z + cut, half.z - cut),
	], corner, tint)
	result.position = center
	return result


static func _loft(parent: Node3D, rings: Array[PackedVector3Array], centers: Array[Vector3],
		tint: Color) -> MeshInstance3D:
	if paint == null:
		paint = StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = 0.92
	var pts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var n := rings[0].size()
	for i in rings.size():
		for j in n:
			var arc := rings[i][(j + 1) % n] - rings[i][(j + n - 1) % n]
			var length := rings[mini(i + 1, rings.size() - 1)][j] - rings[maxi(i - 1, 0)][j]
			var normal := arc.cross(length).normalized()
			if normal.dot(rings[i][j] - centers[i]) < 0:
				normal = -normal
			pts.append(rings[i][j])
			normals.append(normal)
			var exposure := clampf(normal.dot(Vector3(-0.12, 0.87, 0.48)), -1, 1)
			colors.append(tint.darkened(0.16).lerp(tint.lightened(0.06), exposure * 0.5 + 0.5))
	for i in range(rings.size() - 1):
		for j in n:
			var a := i * n + j
			var b := i * n + (j + 1) % n
			_face(indices, pts, a, b, b + n, normals[a])
			_face(indices, pts, a, b + n, a + n, normals[a])
	for i: int in [0, rings.size() - 1]:
		var cap_normal := (centers[i] - centers[1 if i == 0 else i - 1]).normalized()
		var center_idx := pts.size()
		pts.append(centers[i])
		normals.append(cap_normal)
		colors.append(tint)
		for point in rings[i]:
			pts.append(point)
			normals.append(cap_normal)
			colors.append(tint)
		for j in n:
			_face(indices, pts, center_idx, center_idx + 1 + j, center_idx + 1 + (j + 1) % n, cap_normal)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	parent.add_child(node)
	return node


static func _face(indices: PackedInt32Array, pts: PackedVector3Array, a: int, b: int, c: int, normal: Vector3) -> void:
	indices.append(a)
	if (pts[b] - pts[a]).cross(pts[c] - pts[a]).dot(normal) > 0:
		indices.append(c)
		indices.append(b)
	else:
		indices.append(b)
		indices.append(c)
