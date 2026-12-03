extends SceneTree

const TOWN := preload("res://assets/models/town_ashby.glb")
const BOOK := preload("res://data/route14.json")
const STREETS := preload("res://data/streets.json")

var failures := 0


func fail(message: String) -> void:
	failures += 1
	printerr("FAILED ", message)


func _initialize() -> void:
	var model: Node3D = TOWN.instantiate()
	var addresses := {}
	var rows := {}
	for marker: Node3D in model.find_children("Address_*", "Node3D", true, false):
		var fields := String(marker.name).split("_")
		if fields.size() != 3 or not fields[2].is_valid_int():
			fail("Invalid or duplicated house sign " + marker.name)
			continue
		var street := fields[1]
		var number := fields[2].to_int()
		var address := "%d %s" % [number, street.to_upper()]
		if addresses.has(address):
			fail("Duplicate house address " + address)
		addresses[address] = marker.position
		var position := Vector2(marker.position.x, marker.position.z)
		var nearest := nearest_street_point(street, position)
		if nearest == Vector2.INF:
			fail("No street found for " + address)
			continue
		var north_south := street in ["Cedar", "Willow", "RailwayAve", "FoundryRd"]
		var negative_side := position.x < nearest.x if north_south else position.y < nearest.y
		var odd_on_negative_side := north_south or street in ["Elm", "Garden"]
		if (number%2 == 1) != (negative_side == odd_on_negative_side):
			fail("Wrong street side for " + address)
		var row := street + (" left" if negative_side else " right")
		if not rows.has(row):
			rows[row] = []
		rows[row].append(Vector2(position.y if north_south else position.x, number))

	for row: String in rows:
		var signs: Array = rows[row]
		signs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var rising := row.get_slice(" ", 0) not in ["Oak", "Birch", "Depot"]
		for i in range(1, signs.size()):
			if (signs[i].y > signs[i-1].y) != rising:
				fail("Out-of-order house numbers on %s: %s, %s" % [row, signs[i-1].y, signs[i].y])

	var route_count := 0
	for district: Dictionary in BOOK.data.districts:
		for account: Dictionary in district.stops:
			route_count += 1
			var marker := model.find_child("Read_%s_%s" % [district.id, account.id], true, false) as Node3D
			if not marker or not addresses.has(account.address):
				fail("Missing meter or physical house number for " + account.address)
			elif marker.position.distance_to(addresses[account.address]) > 14.0:
				fail("The house number for %s is at another lot" % account.address)
	if addresses.size() <= route_count:
		fail("The streets are missing off-route addresses")
	print("%d numbered houses checked, including all %d paid addresses." % [addresses.size(), route_count])
	model.free()
	quit(1 if failures else 0)


func nearest_street_point(street: String, position: Vector2) -> Vector2:
	var nearest := Vector2.INF
	for road: Dictionary in STREETS.data:
		var name_on_map := str(road.name).replace(" ", "")
		if name_on_map not in [street, street+"St", street+"Rd"]:
			continue
		for i in range(1, road.points.size()):
			var a: Array = road.points[i-1]
			var b: Array = road.points[i]
			var point := Geometry2D.get_closest_point_to_segment(position, Vector2(a[0], a[1]), Vector2(b[0], b[1]))
			if position.distance_squared_to(point) < position.distance_squared_to(nearest):
				nearest = point
	return nearest
