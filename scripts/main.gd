extends Node

const Town = preload("res://scripts/town.gd")
const Walker = preload("res://scripts/walker.gd")
const Interface = preload("res://scripts/interface.gd")
const Instrument = preload("res://scripts/meter_panel.gd")
const FieldAudio = preload("res://scripts/field_audio.gd")
const Book = preload("res://data/route14.json")
const SAVE := "user://morning.json"
const PREFS := "user://settings.cfg"
const SAVE_VERSION := 3

var mode := "title"
var day := 1
var stop_index := 0
var stops: Array = []
var dog_trust := 15
var fed := false
var gate_open := false
var dog_at_latch := false
var mystery := 0
var inspected_wire := false
var pole_filed := false
var hatch_depth := 0
var pole_history := -1
var _pole_last := -1
var notes: Array = []
var note_index := 0
var map_index := 0
var access_cleared := {}
var weekly_reads := 0
var weekly_estimates := 0
var weekly_pay := 0.0

var assignment: Dictionary:
	get: return Book.data.days[day - 1]
var district: Dictionary:
	get: return Book.data.districts[int(assignment.district)]
var billing := 0
var checkpoint := {}
var settings := {"sensitivity":1.0, "invert":false, "fov":75.0, "volume":0.8, "bob":true, "touch":false, "field_tests":false}
var test_session := false
var test_day := 1
var tests_from := "settings"
var message := ""
var message_left := 0.0
var target := ""
var target_label := ""
var read_id := ""
var read_started := 0
var pause_from := "route"
var settings_from := "title"
var _zone := ""

var screen := SubViewportContainer.new()
var world := SubViewport.new()
var town = Town.new()
var player = Walker.new()
var ui = Interface.new()
var meter = Instrument.new()
var audio = FieldAudio.new()
var curtain := ColorRect.new()
var fade: Tween


func _ready() -> void:
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(screen)
	screen.add_child(world)
	screen.stretch = true
	screen.stretch_shrink = 2
	world.own_world_3d = true
	world.add_child(town)
	world.add_child(player)
	add_child(audio)
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.command.connect(_command)
	add_child(meter)
	meter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	meter.hide()
	add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color = Color("#182724")
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.hide()
	meter.closed.connect(_leave_meter)
	meter.filed.connect(_file_read)
	meter.sound_requested.connect(_meter_sound)
	player.step.connect(func(): audio.play_footstep(town.footing_at(player.global_position)))
	_load_prefs()
	_load_checkpoint()
	_set_mode("title")


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if mode == "route":
			_command("pause", null)
		elif mode in ["meter", "book", "map", "watch", "notes"]:
			_save_checkpoint()


func _load_prefs() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PREFS) == OK:
		for key in settings:
			settings[key] = cfg.get_value("field", key, settings[key])
	_apply_prefs()


func _apply_prefs() -> void:
	player.sensitivity = clampf(float(settings.sensitivity), 0.3, 2.0)
	player.invert = settings.invert
	player.bob = settings.bob
	player.eye.fov = clampf(float(settings.fov), 60, 95)
	var volume := clampf(float(settings.volume), 0, 1)
	AudioServer.set_bus_mute(0, volume == 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.001)))


func _set_preference(value: Dictionary) -> void:
	var key: String = value.get("key", "")
	if not settings.has(key):
		return
	settings[key] = value.value
	_apply_prefs()
	var cfg := ConfigFile.new()
	for name_ in settings:
		cfg.set_value("field", name_, settings[name_])
	cfg.save(PREFS)


func _load_checkpoint() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if saved is Dictionary and int(saved.get("version", 0)) == SAVE_VERSION:
		checkpoint = saved


func _snapshot(ended: bool) -> Dictionary:
	var where := pause_from if mode == "pause" else mode
	var snapshot := {"version":SAVE_VERSION, "day":day, "dog_trust":dog_trust, "mystery":mystery,
		"billing":billing, "ended":ended, "notes":notes.duplicate(true),
		"pole_history":pole_history, "weekly_reads":weekly_reads, "weekly_estimates":weekly_estimates,
		"weekly_pay":weekly_pay, "where":"depot"}
	if where == "depot" or ended:
		return snapshot
	snapshot.where = "report" if where == "report" else "route"
	var entries := {}
	for stop: Dictionary in stops:
		if stop.result != "":
			entries[stop.id] = {"result":stop.result, "entered":stop.get("entered",0)}
	snapshot.field = {"entries":entries, "stop_index":stop_index,
		"fed":fed, "gate_open":gate_open, "dog_at_latch":dog_at_latch,
		"inspected_wire":inspected_wire, "pole_filed":pole_filed, "hatch_depth":hatch_depth,
		"access":access_cleared.duplicate(), "pole_last":_pole_last,
		"position":[player.position.x,player.position.y,player.position.z],
		"yaw":player.rotation.y, "pitch":player.eye.rotation.x}
	return snapshot


func _save_checkpoint(ended: bool = false) -> void:
	if test_session:
		return
	var snapshot := _snapshot(ended)
	var file := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(snapshot))
		file.close()
		if DirAccess.rename_absolute(SAVE + ".tmp", SAVE) == OK:
			checkpoint = snapshot


func _continue_shift() -> void:
	var saved := checkpoint
	day = clampi(int(saved.get("day",1)), 1, Book.data.days.size())
	dog_trust = int(saved.get("dog_trust",15))
	billing = int(saved.get("billing",0))
	mystery = int(saved.get("mystery",0))
	pole_history = int(saved.get("pole_history",-1))
	notes = saved.get("notes",[]).duplicate(true)
	weekly_reads = int(saved.get("weekly_reads",0))
	weekly_estimates = int(saved.get("weekly_estimates",0))
	weekly_pay = float(saved.get("weekly_pay",0))
	_morning(false)
	if saved.get("where","depot") == "depot" or not saved.has("field"):
		return
	var field: Dictionary = saved.field
	_depart(false)
	_pole_last = int(field.get("pole_last",_pole_last))
	pole_filed = field.get("pole_filed",false)
	if pole_filed or field.entries.has("pole"):
		_add_pole()
	var pole_index := _stop_for("pole")
	if pole_index >= 0:
		stops[pole_index].last = _pole_last
	if day == 5 and int(field.hatch_depth) == assignment.hatch.size():
		_add_next_account()
	for stop: Dictionary in stops:
		if field.entries.has(stop.id):
			stop.merge(field.entries[stop.id], true)
	stop_index = clampi(int(field.stop_index),0,stops.size()-1)
	fed = field.fed
	gate_open = field.gate_open
	dog_at_latch = field.dog_at_latch
	inspected_wire = field.inspected_wire
	if day == 2 and inspected_wire: town.clear_access("service_drop", false)
	hatch_depth = int(field.hatch_depth)
	access_cleared = field.access.duplicate()
	for id: String in access_cleared: town.clear_access(id, false)
	if gate_open: town.act("gate")
	for lift in hatch_depth:
		if day >= 3: town.act("trap", false)
	var pos: Array = field.position
	player.place(Transform3D(Basis.from_euler(Vector3(float(field.pitch),float(field.yaw),0)),
		Vector3(float(pos[0]),float(pos[1]),float(pos[2]))))
	_set_mode("report" if saved.where == "report" else "route")
	if mode == "route": _say("Handheld restored. Your filed entries are in the book.")


func _morning(save := true) -> void:
	stops.clear()
	var first_day := 1
	for entry: Dictionary in Book.data.days:
		if int(entry.district) == int(assignment.district): break
		first_day += 1
	var elapsed := day - first_day
	for source: Dictionary in district.stops:
		var stop := source.duplicate(true)
		if elapsed > 0:
			stop.last = Instrument.register_value(stop.value, int(stop.get("digits",4)))
			stop.usage = float(stop.usage) * elapsed
			stop.value = float(stop.value) + float(stop.usage)
		stop.result = ""
		stops.append(stop)
	_pole_last = pole_history if pole_history >= 0 else int(assignment.pole.get("last",-1))
	if day >= 3 and pole_history >= 0:
		_add_pole()
	stop_index = 0
	map_index = int(assignment.district)
	fed = false
	gate_open = false
	dog_at_latch = false
	pole_filed = false
	hatch_depth = 0
	inspected_wire = false
	access_cleared.clear()
	message = ""
	_zone = ""
	_set_mode("depot")
	if save: _save_checkpoint()


func _pole_data() -> Dictionary:
	return {"id":"pole", "address":"1117 OAK · POLE", "kind":"dial", "serial":"00037-17",
		"side":"POLE", "code":assignment.pole.code, "value":float(assignment.pole.value),
		"usage":float(assignment.pole.usage), "last":_pole_last, "result":"",
		"supplemental":true}


func _add_pole() -> void:
	if _stop_for("pole") >= 0 or assignment.pole.is_empty(): return
	var stop := _pole_data()
	if assignment.pole.has("stamp"):
		stop.result = "read"
		stop.entered = floori(stop.value)
	stops.append(stop)


func _add_next_account() -> void:
	if _stop_for("below") < 0:
		stops.append({"id":"below", "address":"1117 OAK", "side":"BELOW", "serial":"—",
			"code":"NEXT REGISTER", "kind":"unlisted", "last":-1, "result":"unassigned", "supplemental":true})
	stop_index = _stop_for("below")


func _depart(save := true) -> void:
	town.set_day(day, district.id)
	if dog_trust >= 40:
		town.act("befriended")
	player.place(town.spawn_transform())
	_set_mode("route")
	_say(assignment.dispatch, 8.5)
	if save:
		_log("day_start")
		_save_checkpoint()


func _set_mode(next: String) -> void:
	var previous := mode
	if next == "title":
		test_session = false
	mode = next
	var in_world := mode in ["route","meter","pause","map","book","watch","notes"]
	screen.visible = in_world
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mode == "route" else SubViewport.UPDATE_ONCE
	player.set_walking(mode == "route")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode == "route" and not OS.has_feature("mobile") and not settings.touch else Input.MOUSE_MODE_VISIBLE
	audio.outdoors(mode in ["route","meter","map","book","watch","notes"], mode != "route")
	meter.visible = mode == "meter"
	ui.render(mode, _view())
	target_label = ""
	target = ""
	if mode == "route":
		ui.update_prompt("")
	if (previous == "depot" and next == "route") or next in ["depot","report","end"]:
		_reveal(0.32)
	elif next == "meter":
		_reveal(0.13)


func _reveal(seconds: float) -> void:
	if fade:
		fade.kill()
	curtain.modulate.a = 1.0
	curtain.show()
	fade = create_tween()
	fade.tween_property(curtain, "modulate:a", 0.0, seconds).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(curtain.hide)


func _view() -> Dictionary:
	var reads := 0
	var estimates := 0
	for stop: Dictionary in stops:
		if stop.get("supplemental", false):
			continue
		reads += int(stop.result == "read")
		estimates += int(stop.result == "estimate")
	var map_district: Dictionary = Book.data.districts[map_index]
	var map_data: Dictionary = town.paper_map(map_district.id) if mode == "map" else {}
	if mode == "map":
		map_data.reader = Vector2(player.position.x, player.position.z)
		map_data.facing = Vector2(-player.basis.z.x, -player.basis.z.z)
		if town.district_at(map_data.reader) == map_district.id and not map_data.bounds.has_point(map_data.reader):
			map_data.bounds = map_data.bounds.expand(map_data.reader - Vector2(3,3)).expand(map_data.reader + Vector2(3,3))
	return {"day":day, "days":Book.data.days.size(), "assignment":assignment, "district":district,
		"map_district":map_district, "map_data":map_data, "map_index":map_index,
		"total":district.stops.size(), "notes":notes, "note_index":note_index,
		"weekly_reads":weekly_reads, "weekly_estimates":weekly_estimates, "weekly_pay":weekly_pay,
		"third_lift":day == 5 and hatch_depth == 3, "ending":Book.data.endings[clampi(mystery,0,Book.data.endings.size()-1)], "has_save":not checkpoint.is_empty() and not checkpoint.get("ended",false),
		"stop_index":stop_index, "stops":stops,
		"pay":"$%.2f" % (56.40 - billing * 2.0), "reads":reads, "estimates":estimates,
		"billing":billing, "message":message,
		"settings":settings, "test_day":test_day, "test_session":test_session,
		"test_stops":Book.data.districts[int(Book.data.days[test_day - 1].district)].stops,
		"dog_trust":dog_trust, "mystery":mystery}


func _say(words: String, seconds := 5.0) -> void:
	message = words
	message_left = seconds
	if mode == "route":
		ui.update_message(message)


func _command(action: String, value: Variant = null) -> void:
	if action in ["start", "continue", "new_game", "depart", "next_day", "settings", "title", "resume", "back"]:
		audio.play("key")
	match action:
		"start", "new_game":
			_reset_week(1)
			_morning()
		"unlock_tests":
			if mode == "settings":
				_set_preference({"key":"field_tests","value":true})
				_command("field_tests")
		"field_tests":
			if settings.field_tests and mode in ["settings","pause","depot","report","end","title"]:
				tests_from = mode
				test_day = day
				_set_mode("field_tests")
		"hide_tests":
			if mode == "field_tests":
				_set_preference({"key":"field_tests","value":false})
				_set_mode("title" if test_session else tests_from)
		"test_day":
			if mode == "field_tests":
				test_day = clampi(int(value), 1, Book.data.days.size())
				ui.render(mode, _view())
		"test_stops":
			if mode == "field_tests":
				_set_mode("test_stops")
		"test_jump":
			if settings.field_tests and mode in ["field_tests","test_stops"]:
				_start_test(str(value))
		"continue":
			_continue_shift()
		"depart":
			if mode == "depot":
				_depart()
		"next_day":
			if mode == "report":
				_next_morning()
		"resume", "back":
			_back()
		"title":
			_set_mode("title")
		"pause":
			if mode == "route" or mode == "depot":
				pause_from = mode
				_save_checkpoint()
				_set_mode("pause")
		"settings":
			settings_from = mode
			_set_mode("settings")
		"setting":
			_set_preference(value)
		"book","map","watch":
			if mode == action:
				_set_mode("route")
			elif mode in ["route","book","map","watch"]:
				audio.play("paper" if action == "map" else "key")
				if action == "map":
					var here: String = town.district_at(Vector2(player.position.x, player.position.z))
					for page in Book.data.districts.size():
						if Book.data.districts[page].id == here:
							map_index = page
							break
					_log("map_open")
				_set_mode(action)
		"notes":
			if mode == "book":
				note_index = maxi(0,notes.size()-1)
				audio.play("paper")
				_set_mode("notes")
		"prev_page","next_page":
			var step := 1 if action == "next_page" else -1
			if mode == "map":
				map_index = posmod(map_index + step, Book.data.districts.size())
			elif mode == "notes" and not notes.is_empty():
				note_index = clampi(note_index + step,0,notes.size()-1)
			else:
				return
			audio.play("paper")
			ui.render(mode, _view())
		"prev_stop","next_stop":
			if mode == "book":
				stop_index = posmod(stop_index + (1 if action == "next_stop" else -1), stops.size())
				audio.play("key")
				ui.render(mode, _view())
		"estimate":
			if mode == "book" and stops[stop_index].result == "" and not stops[stop_index].get("supplemental",false):
				var address: String = stops[stop_index].address
				_log("estimate", {"address":address})
				stops[stop_index].result = "estimate"
				audio.play("save")
				_after_stop(stop_index, "%s estimated." % address.capitalize())
		"move":
			player.touch_move = value
		"look":
			player.look(value, true)
		"interact":
			if mode == "route":
				_interact()


func _reset_week(first_day: int) -> void:
	day = first_day
	dog_trust = 15
	mystery = 0
	billing = 0
	pole_history = -1
	weekly_reads = 0
	weekly_estimates = 0
	weekly_pay = 0
	notes.clear()


func _start_test(setup: String) -> void:
	test_session = true
	_reset_week(test_day)
	_morning(false)
	if setup == "dispatch":
		return
	_depart(false)
	var point: Vector3
	var outward := Vector3.RIGHT
	match setup:
		"gate":
			point = Town.GATE_HINGE + Vector3(.65,.83,0)
			outward = Vector3.BACK
		"post":
			point = Town.POLE + (Vector3.UP * .72 if day == 1 else Vector3.ZERO)
			outward = Vector3.BACK
		"hatch", "third_lid":
			# File the prerequisite via the same reader and ledger paths used in play.
			_act_on("gap")
			_act_on("gap")
			_file_read(Instrument.register_value(assignment.pole.value, 4), true)
			stop_index = _stop_for("pole")
			if setup == "third_lid":
				for i in 2:
					_act_on("trap", false)
			point = Town.HATCH
		_:
			var marker: Node3D = town.knock_doors.get(setup, town.meters[setup])
			point = marker.position
			outward = marker.basis.z.normalized()
			stop_index = _stop_for(setup)
	var stand := point + outward * 1.5
	stand.y = .16
	var look: Vector3 = point - (stand + Vector3.UP * player.eye.position.y)
	player.place(Transform3D(Basis.looking_at(look.normalized(), Vector3.UP), stand))
	ui.render("route", _view())
	_say("Field test · " + str(assignment.date), 2.5)


func _back() -> void:
	match mode:
		"test_stops":
			_set_mode("field_tests")
		"field_tests":
			_set_mode(tests_from)
		"route","depot":
			_command("pause")
		"meter":
			_leave_meter()
		"notes":
			_set_mode("book")
		"book","map","watch":
			_set_mode("route")
		"settings":
			_set_mode(settings_from)
		"pause":
			_set_mode(pause_from)
		"end":
			_set_mode("title")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F8 and settings.field_tests:
		if mode == "route":
			_command("pause")
		_command("field_tests")
		return
	if mode == "meter":
		return
	if event is InputEventMouseMotion and mode == "route" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.look(event.screen_relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and mode == "route" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_interact()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				_back()
			KEY_E:
				if mode == "route":
					_interact()
			KEY_TAB:
				_command("book")
			KEY_M:
				_command("map")
			KEY_T:
				_command("watch")
			KEY_LEFT, KEY_UP:
				_command("prev_page" if mode in ["map","notes"] else "prev_stop")
			KEY_RIGHT, KEY_DOWN:
				_command("next_page" if mode in ["map","notes"] else "next_stop")


func _physics_process(delta: float) -> void:
	if mode != "route": return
	if message_left > 0:
		message_left -= delta
		if message_left <= 0:
			_say("", 0.0)
	if player.position.y < -5:
		player.place(town.spawn_transform())
	var position_: Vector3 = player.position
	var zone := "alley" if absf(position_.z + 13.0) < 2.7 else ("gap" if absf(position_.x + 3.0) < 3.5 and position_.z < -15.0 and position_.z > -22 else "")
	if zone != _zone:
		if _zone != "":
			_log("area_exit", {"area":_zone})
		if zone != "":
			_log("area_enter", {"area":zone})
		_zone = zone
	target = town.get_target(player.eye.global_position, -player.eye.global_basis.z)
	var label := _prompt(target)
	if label != target_label:
		target_label = label
		ui.update_prompt(label)


func _stop_for(id: String) -> int:
	for index in stops.size():
		if stops[index].id == id:
			return index
	return -1


func _access(stop: Dictionary) -> String:
	if access_cleared.has(stop.id): return ""
	if stop.has("access"): return stop.access
	if day == 4 and stop.kind == "dial": return "snow"
	return ""


func _prompt(id: String) -> String:
	if id.begins_with("door_"):
		var door_index := _stop_for(id.trim_prefix("door_"))
		if door_index < 0:
			return ""
		return "Knock for meter access" if _access(stops[door_index]) == "knock" else "Ask about cupboard"
	var index := _stop_for(id)
	if index >= 0:
		if stops[index].result == "read":
			return "Check filed reading"
		match _access(stops[index]):
			"knock": return "Check cupboard latch"
			"brush": return "Part the branches"
			"cover": return "Lift meter cover"
			"snow": return "Wipe off snow"
		return "Read meter · " + str(stops[index].address).capitalize()
	match id:
		"car": return "Your wagon · open field book"
		"gate":
			if dog_at_latch and dog_trust < 40:
				return "Offer biscuit"
			return "Close gate" if gate_open else "Lift gate latch"
		"dog": return "Greet Biscuit" if fed else "Give Biscuit a biscuit"
		"gap":
			if not inspected_wire or day == 1: return assignment.gap.prompt
			if pole_filed: return "Inspect pole meter"
			if assignment.pole.has("stamp"): return "Verify 05:12 read"
			return "Read pole meter"
		"trap":
			if assignment.hatch.is_empty() or not pole_filed: return ""
			if hatch_depth < assignment.hatch.size(): return assignment.hatch[hatch_depth].prompt
			return "Inspect hatch"
	return ""


func _interact() -> void:
	var id: String = town.get_target(player.eye.global_position, -player.eye.global_basis.z)
	_act_on(id)


func _act_on(id: String, animate := true) -> void:
	if id == "" or _prompt(id).is_empty(): return
	if id.begins_with("door_"):
		var account_id := id.trim_prefix("door_")
		var resident: Dictionary = stops[_stop_for(account_id)]
		if _access(resident) == "knock":
			audio.play("knock")
			access_cleared[account_id] = true
			town.clear_access(account_id)
			_say(resident.access_note, 8.0)
			_save_checkpoint()
		else:
			_say("The cupboard is open. Face the register to read the meter.")
		return
	var idx := _stop_for(id)
	if idx >= 0:
		if stops[idx].result == "read":
			_say("%s · %s already filed." % [stops[idx].address,str(int(stops[idx].entered)).pad_zeros(int(stops[idx].get("digits",4)))])
		elif _access(stops[idx]) != "":
			var stop: Dictionary = stops[idx]
			var access := _access(stop)
			if access == "knock":
				var door := "back door" if stop.side == "BK" else "front door"
				_say("The cupboard is hooked shut. Knock at the %s to ask the resident to open it." % door)
				return
			access_cleared[id] = true
			town.clear_access(id)
			audio.play("gate" if access == "cover" else "paper")
			var fallback: String = {"brush":"The branches bend back. You can reach the glass.",
				"cover":"The cover comes up. The meter face is clear.",
				"snow":"Your sleeve leaves a clear circle on the glass."}[access]
			_say(stop.get("access_note", fallback), 6.5)
			_save_checkpoint()
		else:
			_open_meter(id, stops[idx])
		return
	match id:
		"car":
			_set_mode("book")
		"gate":
			if not gate_open and dog_trust < 40:
				if dog_at_latch:
					_feed_dog()
				else:
					dog_at_latch = true
					audio.play("dog")
					_say("Biscuit noses the latch. Offer him a biscuit, or take the open gate off the alley.", 7.5)
				return
			gate_open = not gate_open
			town.act("gate")
			audio.play("gate")
			_save_checkpoint()
		"dog":
			_feed_dog()
		"gap":
			if not inspected_wire or day == 1:
				inspected_wire = true
				if day == 2: town.clear_access("service_drop")
				mystery = maxi(mystery, 1)
				_observe("drop", "1117 Oak · service drop", assignment.gap.note)
				_log("wire_seen")
				if assignment.pole.has("stamp"): _add_pole()
				_save_checkpoint()
			elif pole_filed:
				_say(assignment.pole.note, 8.0)
			else:
				_open_meter("pole",_pole_data())
		"trap":
			if hatch_depth < assignment.hatch.size():
				var beat: Dictionary = assignment.hatch[hatch_depth]
				hatch_depth += 1
				if day >= 3: town.act("trap", animate)
				audio.play("gate")
				_observe("hatch_%d" % hatch_depth, "1117 Oak · hatch", beat.note)
				if day < 5 or hatch_depth == assignment.hatch.size():
					mystery = maxi(mystery,day)
				if day == 5 and hatch_depth == assignment.hatch.size():
					_add_next_account()
					ui.render("route", _view())
				_log("hatch_lift", {"depth":hatch_depth})
				_save_checkpoint()
			else:
				_say(assignment.hatch.back().note, 8.0)


func _remember(key: String, location: String, words: String) -> void:
	var id := "%d/%s" % [day,key]
	for entry: Dictionary in notes:
		if entry.id == id: return
	notes.append({"id":id, "day":day, "location":location, "text":words})


func _observe(key: String, location: String, words: String) -> void:
	_remember(key,location,words)
	_say(words, 10.5)


func _feed_dog() -> void:
	audio.play("dog")
	if fed:
		_say("Biscuit leans against the fence, close enough to scratch an ear.")
		return
	dog_trust += 25
	fed = true
	town.act("dog")
	_save_checkpoint()
	_log("dog_event", {"trust":dog_trust})
	_say("He takes the biscuit and steps aside. The latch is clear." if day == 1 else "He knew your footsteps before you reached the gate.")


func _open_meter(id: String, data: Dictionary) -> void:
	read_id = id
	read_started = Time.get_ticks_msec()
	_log("stop_start", {"meter":id})
	var entry := data.duplicate()
	entry.day = day
	_set_mode("meter")
	meter.open_meter(entry)


func _meter_sound(cue: String) -> void:
	audio.play(cue)
	if cue == "hilo":
		_log("hilo", {"meter":read_id})


func _leave_meter() -> void:
	if mode == "meter":
		_set_mode("route")


func _file_read(entered: int, confirmed: bool) -> void:
	if mode != "meter":
		return
	var idx := _stop_for(read_id)
	var entry: Dictionary = _pole_data() if read_id == "pole" else stops[idx]
	var digits := int(entry.get("digits",4))
	var actual := Instrument.register_value(entry.value, digits)
	_log("meter_read", {"meter":read_id,"entered":entered,"actual":actual,"confirmed":confirmed,
		"seconds":snappedf((Time.get_ticks_msec() - read_started) / 1000.0, 0.01)})
	if read_id == "pole":
		_add_pole()
		var pole: Dictionary = stops[_stop_for("pole")]
		pole_filed = true
		pole.entered = entered
		pole.result = "read"
		pole_history = entered
		mystery = maxi(mystery,2)
		_set_mode("route")
		_observe("pole","1117 Oak · supplement 37",assignment.pole.note)
		_save_checkpoint()
	elif idx >= 0:
		stops[idx].result = "read"
		stops[idx].entered = entered
		var notice := "%s · %s filed." % [str(stops[idx].address).capitalize(),str(entered).pad_zeros(digits)]
		if assignment.field_notes.has(read_id):
			notice = assignment.field_notes[read_id]
			_remember(read_id,stops[idx].address,notice)
		_after_stop(idx,notice)


func _after_stop(idx: int, notice: String) -> void:
	var last: Dictionary = stops[idx]
	var origin: Vector3 = town.meters[last.id].position
	var current_street := str(last.address).get_slice(" ", 1)
	var next := -1
	var best_distance := INF
	var best_same_street := false
	for index in stops.size():
		var candidate: Dictionary = stops[index]
		if candidate.result != "" or candidate.get("supplemental", false):
			continue
		var same_street := str(candidate.address).get_slice(" ", 1) == current_street
		var distance := origin.distance_squared_to(town.meters[candidate.id].position)
		if next < 0 or (same_street and not best_same_street) or (same_street == best_same_street and distance < best_distance):
			next = index
			best_same_street = same_street
			best_distance = distance
	if next >= 0:
		stop_index = next
		_set_mode("route")
		_say(notice, 8.0)
		_save_checkpoint()
		return
	audio.play("print")
	_log("book_complete", {"estimates":_view().estimates})
	_set_mode("report")
	_save_checkpoint()


func _next_morning() -> void:
	var totals := _view()
	weekly_reads += int(totals.reads)
	weekly_estimates += int(totals.estimates)
	weekly_pay += 56.40 - billing * 2.0
	if day == Book.data.days.size():
		_save_checkpoint(true)
		_set_mode("end")
		return
	billing = 0
	for stop: Dictionary in stops:
		if stop.get("supplemental", false) or stop.result != "read":
			continue
		var correct := Instrument.register_value(stop.value, int(stop.get("digits",4)))
		if int(stop.entered) != correct:
			billing += 1
	if assignment.pole.has("stamp") and not pole_filed and pole_history >= 0:
		pole_history = floori(float(assignment.pole.value))
	day += 1
	_morning()


func _log(event: String, fields: Dictionary = {}) -> void:
	var path := "user://field_test_log.jsonl" if test_session else "user://field_log.jsonl"
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file:
		file.seek_end()
		var row := {"event":event, "day":day}
		row.merge(fields)
		file.store_line(JSON.stringify(row))
