extends SceneTree

const Town = preload("res://scripts/town.gd")
const Walker = preload("res://scripts/walker.gd")
# Start on the original block, west of the parked vehicles.
const START_X := -32.0

var town := Town.new()
var walker := Walker.new()
var asphalt := TriangleMesh.new()
var failures := 0


func _initialize() -> void:
	call_deferred("check_streets")


func fail(message: String) -> void:
	failures += 1
	printerr("FAILED ", message)


func check_streets() -> void:
	root.add_child(town)
	root.add_child(walker)
	await physics_frame
	var part := town.model.find_child("Town asphalt", true, false) as MeshInstance3D
	if not part:
		printerr("FAILED missing rendered asphalt")
		quit(1)
		return
	asphalt.create_from_faces(part.global_transform * part.mesh.get_faces())

	var sheet := town.paper_map("ashby")
	var roads := {}
	for road: Dictionary in sheet.roads:
		roads[road.name] = road.points
	for name: String in ["Elm St", "Oak St", "Cedar St", "Willow St"]:
		if not roads.has(name) or roads[name].size() < 2:
			fail("missing western route on paper map: " + name)
			continue
		var line: PackedVector2Array = roads[name]
		for i in range(1, line.size()):
			check_section(name, line[i - 1], line[i], sheet.bounds)

		if name in ["Cedar St", "Willow St"] and roads.has("Elm St") and roads.has("Oak St"):
			if maxf(line[0].x, line[-1].x) >= START_X:
				fail(name + " must connect west of the original block")
			var starts_at_elm := on_street(line[0], roads["Elm St"])
			var oak_end := line[-1] if starts_at_elm else line[0]
			var elm_end := line[0] if starts_at_elm else line[-1]
			if not on_street(elm_end, roads["Elm St"]) or not on_street(oak_end, roads["Oak St"]):
				fail(name + " must connect Elm and Oak on the map")
	town.free()
	walker.free()
	if failures == 0:
		print("Western Elm and Oak approaches, Cedar St and Willow St are walkable.")
	quit(1 if failures else 0)


func on_street(point: Vector2, line: PackedVector2Array) -> bool:
	for i in range(1, line.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(point, line[i - 1], line[i])
		if nearest.distance_to(point) < 0.1:
			return true
	return false


func check_section(street: String, a: Vector2, b: Vector2, map_bounds: Rect2) -> void:
	if minf(a.x, b.x) >= START_X:
		return
	if maxf(a.x, b.x) > START_X:
		var start := a.lerp(b, (START_X - a.x) / (b.x - a.x))
		if a.x > START_X:
			a = start
		else:
			b = start
	var at := Transform3D(Basis.IDENTITY, Vector3(a.x, 0.05, a.y))
	var collision := KinematicCollision3D.new()
	if walker.test_move(at, Vector3(b.x - a.x, 0, b.y - a.y), collision):
		fail("%s blocked by %s at %s" % [street, collision.get_collider(), collision.get_position()])

	# Sample the rendered paving, footstep surface and solid ground independently.
	var steps := ceili(a.distance_to(b))
	var space := town.get_world_3d().direct_space_state
	for i in range(steps + 1):
		var point := a.lerp(b, float(i) / maxi(steps, 1))
		var feet := Vector3(point.x, 0, point.y)
		var above := feet + Vector3.UP
		var below := feet + Vector3.DOWN
		if not map_bounds.has_point(point) or town.footing_at(feet) != "pavement":
			fail("%s is outside the map or missing pavement footing at %s" % [street, point])
			return
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(above, below)).is_empty():
			fail("%s has no ground collider at %s" % [street, point])
			return
		if asphalt.intersect_segment(above, below).is_empty():
			fail("%s has no visible road at %s" % [street, point])
			return
