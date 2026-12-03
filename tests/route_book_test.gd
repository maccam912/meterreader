extends SceneTree

# Exercise the field, handheld and dock with the same serializable save data as a player.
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
	check(shift.mode == "route", "filed %s with %d digits" % [shift.read_id, width])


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
			var covers: Dictionary = shift.town.covers if stop.has("access") else shift.town.snow_caps
			var obstruction: Node3D = covers.get(source.id)
			check(is_instance_valid(obstruction) and obstruction.visible, "visible obstruction at " + source.address)
			shift._command("interact")
			check(shift.mode == "route" and shift.access_cleared.has(source.id), "access action for " + source.address)
			check(is_instance_valid(obstruction) and not obstruction.visible, "meter glass uncovered at " + source.address)
		shift._command("interact")
		if not check(shift.mode == "meter" and shift.read_id == source.id, "open the meter at " + source.address):
			continue
		if index == 0:
			var begin := shift.minutes
			shift._physics_process(4.0)
			check(shift.minutes == begin + 2.0, "reading time counts as fieldwork")
		# Two distinct days get an in-range misread. Billing must charge each once.
		var entered := actual + int(index == 0 and shift.day in [1, 4])
		file_read(entered, int(stop.get("digits", 4)))
		check(stop.get("entered", -1) == entered and stop.result == "read", "persist entry for " + source.address)
		if shift.day == 2 and index == 4:
			var at: Vector3 = shift.player.position
			var when := shift.minutes
			shift._command("pause")
			fresh_shift(shift.checkpoint)
			check(shift.day == 2 and shift.mode == "route" and shift._view().reads == 5, "resume an actual half-finished sheet")
			check(shift.player.position.distance_to(at) < 0.001 and is_equal_approx(shift.minutes, when), "restore walk position and clock")
			check(shift.access_cleared.has("meter_206_mill") and not shift.town.covers.meter_206_mill.visible, "restore a cleared meter cover")
	check(shift.finish_minute >= 0 and shift._view().reads == 10 and shift._view().estimates == 0, "ten reads finish a sheet independently of the supplement")


func check_evidence() -> void:
	var day := shift.day
	var post: Vector3 = shift.town.POLE + (Vector3.UP * 0.72 if day == 1 else Vector3.ZERO)
	inspect("gap", post, Vector3.RIGHT)
	check(shift.inspected_wire, "inspect the 1117 service drop")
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
	check(shift.pole_filed and shift._view().reads == 10 and shift.stops.size() == 11, "one supplemental entry outside paid totals")
	for i in shift.assignment.hatch.size():
		inspect("trap", shift.town.HATCH, Vector3.RIGHT)
		check(shift.hatch_depth == i + 1, "day %d hatch stage %d" % [day, i + 1])
		if day == 4:
			check(shift.town.padlock.visible and shift.town._lift_count == 0 and not shift.town.lift_details[0].visible, "Thursday's loose lock leaves the hatch closed")
		if day == 5:
			check(shift.town.lift_details[i].visible, "new crawlspace geometry visible after lifting")
		if day == 5 and i == 1:
			fresh_shift(shift.checkpoint)
			check(shift.hatch_depth == 2 and shift.pole_filed and shift._view().complete, "restore two lifts and a finished sheet")
	if day == 5:
		check(shift._view().third_lift and "38 OF 36" in shift.notes.back().text, "final physical lift reveals the impossible entry")
		check(shift.stops.size() == 12 and shift.stops[shift.stop_index].id == "below", "handheld scrolls to the new account")
		fresh_shift(shift.checkpoint)
		shift._command("book")
		shift._command("estimate")
		var final_entry: Dictionary = shift.stops[shift.stop_index]
		check(shift.mode == "book" and final_entry.id == "below" and final_entry.result == "unassigned", "restored entry 38 cannot be estimated")
		check(shift._view().reads == 10 and shift._view().estimates == 0, "unassigned account stays out of paid totals")
		shift._command("back")


func dock() -> void:
	if park():
		shift._command("interact")
	check(shift.mode == "report", "use this district's wagon to print the sheet")


func run_book() -> void:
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
		check_paid_stops()
		check_evidence()
		dock()
		if number == 3:
			fresh_shift(shift.checkpoint)
			check(shift.mode == "report" and shift.weekly_reads == 20, "restoring a printout does not double its pay")
		shift._command("next_day")
	check(shift.mode == "end" and shift.checkpoint.ended and not shift._view().has_save, "five printed sheets complete the campaign")
	check(shift.weekly_reads == 50 and shift.weekly_estimates == 0 and is_equal_approx(shift.weekly_pay, 278.0), "separate paid reads, estimates and billing over the week")
	check(shift.mystery == 5 and "38 OF 36" in shift._view().ending, "investigation ending survives clock-out")

	# Play a second week without ever entering the gap. After sunset you can still dock.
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
		elif number == 2:
			var first: Node3D = shift.town.meters[shift.stops[0].id]
			inspect(shift.stops[0].id, first.global_position, first.global_basis.z.normalized())
			shift.minutes = shift.SUNSET - 0.25
			shift._physics_process(1.0)
			check(shift.mode == "meter" and not shift.frozen, "allow the inspection in hand at sunset")
			instrument_key(KEY_ESCAPE)
			shift._physics_process(1.0)
			check(shift.frozen and shift.finish_minute == shift.SUNSET, "sunset closes remaining accounts")
		else:
			for _entry in 10:
				shift._command("book")
				shift._command("estimate")
		check(shift._view().estimates == (9 if number == 1 else 10) and shift.stops.size() == 10, "complete ten paid entries with no supplemental investigation")
		dock()
		shift._command("next_day")
	check(shift.mode == "end" and shift.mystery == 0 and shift.notes.is_empty(), "optional mystery stays entirely optional")
	check(shift.weekly_estimates == 49 and shift.weekly_reads == 1 and is_equal_approx(shift.weekly_pay, 282.0), "mixed reads and estimates earn the fixed book rate")

	fresh_shift({"version":1, "day":2, "dog_trust":40, "mystery":1, "billing":1, "previous_best":486, "ended":false})
	check(shift.mode == "depot" and shift.day == 2 and shift.district.id == "mill", "load an old prototype morning")
	check(shift.dog_trust == 40 and shift.mystery == 1 and shift._view().pay == "$54.40" and shift.stops.size() == 10, "legacy reader resumes with the expanded assignment")
	shift._command("depart")
	check(shift.checkpoint.version == 2 and shift.checkpoint.where == "route", "legacy save advances to the field format")
	shift.free()
	await create_timer(0.6).timeout
	if failures == 0:
		print("Five shifts, 50 physical reads, access, weather, mystery, pay, save migration and optional playthrough passed.")
	quit(int(failures > 0))
