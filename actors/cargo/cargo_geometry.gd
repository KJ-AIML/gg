@tool
extends RefCounted

## Geometry shared by contact, grip clearance and the footprint of a packed exhibit.
const SLOT_WIDTH := 1.06

var hull: ConvexPolygonShape3D
var bounds: AABB
var carry_tilt := Quaternion.IDENTITY
var storage_tilt := Quaternion.IDENTITY
var heft := 0.5


func measure(visual: Node3D, kind: String) -> void:
	var points := PackedVector3Array()
	var to_local_space := visual.global_transform.affine_inverse()
	for part: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null or not part.visible:
			continue
		var part_transform := to_local_space * part.global_transform
		for surface in part.mesh.get_surface_count():
			var vertices: PackedVector3Array = part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			points.append_array(part_transform * vertices)
	# A cleaned convex hull retains the contact patches under plinths and frames,
	# the tapered silhouette of bones, and the rounded surfaces on mineral specimens.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var cloud := ArrayMesh.new()
	cloud.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)
	hull = cloud.create_convex_shape(true, false)
	hull.margin = 0.013
	bounds = cloud.get_aabb()
	match kind:
		"fossil_left_leg", "fossil_right_leg":
			carry_tilt = Quaternion(Vector3.BACK, deg_to_rad(68.0))
			storage_tilt = Quaternion(Vector3.RIGHT, -PI / 2.0)
		"fossil_tail_tip", "fossil_tail_base":
			carry_tilt = Quaternion(Vector3.BACK, deg_to_rad(-12.0))
			storage_tilt = carry_tilt
		"art_print":
			storage_tilt = Quaternion(Vector3.RIGHT, -PI / 2.0)

	var density := 0.84
	match kind:
		"earth_moth", "earth_scarab", "art_print", "art_mobile", "space_relay":
			density = 0.40
		"earth_amethyst", "foyer_lion", "art_bust", "fossil_skull":
			density = 1.14
	var length := bounds.size[bounds.get_longest_axis_index()]
	heft = clampf(0.05 + 0.68 * pow(bounds.get_volume(), 0.50) * density + 0.09 * length, 0.12, 1.0)


func rotated_bounds(orientation: Quaternion) -> AABB:
	var vertices: PackedVector3Array = Transform3D(Basis(orientation), Vector3.ZERO) * hull.points
	var result := AABB(vertices[0], Vector3.ZERO)
	for point in vertices:
		result = result.expand(point)
	return result


func packed_orientation(index: int) -> Quaternion:
	# Long bones fit on a diagonal. Small variations keep individual loads legible.
	var yaw := deg_to_rad(float((index * 13) % 25 - 12))
	if bounds.get_longest_axis_size() > 1.40:
		yaw += deg_to_rad(42.0 if index % 2 == 0 else -42.0)
	return Quaternion(Vector3.UP, yaw) * storage_tilt


func packed_scale(rotated: AABB) -> float:
	return minf(1.0, SLOT_WIDTH / maxf(rotated.size.x, rotated.size.z))
