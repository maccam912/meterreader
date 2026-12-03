extends RefCounted

const PANEL := Rect2(89, 109, 565, 287)
const DRAWING := Rect2(116, 130, 511, 245)
const STOCK := Color("#f2ecda")
const GROUND := Color("#ebe6d4")
const ROAD := Color("#faf4df")
const EDGE := Color("#788c99")
const SERVICE := Color("#697e8e")
const INK := Color("#263f58")
const RUST := Color("#883e37")
const READER := Color("#165955")


static func draw_sheet(sheet) -> void:
	var district: Dictionary = sheet.state.map_district
	var data: Dictionary = sheet.state.map_data
	var active: Dictionary = sheet.state.district
	var page := int(sheet.state.map_index) + 1
	sheet._block(66, 38, 836, 464, sheet.SHADOW)
	sheet._block(62, 35, 836, 464, Color("#c8bea8"))
	sheet._paper(Rect2(60, 32, 836, 464), STOCK)
	# Two folds divide the sheet into pocket-sized leaves.
	for x in [338, 616]:
		sheet._block(x - 2, 32, 2, 464, Color("#d9cfb8"))
		sheet._block(x, 32, 1, 464, Color("#fff7e5"))
	sheet._box(71, 42, 814, 443, EDGE)
	sheet._ink(88, 60, "CENTRAL WISCONSIN GAS & LIGHT", 13, sheet.mono, INK)
	sheet._ink(86, 94, district.name, 34, sheet.headline, INK)
	sheet._ink(582, 63, "ASHBY   /   ROUTE 14", 15, sheet.mono, INK, 281, HORIZONTAL_ALIGNMENT_RIGHT)
	sheet._ink(570, 88, "Arne’s field copy    %d of 3" % page, 16, sheet.pencil, RUST, 293, HORIZONTAL_ALIGNMENT_RIGHT)
	sheet.draw_rect(PANEL, GROUND)
	for x in range(113, 653, 24):
		sheet._line(x, PANEL.position.y, x, PANEL.end.y, Color("#d3d5c9"))
	for y in range(133, 396, 24):
		sheet._line(PANEL.position.x, y, PANEL.end.x, y, Color("#d3d5c9"))
	for x in [338, 616]:
		sheet._line(x - 1, PANEL.position.y, x - 1, PANEL.end.y, Color("#c6c2af"))
		sheet._line(x, PANEL.position.y, x, PANEL.end.y, Color("#f9f2da"))
	sheet.draw_rect(PANEL, INK, false, 1.5)
	var bounds: Rect2 = data.bounds
	var roads: Array = data.roads
	for color in [EDGE, ROAD]:
		for road: Dictionary in roads:
			var points := _points(road.points, bounds)
			if points.size() > 1:
				sheet.draw_polyline(points, color, 19.0 if color == EDGE else 16.0, true)
	for path in data.paths:
		var points := _points(path, bounds)
		for i in range(1, points.size()):
			sheet.draw_dashed_line(points[i - 1], points[i], SERVICE, 2.0, 5.0, true)
	var occupied: Array[Rect2] = []
	var addresses := {}
	for stop: Dictionary in district.stops:
		addresses[stop.id] = str(stop.address).get_slice(" ", 0)
	for lot: Dictionary in data.lots:
		if not addresses.has(lot.id):
			continue
		var anchor := _point(lot.point, bounds)
		var number := str(addresses[lot.id])
		var width: float = sheet.mono.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 11
		var rect := _label_rect(anchor, Vector2(width, 21), occupied)
		if not rect.has_point(anchor):
			sheet.draw_line(anchor, rect.get_center(), INK, 1, true)
			sheet.draw_circle(anchor, 2, INK)
		sheet.draw_rect(rect, ROAD)
		sheet.draw_rect(rect, EDGE, false, 1.0)
		sheet._ink(rect.position.x, rect.position.y + 15.5, number, 15, sheet.mono, INK, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	for index in data.landmarks.size():
		var landmark: Dictionary = data.landmarks[index]
		var anchor := _point(landmark.point, bounds)
		var rect := _label_rect(anchor, Vector2(18, 18), occupied)
		sheet.draw_line(anchor, rect.get_center(), INK, 1, true)
		_landmark(sheet, rect, index)
	if active.id == district.id:
		var anchor := _point(data.wagon, bounds)
		var rect := _label_rect(anchor, Vector2(25, 20), occupied)
		sheet.draw_line(anchor, rect.get_center(), RUST, 1.5, true)
		_wagon(sheet, rect)
	_road_names(sheet, roads, bounds, occupied)
	if bounds.has_point(data.reader):
		# Match the page projection so the point of the arrow shows the reader's heading.
		var direction: Vector2 = data.facing * DRAWING.size / bounds.size
		_reader(sheet, _point(data.reader, bounds), direction.normalized())
	_margin(sheet, district, data.landmarks)
	sheet._line(71, 413, 884, 413, INK)
	var street := {"ashby":"Elm St", "mill":"Mill St", "spur":"Pine St"}
	sheet._ink(226, 457, "Your utility wagon is on %s." % street[active.id], 18, sheet.pencil, RUST)


static func _point(point: Vector2, bounds: Rect2) -> Vector2:
	return DRAWING.position + (point - bounds.position) / bounds.size * DRAWING.size


static func _points(line: PackedVector2Array, bounds: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point in line:
		var projected := _point(point, bounds).clamp(PANEL.position + Vector2(9, 9), PANEL.end - Vector2(9, 9))
		if points.is_empty() or points[-1].distance_to(projected) > 0.5:
			points.append(projected)
	return points


static func _label_rect(anchor: Vector2, size: Vector2, occupied: Array[Rect2]) -> Rect2:
	var offsets := [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT,
			Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
	for offset: Vector2 in offsets:
		var center := (anchor + offset * (size + Vector2(3, 3))).clamp(
				PANEL.position + size * 0.5 + Vector2.ONE, PANEL.end - size * 0.5 - Vector2.ONE)
		var rect := Rect2((center - size * 0.5).round(), size)
		if _available(rect, occupied):
			occupied.append(rect)
			return rect
	var fallback := Rect2(anchor - size * 0.5, size)
	occupied.append(fallback)
	return fallback


static func _available(rect: Rect2, occupied: Array[Rect2]) -> bool:
	for other in occupied:
		if rect.grow(2).intersects(other):
			return false
	return PANEL.encloses(rect)


static func _landmark(sheet, rect: Rect2, index: int) -> void:
	sheet.draw_circle(rect.get_center(), rect.size.x * 0.5 + 1.0, INK, true, -1, true)
	sheet._ink(rect.position.x, rect.position.y + 14, String.chr(65 + index),
			13, sheet.mono, STOCK, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


static func _wagon(sheet, rect: Rect2) -> void:
	sheet.draw_rect(rect, RUST)
	sheet._ink(rect.position.x, rect.position.y + 15, "W", 15, sheet.mono, STOCK, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)

static func _reader(sheet, center: Vector2, forward: Vector2) -> void:
	var right := forward.orthogonal()
	sheet.draw_circle(center, 8.5, Color("#fff9e5"), true, -1, true)
	sheet.draw_colored_polygon(PackedVector2Array([center + forward*8, center-forward*5+right*5,
		center-forward*3, center-forward*5-right*5]), READER)


static func _road_names(sheet, roads: Array, bounds: Rect2, occupied: Array[Rect2]) -> void:
	var printed := {}
	for road: Dictionary in roads:
		var name := str(road.name).to_upper()
		if name.is_empty() or printed.has(name):
			continue
		var points := _points(road.points, bounds)
		var width: float = sheet.mono.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8
		for i in range(1, points.size()):
			var a := points[i - 1]
			var b := points[i]
			if a.distance_to(b) < width:
				continue
			var angle := (b - a).angle()
			if angle > PI / 2:
				angle -= PI
			elif angle <= -PI / 2:
				angle += PI
			var ex := Vector2(absf(cos(angle)), absf(sin(angle)))
			var size := ex * width + Vector2(ex.y, ex.x) * 15
			for t in [0.50, 0.22, 0.78, 0.12, 0.88, 0.34, 0.66]:
				var center := a.lerp(b, t)
				var rect := Rect2(center - size * 0.5, size)
				if not _available(rect, occupied):
					continue
				sheet.draw_set_transform(center, angle)
				sheet._block(-width * .5, -7.5, width, 15, ROAD)
				sheet._ink(-width * .5, 4.0, name, 12, sheet.mono, INK, width, HORIZONTAL_ALIGNMENT_CENTER)
				sheet.draw_set_transform(Vector2.ZERO)
				printed[name] = true
				occupied.append(rect)
				break
			if printed.has(name):
				break
		if not printed.has(name) and points.size() >= 2:
			# Short blocks on a bend can be too small for type along the road.
			var mid := floori(float(points.size()-1)/2)
			var anchor := points[mid].lerp(points[mid+1], .5)
			var rect := _label_rect(anchor, Vector2(width, 16), occupied)
			sheet._line(anchor.x, anchor.y, rect.get_center().x, rect.get_center().y, EDGE)
			sheet.draw_rect(rect, ROAD)
			sheet._ink(rect.position.x, rect.position.y + 12, name, 12, sheet.mono, INK,
				rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			printed[name] = true


static func _margin(sheet, district: Dictionary, landmarks: Array) -> void:
	sheet._ink(680, 132, "MAP KEY", 14, sheet.mono, INK)
	sheet._ink(837, 131, "N", 15, sheet.mono, INK)
	sheet._line(853, 134, 853, 115, INK, 1.5)
	sheet.draw_colored_polygon(PackedVector2Array([Vector2(853, 111), Vector2(849, 121), Vector2(857, 121)]), INK)
	var y := 150
	for index in landmarks.size():
		_landmark(sheet, Rect2(680, y, 18, 18), index)
		sheet._ink(708, y + 15, str(landmarks[index].name), 16, sheet.serif, INK, 156)
		y += 26
	_wagon(sheet, Rect2(678, y, 22, 19))
	sheet._ink(708, y + 15, "Your utility wagon", 16, sheet.serif, INK)
	y += 24
	_reader(sheet, Vector2(689, y + 9), Vector2.UP)
	sheet._ink(708, y + 15, "You are here", 16, sheet.serif, INK)
	y += 24
	sheet.draw_dashed_line(Vector2(678, y + 8), Vector2(700, y + 8), SERVICE, 2.0, 4.0, true)
	sheet._ink(708, y + 14, "Path or alley", 16, sheet.serif, INK)
	y += 22
	sheet._line(680, y, 863, y, EDGE)
	sheet._para(680, y + 26, 180, str(district.map_note), 17, sheet.pencil, RUST, 22)
