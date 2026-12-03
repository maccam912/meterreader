extends SceneTree

var shift := preload("res://scripts/main.gd").new()
var failures := 0


func _initialize() -> void:
	# Exercise the real disk save/continue path in a disposable player profile.
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name",
		"meterreader-test-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	call_deferred("run")


func check(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		printerr("FAILED ", message)
	return ok


func click(name_: String) -> void:
	var button := shift.ui.widgets.get_node_or_null(name_) as Button
	if not check(button != null and not button.disabled, "available control " + name_):
		return
	var at := button.get_global_transform_with_canvas() * (button.size * 0.5)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = pressed
		root.push_input(event, true)


func key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func run() -> void:
	root.add_child(shift)
	await process_frame
	click("Start")
	click("Depart")
	key(KEY_ESCAPE)
	var saved := FileAccess.get_file_as_bytes(shift.SAVE)
	check(not saved.is_empty(), "regular shift checkpoint")
	click("Settings")
	for i in 4:
		click("FieldSettingsHeading")
	check(shift.mode == "settings" and not shift.settings.field_tests, "field tests hidden")
	click("FieldSettingsHeading")
	check(shift.mode == "field_tests" and shift.settings.field_tests, "five taps enable tools")
	for day in range(1, 6):
		click("TestDay%d" % day)
		click("TestJumpDispatch")
		check(shift.mode == "depot" and shift.test_session and shift.day == day, "jump to dispatch %d" % day)
		click("FieldTests")
	click("TestJumpThirdLid")
	await physics_frame
	check(shift.day == 5 and shift.hatch_depth == 2 and shift.pole_filed, "third lid prerequisites")
	check(is_equal_approx(shift.town.lid.rotation_degrees.x, -81) and is_equal_approx(shift.town.inner_lids[0].rotation_degrees.x, -81), "first two hatch lids already open")
	key(KEY_E)
	check(shift.hatch_depth == 3 and shift._stop_for("below") >= 0, "reachable third lid")
	check(shift.ui.state.stops[shift.ui.state.stop_index].id == "below", "route chit shows the newly revealed entry")
	key(KEY_F8)
	click("TestDay2")
	click("TestStops")
	click("TestJumpMeter313Birch")
	check(shift.ui.state.stops[shift.ui.state.stop_index].id == "meter_313_birch", "route chit follows meter jump")
	key(KEY_E)
	check(shift.access_cleared.has("meter_313_birch"), "reachable brush")
	key(KEY_E)
	check(shift.mode == "meter" and shift.read_id == "meter_313_birch", "read cleared meter")
	key(KEY_ESCAPE)
	key(KEY_F8)
	click("TestJumpGate")
	key(KEY_E)
	key(KEY_E)
	key(KEY_E)
	check(shift.gate_open and shift.fed, "reachable dog and gate")
	key(KEY_ESCAPE)
	click("FieldTests")
	click("Title")
	check(shift.mode == "title" and not shift.test_session, "leave temporary session")
	check(FileAccess.get_file_as_bytes(shift.SAVE) == saved, "original shift save is byte identical")
	click("Continue")
	check(shift.day == 1 and shift.mode == "route" and not shift.fed, "continue original shift")
	shift.free()
	await create_timer(0.6).timeout
	for file in DirAccess.get_files_at(OS.get_user_data_dir()):
		DirAccess.remove_absolute(OS.get_user_data_dir().path_join(file))
	DirAccess.remove_absolute(OS.get_user_data_dir())
	if failures == 0:
		print("Hidden tools, five shifts, field setups and save isolation passed.")
	quit(1 if failures else 0)
