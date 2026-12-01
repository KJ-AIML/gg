extends Node3D

const Geo = preload("res://art/geometry.gd")
const AMBER := Color("#ffbc45")
const INK := Color("#28444b")
const MINT := Color("#73e0b7")
const PAPER := Color("#fff4d4")

var _selection := Node3D.new()
var _transients := Node3D.new()
var _pointer: MeshInstance3D
var _dots: Array[MeshInstance3D] = []
var _landing: MeshInstance3D
@onready var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	add_child(_selection)
	add_child(_transients)
	# Four separated brass arcs keep the selected object's silhouette open.
	var marks := SurfaceTool.new()
	marks.begin(Mesh.PRIMITIVE_TRIANGLES)
	marks.set_material(Geo.surface(AMBER))
	for quarter in 4:
		for segment in 8:
			var a := quarter * PI * 0.5 + segment * 0.129
			var b := a + 0.129
			var p := Vector3(cos(a), 0.0, sin(a))
			var q := Vector3(cos(b), 0.0, sin(b))
			for vertex: Vector3 in [p * 0.91, p, q, p * 0.91, q, q * 0.91]:
				marks.set_normal(Vector3.UP)
				marks.add_vertex(vertex)
	var floor_marks := MeshInstance3D.new()
	floor_marks.mesh = marks.commit()
	floor_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_selection.add_child(floor_marks)
	_pointer = Geo.cylinder(self, Vector3.ZERO, 0.0, 0.122, 0.19, AMBER, 4)
	_pointer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pointer.visible = false
	_selection.visible = false
	for i in 20:
		var dot := Geo.ellipsoid(self, Vector3.ZERO, Vector3.ONE * lerpf(0.056,0.035,i/19.0),
				PAPER if i % 2 == 0 else AMBER, 8, 4)
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dot.hide()
		_dots.append(dot)
	_landing = _ring(self, 0.22, 0.30, AMBER)
	_landing.hide()


func _ring(parent: Node3D, inside: float, outside: float, color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inside
	mesh.outer_radius = outside
	mesh.rings = 32
	mesh.ring_segments = 6
	var result := MeshInstance3D.new()
	result.mesh = mesh
	result.material_override = Geo.surface(color)
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	return result


func point_to(point: Vector3, radius: float, active: bool, elapsed: float) -> void:
	_selection.visible = active
	_pointer.visible = active
	if active:
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.12, point + Vector3.DOWN * 5.0, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		_selection.position = hit.get("position", point - Vector3.UP * radius) + Vector3.UP * 0.024
		_selection.scale = Vector3.ONE * clampf(radius + 0.16, 0.43, 1.08)
		_pointer.position = point + Vector3.UP * (radius + 0.25 + 0.06 * sin(elapsed * 5.0))
		_pointer.rotation.y = elapsed * 1.6


func draw_arc(origin: Vector3, launch: Vector3, body_radius: float, active: bool, damping := 0.0) -> void:
	_landing.visible = false
	var previous := origin
	var tracing := active
	var space := get_world_3d().direct_space_state
	for i in _dots.size():
		var dot := _dots[i]
		dot.visible = tracing
		if not tracing:
			continue
		var t := float(i + 1) * 0.073
		var travel := t
		var fall := t * t * 0.5
		if damping > 0.001:
			travel = (1.0 - exp(-damping * t)) / damping
			fall = (t - travel) / damping
		var point := origin + launch * travel + Vector3.DOWN * (_gravity * fall)
		var offset := Vector3.DOWN * body_radius
		var query := PhysicsRayQueryParameters3D.create(previous + offset, point + offset, 1)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			dot.hide()
			tracing = false
			_landing.visible = hit.normal.y > 0.5
			_landing.position = hit.position + Vector3.UP * 0.055
		else:
			dot.position = point
		previous = point


func celebrate(point: Vector3) -> void:
	var colors: Array[Color] = [AMBER, MINT, PAPER]
	for i in 9:
		var angle := TAU * float(i) / 9
		var piece := Geo.box(_transients, point, Vector3(0.085, 0.14, 0.035), colors[i % 3])
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var outward := Vector3(cos(angle), 0.0, sin(angle))
		var peak := point + outward * (0.35 + 0.08 * (i % 3)) + Vector3.UP * (0.38 + 0.13 * (i % 3))
		var end := peak + outward * 0.28 + Vector3.DOWN * 0.34
		var tween := piece.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel(true)
		tween.tween_property(piece, "position", peak, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece, "position", end, 0.24).from(peak).set_delay(0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(piece, "rotation", Vector3(0.8, angle, 1.4), 0.44)
		tween.tween_property(piece, "scale", Vector3.ONE * 0.001, 0.19).set_delay(0.25)
		tween.chain().tween_callback(piece.queue_free)


func contact(point: Vector3, strength: float) -> void:
	if strength < 0.32:
		return
	for i in 4:
		var angle := TAU * (i + 0.2) / 4.0
		var size := Vector3(0.06, 0.032, 0.048) * (0.6 + strength)
		var start := point + Vector3.UP * 0.045
		var fleck := Geo.ellipsoid(_transients, start, size, Color("#e7cca1"), 7, 3)
		fleck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var end := start + Vector3(cos(angle), 0.25, sin(angle)) * (0.13 + 0.34 * strength)
		var tween := fleck.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel(true)
		tween.tween_property(fleck, "position", end, 0.21).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(fleck, "scale", Vector3.ONE * 0.001, 0.17).set_delay(0.05)
		tween.chain().tween_callback(fleck.queue_free)


func reset_feedback() -> void:
	_selection.hide()
	_pointer.hide()
	_landing.hide()
	for dot in _dots:
		dot.hide()
	for part in _transients.get_children():
		part.hide()
		part.queue_free()
