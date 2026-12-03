extends Node3D
## A continuous service territory. The Blender survey markers anchor each account and collider.
const STREET_MODEL = preload("res://assets/models/town_ashby.glb")
const NOVEMBER_SKY = preload("res://scripts/town_sky.gdshader")
const WAGONS := {"ashby": Vector2(-17,8.3), "mill": Vector2(-36,-60.1), "spur": Vector2(62,8.2)}
const FIRST := {"ashby":"meter_elm", "mill":"meter_202_mill", "spur":"meter_402_pine"}
const WAGON_REACH := 3.65
# Hood and cargo body sit below the taller glass cabin and roof rack.
const WAGON_BODY := AABB(Vector3(-2.43,.15,-.98), Vector3(4.86,1.01,1.96))
const WAGON_CABIN := AABB(Vector3(-2.09,1.0,-.91), Vector3(3.49,.88,1.82))
const GATE_HINGE := Vector3(7.13, 0, 4.48)
const DOG_START := Vector3(6.4, 0.02, 3.45)
const POLE := Vector3(-3, 1.5, -16.32)
const HATCH := Vector3(-3, 0.18, -19.45)

var model: Node3D
var meters := {}
var district_lots := {"ashby":[], "mill":[], "spur":[]}
var wagon: Node3D
var wagon_body: StaticBody3D
var painted := ShaderMaterial.new()
var treads: Node3D
var padlock: Node3D
var lot_dirt: Node3D
var inner_lids: Array[Node3D] = []
var lift_details: Array[Node3D] = []
var covers := {}
var snow_caps := {}
var footways: Array[PackedVector2Array] = []
var _district := "ashby"
var _lift_count := 0
var terrain: StaticBody3D
var gate_body: StaticBody3D
var gate: Node3D
var dog: Node3D
var lid: Node3D
var register: Node3D
var well: Node3D
var puddles: Node3D
var drizzle: CPUParticles3D
var daylight: DirectionalLight3D
var weather: Environment
var sky_paint: ShaderMaterial
var lawn_paint: ShaderMaterial
var _day := 1
var _dusk := -1.0
var _gate_open := false
var _friendly := false
var _gate_tween: Tween
var _lid_tween: Tween
var _dog_tween: Tween
var _dog_time := 0.0

func _ready() -> void:
	model = STREET_MODEL.instantiate()
	add_child(model)
	# Godot's GLTF importer keeps COLOR_0 on the mesh, but may leave the
	# imported material's vertex-paint flag off. The palette is the artwork.
	painted.shader = preload("res://scripts/town_paint.gdshader")
	for part in model.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).material_override = painted
	var lawns := model.find_child("DormantTurf", true, false) as MeshInstance3D
	if lawns:
		lawn_paint = ShaderMaterial.new()
		lawn_paint.shader = preload("res://scripts/town_turf.gdshader")
		lawn_paint.set_shader_parameter("lawn", preload("res://assets/textures/town_turf.jpg"))
		lawns.material_override = lawn_paint
	gate = model.find_child("LatchGate", true, false) as Node3D
	dog = model.find_child("Biscuit", true, false) as Node3D
	lid = model.find_child("CellarLid", true, false) as Node3D
	puddles = model.find_child("OvernightRain", true, false) as Node3D
	register = model.find_child("PoleRegister", true, false) as Node3D
	for part in model.get_children():
		if part.name.to_lower().begins_with("under"):
			well = part as Node3D
	wagon = model.find_child("FleetWagon", true, false)
	treads = model.find_child("MorningTreads", true, false)
	padlock = model.find_child("TrapPadlock", true, false)
	lot_dirt = model.find_child("UndisturbedLot", true, false)
	for stage in range(1, 3):
		inner_lids.append(model.find_child("InnerHatch" + str(stage),true,false))
	for stage in range(1, 4):
		lift_details.append(model.find_child("BelowLift" + str(stage), true, false))
	for marker: Node3D in model.find_children("Read_*", "Node3D", true, false):
		var parts := String(marker.name).split("_", false, 2)
		var id := parts[2]
		meters[id] = marker
		district_lots[parts[1]].append({"id":id, "point":Vector2(marker.position.x, marker.position.z)})
	for cover: Node3D in model.find_children("Cover_*", "MeshInstance3D", true, false):
		covers[String(cover.name).trim_prefix("Cover_")] = cover
	for cap: Node3D in model.find_children("Snow_*", "MeshInstance3D", true, false):
		snow_caps[String(cap.name).trim_prefix("Snow_")] = cap
	# Preserve the compacted tread and the dry wood below the earth in winter.
	var sheltered_paint := painted.duplicate() as ShaderMaterial
	for sheltered: Node3D in lift_details + inner_lids + [well,treads]:
		(sheltered as MeshInstance3D).material_override = sheltered_paint
	(treads as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ward: String in district_lots:
		for route: Dictionary in paper_map(ward).roads:
			footways.append(route.points)
	_make_sky()
	_make_drizzle()
	_build_collisions()
	_lettering()
	set_day(1)

func spawn_transform() -> Transform3D:
	var curb: Vector2 = WAGONS[_district] + Vector2(4.7,-2.5)
	var position_at_curb := Vector3(curb.x, .17, curb.y)
	var first: Node3D = meters[FIRST[_district]]
	var view := first.position - (position_at_curb + Vector3.UP * 1.56)
	return Transform3D(Basis.looking_at(view.normalized(), Vector3.UP), position_at_curb)

func paper_map(ward: String) -> Dictionary:
	var bounds: Rect2
	var lines: Array
	var paths: Array
	var landmarks: Array
	match ward:
		"mill":
			bounds = Rect2(-56,-97,81,50)
			lines = [["Mill St", -45,-61, 23,-61], ["Birch St", -40,-90, 23,-90],
				["11th St", 18,-96, 18,-48], ["Mill Court", -40,-90, -40,-61]]
			paths = [PackedVector2Array([Vector2(-40,-75),Vector2(18,-75)])]
			landmarks = [{"name":"Pump house", "point":Vector2(-47,-74)},
				{"name":"Oak via tracks", "point":Vector2(18,-52)}]
		"spur":
			bounds = Rect2(51,-46,83,67)
			lines = [["Pine St", 53,9, 101,9, 113,13, 126,13], ["Depot Rd", 53,-32, 56,-32, 62,-27, 126,-27],
				["Spur Rd",56,-32,56,9],["Turnaround",126,-27,126,13]]
			paths = [PackedVector2Array([Vector2(56,-9),Vector2(126,-9)])]
			landmarks = [{"name":"Freight depot", "point":Vector2(97,-38)},
				{"name":"To Elm", "point":Vector2(54,11)}]
		_:
			ward = "ashby"
			bounds = Rect2(-36,-53,90,83)
			lines = [["Oak St",-36,-32,54,-32], ["Elm St",-36,9,54,9], ["11th St",18,-53,18,29]]
			paths = [PackedVector2Array([Vector2(-27,-13),Vector2(18,-13)]),
				PackedVector2Array([Vector2(-3,4),Vector2(-3,-19)])]
			landmarks = [{"name":"Water tank","point":Vector2(-29,-47)},
				{"name":"Kroll’s","point":Vector2(28,-2)}, {"name":"Count","point":Vector2(-3,-17)}]
	var roads := []
	for line: Array in lines:
		var points := PackedVector2Array()
		for i in range(1,line.size(),2):
			points.append(Vector2(line[i],line[i+1]))
		roads.append({"name":line[0], "points":points})
	return {"bounds":bounds, "roads":roads, "paths":paths, "lots":district_lots[ward],
		"landmarks":landmarks, "wagon":WAGONS[ward]}

func footing_at(point: Vector3) -> String:
	var xz := Vector2(point.x,point.z)
	for line: PackedVector2Array in footways:
		for i in range(1,line.size()):
			if xz.distance_squared_to(Geometry2D.get_closest_point_to_segment(xz,line[i-1],line[i])) < 21.2:
				return "pavement"
	# The dirt alleys have a softer surface than the paved footways.
	return "yard"

func _make_sky() -> void:
	var cloud_cover := Sky.new()
	sky_paint = ShaderMaterial.new()
	sky_paint.shader = NOVEMBER_SKY
	cloud_cover.sky_material = sky_paint
	cloud_cover.radiance_size = Sky.RADIANCE_SIZE_32
	weather = Environment.new()
	weather.background_mode = Environment.BG_SKY
	weather.sky = cloud_cover
	weather.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	weather.ambient_light_color = Color("#e2e5e1")
	weather.ambient_light_energy = 0.89
	weather.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	weather.fog_enabled = true
	weather.fog_mode = Environment.FOG_MODE_DEPTH
	weather.fog_light_color = Color("#bbc0b5")
	weather.fog_depth_begin = 23.0
	weather.fog_depth_end = 105.0
	weather.fog_depth_curve = 1.3
	weather.fog_sky_affect = 0.04
	var sky_node := WorldEnvironment.new()
	sky_node.environment = weather
	add_child(sky_node)
	daylight = DirectionalLight3D.new()
	daylight.rotation_degrees = Vector3(-48, -32, 0)
	daylight.light_color = Color("#ffdbad")
	daylight.light_energy = 0.85
	daylight.shadow_enabled = true
	daylight.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	daylight.directional_shadow_max_distance = 37.0
	daylight.shadow_bias = 0.06
	daylight.shadow_normal_bias = 1.45
	add_child(daylight)

func _make_drizzle() -> void:
	var rain_tint := StandardMaterial3D.new()
	rain_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_tint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	rain_tint.albedo_color = Color(0.72, 0.77, 0.77, 0.34)
	var drop := QuadMesh.new()
	drop.size = Vector2(0.013, 0.14)
	drop.material = rain_tint
	drizzle = CPUParticles3D.new()
	drizzle.mesh = drop
	drizzle.amount = 92
	drizzle.lifetime = 0.9
	drizzle.local_coords = false
	drizzle.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drizzle.emission_box_extents = Vector3(4.5, 0.9, 4.5)
	drizzle.direction = Vector3(0.10,-1.0,0.02)
	drizzle.spread = 2.5
	drizzle.gravity = Vector3(0.6,-8.4,0.2)
	drizzle.initial_velocity_min = 2.7
	drizzle.initial_velocity_max = 3.4
	drizzle.scale_amount_min = 0.65
	drizzle.scale_amount_max = 1.14
	drizzle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drizzle.emitting = false
	add_child(drizzle)

func set_dusk(amount: float) -> void:
	var factor := clampf(amount, 0.0, 1.0)
	if not weather or absf(factor - _dusk) < 0.007:
		return
	_dusk = factor
	sky_paint.set_shader_parameter("dusk", factor)
	var morning := Color("#fff5e5") if _day == 1 else Color("#e7e9e3")
	daylight.light_color = morning.lerp(Color("#efab76"), factor)
	daylight.light_energy = lerpf(0.21 if _day == 1 else 0.14, 0.13, factor)
	daylight.rotation_degrees.x = lerpf(-41, -13, factor)
	weather.ambient_light_energy = lerpf(0.72, 0.43, factor)
	weather.fog_light_color = Color("#bdc4b9").lerp(Color("#b2a594"), factor)

func set_day(which: int, district_id: String = "ashby") -> void:
	_day = which
	_district = district_id if WAGONS.has(district_id) else "ashby"
	if not is_node_ready() and not is_instance_valid(model):
		return
	if _gate_tween: _gate_tween.kill()
	if _lid_tween: _lid_tween.kill()
	if _dog_tween: _dog_tween.kill()
	_gate_open = false
	_friendly = false
	_lift_count = 0
	var parked_at: Vector2 = WAGONS[_district]
	wagon.position = Vector3(parked_at.x,0,parked_at.y)
	wagon_body.position = wagon.position
	treads.visible = which == 4
	padlock.visible = which in [3,4]
	padlock.position = Vector3(.115,-.045,.005) if which == 4 else Vector3.ZERO
	lot_dirt.visible = which < 3
	for inner: Node3D in inner_lids:
		inner.rotation.x = 0
		inner.hide()
	for detail: Node3D in lift_details:
		detail.hide()
	for cover: Node3D in covers.values():
		cover.show()
	for cap: Node3D in snow_caps.values():
		cap.visible = which == 4
	var snow := 1.0 if which == 4 else (0.68 if which == 5 else 0.0)
	painted.set_shader_parameter("snow", snow)
	lawn_paint.set_shader_parameter("snow", snow)
	_gate_reset()
	if register: register.visible = which >= 2
	if puddles: puddles.visible = which == 2
	if lawn_paint: lawn_paint.set_shader_parameter("wetness", 1.0 if which == 2 else 0.0)
	if drizzle:
		drizzle.visible = which == 2
		drizzle.emitting = which == 2
	if lid:
		lid.visible = which >= 3
		lid.rotation.x = 0
	if well: well.visible = which >= 3
	if dog:
		dog.position = DOG_START
		dog.rotation = Vector3.ZERO
	if which == 1:
		sky_paint.set_shader_parameter("horizon", Color("#c8c9b9"))
		sky_paint.set_shader_parameter("zenith", Color("#889a9d"))
		sky_paint.set_shader_parameter("clouds", Color("#d6d4c2"))
	elif which >= 4:
		sky_paint.set_shader_parameter("horizon", Color("#d4d8d4"))
		sky_paint.set_shader_parameter("zenith", Color("#798fa9") if which == 5 else Color("#98a6b4"))
		sky_paint.set_shader_parameter("clouds", Color("#b0bfd1") if which == 5 else Color("#dee3e4"))
	else:
		sky_paint.set_shader_parameter("horizon", Color("#b3c0bd"))
		sky_paint.set_shader_parameter("zenith", Color("#788d96"))
		sky_paint.set_shader_parameter("clouds", Color("#c0ccc9"))
	_dusk = -1
	set_dusk(0)

func _gate_reset() -> void:
	if gate: gate.rotation.y = 0
	if gate_body: gate_body.rotation.y = 0

func _collision_box(parent: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var bounds := BoxShape3D.new()
	bounds.size = size
	var collider := CollisionShape3D.new()
	collider.shape = bounds
	collider.position = center
	parent.add_child(collider)

func _yard_fence(x1: float, z1: float, x2: float, z2: float) -> void:
	_collision_box(terrain, Vector3((x1+x2)*0.5, 0.61, (z1+z2)*0.5),
		Vector3(maxf(0.13, absf(x2-x1)), 1.22, maxf(0.13, absf(z2-z1))))

func _build_collisions() -> void:
	terrain = StaticBody3D.new()
	terrain.name = "Ground_and_structures"
	add_child(terrain)
	_collision_box(terrain, Vector3(37,-0.48,-33), Vector3(200,1,142))
	# House footprints include their weatherboard cladding, separate from their porches.
	for lot in [
		[-10,-2.72,6.85,6.42],[5,-2.72,7.08,6.42],[5,-23.25,7,6.62],[-11,-23.1,6.9,6.94],
		[-26,-2,7.1,6.3],[-25,-23.7,7.4,6],[-38,-24,7,6.6],[-39,-2,6.5,7.6],
		[-30,18,6.9,6],[-16,18,6.8,6.6],[-2.1,19,7.3,6.8],[10.2,19.1,6.9,7.6],
		[-27,-41,7.5,7],[-13,-41,6.8,6.3],[1,-40.2,7,6],[11,-42.4,6.5,7.6],
		[29,-24,7,7],[30.8,19.2,6.7,7],[44,18,7.3,6.4],[43,-24,7.2,6.7],[28,-2.20,8.90,7.52],
		[-16.4,-7.6,2.7,2.6],[8.9,-7.9,2.45,2.75],[-14.7,-18.2,2.7,2.4],[9.1,-18.5,2.8,2.6],
		[-25,-8,3,3],[-24,-18.9,3.4,3]
	]:
		_collision_box(terrain, Vector3(lot[0],2,lot[1]), Vector3(lot[2],4,lot[3]))
	# Low porch decks, which have no mandatory book interactions.
	for porch in [[-10.82,1.30],[4.15,1.30],[4.16,-27.38],[-11.84,-27.39]]:
		_collision_box(terrain, Vector3(porch[0],0.22,porch[1]), Vector3(3.12,0.44,1.40))
	for vehicle in [[-22,-31.1],[6.8,14.9],[27,-29.4]]:
		_collision_box(terrain,Vector3(vehicle[0],0.77,vehicle[1]),Vector3(4.55,1.45,1.76))
	for line in [
		[0.8,4.48,7.13,4.48],[8.48,4.48,10.38,4.48],[0.8,4.48,0.8,-7.28],[10.38,4.48,10.38,-7.28],
		[-16.4,-9.77,-11.5,-9.77],[-9.8,-9.77,-4.3,-9.77],[0.8,-9.77,4.2,-9.77],[5.75,-9.77,10.4,-9.77],
		[-17.2,-16.35,-8,-16.35],[0.3,-16.0,6.6,-16.0],[7.95,-16,10.4,-16]
	]:
		_yard_fence(line[0],line[1],line[2],line[3])
	for x in [-16.5,-4.1,.65,10.55]:
		_yard_fence(x,-9.8,x,-6.8)
	for p in [[-14,5.09],[13,5.09],[-32,5.09],[-5,-11.1],[13.2,-11.1],[-26,-11.1],[-3,-16.61],
		[-17.7,2.43],[-3.74,2.65],[11.42,2.05],[-13.7,-6.4],[-4.9,-8.1],[1.34,-8],
		[11.1,-10],[-18.7,-8.4],[-7,-17.8],[-.31,-24.45],[-.34,-27.6],[-17.1,-27.1],[11.4,-26.96]]:
		_collision_box(terrain,Vector3(p[0],1.6,p[1]),Vector3(.26,3.2,.26))
	for marker: Node3D in model.find_children("Solid_*", "Node3D", true, false):
		_collision_box(terrain,marker.position,marker.scale.abs())
	# Follow the continuous treeline around all three districts.
	_collision_box(terrain,Vector3(-56,2,-32),Vector3(1,4,138))
	_collision_box(terrain,Vector3(133,2,-32),Vector3(1,4,138))
	_collision_box(terrain,Vector3(38,2,-99),Vector3(191,4,1))
	_collision_box(terrain,Vector3(38,2,35),Vector3(191,4,1))
	wagon_body = StaticBody3D.new()
	wagon_body.name = "Utility_wagon"
	add_child(wagon_body)
	_collision_box(wagon_body,Vector3(0,.77,0),Vector3(4.55,1.45,1.76))
	gate_body = StaticBody3D.new()
	gate_body.name = "Gate_sweep"
	gate_body.position = GATE_HINGE
	add_child(gate_body)
	_collision_box(gate_body,Vector3(.65,.49,0),Vector3(1.29,.98,.10))

func _sign(words: String, point: Vector3, yaw: float, size: float, ink: Color, font_size: int = 64, parent: Node3D = self) -> void:
	var label := Label3D.new()
	label.text = words
	label.font_size = font_size
	label.pixel_size = size
	label.modulate = ink
	label.shaded = true
	label.outline_size = 0
	label.double_sided = false
	label.position = point
	label.rotation.y = yaw
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.visibility_range_end = 34
	parent.add_child(label)

func _lettering() -> void:
	var ink := Color("#2e4138")
	for line in [["1203",-10.82,2.09,1],["1207",4.15,2.09,1],["1115",4.16,-28.16,-1],["1119",-11.83,-28.16,-1]]:
		_sign(line[0],Vector3(line[1],2.46,line[2]+.092*line[3]),0 if line[3]>0 else PI,.00377,ink)
	for plate in [["03",-7.5,.775,1],["07",7.8,.775,1],["15",7.5,-26.855,-1]]:
		_sign(plate[0], Vector3(plate[1],1.225,plate[2]), 0 if plate[3]>0 else PI, .00118, ink)
	for street in [["ELM ST",4.76],["OAK ST",-27.61]]:
		for s in [1,-1]:
			_sign(street[0],Vector3(13.81,2.61,street[1]+.043*s),0 if s==1 else PI,.00364,Color("#e0ddc3"))
			_sign("11TH ST",Vector3(13.81+.043*s,2.92,street[1]),PI*.5*s,.00306,Color("#e0ddc3"))
	_sign("K R O L L ’ S   G R O C E R Y",Vector3(28,3.34,1.779),0,.00825,Color("#5c5343"))
	_sign("A S H B Y",Vector3(-29,12.68,-44.62),0,.0092,Color("#586e63"))
	for side in [-1,1]:
		_sign("CW   G & L",Vector3(-.01,.83,.907*side),0 if side>0 else PI,.0027,Color("#4c6255"),64,wagon)
	for marker: Node3D in model.find_children("Plate_*","Node3D",true,false):
		_sign(String(marker.name).trim_prefix("Plate_"),marker.position,0 if marker.basis.z.z > 0 else PI,.00365,ink)
	for marker: Node3D in model.find_children("Street_*","Node3D",true,false):
		var words := String(marker.name).trim_prefix("Street_").to_upper() + (" RD" if marker.name == &"Street_Depot" else " ST")
		for side in [-1,1]:
			_sign(words,marker.position + Vector3.BACK*.09*mini(0,side),0 if side>0 else PI,.0031,Color("#e0ddc3"))
	for marker: Node3D in model.find_children("Cross_*","Node3D",true,false):
		var words := String(marker.name).split("_")[1].to_upper()
		for side in [-1,1]:
			_sign(words + (" RD" if words == "SPUR" else " ST"),marker.position+Vector3.RIGHT*.09*mini(0,side),PI*.5*side,.00275,Color("#e0ddc3"))
	for marker: Node3D in model.find_children("Letter_*","Node3D",true,false):
		var pump := marker.name == &"Letter_PumpHouse"
		_sign("ASHBY  •  PUMP No. 2" if pump else "SPUR END", marker.position,0,.0067 if pump else .0080,ink)
	var boards := {"MillFlats":"MILL FLATS ↑","OakStreet":"↓ OAK WARD","SpurEnd":"SPUR END →","ElmStreet":"← ELM STREET"}
	for marker: Node3D in model.find_children("Board_*","Node3D",true,false):
		for side in [-1,1]:
			_sign(boards[String(marker.name).trim_prefix("Board_")],marker.position+Vector3.BACK*.132*mini(0,side),0 if side>0 else PI,.0038,Color("#e9ddbb"))

func get_target(origin: Vector3, forward: Vector3) -> String:
	var parked := wagon.position
	var from_wagon := origin - parked
	var ray_end := from_wagon + forward * WAGON_REACH
	if WAGON_BODY.intersects_segment(from_wagon,ray_end) != null or WAGON_CABIN.intersects_segment(from_wagon,ray_end) != null:
		return "car"
	var points := {}
	for lot: Dictionary in district_lots[_district]:
		var marker: Node3D = meters[lot.id]
		if marker.basis.z.dot(origin-marker.position) > -.18:
			points[lot.id] = marker.position
	# Also accept the forgiving near-door cone on small touchscreens.
	points["car"] = parked + Vector3(clampf(origin.x-parked.x,-1.6,1.52),1.01, -.91 if origin.z < parked.z else .91)
	points["dog"] = dog.position + Vector3(-.35,.75,0) if dog else DOG_START + Vector3.UP*.75
	points["gate"] = GATE_HINGE + Vector3(.65,.83,0).rotated(Vector3.UP, gate_body.rotation.y)
	points["gap"] = POLE if _day >= 2 else POLE + Vector3.UP*.72
	if _day >= 3: points["trap"] = HATCH
	var picked := ""
	var best := -1.0
	for id: String in points:
		var spot: Vector3 = points[id]
		var distance := origin.distance_to(spot)
		var limit := 3.05
		if id == "car": limit = WAGON_REACH
		if id == "gap": limit = 3.55
		var delta := spot-origin
		if distance > limit or distance < .04: continue
		var aim := forward.dot(delta/distance)
		# The context button is usable with a steady horizon on a small touch screen.
		if aim < (0.53 if distance < 1.45 else 0.78): continue
		var quality := aim*1.65 - distance*.12
		if quality > best:
			best = quality
			picked = id
	return picked

func act(id: String) -> void:
	if snow_caps.has(id):
		snow_caps[id].hide()
	if covers.has(id):
		covers[id].hide()
	match id:
		"gate":
			_gate_open = not _gate_open
			if _gate_tween: _gate_tween.kill()
			_gate_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
			var angle := deg_to_rad(92.0) if _gate_open else 0.0
			_gate_tween.tween_property(gate_body,"rotation:y",angle,.34)
			if gate: _gate_tween.tween_property(gate,"rotation:y",angle,.34)
		"dog", "befriended":
			_friendly = true
			if dog:
				if _dog_tween: _dog_tween.kill()
				_dog_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
				_dog_tween.tween_property(dog,"position",Vector3(5.75,.02,3.42),.47)
				_dog_tween.tween_property(dog,"rotation:y",.88,.47)
		"trap":
			if _day == 4:
				if _lid_tween: _lid_tween.kill()
				_lid_tween = create_tween().set_trans(Tween.TRANS_SINE)
				_lid_tween.tween_property(padlock,"position:x",.15,.14)
				_lid_tween.tween_property(padlock,"position:x",.115,.18)
				return
			if _day != 5 or _lift_count >= 3: return
			lift_details[_lift_count].show()
			_lift_count += 1
			if _lift_count <= inner_lids.size():
				inner_lids[_lift_count-1].show()
			var opening: Node3D = lid if _lift_count == 1 else inner_lids[_lift_count-2]
			_lid_tween = create_tween().set_trans(Tween.TRANS_SINE)
			_lid_tween.tween_property(opening,"rotation:x",deg_to_rad(-81),.55)

func _process(delta: float) -> void:
	if _day == 2 and drizzle:
		var eye := get_viewport().get_camera_3d()
		if eye:
			drizzle.global_position = eye.global_position + Vector3.UP*2.35
	if not dog: return
	_dog_time += delta
	dog.rotation.z = sin(_dog_time*(3.4 if _friendly else 1.3))*(.022 if _friendly else .009)
