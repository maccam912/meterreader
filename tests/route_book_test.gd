extends SceneTree

# Exercise the field, handheld and end-of-shift printout with the same serializable save data as a player.
class TestShift extends "res://scripts/main.gd":
	func _save_checkpoint(ended: bool = false) -> void:
		checkpoint = _snapshot(ended)

	func _load_checkpoint() -> void:
		pass

	func _load_prefs() -> void:
		pass

	func _log(_event: String, _fields: Dictionary = {}) -> void:
		pass


var shift: TestShift
var failures := 0


func _initialize() -> void:
	call_deferred("run_book")


func check(condition: bool, label: String) -> bool:
	if not condition:
		failures += 1
		printerr("FAILED ", label)
	return condition


func fresh_shift(saved := {}) -> void:
	if is_instance_valid(shift):
		shift.free()
	shift = TestShift.new()
	root.add_child(shift)
	if saved.is_empty():
		shift._command("start")
	else:
		# Godot JSON loads numbers as floats, including stop indices and readings.
		shift.checkpoint = JSON.parse_string(JSON.stringify(saved))
		shift._command("continue")


func aim(id: String, point: Vector3, outward: Vector3) -> bool:
	var stand := point + outward * 1.5
	stand.y = 0.16
	var direction: Vector3 = point - (stand + Vector3.UP * shift.player.eye.position.y)
	shift.player.place(Transform3D(Basis.looking_at(direction.normalized(), Vector3.UP), stand))
	var detected: String = shift.town.get_target(shift.player.eye.global_position, -shift.player.eye.global_basis.z)
	return check(detected == id, "day %d: aiming from outside %s selected '%s'" % [shift.day, id, detected])


func park() -> bool:
	var door: Vector3 = shift.town.wagon.position + Vector3(0, 1.01, -0.91)
	return aim("car", door, Vector3.FORWARD)


func inspect(id: String, point: Vector3, outward: Vector3) -> void:
	if aim(id, point, outward):
		shift._command("interact")


func instrument_key(code: int) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	root.push_input(event)


func file_read(number: int, width: int, confirmation := false) -> void:
	for digit in str(number).pad_zeros(width):
		instrument_key(KEY_0 + int(digit))
	instrument_key(KEY_ENTER)
	check(shift.meter._warning == confirmation, "hi/lo check for %s, day %d" % [shift.read_id, shift.day])
	if confirmation:
		instrument_key(KEY_ENTER)
	shift.meter._process(0.5)
	check(shift.mode in ["route", "report"], "filed %s with %d digits" % [shift.read_id, width])


func check_paid_stops() -> void:
	var view := shift._view()
	check(view.total == 10 and view.reads == 0 and view.estimates == 0, "clean ten-house morning sheet")
	for source: Dictionary in shift.district.stops:
		var index := shift._stop_for(source.id)
		if not check(index >= 0 and shift.town.meters.has(source.id), "physical account for " + source.address):
			continue
		var marker: Node3D = shift.town.meters[source.id]
		if not aim(source.id, marker.global_position, marker.global_basis.z.normalized()):
			continue
		var stop: Dictionary = shift.stops[index]
		var days_since := 4 if shift.day == 5 else (2 if shift.day == 4 else 0)
		var scale_count := maxi(days_since, 1)
		check(is_equal_approx(float(stop.usage), float(source.usage) * scale_count), "expected usage interval for " + source.address)
		if days_since > 0:
			check(int(stop.last) == floori(source.value), "last field value for " + source.address)
		var actual := floori(source.value + source.usage * days_since)
		check(floori(stop.value) == actual, "return reading for " + source.address)
		if stop.has("access") or (shift.day == 4 and stop.kind == "dial"):
			var is_brush: bool = stop.get("access", "") == "brush"
			var covers: Dictionary = shift.town.covers if stop.has("access") else shift.town.snow_caps
			if is_brush:
				covers = shift.town.brush
			var obstruction: Node3D = covers.get(source.id)
			check(is_instance_valid(obstruction) and obstruction.visible, "visible obstruction at " + source.address)
			shift._command("interact")
			if stop.get("access", "") == "knock":
				check(not shift.access_cleared.has(source.id), "locked cupboard directs the reader to the house door")
				var door: Node3D = shift.town.knock_doors[source.id]
				inspect("door_" + str(source.id), door.global_position, door.global_basis.z.normalized())
				aim(source.id, marker.global_position, marker.global_basis.z.normalized())
			check(shift.mode == "route" and shift.access_cleared.has(source.id), "access action for " + source.address)
			if is_brush and is_instance_valid(obstruction):
				var plant := obstruction as MeshInstance3D
				var parted := plant.find_blend_shape_by_name("Parted")
				var tween: Tween = shift.town._access_tweens[source.id]
				check(plant.visible and is_zero_approx(plant.get_blend_shape_value(parted)), "branches start at the glass")
				tween.custom_step(.25)
				var bend := plant.get_blend_shape_value(parted)
				check(bend > 0 and bend < 1, "branches bend over time at " + source.address)
				tween.custom_step(1.0)
				check(plant.visible and is_equal_approx(plant.get_blend_shape_value(parted), 1), "parted branches stay visible")
			elif stop.has("access") and is_instance_valid(obstruction):
				var tween: Tween = shift.town._access_tweens[source.id]
				tween.custom_step(.23)
				check(absf(obstruction.rotation.x) > .05 and absf(obstruction.rotation.x) < PI/2, "cover swings on its hinge")
				tween.custom_step(.40)
				check(obstruction.visible and absf(obstruction.rotation.x) > PI/2, "cover stays raised at " + source.address)
			else:
				var tween: Tween = shift.town._access_tweens[source.id]
				tween.custom_step(.15)
				check(obstruction.visible and obstruction.get("blend_shapes/Swept") > 0, "snow sweeps off " + source.address)
				tween.custom_step(.26)
				var falling: float = obstruction.get("blend_shapes/Settled")
				check(falling > 0 and falling < 1, "loose snow falls from the glass")
				tween.custom_step(.6)
				check(obstruction.visible and is_equal_approx(obstruction.get("blend_shapes/Settled"), 1), "snow stays at the foot of the meter")
		shift._command("interact")
		if not check(shift.mode == "meter" and shift.read_id == source.id, "open the meter at " + source.address):
			continue
		if index == 0:
			shift._physics_process(86400.0)
			check(shift.mode == "meter" and stop.result == "", "take unlimited time over a meter")
		# Two distinct days get an in-range misread. Billing must charge each once.
		var entered := actual + int(index == 0 and shift.day in [1, 4])
		file_read(entered, int(stop.get("digits", 4)))
		check(stop.get("entered", -1) == entered and stop.result == "read", "persist entry for " + source.address)
		if shift.day == 1 and source.id == "meter_1215_elm":
			check(shift.stops[shift.stop_index].address == "1123 OAK", "finishing west Elm selects west Oak")
		if shift.day == 2 and index == 4:
			var at: Vector3 = shift.player.position
			shift._command("pause")
			fresh_shift(shift.checkpoint)
			check(shift.day == 2 and shift.mode == "route" and shift._view().reads == 5, "resume an actual half-finished sheet")
			check(shift.player.position.distance_to(at) < 0.001, "restore walk position")
			check(shift.access_cleared.has("meter_206_mill") and absf(shift.town.covers.meter_206_mill.rotation.x) > PI/2, "restore a cleared meter cover")
		if shift.day == 1 and stop.get("access", "") == "brush":
			fresh_shift(shift.checkpoint)
			var reloaded: MeshInstance3D = shift.town.brush[source.id]
			check(reloaded.visible and is_equal_approx(reloaded.get_blend_shape_value(0), 1), "resume with branches already parted")
		if shift.day == 4 and source.id == "meter_214_mill":
			fresh_shift(shift.checkpoint)
			var snow: MeshInstance3D = shift.town.snow_caps[source.id]
			check(snow.visible and is_equal_approx(snow.get("blend_shapes/Settled"), 1), "restore displaced snow on the ground")
	check(shift.mode == "report" and shift._view().reads == 10 and shift._view().estimates == 0, "tenth paid read prints the shift report in the field")


func check_evidence() -> void:
	var day := shift.day
	var post: Vector3 = shift.town.POLE + (Vector3.UP * 0.72 if day == 1 else Vector3.ZERO)
	inspect("gap", post, Vector3.RIGHT)
	check(shift.inspected_wire, "inspect the 1117 service drop")
	if day == 2:
		var plant: MeshInstance3D = shift.town.brush.service_drop
		var motion: Tween = shift.town._access_tweens.service_drop
		motion.custom_step(.28)
		check(plant.get("blend_shapes/Parted") > 0 and plant.get("blend_shapes/Parted") < 1, "wet sumac bends away from the unlisted post")
		fresh_shift(shift.checkpoint)
		check(is_equal_approx(shift.town.brush.service_drop.get("blend_shapes/Parted"), 1), "restored post stays parted")
	check(shift.town.register.visible == (day >= 2) and shift.town.lid.visible == (day >= 3), "the post and hatch appear on the right day")
	check(shift.town.treads.visible == (day == 4) and shift.town.padlock.visible == (day in [3, 4]), "snow trail and locked hatch follow the dispatch")
	var notes_before := shift.notes.size()
	if day == 1:
		inspect("gap", post, Vector3.RIGHT)
		check(shift.notes.size() == notes_before, "revisiting a clue keeps one note")
		return
	if day == 4:
		var prefiled: Dictionary = shift.stops[shift._stop_for("pole")]
		check(prefiled.result == "read" and prefiled.entered == 70 and "05:12" in prefiled.code, "morning upload carries its timestamp and actual read")
	inspect("gap", post, Vector3.RIGHT)
	if not check(shift.mode == "meter" and shift.read_id == "pole", "read the unlisted service in person"):
		return
	file_read(floori(shift.assignment.pole.value), 4, day in [2, 5])
	check(shift.pole_filed and shift._view().reads == 0 and shift.stops.size() == 11, "one supplemental entry outside paid totals")
	for i in shift.assignment.hatch.size():
		inspect("trap", shift.town.HATCH, Vector3.RIGHT)
		check(shift.hatch_depth == i + 1, "day %d hatch stage %d" % [day, i + 1])
		if day == 4:
			check(shift.town.padlock.visible and shift.town._lift_count == 0 and not shift.town.lift_details[0].visible, "Thursday's loose lock leaves the hatch closed")
		if day in [3,4]:
			var resting: float = shift.town.padlock.rotation.z
			shift.town._lid_tween.custom_step(.1)
			check(absf(shift.town.padlock.rotation.z - resting) > .08, "padlock moves around its shackle")
			shift.town._lid_tween.custom_step(.6)
			check(is_equal_approx(shift.town.padlock.rotation.z, resting), "padlock settles back")
		if day == 5:
			check(shift.town.lift_details[i].visible, "new crawlspace geometry visible after lifting")
		if day == 5 and i == 1:
			fresh_shift(shift.checkpoint)
			check(shift.hatch_depth == 2 and shift.pole_filed and shift.mode == "route", "restore two lifts during the shift")
	if day == 5:
		check(shift._view().third_lift and "38 OF 36" in shift.notes.back().text, "final physical lift reveals the impossible entry")
		check(shift.stops.size() == 12 and shift.stops[shift.stop_index].id == "below", "handheld scrolls to the new account")
		fresh_shift(shift.checkpoint)
		shift._command("book")
		shift._command("estimate")
		var final_entry: Dictionary = shift.stops[shift.stop_index]
		check(shift.mode == "book" and final_entry.id == "below" and final_entry.result == "unassigned", "restored entry 38 cannot be estimated")
		check(shift._view().reads == 0 and shift._view().estimates == 0, "unassigned account stays out of paid totals")
		shift._command("back")


func run_book() -> void:
	# Come off the opposite end of Elm by choosing entries out of book order.
	fresh_shift()
	shift._command("depart")
	for id: String in ["meter_1215_elm","meter_elm","meter_1213_elm","meter_dog","meter_1211_elm"]:
		shift._command("book")
		while shift.stops[shift.stop_index].id != id:
			shift._command("next_stop")
		shift._command("estimate")
	check(shift.stops[shift.stop_index].address == "1115 OAK", "east Elm selects the nearby Oak account")
	fresh_shift()
	var expected_districts := ["ashby", "mill", "spur", "mill", "ashby"]
	for number in range(1, 6):
		check(shift.mode == "depot" and shift.day == number, "morning %d" % number)
		check(shift.district.id == expected_districts[number - 1], "district assignment")
		check(shift.billing == int(number in [2, 5]), "billing applies only the preceding morning's returns")
		shift._command("depart")
		if park():
			shift._command("interact")
			check(shift.mode == "book", "wagon opens unfinished book")
			shift._command("back")
		shift._command("map")
		for page in 3:
			var view := shift._view()
			check(view.map_data.lots.size() == 10 and view.map_data.bounds.has_point(view.map_data.wagon), "ten plotted houses and a marked wagon on " + str(view.map_district.name))
			shift._command("next_page")
		shift._command("back")
		if number == 1:
			var latch: Vector3 = shift.town.GATE_HINGE + Vector3(0.65, 0.83, 0)
			inspect("gate", latch, Vector3.BACK)
			inspect("gate", latch, Vector3.BACK)
			inspect("gate", latch, Vector3.BACK)
			check(shift.fed and shift.gate_open, "feed the dog and open its physical gate")
		check_evidence()
		check_paid_stops()
		if number == 3:
			fresh_shift(shift.checkpoint)
			check(shift.mode == "report" and shift.weekly_reads == 20, "restoring a printout does not double its pay")
		shift._command("next_day")
	check(shift.mode == "end" and shift.checkpoint.ended and not shift._view().has_save, "five printed sheets complete the campaign")
	check(shift.weekly_reads == 50 and shift.weekly_estimates == 0 and is_equal_approx(shift.weekly_pay, 278.0), "separate paid reads, estimates and billing over the week")
	check(shift.mystery == 5 and "38 OF 36" in shift._view().ending, "investigation ending survives clock-out")

	# A second week uses estimates and leaves all optional evidence untouched.
	fresh_shift()
	for number in range(1, 6):
		shift._command("depart")
		if number == 1:
			var id := "meter_1211_elm"
			var marker: Node3D = shift.town.meters[id]
			inspect(id, marker.global_position, marker.global_basis.z.normalized())
			file_read(floori(shift.stops[shift._stop_for(id)].value), 4)
			for _entry in 9:
				shift._command("book")
				shift._command("estimate")
		else:
			var sky_color: Color = shift.town.daylight.light_color
			shift._physics_process(86400.0)
			check(shift.mode == "route" and shift._view().estimates == 0 and shift.town.daylight.light_color == sky_color, "idle without auto-estimates or changing light")
			for _entry in 10:
				shift._command("book")
				shift._command("estimate")
		check(shift._view().estimates == (9 if number == 1 else 10) and shift.stops.size() == 10, "complete ten paid entries with no supplemental investigation")
		check(shift.mode == "report" and shift.checkpoint.where == "report", "tenth estimate opens and saves the report")
		shift._command("next_day")
	check(shift.mode == "end" and shift.mystery == 0 and shift.notes.is_empty(), "optional mystery stays entirely optional")
	check(shift.weekly_estimates == 49 and shift.weekly_reads == 1 and is_equal_approx(shift.weekly_pay, 282.0), "mixed reads and estimates earn the fixed book rate")

	shift.free()
	await create_timer(0.6).timeout
	if failures == 0:
		print("Five shifts, 50 physical reads, access, weather, mystery, pay, continued shifts and optional playthrough passed.")
	quit(int(failures > 0))
