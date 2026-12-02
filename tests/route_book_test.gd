extends SceneTree

# Run the accounting paths in memory. A CI check must never replace a player's morning.
class TestShift extends "res://scripts/main.gd":
	func _save_checkpoint(ended: bool = false) -> void:
		checkpoint = {"day":day, "ended":ended}

	func _load_checkpoint() -> void:
		pass

	func _load_prefs() -> void:
		pass

	func _log(_event: String, _fields: Dictionary = {}) -> void:
		pass


var failures := 0


func _initialize() -> void:
	call_deferred("run_book")


func check(condition: bool, note: String) -> void:
	if not condition:
		failures += 1
		printerr("FAILED ", note)


func estimate(shift: TestShift) -> void:
	shift._command("book")
	shift._command("estimate")


func run_book() -> void:
	var shift := TestShift.new()
	root.add_child(shift)
	shift._command("start")
	shift._command("depart")
	shift._open_meter("meter_elm", shift.stops[0])
	var begin := shift.minutes
	shift._physics_process(4.0)
	check(shift.minutes == begin + 2.0, "reading time counts as fieldwork")
	shift._file_read(2613, false)
	for _remaining in 3:
		estimate(shift)
	check(shift._view().reads == 1 and shift._view().estimates == 3, "independent filed and estimated counts")
	check(shift.finish_minute >= 0, "an estimated vacancy completes the book")
	shift._set_mode("report")
	shift._command("next_day")
	check(shift.billing == 1 and shift._view().pay == "$54.40", "one billing correction carried to the next morning")
	shift._command("depart")
	shift._open_meter("pole", {"address":"1117 OAK", "serial":"00037-17", "kind":"dial", "last":-1, "usage":16, "value":38.4})
	shift._file_read(38, true)
	check(shift.stops.size() == 5 and shift._view().reads == 0, "supplement stays out of paid totals")
	shift.minutes = shift.SUNSET - 0.25
	shift._open_meter("meter_elm", shift.stops[0])
	shift._physics_process(1.0)
	check(not shift.frozen, "finish or close the inspection in hand at sunset")
	shift._leave_meter()
	shift._physics_process(1.0)
	check(shift._view().estimates == 4 and shift.finish_minute == shift.SUNSET, "sunset closes four paid accounts")
	shift._set_mode("report")
	shift._command("next_day")
	check(shift.mode == "end" and shift.checkpoint.ended, "second report clocks out")
	shift.queue_free()
	# Give the audio mixer time to retire active one-shots before the process exits.
	await create_timer(0.6).timeout
	if failures == 0:
		print("Route book, supplemental reading, billing and sunset checks passed.")
	quit(int(failures > 0))
