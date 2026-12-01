extends SceneTree
## Drives the real truck through impacts, pause and replay; the walk-in deck must stay fixed.

const Truck = preload("res://levels/alderwick/loading_truck.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var truck := Truck.new()
	root.add_child(truck)
	var shell: Node3D = truck.get_node("SprungBody")
	var rest := shell.transform
	var fixed: Dictionary = {}
	for shape in truck.find_children("*", "CollisionShape3D", true, false):
		fixed[shape] = (shape as CollisionShape3D).global_transform
	var deepest := 0.0
	var rebound := 0.0
	truck.react_to_load(0.85)
	for frame in 150:
		await physics_frame
		var displacement := shell.position.y - rest.origin.y
		deepest = minf(deepest, displacement)
		rebound = maxf(rebound, displacement)
		if frame == 4:
			truck.react_to_load(1.15)
		if frame == 6:
			paused = true
			var paused_pose := shell.transform
			for i in 8:
				await physics_frame
			if not shell.transform.is_equal_approx(paused_pose):
				_fail("Suspension continued through pause")
				return
			paused = false
		for shape: CollisionShape3D in fixed:
			if not shape.global_transform.is_equal_approx(fixed[shape]):
				_fail("Suspension moved a playable truck collider")
				return
	if deepest > -0.025 or deepest < -0.13 or rebound < 0.004:
		_fail("Incorrect compression or rebound: %.3f, %.3f" % [deepest, rebound])
		return
	if truck.is_physics_processing() or not shell.transform.is_equal_approx(rest):
		_fail("Suspension did not settle")
		return
	truck.react_to_load(1.0)
	await physics_frame
	await physics_frame
	truck.reset_load_motion()
	if truck.is_physics_processing() or not shell.transform.is_equal_approx(rest):
		_fail("Replay did not clear a live suspension impulse")
		return
	print("Truck suspension PASS: compression %.3f m, rebound %.3f m, %d fixed colliders." % [deepest, rebound, fixed.size()])
	quit()


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
