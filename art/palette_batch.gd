@tool
extends RefCounted
## Opaque, untextured triangles from a single spatial cell share their paint material.

static var _paint: StandardMaterial3D
static var _uniform_defaults: Dictionary = {}
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


static func matches_flat_style(source: StandardMaterial3D) -> bool:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.roughness = 0.85
		for property in _paint.get_property_list():
			var key: StringName = property.name
			if property.usage & PROPERTY_USAGE_STORAGE and key != &"albedo_color" and not String(key).begins_with("resource_"):
				_uniform_defaults[key] = _paint.get(key)
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
	for key: StringName in _uniform_defaults:
		if source.get(key) != _uniform_defaults[key]:
			return false
	var tint := source.albedo_color
	return tint.r >= 0 and tint.g >= 0 and tint.b >= 0 and tint.r <= 1 and tint.g <= 1 and tint.b <= 1


func append(source: Mesh, transform: Transform3D, tint: Color) -> bool:
	if source is ArrayMesh:
		if (source as ArrayMesh).surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES:
			return false
	elif not source is PrimitiveMesh:
		return false
	var arrays := source.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_NORMAL] == null or arrays[Mesh.ARRAY_BONES] != null:
		return false
	var determinant := transform.basis.determinant()
	if determinant == 0.0:
		return false
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var offset := _vertices.size()
	_vertices.append_array(transform * points)
	# The inverse transpose retains correct lighting after nonuniform scaling.
	var normal_basis := transform.basis.inverse().transposed()
	for normal in normals:
		_normals.append((normal_basis * normal).normalized())
		_colors.append(tint)
	var local_indices: PackedInt32Array
	if arrays[Mesh.ARRAY_INDEX] == null:
		local_indices.resize(points.size())
		for i in points.size():
			local_indices[i] = i
	else:
		local_indices = arrays[Mesh.ARRAY_INDEX]
	# A mirrored instance reverses the winding when its transform is baked.
	if determinant < 0.0:
		for i in range(0, local_indices.size(), 3):
			var second := local_indices[i + 1]
			local_indices[i + 1] = local_indices[i + 2]
			local_indices[i + 2] = second
	for index in local_indices:
		_indices.append(offset + index)
	return true


func commit(target: ArrayMesh) -> void:
	if _vertices.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var surface_number := target.get_surface_count()
	target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	target.surface_set_material(surface_number, _paint)
