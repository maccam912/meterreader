extends SceneTree

const Town = preload("res://scripts/town.gd")
const Walker = preload("res://scripts/walker.gd")


func _initialize() -> void:
	call_deferred("check_poles")


func check_poles() -> void:
	var town := Town.new()
	var walker := Walker.new()
	root.add_child(town)
	root.add_child(walker)
	await physics_frame
	var poles := town.model.find_children("Solid_UtilityPole_*", "Node3D", true, false)
	var failures := 0
	# The original grid has eleven full-size poles in Oak Ward and eight in
	# Mill Flats and Spur End. The mystery service post is the twentieth.
	if poles.size() < 20 or not town.model.find_child("Solid_UtilityPole_Register", true, false):
		printerr("FAILED incomplete utility pole survey")
		failures += 1
	for pole: Node3D in poles:
		var base := Vector3(pole.global_position.x, .07, pole.global_position.z)
		for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			var hit := KinematicCollision3D.new()
			var start := Transform3D(Basis.IDENTITY, base - axis * .72)
			if not walker.test_move(start, axis * 1.44, hit):
				printerr("FAILED walker passed through ", pole.name, " along ", axis)
				failures += 1
				continue
			var body := hit.get_collider() as CollisionObject3D
			var shape := body.shape_owner_get_owner(body.shape_find_owner(hit.get_collider_shape_index())) as Node
			if shape.name != pole.name:
				printerr("FAILED ", pole.name, " sweep hit ", shape.name, " along ", axis)
				failures += 1
	if failures == 0:
		print("Blocked the player capsule from two directions at all %d utility poles." % poles.size())
	town.free()
	walker.free()
	quit(1 if failures else 0)
