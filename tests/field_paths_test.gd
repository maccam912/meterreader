extends SceneTree

const Town = preload("res://scripts/town.gd")
const Walker = preload("res://scripts/walker.gd")
const STEP := 0.20

var town := Town.new()
var walker := Walker.new()
var radius: float
var failures := 0
var paths_checked := 0


func _initialize() -> void:
	call_deferred("run")


func ground_point(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


func cell(point: Vector2) -> Vector2i:
	return Vector2i((point / STEP).round())


func stand_at(point: Vector3, outward: Vector3) -> Vector2:
	return ground_point(point + outward * 1.5)


func run() -> void:
	root.add_child(town)
	root.add_child(walker)
	var collider: CollisionShape3D = walker.find_children("*", "CollisionShape3D", true, false)[0]
	radius = (collider.shape as CapsuleShape3D).radius
	var targets := {}
	for markers: Dictionary in [town.meters, town.knock_doors]:
		for id: String in markers:
			var marker: Node3D = markers[id]
			targets[marker.name] = stand_at(marker.position, marker.basis.z)
	targets["service drop"] = stand_at(Town.POLE, Vector3.BACK)
	targets["hatch"] = stand_at(Town.HATCH, Vector3.RIGHT)
	var latch := Town.GATE_HINGE + Vector3(.65,0,0)
	targets["gate from street"] = stand_at(latch, Vector3.BACK)
	targets["gate from yard"] = stand_at(latch, Vector3.FORWARD)
	for ward: String in Town.WAGONS:
		town.set_day(5, ward)
		var start := ground_point(town.spawn_transform().origin)
		await physics_frame
		var grid := walk_grid(start, targets.values())
		for label in targets:
			verify_path(grid, start, targets[label], "%s to %s" % [ward, label])
	# With the gate shut the yard is accessible from the alley. Opening it must
	# also let the capsule pass directly through the latch opening from the street.
	var outside: Vector2 = targets["gate from street"]
	var inside: Vector2 = targets["gate from yard"]
	if can_walk(outside, inside):
		fail("closed gate permits a direct walk through the latch")
	town.act("gate")
	town._gate_tween.custom_step(1.0)
	await physics_frame
	if not can_walk(outside, inside) or not can_walk(inside, outside):
		fail("opened gate blocks a direct walk through the latch")
	# At 1203 the alley gap used to have painted fence boards with no collider.
	var furniture := town.model.find_child("Porch, yard and alley furniture", true, false) as MeshInstance3D
	var yard := furniture.mesh.generate_triangle_mesh()
	for x: float in [-11.15, -10.65, -10.15]:
		if not yard.intersect_segment(Vector3(x,.31,-10.28), Vector3(x,.31,-9.25)).is_empty():
			fail("rendered fence rail blocks the 1203 alley entrance")
	if failures == 0:
		print("Walked %d paths from the three wagon spawns to every meter, door, gate side and clue." % paths_checked)
	town.free()
	walker.free()
	quit(int(failures > 0))


func walk_grid(start: Vector2, targets: Array) -> AStarGrid2D:
	var area := Rect2i(cell(start), Vector2i.ONE)
	for target: Vector2 in targets:
		area = area.expand(cell(target))
	var grid := AStarGrid2D.new()
	grid.region = area.grow(ceili(8.0 / STEP))
	grid.cell_size = Vector2.ONE * STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.jumping_enabled = true
	grid.update()
	# Inflate actual physics shapes for the capsule, then verify the resulting
	# path against Godot physics. A drawn route or an isolated free spot cannot pass.
	for collider: CollisionShape3D in town.find_children("*", "CollisionShape3D", true, false):
		if collider.disabled or not collider.shape is BoxShape3D:
			continue
		var size := (collider.shape as BoxShape3D).size
		var bounds := collider.global_transform * AABB(-size/2, size)
		if bounds.end.y <= .03 or bounds.position.y >= 1.75:
			continue
		var clearance := Vector2.ONE * (radius + .015)
		var lo := Vector2i(((ground_point(bounds.position) - clearance) / STEP).ceil())
		var hi := Vector2i(((ground_point(bounds.end) + clearance) / STEP).floor())
		var blocked := grid.region.intersection(Rect2i(lo, hi - lo + Vector2i.ONE))
		if blocked.has_area():
			grid.fill_solid_region(blocked)
	return grid


func can_walk(a: Vector2, b: Vector2) -> bool:
	var at := Transform3D(Basis.IDENTITY, Vector3(a.x,.04,a.y))
	return not walker.test_move(at, Vector3(b.x - a.x, 0, b.y - a.y))


func verify_path(grid: AStarGrid2D, start: Vector2, target: Vector2, label: String) -> void:
	var end := cell(target)
	# A reachable stance can round onto a blocked grid point beside a porch.
	if grid.is_point_solid(end):
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var neighbor := cell(target) + direction
			if not grid.is_point_solid(neighbor) and can_walk(grid.get_point_position(neighbor), target):
				end = neighbor
				break
	var path := grid.get_point_path(cell(start), end)
	if path.is_empty():
		fail("unreachable " + label)
		return
	var previous := start
	path.append(target)
	for point in path:
		if not can_walk(previous, point):
			fail("walker blocked on %s between %s and %s" % [label, previous, point])
			return
		previous = point
	paths_checked += 1


func fail(message: String) -> void:
	failures += 1
	printerr("FAILED ", message)
