extends SceneTree

const STREETS = preload("res://data/streets.json")
const MODEL = preload("res://assets/models/town_ashby.glb")

var failures := 0
var asphalt := TriangleMesh.new()
var walks := TriangleMesh.new()


func _initialize() -> void:
	var town: Node3D = MODEL.instantiate()
	for pair in [["Town asphalt", asphalt], ["Town curbs and sidewalks", walks]]:
		var part := town.find_child(pair[0], true, false) as MeshInstance3D
		if not part:
			printerr("Missing road surface ", pair[0])
			quit(1)
			return
		pair[1].create_from_faces(part.transform * part.mesh.get_faces())

	# The same audit runs through bends, T-junctions and four-way crossings.
	for road: Dictionary in STREETS.data:
		for i in range(1, road.points.size()):
			var a := Vector2(road.points[i-1][0], road.points[i-1][1])
			var b := Vector2(road.points[i][0], road.points[i][1])
			var across := (b-a).normalized().orthogonal() * float(road.width) * .45
			var samples := ceili(a.distance_to(b) * 2)
			for j in range(samples+1):
				var at := a.lerp(b, float(j)/samples)
				if not clear_lanes(road.name, at, across):
					break
	# Walkways meet the public sidewalk. Steps, porch posts, and walls must stay on the lot.
	for part: MeshInstance3D in town.find_children("*", "MeshInstance3D", true, false):
		var label := String(part.name)
		if label.ends_with(" homes") or label.ends_with(" houses") or label.ends_with("dwellings") or label in [
			"Across the street and outer neighborhood", "Brick pumphouse and mill yard", "Kroll's grocery - closed for the season"]:
			check_frontages(part)
	town.free()
	if failures == 0:
		print("All mapped streets have continuous asphalt and clear travel lanes through their junctions.")
	quit(1 if failures else 0)


func clear_lanes(street: String, center: Vector2, across: Vector2) -> bool:
	for t: float in [-1.0,-.5,0.0,.5,1.0]:
		var at := center + across*t
		var high := Vector3(at.x,.5,at.y)
		var low := Vector3(at.x,-.1,at.y)
		if asphalt.intersect_segment(high,low).is_empty() or not walks.intersect_segment(high,low).is_empty():
			printerr("Broken asphalt or sidewalk crossing ", street, " at ", at)
			failures += 1
			return false
	return true


func check_frontages(part: MeshInstance3D) -> void:
	for i in part.mesh.get_surface_count():
		var vertices: PackedVector3Array = part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for vertex in vertices:
			var pos := part.transform * vertex
			if pos.y < .035 or pos.y > 2.32:
				continue
			var high := Vector3(pos.x,.5,pos.z)
			var low := Vector3(pos.x,-.1,pos.z)
			var in_lane := not asphalt.intersect_segment(high,low).is_empty()
			if in_lane or (pos.y > .12 and not walks.intersect_segment(high,low).is_empty()):
				printerr("Frontage of ", part.name, " extends onto public paving at ", pos)
				failures += 1
				return
