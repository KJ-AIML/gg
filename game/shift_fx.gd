extends Node3D

const Geo = preload("res://art/geometry.gd")
const AMBER := Color("#ffbc45")
const INK := Color("#28444b")
const MINT := Color("#73e0b7")
const PAPER := Color("#fff4d4")

var _selection := Node3D.new()
var _pointer: MeshInstance3D
var _dots: Array[MeshInstance3D] = []
var _landing: MeshInstance3D
@onready var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	add_child(_selection)
	_ring(_selection, 0.91, 1.02, INK)
	_ring(_selection, 0.94, 1.01, AMBER).position.y = 0.012
	_pointer = Geo.cylinder(self, Vector3.ZERO, 0.0, 0.15, 0.22, AMBER, 4)
	_pointer.visible = false
	_selection.visible = false
	for i in 15:
		var dot := Geo.ellipsoid(self, Vector3.ZERO, Vector3.ONE * 0.066,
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
		_selection.position = point - Vector3.UP * (radius * 0.77 - 0.05)
		_selection.scale = Vector3.ONE * clampf(radius + 0.12, 0.4, 1.12)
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
		var piece := Geo.box(self, point, Vector3(0.10, 0.16, 0.05), colors[i % 3])
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var outward := Vector3(cos(angle), 0.0, sin(angle))
		var end := point + outward * (0.7 + 0.17 * (i % 3)) + Vector3.UP * (0.3 + 0.3 * (i % 2))
		var tween := piece.create_tween().set_parallel(true)
		tween.tween_property(piece, "position", end, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece, "rotation", Vector3(0.8, angle, 1.4), 0.46)
		tween.tween_property(piece, "scale", Vector3.ONE * 0.001, 0.20).set_delay(0.27)
		tween.chain().tween_callback(piece.queue_free)
