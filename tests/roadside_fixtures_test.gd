extends SceneTree

const STREET_MODEL = preload("res://assets/models/town_ashby.glb")


func _initialize() -> void:
	var model := STREET_MODEL.instantiate() as Node3D
	var footprints := []
	for group: String in ["Solid_Mailbox_*", "Solid_DirectionBoard_*", "Clearance_StreetSign_*",
			"Clearance_YardTree_*", "Solid_UtilityPole_*"]:
		var markers := model.find_children(group, "Node3D", true, false)
		if markers.is_empty():
			printerr("FAILED missing fixture footprints for ", group)
			model.free()
			quit(1)
			return
		for marker: Node3D in markers:
			var size := Vector2(marker.scale.x, marker.scale.z)
			var center := Vector2(marker.position.x, marker.position.z)
			var bounds := Rect2(center - size * .5, size)
			var polygon := PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y),
					bounds.end, Vector2(bounds.position.x, bounds.end.y)])
			footprints.append({"rect":bounds, "polygon":polygon, "id":marker.name})

	var failures := {}
	for surface: String in ["Town asphalt", "Town curbs and sidewalks"]:
		var part := model.find_child(surface, true, false) as MeshInstance3D
		var faces: PackedVector3Array = part.transform * part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := Vector2(faces[i].x, faces[i].z)
			var b := Vector2(faces[i+1].x, faces[i+1].z)
			var c := Vector2(faces[i+2].x, faces[i+2].z)
			if absf((b-a).cross(c-a)) < .00001:
				continue
			var bounds := Rect2(a, Vector2.ZERO).expand(b).expand(c)
			var triangle := PackedVector2Array([a,b,c])
			for fixture: Dictionary in footprints:
				if not fixture.rect.intersects(bounds) or failures.has(fixture.id):
					continue
				if not Geometry2D.intersect_polygons(fixture.polygon, triangle).is_empty():
					failures[fixture.id] = surface
	for id: StringName in failures:
		printerr("FAILED ", id, " projects over ", failures[id])
	if failures.is_empty():
		print("All %d surveyed fixtures clear the rendered asphalt, curbs and sidewalks." % footprints.size())
	model.free()
	quit(1 if not failures.is_empty() else 0)
