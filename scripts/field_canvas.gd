extends Control

const PAPER := Color("#ece4cb")
const CARD := Color("#f3edd9")
const INK := Color("#172e2c")
const PETROL := Color("#244b46")
const RUST := Color("#9a4028")
const SOFT := Color("#667164")
const RULE := Color("#a4ab96")
const WHITE := Color("#fff6dc")
const LCD := Color("#c6cfab")
const SHADOW := Color(0.04, 0.10, 0.09, 0.2)
const HUD_BG := Color(0.055, 0.106, 0.103, 0.86)

var sans := _font(["Barlow", "Avenir Next", "Roboto", "DejaVu Sans"], 600)
var headline := _font(["Barlow Condensed", "Avenir Next Condensed", "Roboto Condensed", "DejaVu Sans"], 850, 88)
var mono := _device_font(_font(["IBM Plex Mono", "Menlo", "Roboto Mono", "Droid Sans Mono", "monospace"], 500), "DroidSansMono.ttf")
var serif := _device_font(_font(["Crimson Text", "Georgia", "Noto Serif", "serif"], 400), "NotoSerif-Regular.ttf")
var pencil := _device_font(_font(["Bradley Hand", "Noteworthy", "Noto Serif", "serif"], 400), "NotoSerif-Italic.ttf")
var mode := ""
var state: Dictionary = {}
var prompt := ""
var touch := false
var actions: Array[Dictionary] = []
var stick_active := false
var jogging := false
var stick_offset := Vector2.ZERO
var stick_origin := Vector2.ZERO
var cover: Texture2D

func _ready() -> void:
	var cover_path := "res://assets/textures/route14_cover.png"
	if ResourceLoader.exists(cover_path):
		cover = load(cover_path)

func _font(names: PackedStringArray, weight: int, stretch := 100) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = names
	f.font_weight = weight
	f.font_stretch = stretch
	return f

func _device_font(fallback: Font, android_file: String) -> Font:
	# Some Android builds map every SystemFont family to the default sans.
	# The device already carries the typewriter and book faces used on our forms.
	if OS.has_feature("android"):
		var path := "/system/fonts/" + android_file
		if FileAccess.file_exists(path):
			var face := FontFile.new()
			if face.load_dynamic_font(path) == OK:
				return face
	return fallback

func _ink(x: float, y: float, label: String, pixels: int, font: Font, color := INK, width_limit := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font, Vector2(x, y), label, align, width_limit, pixels, color)

func _block(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x,y,w,h), color)

func _line(x: float, y: float, x2: float, y2: float, color := RULE, weight := 1.0) -> void:
	draw_line(Vector2(x,y), Vector2(x2,y2), color, weight, true)

func _box(x: float, y: float, w: float, h: float, color := RULE, weight := 1.0) -> void:
	draw_rect(Rect2(x,y,w,h), color, false, weight)

func _mark(x: float, y: float, diameter: float, color: Color, base: Color) -> void:
	var center := Vector2(x + diameter * .5, y + diameter * .5)
	draw_circle(center, diameter * .49, color, true, -1, true)
	var points := PackedVector2Array()
	for p in [Vector2(.54,.06),Vector2(.23,.55),Vector2(.45,.55),Vector2(.41,.91),Vector2(.76,.4),Vector2(.54,.4)]:
		points.append(Vector2(x,y) + p * diameter)
	draw_colored_polygon(points, base)

func _company(x: float, y: float) -> void:
	_mark(x,y,27,PETROL,PAPER)
	_ink(x + 36,y+19,"CENTRAL WISCONSIN GAS & LIGHT",14,sans,PETROL)

func _photo(rect: Rect2) -> void:
	if cover == null:
		draw_rect(rect, PETROL)
		return
	var source := Rect2(Vector2.ZERO, cover.get_size())
	var to_ratio := rect.size.x / rect.size.y
	if source.size.aspect() > to_ratio:
		var new_w := source.size.y * to_ratio
		source.position.x = (source.size.x - new_w) * 0.38
		source.size.x = new_w
	else:
		var new_h := source.size.x / to_ratio
		source.position.y = (source.size.y - new_h) * .5
		source.size.y = new_h
	draw_texture_rect_region(cover, rect, source)

func _folio(left: String, right: String) -> void:
	_line(42,491,918,491,INK)
	_ink(42,514,left,12,mono,PETROL)
	_ink(548,514,right,12,mono,PETROL,370,HORIZONTAL_ALIGNMENT_RIGHT)

func _date() -> String:
	return "Monday, November 18" if int(state.get("day",1)) == 1 else "Tuesday, November 19"

func _stop() -> Dictionary:
	var stops: Array = state.get("stops",[])
	if stops.is_empty(): return {}
	return stops[clampi(int(state.get("stop_index",0)),0,stops.size()-1)]

func _draw() -> void:
	match mode:
		"title": _title()
		"depot": _depot()
		"route": _route()
		"book": _book()
		"map": _map()
		"watch": _watch()
		"pause": _pause()
		"settings": _settings()
		"report": _report()
		"end": _end()

func _title() -> void:
	_block(0,0,960,540,PAPER)
	_company(42,22)
	_ink(593,42,"FIELD OPERATIONS    /    ASHBY DISTRICT",13,mono,INK,325,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(42,58,918,58,INK,2.0)
	_photo(Rect2(365,78,553,388))
	_box(365,78,553,388,PETROL)
	_block(42,83,31,7,RUST)
	_ink(42,124,"ROUTE 14",19,mono,RUST)
	_ink(37,207,"Meter",88,headline)
	_ink(37,282,"Reader",88,headline)
	_ink(43,325,"Two mornings in Ashby.",19,serif,PETROL)
	_folio("ASHBY, WISCONSIN","NOVEMBER 1991")

func _desk() -> void:
	_block(0,0,960,540,Color("#294944"))
	# Stitched edge of the dispatch desk blotter.
	_box(15,14,930,512,Color("#708478"),1.0)
	draw_dashed_line(Vector2(20,19),Vector2(940,19),Color("#516d60"),1.0,6.0)
	draw_dashed_line(Vector2(20,521),Vector2(940,521),Color("#516d60"),1.0,6.0)

func _depot() -> void:
	_desk()
	var second := int(state.get("day",1)) == 2
	_block(60,62,466,434,SHADOW)
	_block(54,55,466,434,PAPER)
	_company(81,79)
	_line(81,117,491,117,INK)
	_ink(81,145,"MORNING DISPATCH   /   07:30",13,mono,RUST)
	_ink(78,206,"Route 14",65,headline)
	_ink(82,237,_date() + ", 1991",20,serif)
	_line(81,254,490,254)
	_ink(81,283,"METER BOOK   /   AIM TO FINISH BY NOON",12,mono,SOFT)
	_ink(81,312,"Elm Street  /  Oak Street",23,sans)
	_ink(81,350,"Four entries. File a reading or estimate",17,serif)
	_ink(81,373,"each one, then dock at the wagon.",17,serif)
	_ink(81,395,"Left thumb walks · Drag right to look" if touch else "WASD walk · Mouse look · Shift jog",13,mono,PETROL)
	_line(81,406,490,406)
	_ink(81,431,"DAY RATE",12,mono,SOFT)
	_ink(81,458,"$56.40",23,mono)
	_ink(256,431,"FORECAST",12,mono,SOFT)
	_ink(256,458,"43°F  Drizzle" if second else "39°F  Overcast",19,mono)
	_block(534,74,338,404,SHADOW)
	_block(529,68,338,404,Color("#d9d4b3"))
	_block(549,90,39,5,RUST)
	_ink(549,127,"Shift notes",32,headline)
	_line(549,143,843,143,Color("#9ea58b"))
	if second:
		_ink(549,170,"TRISH  /  BILLING",13,mono,RUST)
		_para(549,200,285,"“Billing has no account for 1117. Just leave it estimated.”",19,serif,INK,27)
		_ink(549,300,"YESTERDAY'S RETURNS",12,mono,RUST)
		var misses := int(state.get("billing",0))
		_para(549,329,285,("Billing flagged %d. Two dollars per correction." % misses) if misses > 0 else "No corrections from billing.",17,serif,INK,24)
	else:
		_ink(549,170,"DALE  /  ROUTE SUPERVISOR",13,mono,RUST)
		_para(549,200,281,"“Fourteen was Arne’s. He asked to go to drive-by.”",19,serif,INK,27)
		_ink(549,295,"FIRST STOP",12,mono,RUST)
		_para(549,325,286,"1203 Elm. Start at the glass meter beside the front porch.",17,serif,INK,24)

func _para(x: float, baseline: float, width_limit: float, words: String, pixels: int, font: Font, color: Color, leading: float) -> float:
	var line_text := ""
	for word in words.split(" ", false):
		var trial := (line_text + " " + word).strip_edges()
		if not line_text.is_empty() and font.get_string_size(trial,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x > width_limit:
			_ink(x,baseline,line_text,pixels,font,color)
			baseline += leading
			line_text = word
		else:
			line_text = trial
	if not line_text.is_empty():
		_ink(x,baseline,line_text,pixels,font,color)
	return baseline + leading

func _route() -> void:
	var spot := _stop()
	var total := 4
	var read_count := int(state.get("reads",0)) + int(state.get("estimates",0))
	var address := str(spot.get("address","Route 14"))
	if state.get("complete",false):
		address = "Dock at wagon" if state.get("frozen",false) else "Afternoon free"
	if touch:
		for a in actions:
			if a.id in ["interact", "jog"]: continue
			var rect: Rect2 = a.rect
			draw_rect(rect, HUD_BG)
			_ink(rect.position.x,rect.position.y+31,str(a.id).capitalize(),14,sans,WHITE,rect.size.x,HORIZONTAL_ALIGNMENT_CENTER)
		_block(681,18,253,49,HUD_BG)
		_ink(694,48,"%02d/%02d" % [read_count,total],15,mono,Color("#e7ae76"))
		_ink(758,48,address,18,sans,WHITE,162)
		var center := stick_origin if stick_active else Vector2(93,440)
		draw_circle(center,46,Color(0.05,0.12,0.12,.5),true,-1,true)
		draw_arc(center,46,0,TAU,54,Color(.91,.89,.76,.7),1.5,true)
		draw_circle(center+(stick_offset if stick_active else Vector2.ZERO),18,Color(.86,.85,.73,.5),true,-1,true)
		_block(161,440,75,60,RUST if jogging else HUD_BG)
		_ink(161,476,"Jog on" if jogging else "Jog",17,sans,WHITE,75,HORIZONTAL_ALIGNMENT_CENTER)
		if not prompt.is_empty():
			_block(782,410,152,81,PETROL)
			_box(782,410,152,81,Color("#dacfad"),1.5)
			_ink(788,440,"INTERACT",11,mono,Color("#d7b08a"),140,HORIZONTAL_ALIGNMENT_CENTER)
			var caption := prompt.get_slice(" · ",0)
			if caption == "Give Biscuit a biscuit": caption = "Offer biscuit"
			elif caption == "Lift gate latch": caption = "Unlatch gate"
			elif caption == "Check filed reading": caption = "Check reading"
			var point_size := 17
			while point_size > 12 and sans.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,point_size).x > 140:
				point_size -= 1
			_ink(788,467,caption,point_size,sans,WHITE,140,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_block(24,21,234,60,HUD_BG)
		_block(24,21,4,60,Color("#cb8658"))
		_ink(39,43,"ROUTE 14       %02d/%02d FILED" % [read_count,total],12,mono,Color("#d6bf95"))
		_ink(39,68,address,20,sans,WHITE)
		_block(23,484,349,36,HUD_BG)
		_ink(35,507,"TAB  Book    M  Map    T  Watch    ESC  Pause",12,mono,WHITE)
		if not prompt.is_empty():
			var prompt_w := maxf(150.0,sans.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x + 63)
			var x := (960-prompt_w)*.5
			_block(x,398,prompt_w,44,HUD_BG)
			_block(x+9,406,28,28,PAPER)
			_ink(x+9,427,"E",17,mono,INK,28,HORIZONTAL_ALIGNMENT_CENTER)
			_ink(x+47,427,prompt,19,sans,WHITE)
	draw_circle(Vector2(480,270),2,Color(.08,.12,.10,.6),true,-1,true)
	draw_circle(Vector2(480,270),1.2,WHITE,true,-1,true)
	var msg := str(state.get("message",""))
	if not msg.is_empty():
		var w := clampf(sans.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x + 44,174,630)
		var rows := _count_lines(msg, w-33, 17, sans)
		var h := mini(rows, 4) * 22 + 15
		var x := (960-w)*.5
		var y := 370-h if touch else 380-h
		_block(x,y,w,h,HUD_BG)
		_block(x,y,3,h,Color("#de9b64"))
		_para(x+16,y+24,w-30,msg,17,sans,WHITE,22)

func _count_lines(words: String,w: float,pixels: int,font: Font) -> int:
	var count := 1
	var line_text := ""
	for word in words.split(" ",false):
		var trial := (line_text+" "+word).strip_edges()
		if not line_text.is_empty() and font.get_string_size(trial,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x > w:
			count += 1
			line_text = word
		else: line_text = trial
	return count

func _book() -> void:
	var stop := _stop()
	_block(138,69,686,401,SHADOW)
	_block(132,63,686,401,Color("#c5c2ab"))
	_box(132,63,686,401,INK,3)
	_block(146,76,658,376,Color("#dfdbc3"))
	_mark(169,89,29,PETROL,PAPER)
	_ink(210,110,"CWG&L    /    ROUTE TERMINAL",15,mono)
	_ink(608,110,"MODEL 14-B",13,mono,SOFT,166,HORIZONTAL_ALIGNMENT_RIGHT)
	_block(167,137,614,190,Color("#596759"))
	_block(173,143,602,178,LCD)
	var total := 4
	var indx := int(state.get("stop_index",0))
	var supplement := bool(stop.get("supplemental", false))
	var header := "SUPPLEMENT 37   /   UNLISTED SERVICE" if supplement else "BOOK 14   ·   ENTRY %02d/%02d" % [indx+1,total]
	_ink(191,173,header,16,mono,PETROL)
	_ink(190,212,str(stop.get("address","")).to_upper(),33,mono)
	_ink(606,212,str(stop.get("side","FRONT")),17,mono,PETROL,149,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(191,226,755,226,Color("#94a384"))
	var kind := str(stop.get("kind","dial"))
	var status := str(stop.get("result",""))
	var last := int(stop.get("last",-1))
	var id_line := "LAST  %04d     NO. %s" % [last,str(stop.get("serial",""))] if last >= 0 else "NO ACTIVE ACCOUNT"
	if supplement: id_line = "SERVICE POST    NO. %s" % str(stop.get("serial",""))
	_ink(191,253,id_line,17,mono)
	var code := str(stop.get("code",""))
	if code == "": code = "ODOMETER" if kind == "odo" else "CLOCK DIALS"
	_ink(191,283,code,17,mono)
	var status_line := "OPEN ENTRY"
	if status == "read": status_line = "READ FILED   %04d" % int(stop.get("entered",0))
	elif not status.is_empty(): status_line = "ESTIMATE FILED"
	_ink(191,307,status_line,12,mono,PETROL)
	_line(165,417,781,417,Color("#939a87"))
	if kind == "vacant" and status.is_empty():
		_ink(170,440,"No service at street. Estimate from the book.",14,mono,PETROL)
	else:
		_ink(170,440,"FIELD OPERATIONS  /  ASHBY",12,mono,SOFT)
	_ink(500,440,"11 • 1991",12,mono,SOFT,270,HORIZONTAL_ALIGNMENT_RIGHT)

func _map() -> void:
	_block(67,45,835,457,SHADOW)
	_block(61,39,835,457,PAPER)
	_ink(88,77,"Arne’s route map",32,headline)
	_ink(572,73,"BOOK 14   /   ASHBY, WIS.",15,mono,PETROL,294,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(88,90,868,90,INK)
	# Pencil marks follow the actual block, with north at the top.
	_block(91,117,628,271,Color("#e2ddc3"))
	_road(91,139,628,18)
	_road(91,347,628,20)
	_road(647,117,22,271)
	_ink(103,152,"OAK STREET",11,mono)
	_ink(103,360,"ELM STREET",11,mono)
	_ink(619,379,"11TH ST",11,mono)
	draw_dashed_line(Vector2(103,246),Vector2(657,246),Color("#8d8468"),4.0,6.0)
	_block(105,231,111,19,Color("#e2ddc3"))
	_ink(106,245,"GRAVEL ALLEY",11,mono,SOFT)
	draw_dashed_line(Vector2(196,158),Vector2(196,345),RUST,2,4)
	draw_dashed_line(Vector2(383,251),Vector2(383,345),RUST,2,4)
	for item in [[251,174,"1119"],[461,174,"1115"],[251,289,"1203"],[461,289,"1207"]]:
		var x: float = item[0]
		var y: float = item[1]
		_block(x,y,96,40,Color("#b8bda3"))
		_box(x,y,96,40,Color("#65735f"),1.4)
		_ink(x,y+26,item[2],17,mono,INK,96,HORIZONTAL_ALIGNMENT_CENTER)
	# Porches and lightly hatched roofs distinguish the facings at a glance.
	for item in [[251,174,false],[461,174,false],[251,289,true],[461,289,true]]:
		var x: float = item[0]
		var y: float = item[1]
		var porch_y := y + 40 if item[2] else y - 7
		_box(x + 7,porch_y,34,7,Color("#7e8971"))
		for hatch in range(3):
			_line(x + 4 + hatch*4,y+6,x+9+hatch*4,y+2,Color("#839075"))
	_ink(494,279,"Biscuit’s gate",16,pencil,RUST)
	_line(543,281,548,289,RUST)
	for x in [350,408]:
		_line(x,177,x+4,218,Color("#8d987d"),1.25)
	_ink(363,199,"?",22,serif,RUST)
	_ink(348,230,"count",20,pencil,RUST)
	_line(393,218,402,202,RUST,1)
	_line(402,202,403,210,RUST,1)
	for pt in [Vector2(333,332),Vector2(543,332),Vector2(544,170)]:
		draw_circle(pt,4,RUST,true,-1,true)
	_ink(164,382,"WAGON",11,mono,RUST)
	_line(176,368,180,352,RUST,2)
	_ink(740,143,"N",18,mono,PETROL,86,HORIZONTAL_ALIGNMENT_CENTER)
	_line(784,159,784,200,PETROL,2)
	draw_colored_polygon(PackedVector2Array([Vector2(784,151),Vector2(778,167),Vector2(790,167)]),PETROL)
	draw_circle(Vector2(747,251),4,RUST,true,-1,true)
	_ink(760,256,"Meter",15,serif)
	draw_dashed_line(Vector2(738,283),Vector2(754,283),RUST,2,3)
	_ink(760,288,"Footpath",15,serif)
	_line(88,406,868,406,INK)
	_ink(89,440,"“Elm to Oak? Cut through by the alley.”",20,serif,PETROL)
	_ink(90,467,"ARNE’S FIELD COPY",12,mono,SOFT)

func _road(x: float, y: float, w: float, h: float) -> void:
	_block(x,y,w,h,Color("#f3ecd5"))
	_box(x,y,w,h,Color("#b2b49e"))

func _watch() -> void:
	_block(405,42,150,440,Color("#574d3c"))
	for y in range(55,480,18):
		_line(411,y,549,y,Color("#70634f"))
	_block(320,139,320,188,Color("#939784"))
	_box(320,139,320,188,INK,4)
	_block(332,151,296,164,INK)
	_ink(346,182,"FIELD  /  QUARTZ",15,mono,PAPER)
	_block(346,197,268,81,LCD)
	_ink(346,251,str(state.get("time","8:00 AM")),37,mono,INK,268,HORIZONTAL_ALIGNMENT_CENTER)
	_ink(348,299,_date().to_upper(),12,mono,PAPER)

func _pause() -> void:
	_desk()
	_block(149,87,670,360,SHADOW)
	_block(143,81,670,360,PAPER)
	_company(171,106)
	_line(171,151,782,151,INK)
	_ink(170,222,"On break",54,headline)
	_ink(172,261,"Route 14",23,serif,PETROL)
	_ink(173,293,_date(),16,mono,SOFT)
	_line(172,371,784,371)
	_ink(173,408,"Your shift saves each morning at the depot.",17,serif,PETROL)

func _settings() -> void:
	_desk()
	_block(113,38,742,471,SHADOW)
	_block(107,32,742,471,PAPER)
	_ink(149,93,"Field settings",45,headline)
	_ink(521,88,"CENTRAL WISCONSIN GAS & LIGHT",13,mono,PETROL,289,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(149,114,810,114,INK)
	var opts: Dictionary = state.get("settings",{})
	var levels := [inverse_lerp(0.3,2.0,float(opts.get("sensitivity",1.0))), inverse_lerp(60.0,95.0,float(opts.get("fov",75))), float(opts.get("volume",.8))]
	for i in range(3):
		var knob_x := lerpf(422,695,clampf(levels[i],0.0,1.0))
		_block(knob_x - 6,146 + i*56,12,26,PETROL)
	for item in [[159,"Look sensitivity","%.2f×" % float(opts.get("sensitivity",1.0))],[215,"Field of view","%d°" % int(opts.get("fov",75))],[271,"Volume","%d%%" % roundi(float(opts.get("volume",.8))*100)]]:
		_ink(149,item[0]+7,item[1],21,sans)
		_ink(715,item[0]+7,item[2],18,mono,INK,95,HORIZONTAL_ALIGNMENT_RIGHT)
		_line(149,item[0]+25,810,item[0]+25)
	_line(149,391,810,391,INK)
	_ink(149,439,"Preferences save automatically.",16,serif,PETROL)

func _report() -> void:
	_desk()
	_block(145,32,682,481,SHADOW)
	_block(140,27,682,481,CARD)
	for i in range(17):
		for x in [156,806]:
			draw_circle(Vector2(x,43+i*28),4,Color("#788477"),true,-1,true)
	for x in [171,791]:
		draw_dashed_line(Vector2(x,33),Vector2(x,501),RULE,1.0,4.0)
	_ink(198,65,"CENTRAL WISCONSIN GAS & LIGHT",14,mono)
	_ink(198,88,"ROUTE 14    /    " + _date().to_upper(),13,mono,SOFT)
	_line(198,107,759,107,INK)
	_ink(198,139,"BOOK COMPLETE",14,mono,RUST)
	_ink(194,201,"DONE  " + str(state.get("finish","—")),51,headline)
	_line(198,224,759,224,INK)
	_ink(198,253,"ACTUAL READS",15,mono)
	_ink(396,253,"%02d" % int(state.get("reads",0)),17,mono)
	_ink(198,281,"ESTIMATES",15,mono)
	_ink(396,281,"%02d" % int(state.get("estimates",0)),17,mono)
	_ink(478,253,"AFTERNOON LEFT",13,mono,SOFT)
	_ink(478,282,str(state.get("free_time","")),22,mono)
	_ink(198,312,"BEST FINISH",15,mono)
	_ink(396,312,str(state.get("best","—")),16,mono)
	_line(198,334,759,334,INK)
	_ink(198,368,"NET PAY",16,mono)
	_ink(492,370,str(state.get("pay","$56.40")),29,mono,INK,265,HORIZONTAL_ALIGNMENT_RIGHT)
	_ink(198,399,"Fixed six-hour book  ·  $9.40 / hr",13,mono,SOFT)
	var billing := int(state.get("billing",0))
	if billing > 0: _ink(198,427,"Billing corrections  −$%d.00" % (2*billing),13,mono,RUST)
	_ink(198,477,"READER COPY",12,mono,SOFT)

func _end() -> void:
	_block(0,0,960,540,PAPER)
	_company(46,28)
	_line(46,69,914,69,INK,2)
	_photo(Rect2(483,91,431,364))
	_box(483,91,431,364,PETROL)
	_ink(47,126,"END OF THE FIELD TRIAL",15,mono,RUST)
	_ink(44,196,"Off the",64,headline)
	_ink(44,259,"clock.",64,headline)
	var endings := [
		"The wagon is back at the depot. Someone left coffee on for the afternoon shift.",
		"From the wagon, you can still see the drop wire running into the sumac.",
		"Back at the depot, your reader still has that extra entry. Thirty-seven, on a four-stop sheet.",
		"Back at the depot you sketch the floor joists from memory. You leave the space above them blank."
	]
	var mystery := clampi(int(state.get("mystery",0)),0,3)
	_para(48,310,389,endings[mystery],20,serif,PETROL,26)
	_folio("BOOK 14   /   READER COPY","ASHBY DISTRICT   ·   NOV. 1991")
