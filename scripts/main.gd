extends Node

const Town = preload("res://scripts/town.gd")
const Walker = preload("res://scripts/walker.gd")
const Interface = preload("res://scripts/interface.gd")
const Instrument = preload("res://scripts/meter_panel.gd")
const FieldAudio = preload("res://scripts/field_audio.gd")
const Book = preload("res://data/route14.json")
const SAVE := "user://morning.json"
const PREFS := "user://settings.cfg"
const SUNSET := 16 * 60 + 40

var mode := "title"
var day := 1
var stop_index := 0
var stops: Array = []
var minutes := 480.0
var finish_minute := -1
var frozen := false
var dog_trust := 15
var fed := false
var gate_open := false
var dog_at_latch := false
var mystery := 0
var inspected_wire := false
var pole_filed := false
var hatch_open := false
var billing := 0
var previous_best := -1
var checkpoint := {}
var settings := {"sensitivity":1.0, "invert":false, "fov":75.0, "volume":0.8, "bob":true, "touch":false}
var message := ""
var message_left := 0.0
var target := ""
var target_label := ""
var read_id := ""
var read_started := 0
var pause_from := "route"
var settings_from := "title"
var _zone := ""
var _last_light := -1.0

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
	player.step.connect(func(): audio.play("step"))
	_load_prefs()
	_load_checkpoint()
	_set_mode("title")


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "route":
		_command("pause", null)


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
	if saved is Dictionary and int(saved.get("version", 0)) == 1:
		checkpoint = saved


func _save_checkpoint(ended: bool = false) -> void:
	var snapshot := {"version":1, "day":day, "dog_trust":dog_trust, "mystery":mystery,
		"billing":billing, "previous_best":previous_best, "ended":ended}
	var file := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(snapshot))
		file.close()
		if DirAccess.rename_absolute(SAVE + ".tmp", SAVE) == OK:
			checkpoint = snapshot


func _morning() -> void:
	stops.clear()
	for source: Dictionary in Book.data.stops:
		var stop := source.duplicate(true)
		stop.value = float(stop["values"][day - 1])
		if day == 2 and stop.kind != "vacant":
			stop.last = floori(float(stop["values"][0]))
		stop.result = ""
		stops.append(stop)
	stop_index = 0
	minutes = 480.0
	finish_minute = -1
	frozen = false
	fed = false
	gate_open = false
	dog_at_latch = false
	pole_filed = false
	hatch_open = false
	inspected_wire = false
	message = ""
	_zone = ""
	_last_light = -1.0
	_save_checkpoint()
	_set_mode("depot")


func _depart() -> void:
	town.set_day(day)
	if dog_trust >= 40:
		town.act("befriended")
	player.place(town.spawn_transform())
	_set_mode("route")
	if day == 1:
		_say("1203 Elm first. Look for the glass meter beside the porch.", 8.5)
	else:
		_say("Same book, new readings. Take the stops in any order.", 6.0)
	_log("day_start")


func _set_mode(next: String) -> void:
	var previous := mode
	mode = next
	var in_world := mode in ["route","meter","pause","map","book","watch"]
	screen.visible = in_world
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mode == "route" else SubViewport.UPDATE_ONCE
	player.set_walking(mode == "route")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode == "route" and not OS.has_feature("mobile") and not settings.touch else Input.MOUSE_MODE_VISIBLE
	audio.outdoors(mode in ["route","meter","map","book","watch"], mode != "route")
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


func _format_time(minute: int) -> String:
	if minute < 0:
		return "—"
	var hour := floori(float(minute) / 60)
	return "%d:%02d %s" % [12 if hour % 12 == 0 else hour % 12, minute % 60, "AM" if hour < 12 else "PM"]


func _view() -> Dictionary:
	var reads := 0
	var estimates := 0
	for stop: Dictionary in stops:
		if stop.get("supplemental", false):
			continue
		reads += int(stop.result == "read")
		estimates += int(stop.result == "estimate")
	var spare := maxi(0, SUNSET - finish_minute) if finish_minute >= 0 else 0
	var best := previous_best
	if finish_minute >= 0 and (best < 0 or finish_minute < best):
		best = finish_minute
	return {"day":day, "has_save":not checkpoint.is_empty() and not checkpoint.get("ended",false),
		"complete":finish_minute >= 0, "stop_index":stop_index, "stops":stops,
		"finish":_format_time(finish_minute), "time":_format_time(int(minutes)),
		"pay":"$%.2f" % (56.40 - billing * 2.0), "reads":reads, "estimates":estimates,
		"billing":billing, "best":_format_time(best), "message":message,
		"settings":settings, "dog_trust":dog_trust, "mystery":mystery, "frozen":frozen,
		"free_time":"%dh %02dm" % [floori(float(spare)/60), spare % 60]}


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
			day = 1
			dog_trust = 15
			mystery = 0
			billing = 0
			previous_best = -1
			_morning()
		"continue":
			day = clampi(int(checkpoint.get("day",1)), 1, 2)
			dog_trust = int(checkpoint.get("dog_trust",15))
			billing = int(checkpoint.get("billing",0))
			previous_best = int(checkpoint.get("previous_best",-1))
			mystery = int(checkpoint.get("mystery",0))
			_morning()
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
					_log("map_open")
				_set_mode(action)
		"prev_stop","next_stop":
			if mode == "book":
				stop_index = posmod(stop_index + (1 if action == "next_stop" else -1), stops.size())
				audio.play("key")
				ui.render(mode, _view())
		"estimate":
			if mode == "book" and stops[stop_index].result == "" and not frozen:
				var address: String = stops[stop_index].address
				_log("estimate", {"address":address})
				stops[stop_index].result = "estimate"
				audio.play("save")
				_after_stop(stop_index, "%s estimated." % address.capitalize())
		"move":
			player.touch_move = value
		"look":
			player.look(value, true)
		"jog":
			player.touch_jog = value
		"interact":
			if mode == "route":
				_interact()


func _back() -> void:
	match mode:
		"route","depot":
			_command("pause")
		"meter":
			_leave_meter()
		"book","map","watch":
			_set_mode("route")
		"settings":
			_set_mode(settings_from)
		"pause":
			_set_mode(pause_from)
		"end":
			_set_mode("title")


func _unhandled_input(event: InputEvent) -> void:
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
				_command("prev_stop")
			KEY_RIGHT, KEY_DOWN:
				_command("next_stop")


func _physics_process(delta: float) -> void:
	if mode not in ["route", "meter"]:
		return
	if not frozen:
		minutes = minf(SUNSET, minutes + delta * 0.5)
		# Finish the inspection already in hand before locking the remaining stops.
		if mode == "route" and minutes >= SUNSET:
			_sunset()
	if mode == "meter":
		return
	if message_left > 0:
		message_left -= delta
		if message_left <= 0:
			_say("", 0.0)
	var dusk := clampf((minutes - 970.0) / 30.0, 0, 1)
	if absf(dusk - _last_light) >= 0.02:
		_last_light = dusk
		town.set_dusk(dusk)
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


func _prompt(id: String) -> String:
	var index := _stop_for(id)
	if index >= 0:
		if frozen:
			return "No reads after dark"
		if stops[index].result == "read":
			return "Check filed reading"
		return "Read meter · " + str(stops[index].address).capitalize()
	match id:
		"car": return "Dock handheld" if finish_minute >= 0 else "Check route book"
		"gate":
			if dog_at_latch and dog_trust < 40:
				return "Offer biscuit"
			return "Close gate" if gate_open else "Lift gate latch"
		"dog": return "Greet Biscuit" if fed else "Give Biscuit a biscuit"
		"gap":
			if day == 1: return "Inspect service drop"
			if pole_filed: return "Inspect pole meter"
			return "Read pole meter" if not frozen else "Inspect service drop"
		"trap":
			if day == 2 and pole_filed: return "Look underneath" if hatch_open else "Lift hatch"
	return ""


func _interact() -> void:
	var id: String = town.get_target(player.eye.global_position, -player.eye.global_basis.z)
	if _prompt(id).is_empty():
		return
	var idx := _stop_for(id)
	if idx >= 0:
		if frozen:
			_say("No reads after dark. The wagon is on Elm.")
		elif stops[idx].result == "read":
			_say("%s · %04d already filed." % [stops[idx].address, int(stops[idx].entered)])
		else:
			_open_meter(id, stops[idx])
		return
	match id:
		"car":
			if finish_minute >= 0:
				audio.play("print")
				_log("day_end", {"finish":finish_minute,"estimates":_view().estimates})
				_set_mode("report")
			else:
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
		"dog":
			_feed_dog()
		"gap":
			if day == 1 or frozen:
				inspected_wire = true
				mystery = maxi(mystery, 1)
				_log("wire_seen")
				_say("The service drop disappears into the sumac. There's no roof here to catch it.", 8.0)
			elif pole_filed:
				_say("The aluminum disc keeps turning. A length of conduit disappears into the ground.", 7.0)
			else:
				_open_meter("pole", {"address":"1117 OAK · POLE", "kind":"dial", "serial":"00037-17",
					"value":38.4, "usage":16.0, "last":-1})
		"trap":
			if not hatch_open:
				hatch_open = true
				town.act("trap")
				audio.play("gate")
				mystery = 3
				_log("hatch_lift")
			_say("Dry floor joists. Porcelain wiring. Above them, just the open November sky.", 9.0)


func _feed_dog() -> void:
	audio.play("dog")
	if fed:
		_say("Biscuit leans against the fence, close enough to scratch an ear.")
		return
	dog_trust += 25
	fed = true
	town.act("dog")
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
	var actual := 38 if idx < 0 else floori(float(stops[idx].value))
	_log("meter_read", {"meter":read_id,"entered":entered,"actual":actual,"confirmed":confirmed,
		"seconds":snappedf((Time.get_ticks_msec() - read_started) / 1000.0, 0.01)})
	if read_id == "pole":
		pole_filed = true
		stops.append({"id":"pole","address":"1117 OAK · POLE","serial":"00037-17","side":"POLE",
			"code":"NO ACCOUNT","kind":"dial","last":-1,"value":38.4,"entered":entered,
			"result":"read","supplemental":true})
		mystery = maxi(mystery, 2)
		_set_mode("route")
		_say("Supplement 37 filed. The conduit runs from the post to a hatch in the weeds.", 8.0)
	elif idx >= 0:
		stops[idx].result = "read"
		stops[idx].entered = entered
		_after_stop(idx, "%s · %04d filed." % [str(stops[idx].address).capitalize(), entered])


func _after_stop(idx: int, notice: String) -> void:
	for offset in range(1, stops.size() + 1):
		var probe := (idx + offset) % stops.size()
		if stops[probe].result == "":
			stop_index = probe
			_set_mode("route")
			if stops[probe].kind == "vacant":
				_say(notice + "  1117 Oak is vacant. Open Book to enter an estimate.", 8.0)
			else:
				_say(notice + "  Next in book: %s." % str(stops[probe].address).capitalize(), 6.0)
			return
	if finish_minute < 0:
		finish_minute = int(minutes)
		_log("book_complete", {"finish":finish_minute})
	_set_mode("route")
	_say("Done at %s. The afternoon is yours. Dock at the wagon on Elm when ready." % _format_time(finish_minute), 11.0)


func _sunset() -> void:
	frozen = true
	for stop: Dictionary in stops:
		if stop.result == "":
			stop.result = "estimate"
	if finish_minute < 0:
		finish_minute = SUNSET
	_say("NO READS AFTER DARK · Remaining stops estimated. Dock at the wagon on Elm.", 12.0)


func _next_morning() -> void:
	if previous_best < 0 or finish_minute < previous_best:
		previous_best = finish_minute
	if day == 2:
		_save_checkpoint(true)
		_set_mode("end")
		return
	billing = 0
	for stop: Dictionary in stops:
		if not stop.get("supplemental", false) and stop.result == "read" and int(stop.entered) != floori(float(stop.value)):
			billing += 1
	day += 1
	_morning()


func _log(event: String, fields: Dictionary = {}) -> void:
	var path := "user://field_log.jsonl"
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file:
		file.seek_end()
		var row := {"event":event, "day":day, "minute":int(minutes)}
		row.merge(fields)
		file.store_line(JSON.stringify(row))
