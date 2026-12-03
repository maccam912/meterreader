extends Control

signal command(action: String, value: Variant)

const Sheet = preload("res://scripts/field_canvas.gd")
const WORKTOP := preload("res://assets/textures/depot_worktop.jpg")
const DESIGN := Vector2(960, 540)
const PAPER := Color("#efdfb8")
const INK := Color("#28374b")
const RUBBER := Color("#202a36")
const STAMP := Color("#813d38")
const AMBER := Color("#d4ae56")
const PENCIL := Color("#716a57")

class FieldButton extends Button:
	var tear_off := false
	var checkbox := false

	func _draw() -> void:
		var ink := get_theme_color("font_pressed_color" if is_pressed() else "font_color")
		if checkbox:
			var box := Rect2(13, roundf(size.y * 0.5) - 8, 16, 16)
			draw_rect(box, ink, false, 1.5)
			if button_pressed:
				var at := box.position
				draw_polyline(PackedVector2Array([at + Vector2(2,8), at + Vector2(6,13), at + Vector2(16,1)]), ink, 2.4, true)
		elif tear_off:
			draw_dashed_line(Vector2(24, 3), Vector2(24, size.y - 3), ink.darkened(0.12), 1, 3)
			for offset in [-7, 7]:
				draw_circle(Vector2(12, size.y * 0.5 + offset), 2.3, ink, true, -1, true)


var mode := ""
var state: Dictionary = {}
var sheet: Control
var widgets: Control
var prompt := ""
var fingers := {}
var walk_origin := Vector2.ZERO
var actions: Array[Dictionary] = []
var test_taps := 0
var last_test_tap := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet = Sheet.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	sheet.size = DESIGN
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
	if mode in ["title", "depot", "report", "end", "settings", "pause", "field_tests", "test_stops"]:
		# The desk extends to the edges of wide phones. Keep the mug and the woodgrain round.
		var fit := maxf(size.x / WORKTOP.get_width(), size.y / WORKTOP.get_height())
		var backdrop := WORKTOP.get_size() * fit
		draw_texture_rect(WORKTOP, Rect2((size - backdrop) * 0.5, backdrop), false)
	elif mode in ["map", "watch", "book","notes"]:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.061, 0.075, 0.76))

func render(next_mode: String, next_state: Dictionary) -> void:
	if not is_instance_valid(sheet):
		await ready
	var same := next_mode == mode
	var old_idx := int(state.get("stop_index", -1))
	var old_status := _result()
	state = next_state
	mode = next_mode
	if mode != "settings":
		test_taps = 0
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
				_button(Rect2(578, 274, 287, 54), "Continue shift", "continue", "primary")
				_button(Rect2(578, 343, 143, 49), "New route", "new_game", "light")
				_button(Rect2(730, 343, 135, 49), "Settings", "settings", "light")
			else:
				_button(Rect2(578, 274, 287, 54), "Report for work", "start", "primary")
				_button(Rect2(578, 343, 143, 49), "Settings", "settings", "light")
		"depot":
			_button(Rect2(563, 409, 301, 53), "Take the route", "depart", "primary")
		"route":
			_build_hud()
		"book":
			_button(Rect2(175, 346, 68, 52), "‹", "prev_stop", "key")
			_button(Rect2(251, 346, 68, 52), "›", "next_stop", "key")
			var est := _button(Rect2(330, 346, 131, 52), "Estimate", "estimate", "key")
			est.disabled = not _result().is_empty() or state.stops[state.stop_index].get("supplemental", false)
			_button(Rect2(471, 346, 135, 52), "Field notes", "notes", "key")
			_button(Rect2(616, 346, 152, 52), "Lower book", "back", "primary")
		"notes":
			var prev := _button(Rect2(196, 387, 68, 48), "‹", "prev_page", "light")
			var nxt := _button(Rect2(272, 387, 68, 48), "›", "next_page", "light")
			prev.disabled = int(state.note_index) <= 0
			nxt.disabled = int(state.note_index) >= state.notes.size()-1
			_button(Rect2(576, 387, 188, 48), "Back to book", "back", "primary")
		"map":
			_button(Rect2(90, 429, 54, 46), "‹", "prev_page", "light")
			_button(Rect2(151, 429, 54, 46), "›", "next_page", "light")
			_button(Rect2(699, 429, 163, 49), "Fold map", "back", "primary")
		"watch":
			_button(Rect2(381, 348, 198, 49), "Lower watch", "back", "primary")
		"pause":
			_button(Rect2(494, 175, 263, 52), "Resume walk", "resume", "primary")
			_button(Rect2(494, 238, 263, 52), "Settings", "settings", "light")
			_button(Rect2(494, 301, 263, 52), "Title screen", "title", "light")
			if state.settings.field_tests:
				_button(Rect2(170, 304, 228, 48), "Field tests", "field_tests", "light")
		"settings":
			_settings_widgets()
		"field_tests", "test_stops":
			_test_widgets()
		"report":
			_button(Rect2(546, 412, 198, 48), "Next morning" if state.day < state.days else "Clock out", "next_day", "primary")
		"end":
			_button(Rect2(60, 406, 263, 51), "Return to title", "back", "primary")
	if state.test_session and mode in ["depot","report","end"]:
		_button(Rect2(746, 475, 177, 46), "Field tests", "field_tests", "light")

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

func _style(fill: Color, stroke: Color, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.set_border_width_all(width)
	style.content_margin_left = 6
	style.content_margin_right = 6
	return style


func _key_style(cap: Color, edge: Color, depth: int) -> StyleBoxFlat:
	var style := _style(cap, edge, 1)
	style.set_corner_radius_all(4)
	style.border_width_bottom = depth
	style.content_margin_top = 4 if depth == 1 else 0
	style.content_margin_bottom = 2
	return style


func _button(rect: Rect2, title: String, action: String, skin: String, setting_toggle := false, value: Variant = null) -> Button:
	var button := FieldButton.new()
	button.name = action.to_pascal_case() + (str(value).to_pascal_case() if value != null else "")
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var key := mode in ["book", "watch"]
	var primary := skin == "primary"
	button.tear_off = primary and not key
	button.checkbox = setting_toggle
	var fg := INK
	var pressed_fg := PAPER
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var down: StyleBoxFlat
	if key:
		var cap := AMBER if primary else Color("#e3dbbd")
		normal = _key_style(cap, RUBBER, 5)
		hover = _key_style(cap.lightened(0.14), RUBBER, 4)
		down = _key_style(cap.darkened(0.12), RUBBER, 1)
		pressed_fg = RUBBER
	elif primary:
		normal = _style(Color("#dfbf76"), INK)
		normal.border_width_bottom = 3
		hover = _style(Color("#f0ce84"), INK)
		hover.border_width_bottom = 3
		down = _style(STAMP, STAMP)
	else:
		normal = _style(Color("#f0e4c9"), PENCIL)
		hover = _style(Color("#f8eed9"), STAMP)
		if setting_toggle:
			down = _style(Color("#f0e4c9"), STAMP)
			pressed_fg = STAMP
		else:
			down = _style(INK, INK)
	# The ticket has a perforated stub. Keep the lettering in its detachable portion.
	for style in [normal, hover, down]:
		if button.tear_off: style.content_margin_left = 27
		if button.checkbox: style.content_margin_left = 41
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", down)
	button.add_theme_stylebox_override("hover_pressed", down)
	var disabled := _key_style(Color("#aaa99e"), Color("#666665"), 2) if key else _style(Color("#ded6c3"), Color("#a59c88"))
	button.add_theme_stylebox_override("disabled", disabled)
	var ring := _style(Color.TRANSPARENT, Color("#af5939"), 3)
	ring.set_expand_margin_all(2)
	button.add_theme_stylebox_override("focus", ring)
	for color_key in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(color_key, fg)
	button.add_theme_color_override("font_pressed_color", pressed_fg)
	button.add_theme_color_override("font_hover_pressed_color", pressed_fg)
	button.add_theme_color_override("font_disabled_color", Color("#595b58"))
	var arrow := title in ["‹", "›"]
	button.text = title.to_upper() if key and not arrow else title
	button.add_theme_font_override("font", sheet.sans if key or arrow else sheet.mono)
	button.add_theme_font_size_override("font_size", 27 if arrow else (16 if key else 18))
	if setting_toggle:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		button.pressed.connect(func() -> void: command.emit(action, value))
	widgets.add_child(button)
	return button


func _slider_thumb(cap: Color) -> ImageTexture:
	var image := Image.create_empty(18, 23, false, Image.FORMAT_RGBA8)
	image.fill(INK)
	image.fill_rect(Rect2i(1, 1, 16, 19), cap)
	image.fill_rect(Rect2i(2, 2, 14, 1), PAPER)
	for x in [6, 9, 12]:
		image.fill_rect(Rect2i(x, 6, 1, 10), PENCIL)
	return ImageTexture.create_from_image(image)


func _settings_widgets() -> void:
	if state.settings.field_tests:
		_button(Rect2(626, 61, 184, 48), "Field tests", "field_tests", "light")
	else:
		var heading := Button.new()
		heading.name = "FieldSettingsHeading"
		heading.position = Vector2(143,73)
		heading.size = Vector2(251,47)
		heading.self_modulate.a = 0
		heading.focus_mode = Control.FOCUS_NONE
		heading.pressed.connect(_tap_settings_heading)
		widgets.add_child(heading)
	var opts: Dictionary = state.get("settings", {})
	var thumb := _slider_thumb(AMBER)
	var lit_thumb := _slider_thumb(AMBER.lightened(0.25))
	var tick_image := Image.create_empty(1, 5, false, Image.FORMAT_RGBA8)
	tick_image.fill(PENCIL)
	var tick := ImageTexture.create_from_image(tick_image)
	for spec in [["sensitivity", 0.3, 2.0, 0.05, 1.0, 159], ["fov", 60.0, 95.0, 1.0, 75.0, 215], ["volume", 0.0, 1.0, 0.05, 0.8, 271]]:
		var slider := HSlider.new()
		var key: String = spec[0]
		slider.name = key.to_pascal_case()
		slider.min_value = spec[1]
		slider.max_value = spec[2]
		slider.step = spec[3]
		slider.value = float(opts.get(key, spec[4]))
		slider.tick_count = 7
		slider.ticks_on_borders = true
		slider.position = Vector2(415, spec[5] - 24)
		slider.size = Vector2(287, 48)
		slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var track := _style(Color("#b3aa92"), Color("#726a58"))
		track.content_margin_top = 2
		track.content_margin_bottom = 2
		slider.add_theme_stylebox_override("slider", track)
		slider.add_theme_stylebox_override("grabber_area", _style(INK, INK))
		slider.add_theme_stylebox_override("grabber_area_highlight", _style(INK, INK))
		slider.add_theme_icon_override("grabber", thumb)
		slider.add_theme_icon_override("grabber_highlight", lit_thumb)
		slider.add_theme_icon_override("tick", tick)
		slider.add_theme_constant_override("tick_offset", 6)
		slider.value_changed.connect(func(v: float) -> void: _setting(key, v))
		widgets.add_child(slider)
	for spec in [["invert", "Invert look", false], ["bob", "Head bob", true], ["touch", "Touch HUD", false]]:
		var idx: int = ["invert", "bob", "touch"].find(spec[0])
		var key: String = spec[0]
		if key == "touch" and OS.has_feature("mobile"):
			continue
		var slot_width := 334 if OS.has_feature("mobile") else 222
		var b := _button(Rect2(149 + idx * slot_width, 326, slot_width - 6, 48), spec[1], "toggle_" + key, "light", true)
		b.toggle_mode = true
		b.button_pressed = opts.get(key, spec[2])
		b.toggled.connect(func(v: bool) -> void: _setting(key, v))
	_button(Rect2(634, 409, 176, 49), "Done", "back", "primary")


func _tap_settings_heading() -> void:
	var now := Time.get_ticks_msec()
	test_taps = test_taps + 1 if now - last_test_tap <= 1300 else 1
	last_test_tap = now
	if test_taps == 5:
		command.emit("unlock_tests", null)


func _test_widgets() -> void:
	if mode == "test_stops":
		var index := 0
		for stop: Dictionary in state.test_stops:
			var access: String = stop.get("access", "snow" if state.test_day == 4 and stop.kind == "dial" else "")
			var title := str(stop.address).capitalize() + (" · " + access if not access.is_empty() else "")
			_button(Rect2(139 + (index % 2) * 347, 138 + floori(index / 2.0) * 56, 336, 48), title, "test_jump", "light", false, stop.id)
			index += 1
	else:
		for i in 5:
			_button(Rect2(139 + i * 139, 134, 128, 49), ["Mon","Tue","Wed","Thu","Fri"][i], "test_day", "primary" if state.test_day == i + 1 else "light", false, i + 1)
		_button(Rect2(139,216,336,52), "Morning dispatch", "test_jump", "light", false, "dispatch")
		_button(Rect2(486,216,336,52), "Choose a meter", "test_stops", "light")
		_button(Rect2(139,280,336,52), "1117 · service drop", "test_jump", "light", false, "post")
		_button(Rect2(486,280,336,52), "Biscuit’s gate", "test_jump", "light", false, "gate")
		_button(Rect2(139,344,336,52), "1117 · hatch", "test_jump", "light", false, "hatch").disabled = state.test_day < 3
		_button(Rect2(486,344,336,52), "1117 · third lid", "test_jump", "light", false, "third_lid").disabled = state.test_day != 5
		_button(Rect2(139,427,185,49), "Hide field tests", "hide_tests", "light")
		if state.test_session:
			_button(Rect2(346,427,239,49), "End test session", "title", "light")
	_button(Rect2(645,427,177,49), "Back", "back", "primary")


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
		sheet.actions = actions
		sheet.queue_redraw()

func _reset_fingers() -> void:
	if not fingers.is_empty():
		command.emit("move", Vector2.ZERO)
	fingers.clear()
	if sheet:
		sheet.stick_active = false

func _input(event: InputEvent) -> void:
	if mode in ["map","notes"] and event is InputEventKey and event.pressed and not event.echo:
		var flip: String = {KEY_LEFT:"prev_page",KEY_RIGHT:"next_page"}.get(event.physical_keycode,"")
		if not flip.is_empty():
			get_viewport().set_input_as_handled()
			command.emit(flip,null)
			return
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
			if item.id != "interact" or not prompt.is_empty():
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
