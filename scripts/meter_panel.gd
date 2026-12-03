extends Control

signal filed(entered: int, confirmed: bool)
signal closed
signal sound_requested(cue: String)

const DESIGN := Vector2(960, 540)
const FACE := Vector2(266, 233)
const BACK_KEY := Rect2(16, 9, 125, 40)
const NOTE := Rect2(24, 445, 491, 82)
const LCD := Rect2(575, 91, 313, 129)
const INK := Color("#272b32")
const PALE := Color("#f0e8cf")
const RUST := Color("#a44233")
const MATRIX := preload("res://assets/fonts/ashby_matrix.ttf")
const FONT_SANS := ["Roboto Condensed", "Avenir Next Condensed", "DejaVu Sans", "sans-serif"]
const FONT_MONO := ["Roboto Mono", "Menlo", "DejaVu Sans Mono", "monospace"]
const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "DEL", "0", "FILE"]

var _meter: Dictionary
var _digits := 4
var _entry := ""
var _warning := false
var _confirm_value := ""
var _submitted := false
var _active := false
var _message := ""
var _flash_time := 0.0
var _file_time := 0.0
var _confirmed := false
var _focused_dial := -1
var _pressed_key := ""
var _key_time := 0.0
var _elapsed := 0.0
var _redraw_time := 0.0
var _dial_slop: Array[float] = []
var _sans: SystemFont
var _bold: SystemFont
var _mono: SystemFont
var _styles := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sans = _make_font(FONT_SANS, 500)
	_bold = _make_font(FONT_SANS, 800)
	_mono = _make_font(FONT_MONO, 550)

func _make_font(names: PackedStringArray, weight: int) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = names
	font.font_weight = weight
	return font

func open_meter(data: Dictionary) -> void:
	_meter = data.duplicate()
	_digits = int(_meter.get("digits",4))
	_entry = ""
	_warning = false
	_confirm_value = ""
	_submitted = false
	_active = true
	_focused_dial = -1
	_message = ""
	_flash_time = 0
	_file_time = 0
	_elapsed = 0
	_key_time = 0
	_dial_slop.clear()
	for i in _digits:
		# A fixed offset well inside the dial's two-degree calibration tolerance.
		var calibration := posmod(("%s-%d" % [_meter.serial, i]).hash(), 121) - 60
		_dial_slop.append(calibration * 0.01)
	show()
	queue_redraw()

static func dial_turns_clockwise(index: int, digits := 4) -> bool:
	return (digits - 1 - index) % 2 == 0

static func dial_position(value: float, index: int, digits := 4) -> float:
	return fposmod(value / pow(10.0, digits - 1 - index), 10.0)

static func register_value(value: float, digits := 4) -> int:
	return posmod(floori(value),int(pow(10,digits)))

static func true_reading(value: float, digits := 4) -> String:
	return str(register_value(value,digits)).pad_zeros(digits)

func _process(delta: float) -> void:
	if not _active or not is_visible_in_tree():
		return
	_elapsed += delta
	_flash_time = maxf(0, _flash_time - delta)
	_key_time = maxf(0, _key_time - delta)
	if _submitted:
		_file_time -= delta
		if _file_time <= 0:
			_active = false
			filed.emit(_entry.to_int(), _confirmed)
			return
	_redraw_time -= delta
	if _redraw_time <= 0:
		_redraw_time = 1.0 / 20.0
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not _active or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode
		if key >= KEY_0 and key <= KEY_9:
			_press(str(key - KEY_0))
		elif key >= KEY_KP_0 and key <= KEY_KP_9:
			_press(str(key - KEY_KP_0))
		elif key in [KEY_ENTER, KEY_KP_ENTER]:
			_press("FILE")
		elif key in [KEY_DELETE, KEY_BACKSPACE]:
			_press("DEL")
		elif key in [KEY_ESCAPE, KEY_E, KEY_BACK]:
			_back()
		else:
			return
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var point: Vector2
	if event is InputEventScreenTouch and event.pressed:
		point = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		point = event.position
	else:
		return
	var layout_scale := _scale_factor()
	point = (point - _offset(layout_scale)) / layout_scale
	for i in KEYS.size():
		if _key_rect(i).grow(2).has_point(point):
			_press(KEYS[i])
			accept_event()
			return
	if BACK_KEY.has_point(point):
		_back()
	elif _meter.kind == "dial":
		if _focused_dial >= 0:
			if Rect2(78, 80, 375, 291).has_point(point):
				_focused_dial = -1
		else:
			for i in _digits:
				if _dial_center(i).distance_to(point) < (30 if _digits == 5 else 39):
					_focused_dial = i
					break
	queue_redraw()
	accept_event()

func _back() -> void:
	if _submitted:
		return
	_active = false
	closed.emit()

func _press(key: String) -> void:
	if _submitted or not _active:
		return
	_pressed_key = key
	_key_time = 0.13
	if key == "FILE":
		_file()
	else:
		sound_requested.emit("key")
		if key == "DEL":
			_entry = _entry.left(maxi(0, _entry.length() - 1))
		else:
			if _entry.length() == _digits:
				_entry = ""
			_entry += key
		_warning = false
		_message = ""
		if _focused_dial >= 0:
			_focused_dial = mini(_digits-1, _entry.length()) if _entry.length() < _digits else -1
	queue_redraw()

func _file() -> void:
	if _entry.length() != _digits:
		_message = "ENTER ALL %d DIGITS" % _digits
		_flash_time = 0.4
		sound_requested.emit("key")
		return
	var unknown_history := int(_meter.last) < 0
	var difference := posmod(_entry.to_int() - int(_meter.last), int(pow(10,_digits)))
	var usage := float(_meter.usage)
	var outside := unknown_history or difference < usage * 0.5 or difference > usage * 1.6
	if outside and _confirm_value != _entry:
		_warning = true
		_confirm_value = _entry
		_flash_time = 0.95
		sound_requested.emit("hilo")
		return
	_confirmed = outside
	_submitted = true
	_file_time = 0.43
	_focused_dial = -1
	sound_requested.emit("save")

func _scale_factor() -> float:
	return minf(size.x / DESIGN.x, size.y / DESIGN.y)

func _offset(layout_scale: float) -> Vector2:
	return (size - DESIGN * layout_scale) * 0.5

func _draw() -> void:
	if _meter.is_empty() or not _sans:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#192029cf"))
	var layout_scale := _scale_factor()
	draw_set_transform(_offset(layout_scale), 0, Vector2.ONE * layout_scale)
	if _meter.get("utility","electric") == "gas":
		_draw_gas_meter()
	else:
		_draw_mount()
		_draw_meter()
	_draw_handheld()
	_draw_note()
	_box(BACK_KEY, Color("#e6d7b0"), 1, Color("#776b53"))
	_line(Vector2(37,29), Vector2(50,29), INK, 1.8)
	_line(Vector2(37,29), Vector2(42,24), INK, 1.8)
	_line(Vector2(37,29), Vector2(42,34), INK, 1.8)
	_text(Vector2(59,35), "Step back", 16, INK, _bold)

func _text(at: Vector2, caption: String, font_size: int, color: Color, font: Font = null) -> void:
	draw_string(_sans if font == null else font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _center(at: Vector2, caption: String, font_size: int, color: Color, font: Font = null) -> void:
	var use_font: Font = _sans if font == null else font
	var width := use_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(Vector2(at.x - width * 0.5, at.y), caption, font_size, color, use_font)

func _line(a: Vector2, b: Vector2, color: Color, width: float = 1.0) -> void:
	draw_line(a, b, color, width, true)

func _box(rect: Rect2, color: Color, radius: int = 0, border := Color.TRANSPARENT, thickness: int = 1) -> void:
	if radius == 0 and border.a == 0:
		draw_rect(rect, color)
		return
	var id := "%s|%d|%s|%d" % [color.to_html(), radius, border.to_html(), thickness]
	if not _styles.has(id):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		if border.a > 0:
			style.border_color = border
			style.set_border_width_all(thickness)
		_styles[id] = style
	draw_style_box(_styles[id], rect)

func _screw(at: Vector2, radius: float, dark: Color, light: Color, angle: float) -> void:
	draw_circle(at + Vector2(0,1.5), radius, dark, true, -1, true)
	draw_circle(at, radius * 0.86, light, true, -1, true)
	var d := Vector2.from_angle(angle) * radius * 0.58
	_line(at-d, at+d, dark, maxf(radius * 0.28, 1.1))

func _draw_mount() -> void:
	# The pressed steel socket is part of the installed meter, behind its glass.
	_box(Rect2(83,59,379,367), Color("#262b2d"), 20)
	_box(Rect2(77,54,379,367), Color("#697477"), 20, Color("#babab0"), 2)
	_box(Rect2(85,62,363,351), Color("#838e8d"), 15, Color("#576265"), 2)
	for at in [Vector2(98,77),Vector2(434,77),Vector2(98,398),Vector2(434,398)]:
		_screw(at,5,Color("#38453e"),Color("#b2b5a4"),-0.45)
	# Short sections of galvanized service conduit at the socket's edges.
	for y in [0,415]:
		_box(Rect2(245,y,42,44),Color("#44534b"))
		_box(Rect2(250,y,26,44),Color("#6d7b70"))
		_box(Rect2(248,y,4,44),Color("#a2aa98"))
		for k in 3:
			_box(Rect2(241,y+7+k*4,51,2),Color("#465349"))
	_box(Rect2(237,40,59,16),Color("#849283"),3,Color("#3c4a42"),2)
	_box(Rect2(237,416,59,13),Color("#8b9587"),3,Color("#3c4a42"),2)

func _draw_meter() -> void:
	var mystery: bool = _meter.get("id","") == "pole" or int(_meter.last) < 0
	draw_circle(FACE+Vector2(2,4),190,Color("#26322b"),true,-1,true)
	for band in [[188,"#a7aca9"],[185,"#d7d9ce"],[182,"#657074"],[178,"#35434c"],[174,"#819294"],[170,"#b1b6ae"],[167,"#e9e1c9"]]:
		draw_circle(FACE,band[0],Color(band[1]),true,-1,true)
	draw_arc(FACE,169,PI*1.02,PI*1.78,70,Color("#e9ecda"),3,true)
	draw_arc(FACE,175,-0.24,1.52,65,Color("#a6b4a5"),2.5,true)
	draw_arc(FACE,162,0,TAU,110,Color("#b9bba6"),1,true)
	# Enamel badge, model mark and plate furniture.
	_box(Rect2(240,93,52,19),INK,8)
	_center(Vector2(266,107),"AIW",13,PALE,_bold)
	_center(Vector2(266,135),"ASHBY INSTRUMENT WORKS",19,INK,_bold)
	_center(Vector2(266,153),"WATTHOUR  METER",12,Color("#586257"),_mono)
	_line(Vector2(170,164),Vector2(362,164),Color("#a6ab96"))
	if _meter.kind == "odo":
		_draw_register()
	else:
		_draw_dials()
	_center(Vector2(266,279),"KILOWATT HOURS",11,Color("#596151"),_mono)
	_draw_disc(mystery)
	_center(Vector2(266,326),"120 V      15(60) A      60 Hz",12,INK,_mono)
	_box(Rect2(200,339,132,27),Color("#c3c3ac"),2,Color("#8a9584"))
	_center(Vector2(266,357),"Nº  " + str(_meter.serial),14,INK,_mono)
	_screw(Vector2(183,339),3.8,Color("#6c7566"),Color("#dcdec9"),1)
	_screw(Vector2(349,339),3.8,Color("#6c7566"),Color("#dcdec9"),-0.4)
	# Long, interrupted highlights follow the curved lip of the cover.
	draw_arc(FACE,158,3.54,4.26,32,Color(1,1,0.90,0.21),4,true)
	draw_arc(FACE,158,4.32,4.42,8,Color(1,1,0.90,0.21),4,true)
	draw_arc(FACE,160,0.19,0.87,32,Color("#f2f3df82"),2,true)
	if mystery:
		# Condensation collects at the sheltered edge of the pole meter's glass.
		for i in 28:
			var angle := 0.25 + fmod(i * 0.47, 2.75)
			var reach := 145.0 + fmod(i * 9.4, 15.0)
			var at := FACE + Vector2.from_angle(angle) * reach
			var r := 1.3 + fmod(i * 0.53, 2.4)
			draw_circle(at, r, Color("#8294876e"), true, -1, true)
			draw_circle(at - Vector2(0.5,0.7),r*0.6, Color("#eef1dca3"),true,-1,true)
	# Crimped security seal and its wire.
	draw_polyline(PackedVector2Array([Vector2(408,349),Vector2(454,375),Vector2(453,388),Vector2(437,378),Vector2(426,355)]), Color("#b3b6a1"),1.4,true)
	_box(Rect2(438,378,23,18),Color("#a95b3b"),2,Color("#553e31"))
	_line(Vector2(443,383),Vector2(455,383),Color("#dfa27c"),1)
	_line(Vector2(443,386),Vector2(455,386),Color("#dfa27c"),1)
	if _focused_dial >= 0 and _meter.kind == "dial":
		_draw_magnifier(_focused_dial)

func _draw_gas_meter() -> void:
	var iron := Color("#6c7b7e")
	var edge := Color("#424e54")
	# Threaded pipe unions enter the cast diaphragm case on either shoulder.
	for x in [147,381]:
		_box(Rect2(x-12,0,24,117), Color("#8c9586"),4,edge,2)
		for y in [36,67,76]: _box(Rect2(x-18,y,36,10),iron,2,edge,2)
	_box(Rect2(92,107,350,305),iron,46,edge,4)
	_box(Rect2(100,132,334,238),Color("#808d8d"),32,Color("#a0aaa4"),2)
	_box(Rect2(86,327,362,16),iron,5,edge,2)
	for x in [113,420]:
		_screw(Vector2(x,335),5,edge,PALE,0.67)
	_box(Rect2(102,152,329,136),Color("#a2ac9e"),12,edge,3)
	_box(Rect2(108,158,317,124),Color("#e5e4cb"),8,Color("#525f55"),2)
	_center(Vector2(266,180),"ASHBY  •  DRY GAS METER",14,INK,_bold)
	_draw_dials()
	_center(Vector2(266,276),"HUNDREDS OF CUBIC FEET",11,INK,_mono)
	_box(Rect2(185,351,162,26),Color("#bdc2b1"),3,edge)
	_center(Vector2(266,369),"Nº  " + str(_meter.serial),14,INK,_mono)
	if _focused_dial >= 0: _draw_magnifier(_focused_dial)


func _draw_register() -> void:
	_box(Rect2(136,185,260,67),Color("#8d978a"),5)
	_box(Rect2(138,187,256,62),Color("#34413a"),3,INK,2)
	var reading := true_reading(float(_meter.value))
	for i in 4:
		var x := 144 + i * 62
		_box(Rect2(x,190,58,55),Color("#dedfcb"),2)
		_box(Rect2(x,190,58,5),Color("#b4baa6"))
		_box(Rect2(x,240,58,5),Color("#bdc1ad"))
		_center(Vector2(x+29,235),reading.substr(i,1),44,INK,_mono)

func _dial_center(index: int) -> Vector2:
	var spacing := 60.0 if _digits == 5 else 77.0
	return Vector2(FACE.x + (index - (_digits-1)*0.5) * spacing,224)

func _draw_dials() -> void:
	var radius := 28.5 if _digits == 5 else 36.0
	for i in _digits:
		var c := _dial_center(i)
		_draw_dial(c,radius,i)
		# The arrows are printed on the plate and follow the numbering on each dial.
		var direction := 1 if dial_turns_clockwise(i,_digits) else -1
		var arrow_y := c.y - radius - 4
		var arrow_x := c.x + 7 * direction
		_line(Vector2(c.x - 7 * direction, arrow_y), Vector2(arrow_x, arrow_y), Color("#74806c"))
		draw_colored_polygon(PackedVector2Array([Vector2(arrow_x + 2 * direction,arrow_y),Vector2(arrow_x - 2 * direction,arrow_y - 2),Vector2(arrow_x - 2 * direction,arrow_y + 2)]),Color("#74806c"))
		if _entry.length() == i and not _submitted:
			draw_colored_polygon(PackedVector2Array([c+Vector2(-3.7,radius+4),c+Vector2(3.7,radius+4),c+Vector2(0,radius-1)]),RUST)

func _draw_dial(c: Vector2, radius: float, index: int) -> void:
	var scale_dial := radius / 36.0
	var direction := 1.0 if dial_turns_clockwise(index,_digits) else -1.0
	draw_circle(c, radius, Color("#c7c4b3"),true,-1,true)
	draw_circle(c, radius - 1.25*scale_dial, Color("#f3efdc"),true,-1,true)
	for j in 50:
		var angle := j * TAU / 50.0 - PI / 2.0
		var v := Vector2.from_angle(angle)
		var long_tick := j % 5 == 0
		var outer := radius * 0.68
		var inner := radius * (0.55 if long_tick else 0.63)
		_line(c+v*inner,c+v*outer,Color("#6e7564"),(1.15 if long_tick else 0.65)*scale_dial)
	for j in 10:
		var angle := direction * j * TAU / 10 - PI / 2
		var pt := c + Vector2.from_angle(angle) * (radius*0.842)
		_center(pt+Vector2(0,4.4*scale_dial),str(j),maxi(10,roundi(12.5*scale_dial)),INK,_bold)
	var position_on_dial := dial_position(float(_meter.value),index,_digits)
	var hand_angle := deg_to_rad(direction * (position_on_dial * 36 + _dial_slop[index])) - PI / 2
	var hand := Vector2.from_angle(hand_angle)
	var side := hand.orthogonal()
	var tip := c + hand * (radius*0.728)
	draw_colored_polygon(PackedVector2Array([tip,c+side*2.5*scale_dial,c-hand*8*scale_dial,c-side*2.5*scale_dial]),Color("#222e38"))
	draw_circle(c,3.3*scale_dial,Color("#938961"),true,-1,true)
	draw_circle(c,1.6*scale_dial,Color("#3a463c"),true,-1,true)

func _draw_magnifier(index: int) -> void:
	var c := Vector2(265,206)
	draw_circle(c+Vector2(3,5),105,Color("#26302be6"),true,-1,true)
	draw_circle(c,104,Color("#57685e"),true,-1,true)
	draw_circle(c,100,Color("#a2ac98"),true,-1,true)
	_draw_dial(c,95,index)
	_box(Rect2(172,311,185,30),INK,3)
	_center(Vector2(265,331),"DIAL %d / %d    ·    CLOSE" % [index+1,_digits],13,PALE,_bold)

func _draw_disc(mystery: bool) -> void:
	_box(Rect2(177,290,178,16),Color("#889381"),5)
	_box(Rect2(180,292,172,10),Color("#37423a"),4)
	_box(Rect2(185,294,162,5),Color("#a6ac9a"),2)
	_box(Rect2(185,296,162,2),Color("#d4d7c2"))
	var speed := 112.0 if mystery or _meter.get("id","") == "meter_1213_elm" else 43.0
	if mystery and _meter.get("day",1) == 5: speed = -speed
	var travel := fposmod(_elapsed * speed,153)
	_box(Rect2(186+travel,294,6,4),Color("#465046"))
	_line(Vector2(257,306),Vector2(275,306),Color("#4c5a4c"))

func _key_rect(index: int) -> Rect2:
	return Rect2(576 + index % 3 * 106, 251 + floori(index / 3.0)*56, 99, 49)

func _draw_handheld() -> void:
	# The black rubber boot stands proud of the painted face around each edge.
	_box(Rect2(551,29,365,480),Color("#10151a"),18)
	_box(Rect2(542,20,367,483),Color("#20272d"),16,Color("#11151a"),2)
	_box(Rect2(550,27,352,468),Color("#314052"),9,Color("#60717a"),2)
	for y in range(95,408,14):
		_box(Rect2(543,y,6,5),Color("#3a4248"),1)
		_box(Rect2(902,y,6,5),Color("#353e46"),1)
	_screw(Vector2(562,40),3.7,Color("#12191e"),Color("#899297"),-0.55)
	_screw(Vector2(889,40),3.7,Color("#12191e"),Color("#899297"),0.9)
	_text(Vector2(573,64),"FT-14",26,PALE,_bold)
	_line(Vector2(654,53),Vector2(882,53),Color("#cda65f"),2)
	_text(Vector2(657,73),"CENTRAL WISCONSIN GAS & LIGHT",12,PALE,_mono)
	_box(Rect2(568,84,325,143),Color("#73808a"),6)
	_box(Rect2(568,84,325,140),Color("#1c252e"),5)
	_box(LCD,Color("#484f44"),2,Color("#101719"),1)
	var alert_flash := _flash_time > 0 and int(_flash_time * 8) % 2 == 0
	var lcd_color := Color("#dec68c") if alert_flash else Color("#b8c49b")
	_box(LCD.grow(-4),lcd_color)
	_box(Rect2(LCD.position+Vector2(4,4),Vector2(305,3)),Color("#8c9776"))
	_draw_lcd()
	_line(Vector2(577,238),Vector2(809,238),Color("#6f7981"))
	_text(Vector2(818,243),"CHK",12,PALE,_bold)
	draw_circle(Vector2(868,238),4.0,Color("#11181b"),true,-1,true)
	draw_circle(Vector2(868,238),2.8,Color("#f4af52") if _warning else Color("#89634a"),true,-1,true)
	for i in KEYS.size():
		_draw_key(i)
	_box(Rect2(576,475,113,5),Color("#d2c3a2"))
	_box(Rect2(576,475,29,5),Color("#b86f41"))
	for i in 6:
		_box(Rect2(826+i*8,475,4,5),Color("#17212c"),1)

func _draw_lcd() -> void:
	var c := Color("#273325")
	var x := 589.0
	_text(Vector2(x,122),str(_meter.address),24,c,MATRIX)
	var last_text := "----" if int(_meter.last) < 0 else true_reading(float(_meter.last),_digits)
	_text(Vector2(x,145),"NO %s  LAST %s" % [_meter.serial,last_text],16,c,MATRIX)
	_line(Vector2(x,153),Vector2(872,153),Color("#809172"))
	var blanks := ""
	for i in _digits:
		blanks += (_entry.substr(i,1) if i < _entry.length() else "_") + " "
	_text(Vector2(x,183), "RD  "+blanks,26,c,MATRIX)
	var status: String
	if _submitted:
		status = "READING FILED"
	elif _warning:
		status = "NO HISTORY · FILE AGAIN" if int(_meter.last) < 0 else "HI/LO CHK · FILE AGAIN"
	elif not _message.is_empty():
		status = _message
	elif _entry.length() == _digits:
		status = "PRESS FILE TO RECORD"
	else:
		status = "KEY IN %d DIGITS" % _digits
	_text(Vector2(x,205),status,16,c,MATRIX)

func _draw_key(index: int) -> void:
	var rect := _key_rect(index)
	var key: String = KEYS[index]
	var color := Color("#dccfb1")
	var legend := INK
	if key == "DEL":
		color = Color("#924736")
		legend = PALE
	elif key == "FILE":
		color = Color("#d9a84e")
	var down := _pressed_key == key and _key_time > 0
	_box(rect,Color("#131b23"),5)
	rect = rect.grow(-2)
	_box(rect,color.darkened(.42),4)
	rect.size.y -= 4
	if down:
		rect.position.y += 3
	_box(rect,color,4,color.lightened(.15))
	var label_size := 18 if key.length()>1 else 25
	_center(Vector2(rect.get_center().x,rect.get_center().y+label_size*0.35),key,label_size,legend,_bold)
	if key == "5":
		_line(rect.get_center()+Vector2(-5,15),rect.get_center()+Vector2(5,15),color.darkened(.35),1.6)

func _draw_note() -> void:
	_box(NOTE, Color("#ede3c8"),1,Color("#b7ac8f"))
	_line(NOTE.position+Vector2(12,28),NOTE.position+Vector2(NOTE.size.x-12,28),Color("#bbab9f"))
	var title: String
	var line1: String
	var line2: String
	if _warning:
		title = "BILLING CHECK"
		line1 = "Check the face. Key a new reading to replace yours,"
		line2 = "or press FILE again to confirm what you saw."
	elif _meter.kind == "odo":
		title = "REGISTER METER"
		line1 = "Read the four wheels left to right. Keep leading zeros."
		line2 = "Key in the reading, then press FILE."
	else:
		title = "CLOCK DIALS"
		line1 = "Read left to right. Take the digit just passed."
		line2 = "On a digit? If the next dial is near 9, take one lower."
	_text(NOTE.position+Vector2(15,21),title,14,RUST,_bold)
	if _meter.kind == "dial" and not _warning:
		_text(NOTE.position+Vector2(319,21),"TAP A DIAL TO ENLARGE",11,Color("#536554"),_mono)
	_note_line(48,line1,16)
	_note_line(69,line2,16)

func _note_line(baseline: int, caption: String, font_size: int) -> void:
	# Android and desktop substitute different system fonts.
	while font_size > 12 and _mono.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > NOTE.size.x - 27:
		font_size -= 1
	_text(NOTE.position+Vector2(15,baseline),caption,font_size,INK,_mono)
