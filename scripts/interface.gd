extends Control

signal command(action: String, value: Variant)

const Sheet = preload("res://scripts/field_canvas.gd")
const DESIGN := Vector2(960, 540)
const PAPER := Color("#ece4cb")
const INK := Color("#172e2c")
const PETROL := Color("#244b46")
const RUST := Color("#963e25")
const MUTED := Color("#667166")

var mode := ""
var state: Dictionary = {}
var sheet: Control
var widgets: Control
var ui_font: SystemFont
var prompt := ""
var fingers := {}
var walk_origin := Vector2.ZERO
var jogging := false
var actions: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet = Sheet.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	sheet.size = DESIGN
	ui_font = sheet.sans
	widgets = Control.new()
	widgets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(widgets)
	widgets.size = DESIGN
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	if not is_instance_valid(sheet) or size.x <= 0 or size.y <= 0:
		return
	var k := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	sheet.scale = Vector2(k, k)
	sheet.position = (size - DESIGN * k) * 0.5
	queue_redraw()

func _draw() -> void:
	if mode in ["title", "depot", "report", "end", "settings", "pause"]:
		draw_rect(Rect2(Vector2.ZERO, size), INK)
	elif mode in ["map", "watch", "book"]:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.065, 0.06, 0.76))

func render(next_mode: String, next_state: Dictionary) -> void:
	if not is_instance_valid(sheet):
		await ready
	var same := next_mode == mode
	var old_idx := int(state.get("stop_index", -1))
	var old_status := _result()
	state = next_state
	mode = next_mode
	if mode == "meter":
		visible = false
		_reset_fingers()
		return
	visible = true
	sheet.mode = mode
	sheet.state = state
	sheet.touch = _touch_mode()
	sheet.prompt = prompt
	sheet.queue_redraw()
	queue_redraw()
	if same and mode in ["settings", "route", "watch", "map"]:
		return
	if same and mode == "book" and old_idx == int(state.get("stop_index", 0)) and old_status == _result():
		return
	_reset_fingers()
	for child in widgets.get_children():
		widgets.remove_child(child)
		child.queue_free()
	actions.clear()
	match mode:
		"title":
			if state.get("has_save", false):
				_button(Rect2(42, 351, 270, 53), "Continue shift", "continue", "primary", true)
				_button(Rect2(42, 413, 128, 48), "New route", "new_game", "light")
				_button(Rect2(179, 413, 133, 48), "Settings", "settings", "light")
			else:
				_button(Rect2(42, 351, 270, 53), "Report for work", "start", "primary", true)
				_button(Rect2(42, 413, 142, 48), "Settings", "settings", "light")
		"depot":
			_button(Rect2(549, 411, 286, 50), "Take the route", "depart", "primary", true)
		"route":
			_build_hud()
		"book":
			_button(Rect2(175, 346, 68, 52), "‹", "prev_stop", "key")
			_button(Rect2(251, 346, 68, 52), "›", "next_stop", "key")
			var est := _button(Rect2(363, 346, 155, 52), "Estimate", "estimate", "key")
			est.disabled = not _result().is_empty()
			_button(Rect2(540, 346, 227, 52), "Lower book", "back", "primary")
		"map":
			_button(Rect2(699, 429, 163, 49), "Fold map", "back", "primary")
		"watch":
			_button(Rect2(381, 348, 198, 49), "Lower watch", "back", "primary")
		"pause":
			_button(Rect2(494, 175, 263, 52), "Resume walk", "resume", "primary", true)
			_button(Rect2(494, 238, 263, 52), "Settings", "settings", "light")
			_button(Rect2(494, 301, 263, 52), "Title screen", "title", "light")
		"settings":
			_settings_widgets()
		"report":
			_button(Rect2(546, 412, 198, 48), "Next morning" if state.get("day", 1) == 1 else "Clock out", "next_day", "primary", true)
		"end":
			_button(Rect2(49, 402, 267, 52), "Return to title", "back", "primary", true)

func _result() -> String:
	var stops: Array = state.get("stops", [])
	var i := int(state.get("stop_index", 0))
	return str(stops[i].get("result", "")) if i >= 0 and i < stops.size() else ""

func _touch_mode() -> bool:
	return OS.has_feature("mobile") or state.get("settings", {}).get("touch", false)

func update_prompt(label: String) -> void:
	if prompt != label:
		prompt = label
		if sheet != null:
			sheet.prompt = prompt
			sheet.queue_redraw()

func _style(fill: Color, stroke: Color, width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.set_border_width_all(width)
	style.set_corner_radius_all(2)
	style.content_margin_left = 11
	style.content_margin_right = 11
	return style

func _button(rect: Rect2, title: String, action: String, skin: String, forward := false, setting_toggle := false) -> Button:
	var button := Button.new()
	button.name = action.to_pascal_case()
	button.text = title + ("    ›" if forward else "")
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.position = rect.position
	button.size = rect.size
	var primary := skin == "primary"
	var key := skin == "key"
	var bg := PETROL if primary else (Color("#c1bfa9") if key else PAPER)
	var fg := Color("#f7f0de") if primary else INK
	var edge := PETROL if primary else Color("#8d9583")
	button.add_theme_stylebox_override("normal", _style(bg, edge))
	button.add_theme_stylebox_override("hover", _style(bg.lightened(.09) if primary else bg.darkened(.07), INK))
	button.add_theme_stylebox_override("pressed", _style(RUST, RUST))
	button.add_theme_stylebox_override("disabled", _style(Color("#aaa99a"), Color("#949781")))
	var ring := _style(Color(0, 0, 0, 0), Color("#d28a4c"), 3)
	button.add_theme_stylebox_override("focus", ring)
	for color_key in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(color_key, fg)
	button.add_theme_color_override("font_pressed_color", PAPER)
	button.add_theme_color_override("font_disabled_color", Color("#5c6558"))
	button.add_theme_font_override("font", ui_font)
	button.add_theme_font_size_override("font_size", 25 if title in ["‹", "›"] else 18)
	if not setting_toggle:
		button.pressed.connect(func() -> void: command.emit(action, null))
	widgets.add_child(button)
	return button

func _settings_widgets() -> void:
	var opts: Dictionary = state.get("settings", {})
	for spec in [["sensitivity", 0.3, 2.0, 0.05, 1.0, 159], ["fov", 60.0, 95.0, 1.0, 75.0, 215], ["volume", 0.0, 1.0, 0.05, 0.8, 271]]:
		var slider := HSlider.new()
		var key: String = spec[0]
		slider.min_value = spec[1]
		slider.max_value = spec[2]
		slider.step = spec[3]
		slider.value = float(opts.get(key, spec[4]))
		slider.position = Vector2(415, spec[5] - 24)
		slider.size = Vector2(287, 48)
		slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slider.add_theme_stylebox_override("slider", _slider_bar(Color("#bec4af")))
		slider.add_theme_stylebox_override("grabber_area", _slider_bar(PETROL))
		slider.add_theme_stylebox_override("grabber_area_highlight", _slider_bar(PETROL))
		slider.modulate = Color("#e5debb")
		slider.value_changed.connect(func(v: float) -> void: _setting(key, v))
		widgets.add_child(slider)
	for spec in [["invert", "Invert look", false], ["bob", "Head bob", true], ["touch", "Touch HUD", false]]:
		var idx: int = ["invert", "bob", "touch"].find(spec[0])
		var key: String = spec[0]
		var label: String = spec[1]
		if key == "touch" and OS.has_feature("mobile"):
			continue
		var slot_width := 334 if OS.has_feature("mobile") else 222
		var b := _button(Rect2(149 + idx * slot_width, 326, slot_width - 6, 48), label, "toggle_" + key, "light", false, true)
		b.toggle_mode = true
		b.button_pressed = opts.get(key, spec[2])
		b.text = label + ("   ON" if b.button_pressed else "   OFF")
		b.toggled.connect(func(v: bool) -> void:
			b.text = label + ("   ON" if v else "   OFF")
			_setting(key, v))
	_button(Rect2(634, 409, 176, 49), "Done", "back", "primary")

func _slider_bar(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	style.content_margin_bottom = 5
	return style

func _setting(key: String, value: Variant) -> void:
	var opts: Dictionary = state.get("settings", {}).duplicate()
	opts[key] = value
	state["settings"] = opts
	sheet.state = state
	sheet.queue_redraw()
	command.emit("setting", {"key": key, "value": value})

func _build_hud() -> void:
	if _touch_mode():
		for i in range(4):
			var id: String = ["book", "map", "watch", "pause"][i]
			actions.append({"id":id, "rect":Rect2(21 + i * 69, 18, 62, 49)})
		actions.append({"id":"interact", "rect":Rect2(782, 410, 152, 81)})
		actions.append({"id":"jog", "rect":Rect2(161, 440, 75, 60)})
		sheet.actions = actions
		sheet.queue_redraw()

func _reset_fingers() -> void:
	if not fingers.is_empty() or jogging:
		command.emit("move", Vector2.ZERO)
		command.emit("jog", false)
	jogging = false
	fingers.clear()
	if sheet:
		sheet.jogging = false
		sheet.stick_active = false

func _input(event: InputEvent) -> void:
	if mode == "book" and event is InputEventKey and event.pressed and not event.echo:
		var key_action: String = {KEY_TAB:"back",KEY_LEFT:"prev_stop",KEY_UP:"prev_stop",KEY_RIGHT:"next_stop",KEY_DOWN:"next_stop"}.get(event.physical_keycode,"")
		if not key_action.is_empty():
			get_viewport().set_input_as_handled()
			command.emit(key_action,null)
			return
	if mode != "route" or not _touch_mode() or not is_instance_valid(sheet):
		return
	if event is InputEventScreenTouch:
		var pt: Vector2 = sheet.get_global_transform_with_canvas().affine_inverse() * event.position
		_touch(event.index, pt, event.pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var pt: Vector2 = sheet.get_global_transform_with_canvas().affine_inverse() * event.position
		_drag(event.index, pt, event.relative / sheet.scale.x)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		var pt := sheet.get_local_mouse_position()
		_touch(-2, pt, event.pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and fingers.has(-2) and event.device != InputEvent.DEVICE_ID_EMULATION:
		_drag(-2, sheet.get_local_mouse_position(), event.relative / sheet.scale.x)
		get_viewport().set_input_as_handled()

func _touch(index: int, pt: Vector2, pressed: bool) -> void:
	if not pressed:
		var previous: String = fingers.get(index, "")
		fingers.erase(index)
		if previous == "move":
			command.emit("move", Vector2.ZERO)
			sheet.stick_active = false
			sheet.queue_redraw()
		return
	for item in actions:
		if item.rect.has_point(pt):
			fingers[index] = item.id
			if item.id == "jog":
				jogging = not jogging
				sheet.jogging = jogging
				sheet.queue_redraw()
				command.emit("jog", jogging)
			elif item.id != "interact" or not prompt.is_empty():
				command.emit(item.id, null)
			return
	if pt.x < 435 and not fingers.values().has("move"):
		fingers[index] = "move"
		walk_origin = pt
		sheet.stick_origin = pt
		sheet.stick_offset = Vector2.ZERO
		sheet.stick_active = true
		sheet.queue_redraw()
	else:
		fingers[index] = "look"

func _drag(index: int, pt: Vector2, delta: Vector2) -> void:
	var role: String = fingers.get(index, "")
	if role == "move":
		var vec := ((pt - walk_origin) / 40.0).limit_length()
		command.emit("move", vec)
		sheet.stick_offset = vec * 33.0
		sheet.queue_redraw()
	elif role == "look":
		command.emit("look", delta)

func update_message(label: String) -> void:
	state["message"] = label
	if is_instance_valid(sheet):
		sheet.state = state
		sheet.queue_redraw()
