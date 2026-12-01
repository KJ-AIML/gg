@tool
extends RefCounted

const Form = preload("res://art/models/model_tools.gd")
const Fossil = preload("res://art/models/fossil.gd")
const Earth = preload("res://art/models/earth_collection.gd")
const Art = preload("res://art/models/art_collection.gd")
const Space = preload("res://art/models/observatory_collection.gd")

# All pedestal-mounted artwork is authored from its bottom upward.
const DISPLAY_ORIGIN := 0.52


static func build(kind: String, parent: Node3D) -> void:
	if Fossil.CENTERS.has(kind):
		Fossil.build(kind, parent)
		return
	var display := Form.group(parent, Vector3.DOWN * DISPLAY_ORIGIN)
	if kind.begins_with("earth_"):
		Earth.build(kind, display)
	elif kind.begins_with("art_") or kind == "foyer_lion":
		Art.build(kind, display)
	elif kind.begins_with("space_") or kind == "foyer_globe":
		Space.build(kind, display)
	else:
		push_error("Unknown exhibit model: %s" % kind)
