@abstract
@tool
extends Node3D
## Visual pose interface shared by the porter's two museum couriers.

signal footfall(point: Vector3, strength: float)

@abstract func reset_pose() -> void
@abstract func gesture(action: StringName, strength: float = 1.0) -> void
@abstract func reach_for(center: Vector3, radius: float, strength: float) -> void
@abstract func grip_center(radius: float) -> Vector3
@abstract func advance_pose(local_velocity: Vector3, local_acceleration: Vector3, turn_rate: float,
		carrying: bool, charge: float, cargo_radius: float, ground_normal: Vector3, delta: float,
		grounded: bool = true) -> void

func set_pose(speed_fraction: float, carrying: bool, charge: float, delta: float) -> void:
	advance_pose(Vector3.BACK * maxf(0.0, speed_fraction) * 7.6, Vector3.ZERO, 0.0,
			carrying, charge if charge > 0.0 else -1.0, 0.46, Vector3.UP, delta)
