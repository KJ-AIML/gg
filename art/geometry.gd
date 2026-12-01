@tool
extends RefCounted

const PaletteBatch = preload("res://art/palette_batch.gd")
static var _materials: Dictionary = {}
static var _unit_box: BoxMesh
static var _spheres: Dictionary = {}


static func surface(color: Color) -> StandardMaterial3D:
	if _materials.has(color):
		return _materials[color]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if color.a < 0.99:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[color] = material
	return material


static func _part(parent: Node3D, center: Vector3, mesh: Mesh, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = surface(color)
	part.position = center
	parent.add_child(part)
	return part


static func box(parent: Node3D, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	if _unit_box == null:
		_unit_box = BoxMesh.new()
	var part := _part(parent, center, _unit_box, color)
	part.scale = size
	return part


static func cylinder(parent: Node3D, center: Vector3, bottom_radius: float, top_radius: float,
		height: float, color: Color, sides: int = 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom_radius
	mesh.top_radius = top_radius
	mesh.height = height
	mesh.radial_segments = maxi(3, sides)
	mesh.rings = 0
	return _part(parent, center, mesh, color)


static func ellipsoid(parent: Node3D, center: Vector3, radii: Vector3, color: Color,
		segments: int = 12, rings: int = 6) -> MeshInstance3D:
	var key := Vector2i(maxi(4, segments), maxi(2, rings))
	if not _spheres.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = key.x
		mesh.rings = key.y
		_spheres[key] = mesh
	var part := _part(parent, center, _spheres[key], color)
	part.scale = radii
	return part


static func beam(parent: Node3D, start: Vector3, end: Vector3, radius: float,
		color: Color, sides: int = 8) -> MeshInstance3D:
	var direction := end - start
	var part := cylinder(parent, (start + end) * 0.5, radius, radius,
			maxf(0.001, direction.length()), color, sides)
	if direction.length_squared() > 0.000001:
		part.quaternion = Quaternion(Vector3.UP, direction.normalized())
	return part


## Collapse static primitives into material surfaces, keeping nearby scenery together for culling.
## Collision bodies, transparent materials, lettering and animated characters keep their own nodes.
static func batch_static(root: Node3D) -> void:
	var buckets: Dictionary = {}
	var palettes: Dictionary[Vector2i, PaletteBatch] = {}
	var flat_style: Dictionary[StandardMaterial3D, bool] = {}
	var sources: Array[MeshInstance3D] = []
	var root_inverse := root.global_transform.affine_inverse()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.has_meta("static_baked") or part.mesh == null or not part.is_visible_in_tree() or part.mesh.get_surface_count() != 1:
			continue
		if part.skin != null or part.get_blend_shape_count() > 0 or part.get_script() != null:
			continue
		var material := part.get_active_material(0) as StandardMaterial3D
		if material == null or material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var local_xform := root_inverse * part.global_transform
		var cell := Vector2i(floori(local_xform.origin.x / 12.0), floori(local_xform.origin.z / 12.0))
		if not buckets.has(cell):
			buckets[cell] = {}
		if _materials.get(material.albedo_color) == material:
			if not flat_style.has(material):
				flat_style[material] = PaletteBatch.matches_flat_style(material)
			if flat_style[material]:
				if not palettes.has(cell):
					palettes[cell] = PaletteBatch.new()
				if palettes[cell].append(part.mesh, local_xform, material.albedo_color):
					sources.append(part)
					continue
		var surfaces: Dictionary = buckets[cell]
		# A rendered indexed surface ignores any unindexed triangles appended to it.
		# Preserve the original layout for hand-built silhouettes and primitive meshes.
		var indexed := true
		if part.mesh is ArrayMesh:
			indexed = ((part.mesh as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_INDEX) != 0
		var batch_key := [material, indexed]
		if not surfaces.has(batch_key):
			var builder := SurfaceTool.new()
			builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			builder.set_material(material)
			surfaces[batch_key] = builder
		var builder: SurfaceTool = surfaces[batch_key]
		builder.append_from(part.mesh, 0, local_xform)
		sources.append(part)
	for cell in buckets:
		var mesh := ArrayMesh.new()
		if palettes.has(cell):
			palettes[cell].commit(mesh)
		for builder: SurfaceTool in buckets[cell].values():
			builder.commit(mesh)
		var combined := MeshInstance3D.new()
		combined.name = "StaticGeometry"
		combined.set_meta("static_baked", true)
		combined.mesh = mesh
		root.add_child(combined, true)
	for part in sources:
		if part.get_child_count() == 0:
			part.free()
		else:
			part.mesh = null
