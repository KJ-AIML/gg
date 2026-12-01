@tool
extends RefCounted

const Fossil = preload("res://art/models/fossil.gd")
const ExhibitArt = preload("res://art/exhibit_art.gd")
const FOSSIL_ORIGIN := Vector3(0.0, 0.0, 2.0)
const PLINTH_HEIGHT := 0.78


static func entries() -> Array[Dictionary]:
	return [
		_bone("fossil_skull", "Tyrant skull", 0.58),
		_bone("fossil_neck", "Neck vertebrae", 0.36),
		_bone("fossil_shoulders", "Shoulder girdle", 0.43),
		_bone("fossil_ribs", "Rib cage", 0.50),
		_bone("fossil_pelvis", "Pelvis", 0.45),
		_bone("fossil_forelimbs", "Foreclaws", 0.42),
		_bone("fossil_left_leg", "Left hind leg", 0.65),
		_bone("fossil_right_leg", "Right hind leg", 0.66),
		_bone("fossil_tail_base", "Tail vertebrae", 0.52),
		_bone("fossil_tail_tip", "Tail tip", 0.61),
		_display("earth_ammonite", "Sunstone ammonite", -13.8, -2.0, 0.48, 0.29),
		_display("earth_amethyst", "Amethyst cluster", -10.4, -2.0, 0.47, -0.19),
		_display("earth_scarab", "Jade scarab", -14.5, 2.0, 0.43, 0.28),
		_display("earth_tusk", "Mammoth tusk", -10.3, 2.2, 0.52, 0.22),
		_display("earth_moth", "Blue morpho", -14.2, 5.8, 0.49, 0.37),
		_display("earth_coral", "Coral fan", -10.5, 5.9, 0.46, 0.15),
		_display("art_amphora", "Cinnabar amphora", 10.3, -2.0, 0.46, 0.16),
		_display("art_bust", "The Lookout", 14.0, -2.0, 0.45, 0.27),
		_display("art_crane", "Gilded crane", 10.4, 2.2, 0.48, 0.18),
		_display("art_print", "Tide Study", 14.1, 2.2, 0.53, 0.31),
		_display("art_mobile", "Orbit No. 3", 10.3, 5.8, 0.43, 0.06),
		_display("art_mask", "Festival mask", 14.1, 5.8, 0.43, 0.26),
		_display("space_saturn", "Ringed Saturn", -5.8, 10.4, 0.48, -0.20),
		_display("space_rocket", "Survey rocket", -0.5, 10.5, 0.47, 0.12),
		_display("space_telescope", "Brass telescope", 5.4, 10.5, 0.48, 0.08),
		_display("space_lander", "Lunar lander", -5.6, 14.0, 0.46, 0.30),
		_display("space_relay", "Relay satellite", 0.2, 14.0, 0.48, 0.23),
		_display("space_orrery", "Clockwork orrery", 5.4, 14.0, 0.45, 0.49),
		_display("foyer_globe", "Atlas globe", -5.8, -2.0, 0.45, 0.24),
		_display("foyer_lion", "Alderwick lion", 5.8, -2.0, 0.45, 0.32),
	]


static func _bone(kind: String, label: String, radius: float) -> Dictionary:
	return {
		"kind": kind,
		"label": label,
		"position": FOSSIL_ORIGIN + Vector3(Fossil.CENTERS[kind]) * Fossil.MODEL_SCALE,
		"radius": radius * Fossil.MODEL_SCALE,
	}


static func _display(kind: String, label: String, x: float, z: float, radius: float, yaw: float) -> Dictionary:
	return {
		"kind": kind,
		"label": label,
		"position": Vector3(x, PLINTH_HEIGHT + ExhibitArt.DISPLAY_ORIGIN, z),
		"radius": radius,
		"yaw": yaw,
	}
