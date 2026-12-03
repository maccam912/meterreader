extends SceneTree

const Meter = preload("res://scripts/meter_panel.gd")

var panel := Meter.new()
var filed: Array = []
var warnings := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run_meter")


func check(condition: bool, note: String) -> void:
	if not condition:
		failures += 1
		printerr("FAILED ", note)


func open_meter(last: int = 4709) -> void:
	filed.clear()
	warnings = 0
	panel.open_meter({"address":"1207 ELM", "serial":"48213-07", "kind":"dial",
		"value":4726.4, "last":last, "usage":17.0, "day":1})


func key(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event)


func submit(digits: String = "") -> void:
	for digit in digits:
		key(KEY_0 + int(digit))
	key(KEY_ENTER)
	panel._process(0.5)


func run_meter() -> void:
	root.add_child(panel)
	panel.filed.connect(func(number: int, confirmed: bool) -> void: filed.append([number, confirmed]))
	panel.sound_requested.connect(func(cue: String) -> void: warnings += int(cue == "hilo"))
	for retype: bool in [false, true]:
		open_meter()
		submit("4900")
		check(warnings == 1 and filed.is_empty(), "hold first suspicious read")
		submit("4900" if retype else "")
		check(warnings == 1 and filed == [[4900, true]], "confirm matching suspicious read")
	open_meter()
	submit("4900")
	submit("4726")
	check(warnings == 1 and filed == [[4726, false]], "replace a suspicious read with an ordinary one")
	open_meter(-1)
	submit("0038")
	submit("0039")
	check(warnings == 2 and filed.is_empty(), "a different suspect number needs its own confirmation")
	submit()
	check(filed == [[39, true]], "confirm the new number")
	open_meter(9993)
	submit("0010")
	check(warnings == 0 and filed == [[10, false]], "ordinary usage across a four-wheel rollover")
	check(Meter.true_reading(10010.2) == "0010", "register wraps and keeps leading zeros")
	for i in 4:
		check(Meter.dial_turns_clockwise(i) == (i % 2 == 1), "alternating numbered dial faces")
		check(floori(Meter.dial_position(3099.7, i)) == int("3099"[i]), "each hand agrees before a carry")
	filed.clear()
	warnings = 0
	panel.open_meter({"address":"214 MILL","serial":"52612-14","kind":"dial","digits":5,
		"value":100014.3,"last":99995,"usage":18,"day":2})
	submit("0014")
	check(filed.is_empty() and warnings == 0, "a five-dial face requires five digits")
	key(KEY_BACKSPACE)
	key(KEY_BACKSPACE)
	submit("014")
	check(filed == [[14,false]], "five-dial rollover with leading zeros")
	check(Meter.true_reading(100014.3,5) == "00014", "five positions printed across carry")
	for i in 5:
		check(Meter.dial_turns_clockwise(i,5) == (i % 2 == 0),"five-dial direction")
		check(floori(Meter.dial_position(17399.9,i,5)) == int("17399"[i]),"five-dial register gearing")
	panel.free()
	if failures == 0:
		print("Meter direction, rollover, correction and confirmation checks passed.")
	quit(int(failures > 0))
