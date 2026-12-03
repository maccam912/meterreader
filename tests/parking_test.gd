extends SceneTree

const Town = preload("res://scripts/town.gd")
var town := Town.new()
var asphalt := TriangleMesh.new()
var failures := 0


func _initialize() -> void:
	call_deferred("check_parking")


func fail(message: String) -> void:
	failures += 1
	printerr("FAILED ", message)


func check_parking() -> void:
	root.add_child(town)
	var paving := town.model.find_child("Town asphalt", true, false) as MeshInstance3D
	if not paving:
		printerr("FAILED missing rendered asphalt")
		quit(1)
		return
	asphalt.create_from_faces(paving.global_transform * paving.mesh.get_faces())
	var cars := town.model.find_children("ParkedCar_*", "MeshInstance3D", true, false)
	if cars.size() < 3:
		fail("expected all three resident cars in exported town")

	# Some porch steps and yard furniture have no gameplay collider. Include their
	# rendered triangles so this test also sees what a player sees.
	for part: MeshInstance3D in town.model.find_children("*", "MeshInstance3D", true, false):
		if part in cars or part == town.wagon:
			continue
		var bounds := part.global_transform * part.get_aabb()
		if bounds.end.y <= 0.25: # Ground surfaces, road markings and footprints.
			continue
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		collider.shape = part.mesh.create_trimesh_shape()
		body.add_child(collider)
		part.add_child(body)

	await physics_frame
	for car: MeshInstance3D in cars:
		var bodies := car.find_children("*", "StaticBody3D", true, false)
		if bodies.size() != 1:
			fail("%s must carry its own collision body" % car.name)
			continue
		check_spot(car, bodies[0], car.name)
	for ward: String in Town.WAGONS:
		town.set_day(1, ward)
		await physics_frame
		check_spot(town.wagon, town.wagon_body, "utility wagon in " + ward)
	town.free()
	if failures == 0:
		print("Parking clear for %d resident cars and %d utility wagon stops." % [cars.size(), Town.WAGONS.size()])
	quit(1 if failures else 0)


func check_spot(car: MeshInstance3D, body: StaticBody3D, label: String) -> void:
	var bounds := car.global_transform * car.get_aabb()
	var center := bounds.get_center()
	var space := town.get_world_3d().direct_space_state
	var top := Vector3(center.x, bounds.end.y + 0.1, center.z)
	var bottom := Vector3(center.x, bounds.position.y, center.z)
	var center_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, bottom))
	if center_hit.get("collider") != body:
		fail("%s collision body is missing at the visible car" % label)
	for x: float in [bounds.position.x, bounds.end.x]:
		for z: float in [bounds.position.z, bounds.end.z]:
			if asphalt.intersect_segment(Vector3(x,1,z), Vector3(x,-1,z)).is_empty():
				fail("%s extends beyond the road at (%0.2f, %0.2f)" % [label, x, z])
				break

	# Allow the tire contact patch to meet the shared walking surface.
	bounds.position.y += 0.05
	bounds.size.y -= 0.05
	var box := BoxShape3D.new()
	box.size = bounds.size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform.origin = bounds.get_center()
	query.exclude = [body.get_rid()]
	for hit: Dictionary in space.intersect_shape(query):
		fail("%s overlaps %s" % [label, hit.collider.get_path()])
