extends Control

const PAPER := Color("#eee2c2")
const CARD := Color("#f5efd9")
const INK := Color("#252e3e")
const PETROL := Color("#344760")
const RUST := Color("#863d3b")
const SOFT := Color("#585a58")
const RULE := Color("#a69f8e")
const WHITE := Color("#fff6df")
const LCD := Color("#b4bf96")
const SHADOW := Color(0.08, 0.07, 0.07, 0.42)
const HUD_BG := Color(0.10, 0.13, 0.18, 0.92)
const BINDER := Color("#28394e")
const FOIL := Color("#e8d199")
const CARBON := Color("#44436c")
const STOCK_SCAN := preload("res://assets/textures/field_stock.jpg")
const MATRIX := preload("res://assets/fonts/ashby_matrix.ttf")

var sans := _font(["Franklin Gothic Medium", "Arial", "Roboto", "Liberation Sans"], 600)
var headline := _device_font(_font(["Superclarendon", "Rockwell", "Georgia", "Noto Serif", "serif"], 700), "NotoSerif-Bold.ttf")
var mono := _device_font(_font(["Courier Prime", "Courier New", "Courier", "Liberation Mono", "monospace"], 600), "DroidSansMono.ttf")
var serif := _device_font(_font(["Baskerville", "Georgia", "Noto Serif", "serif"], 400), "NotoSerif-Regular.ttf")
var pencil := _device_font(_font(["Noteworthy", "Georgia", "Noto Serif", "serif"], 500), "NotoSerif-Italic.ttf")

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

func _paper(rect: Rect2, tint: Color) -> void:
	var scan := STOCK_SCAN.get_size()
	var source := Rect2(0,0,scan.x,scan.y*0.48)
	draw_texture_rect_region(STOCK_SCAN, rect, source, tint)

func _cloth(rect: Rect2, tint: Color) -> void:
	# Keep the weave square at a fine scale down the height of the cover.
	var scan := STOCK_SCAN.get_size()
	var strip := Rect2(0,scan.y*0.52,scan.x,scan.y*0.47)
	var scale_factor := rect.size.x / strip.size.x
	var y := rect.position.y
	while y < rect.end.y:
		var height := minf(strip.size.y * scale_factor, rect.end.y - y)
		var source := Rect2(strip.position,Vector2(strip.size.x,height / scale_factor))
		draw_texture_rect_region(STOCK_SCAN,Rect2(rect.position.x,y,rect.size.x,height),source,tint)
		y += height

func _ticket(x: float, y: float, w: float, h: float, stock: Color) -> void:
	var points := PackedVector2Array([
		Vector2(x+13,y), Vector2(x+w-13,y), Vector2(x+w,y+13), Vector2(x+w,y+h),
		Vector2(x,y+h), Vector2(x,y+13)])
	var shadow := points.duplicate()
	for i in shadow.size():
		shadow[i] += Vector2(4,6)
	draw_colored_polygon(shadow, SHADOW)
	var uvs := PackedVector2Array()
	for point in points:
		uvs.append(Vector2((point.x-x)/w, (point.y-y)/h*0.48))
	draw_polygon(points,PackedColorArray([stock]),uvs,STOCK_SCAN)

func _clip(cx: float, y: float) -> void:
	# Stamped spring clip with a dark open mouth and the thumb slot punched through.
	_block(cx-43,y+4,87,19,SHADOW)
	_block(cx-43,y,86,19,Color("#515552"))
	_block(cx-40,y+1,80,3,Color("#ccccc2"))
	_block(cx-38,y+5,76,8,Color("#a2a197"))
	_block(cx-13,y+5,26,5,Color("#474847"))
	_line(cx-42,y+17,cx+41,y+17,Color("#d6d4c6"),1.5)

func _fit_ink(x: float, y: float, width_limit: float, label: String, pixels: int, font: Font, color: Color) -> void:
	while pixels > 12 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x > width_limit:
		pixels -= 1
	_ink(x,y,label,pixels,font,color)

func _date() -> String:
	return state.assignment.date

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
		"notes": _notes()
		"watch": _watch()
		"pause": _pause()
		"settings": _settings()
		"report": _report()
		"end": _end()

func _title() -> void:
	draw_set_transform(Vector2(47,30),deg_to_rad(-1.6))
	# The cloth case sits proud of the text block. The cover print is tipped in.
	_block(5,8,482,477,SHADOW)
	_block(1,8,479,472,Color("#192531"))
	_block(8,8,474,468,Color("#cdc1a1"))
	for y in [470,473,475]:
		_line(11,y,478,y,Color("#827d72"))
	_cloth(Rect2(0,0,479,470),Color("#394c64"))
	_block(0,0,32,470,Color("#1e2e41"))
	_block(30,0,6,470,Color("#192b3b"))
	_line(37,2,37,467,Color("#495767"),2)
	draw_dashed_line(Vector2(9,5),Vector2(9,462),Color("#657181"),1,4)
	_mark(57,23,29,FOIL,BINDER)
	_ink(96,42,"Central Wisconsin Gas & Light",17,serif,FOIL)
	_line(57,62,449,62,FOIL)
	_fit_ink(55,134,399,"Meter Reader",62,headline,WHITE)
	_photo(Rect2(57,158,392,220))
	_box(55,156,396,224,FOIL,1)
	_ink(57,427,"Route 14",34,headline,FOIL)
	_ink(267,413,"ASHBY, WISCONSIN",13,mono,WHITE,182,HORIZONTAL_ALIGNMENT_RIGHT)
	_ink(267,436,"NOVEMBER 1991",13,mono,WHITE,182,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_set_transform(Vector2.ZERO)

	_ticket(559,99,330,348,Color("#e8d3a7"))
	for y in [163,221,255,411]:
		_line(575,y,873,y,Color("#a48676"))
	_ink(580,126,"CENTRAL WISCONSIN",12,mono,INK)
	_ink(580,153,"TIME CARD",23,headline,INK)
	_box(807,114,59,39,RUST,2)
	_ink(807,143,"14",27,mono,RUST,59,HORIZONTAL_ALIGNMENT_CENTER)
	_ink(580,184,"DISTRICT",12,mono,SOFT)
	_ink(580,210,"Ashby",24,serif,CARBON)
	_ink(718,184,"PERIOD",12,mono,SOFT)
	_ink(718,209,"NOV 1991",19,mono,CARBON)
	_ink(580,244,"SHIFT IN PROGRESS" if state.get("has_save",false) else "MORNING DISPATCH",14,mono,RUST)
	_ink(578,435,"READER’S COPY",12,mono,SOFT)

func _depot() -> void:
	var shift: Dictionary = state.assignment
	var area: Dictionary = state.district
	# Yellow and pink carbons protrude from underneath the dispatcher’s original.
	_block(42,46,493,456,SHADOW)
	_block(39,43,490,454,Color("#bd9285"))
	_block(36,39,490,454,Color("#dcbe82"))
	_paper(Rect2(32,34,490,454),CARD)
	_clip(267,26)
	_company(57,63)
	_line(58,101,497,101,INK,2)
	_ink(57,128,"DAILY ROUTE ASSIGNMENT",18,mono,INK)
	_line(58,139,497,139)
	_ink(58,162,"DISTRICT",12,mono,SOFT)
	_fit_ink(57,208,421,area.name,44,headline,INK)
	_line(58,219,497,219)
	_ink(58,240,"SERVICE STREETS",12,mono,SOFT)
	_ink(58,271,"%s and %s" % area.streets,24,serif,CARBON)
	_line(58,282,497,282)
	_ink(58,304,"DATE",12,mono,SOFT)
	_ink(58,331,_date(),18,mono,CARBON)
	_ink(58,364,"WEATHER",12,mono,SOFT)
	_ink(58,390,shift.weather,19,mono,CARBON)
	_line(58,403,497,403)
	_ink(58,425,"ASSIGNED",12,mono,SOFT)
	_ink(58,456,"%02d calls" % int(state.total),23,mono,INK)
	_ink(287,425,"BOOK RATE",12,mono,SOFT)
	_ink(287,456,"$56.40",23,mono,INK)

	_ticket(545,70,338,410,Color("#e7d5a7"))
	_ink(566,106,"Dispatcher’s slip",26,headline)
	_line(565,119,862,119,INK)
	_ink(567,144,shift.speaker,13,mono,RUST)
	_para(566,170,292,shift.gossip,18,serif,CARBON,22)
	_line(565,245,862,245)
	_ink(566,267,"SHIFT %d OF %d" % [state.day,state.days],13,mono,RUST)
	var dispatch := str(shift.dispatch)
	if int(state.billing) > 0:
		dispatch += " Billing returned %d ($%d)." % [state.billing,int(state.billing)*2]
	_para(566,289,290,dispatch,16,serif,INK,19)
	_ink(566,376,"Read or estimate all ten, then dock.",14,mono,INK)
	_ink(566,396,"Left thumb walks · Drag right to look" if touch else "WASD walk · Mouse look · Shift jog",13,mono,CARBON)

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
	var filed := int(state.get("reads", 0)) + int(state.get("estimates", 0))
	var address := str(spot.get("address", "Route 14"))
	if state.get("complete", false):
		address = "Dock at wagon" if state.get("frozen", false) else "Afternoon free"
	_route_chit(Vector2(688, 18) if touch else Vector2(24, 18), address, filed, int(state.total))
	if touch:
		_touch_tools()
	else:
		_keyboard_tools()
	draw_circle(Vector2(480,270), 2.3, Color("#19212ac9"), true, -1, true)
	draw_circle(Vector2(480,270), 1.2, WHITE, true, -1, true)
	var msg := str(state.get("message", ""))
	if not msg.is_empty():
		var w := clampf(sans.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 34, 170, 630)
		var rows := _count_lines(msg, w - 30, 17, sans)
		var h := rows * 22 + 12
		var x := (960 - w) * 0.5
		var y := (370 if touch else 380) - h
		_block(x, y, w, h, Color("#182331ed"))
		_para(x + 15, y + 21, w - 30, msg, 17, sans, WHITE, 22)


func _route_chit(at: Vector2, address: String, filed: int, total: int) -> void:
	var stock := Color("#ecdfbdeF")
	var blue := Color("#23334a")
	_block(at.x + 1, at.y + 2, 246, 54, Color("#111b2599"))
	_block(at.x, at.y, 246, 54, stock)
	_line(at.x + 15, at.y + 3, at.x + 15, at.y + 51, Color("#ae9e81"))
	for y in [13, 38]:
		draw_circle(at + Vector2(7, y), 2.2, Color("#685e4f"), true, -1, true)
	_ink(at.x + 23, at.y + 17, "ROUTE 14", 12, mono, blue)
	_ink(at.x + 100, at.y + 17, "%02d/%02d FILED" % [filed, total], 12, mono, blue, 135, HORIZONTAL_ALIGNMENT_RIGHT)
	_line(at.x + 23, at.y + 22, at.x + 235, at.y + 22, Color("#b5a588"))
	_ink(at.x + 23, at.y + 44, address, 20, mono, blue, 214)


func _touch_tools() -> void:
	var navy := Color("#243144ed")
	var ivory := Color("#f4e9cf")
	# The four labels share one rail. Each label and its symbol have the same hit area.
	_block(21, 18, 269, 49, navy)
	for action in actions:
		if action.id in ["interact", "jog"]:
			continue
		var rect: Rect2 = action.rect
		if action.id != "book":
			_line(rect.position.x - 4, 24, rect.position.x - 4, 60, Color("#74808d"))
		_tool_glyph(str(action.id), Vector2(rect.get_center().x, 34), ivory)
		_ink(rect.position.x - 1, 59, str(action.id).capitalize(), 14, sans, ivory, rect.size.x + 2, HORIZONTAL_ALIGNMENT_CENTER)

	var center := stick_origin if stick_active else Vector2(93, 440)
	draw_circle(center, 44, Color("#26334268"), true, -1, true)
	draw_arc(center, 44, 0, TAU, 54, Color("#ecdfbcc4"), 1.2, true)
	for direction in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		draw_line(center + direction * 35, center + direction * 43, Color("#f4e9cfbb"), 1.4)
	var thumb := center + (stick_offset if stick_active else Vector2.ZERO)
	draw_circle(thumb, 15, Color("#263342aa"), true, -1, true)
	draw_arc(thumb, 14, 0, TAU, 36, Color("#f4e9cfbb"), 1.3, true)

	_block(161, 446, 75, 46, Color("#e2c073ed") if jogging else navy)
	var jog_ink := Color("#263342") if jogging else ivory
	_tool_glyph("boot", Vector2(199, 460), jog_ink)
	_ink(161, 485, "Jog on" if jogging else "Jog", 15, sans, jog_ink, 75, HORIZONTAL_ALIGNMENT_CENTER)
	if not prompt.is_empty():
		var caption := prompt.get_slice(" · ", 0)
		if caption == "Give Biscuit a biscuit": caption = "Offer biscuit"
		elif caption == "Check filed reading": caption = "Check reading"
		var rect := Rect2(782, 410, 152, 81)
		draw_rect(rect, Color("#d9bd7bf7"))
		draw_rect(rect, Color("#253247"), false, 2)
		draw_dashed_line(Vector2(797, 414), Vector2(797, 487), Color("#76613d"), 1, 3)
		var width := 120
		var rows := _count_lines(caption, width, 18, sans)
		_para(806, rect.get_center().y + 6 - (rows - 1) * 10, width, caption, 18, sans, Color("#202d40"), 20)


func _tool_glyph(id: String, at: Vector2, ink: Color) -> void:
	match id:
		"book":
			draw_rect(Rect2(at + Vector2(-10, -8), Vector2(20, 16)), ink, false, 1.5)
			draw_line(at + Vector2(-5, -7), at + Vector2(-5, 7), ink, 1.5)
			draw_line(at + Vector2(-2, -3), at + Vector2(7, -3), ink, 1.5)
		"map":
			var fold := PackedVector2Array([at + Vector2(-12,-6), at + Vector2(-4,-9), at + Vector2(4,-6), at + Vector2(12,-9), at + Vector2(12,6), at + Vector2(4,9), at + Vector2(-4,6), at + Vector2(-12,9), at + Vector2(-12,-6)])
			draw_polyline(fold, ink, 1.4, true)
			draw_line(fold[1], fold[6], ink, 1)
			draw_line(fold[2], fold[5], ink, 1)
		"watch":
			draw_rect(Rect2(at + Vector2(-3, -10), Vector2(6, 4)), ink)
			draw_rect(Rect2(at + Vector2(-3, 6), Vector2(6, 4)), ink)
			draw_arc(at, 7, 0, TAU, 24, ink, 1.5, true)
			draw_polyline(PackedVector2Array([at + Vector2(0,-5), at, at + Vector2(4,2)]), ink, 1.4, true)
		"pause":
			for x in [-6, 3]:
				draw_rect(Rect2(at + Vector2(x, -7), Vector2(3, 14)), ink)
		"boot":
			var outline := PackedVector2Array([at + Vector2(-8,-6), at + Vector2(-1,-6), at + Vector2(0,-1), at + Vector2(8,1), at + Vector2(10,5), at + Vector2(-9,5)])
			draw_colored_polygon(outline, ink)
			draw_line(at + Vector2(-9,8), at + Vector2(10,8), ink, 1.4)


func _keyboard_tools() -> void:
	var x := 24.0
	_block(x, 490, 307, 30, Color("#182331df"))
	for item in [["Tab", "Book"], ["M", "Map"], ["T", "Watch"], ["Esc", "Pause"]]:
		var key_w := 27 if str(item[0]).length() > 1 else 19
		x += 7
		_block(x, 496, key_w, 17, Color("#eee2c7"))
		_ink(x, 509, item[0], 12, mono, Color("#253247"), key_w, HORIZONTAL_ALIGNMENT_CENTER)
		x += key_w + 5
		_ink(x, 510, item[1], 14, sans, WHITE)
		x += sans.get_string_size(item[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	if not prompt.is_empty():
		var prompt_w := maxf(150, sans.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 61)
		x = (960 - prompt_w) * 0.5
		_block(x, 398, prompt_w, 40, Color("#1e2b3ced"))
		_block(x + 6, 404, 27, 27, Color("#e8cc88"))
		_ink(x + 6, 424, "E", 16, mono, Color("#253247"), 27, HORIZONTAL_ALIGNMENT_CENTER)
		_ink(x + 43, 424, prompt, 19, sans, WHITE)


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
	const GLASS_INK := Color("#273325")
	var stop := _stop()
	_block(140,70,686,401,Color("#10151a"))
	_block(132,63,686,401,Color("#20272d"))
	_block(142,72,666,382,Color("#314052"))
	_box(142,72,666,382,Color("#60717a"))
	for y in range(123,404,13):
		_block(134,y,6,4,Color("#3a4248"))
		_block(810,y,6,4,Color("#3a4248"))
	_ink(168,117,"FT-14",30,sans,Color("#efe8d2"))
	_line(275,91,776,91,Color("#cda65f"),2)
	_ink(276,115,"CENTRAL WISCONSIN GAS & LIGHT",15,mono,Color("#efe8d2"))
	_block(167,137,614,190,Color("#76838b"))
	_block(167,136,614,188,Color("#19232b"))
	_block(173,142,602,177,Color("#b8c49b"))
	_block(173,142,602,4,Color("#8c9776"))
	var total := int(state.total)
	var indx := int(state.get("stop_index",0))
	var supplement := bool(stop.get("supplemental", false))
	var header := "SUPPLEMENT 37   /   UNLISTED SERVICE" if supplement else "BOOK 14   ·   ENTRY %02d/%02d" % [indx+1,total]
	if stop.get("id","") == "below": header = "38 OF 36   /   NEXT ACCOUNT"
	_ink(191,172,header,16,MATRIX,GLASS_INK)
	_ink(190,211,str(stop.get("address","")).to_upper(),36,MATRIX,GLASS_INK)
	_ink(606,211,str(stop.get("side","FRONT")),18,MATRIX,GLASS_INK,149,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(191,223,755,223,Color("#869277"))
	var kind := str(stop.get("kind","dial"))
	var status := str(stop.get("result",""))
	var last := int(stop.get("last",-1))
	var digits := int(stop.get("digits",4))
	var utility := "GAS" if stop.get("utility","electric") == "gas" else "ELEC"
	var id_line := "%s   LAST %s   NO. %s" % [utility,str(last).pad_zeros(digits),stop.get("serial","")] if last >= 0 else "NO ACTIVE ACCOUNT"
	if stop.get("id","") == "pole" and last < 0: id_line = "SERVICE POST    NO. %s" % str(stop.get("serial",""))
	_ink(191,250,id_line,20,MATRIX,GLASS_INK)
	var code := str(stop.get("code",""))
	if code == "": code = "ODOMETER" if kind == "odo" else "CLOCK DIALS"
	_ink(191,278,code,19,MATRIX,GLASS_INK)
	var status_line := "OPEN ENTRY"
	if status == "read": status_line = "READ FILED   " + str(int(stop.get("entered",0))).pad_zeros(digits)
	elif status == "estimate": status_line = "ESTIMATE FILED"
	elif status == "unassigned": status_line = "NO SHEET ISSUED"
	_ink(191,306,status_line,16,MATRIX,GLASS_INK)
	_block(166,337,612,69,Color("#222d38"))
	_line(165,417,781,417,Color("#657280"))
	if kind == "vacant" and status.is_empty():
		_ink(170,440,"No service at street. Estimate from the book.",14,mono,Color("#efe8d2"))
	else:
		_block(170,436,113,5,Color("#d2c3a2"))
		_block(170,436,29,5,Color("#b86f41"))
	for i in 6:
		_block(730+i*8,435,4,6,Color("#18222b"))

func _map() -> void:
	preload("res://scripts/paper_map.gd").draw_sheet(self)


func _notes() -> void:
	_block(144,59,675,425,SHADOW)
	_block(140,55,675,425,BINDER)
	_block(151,60,657,408,Color("#c6b998"))
	_paper(Rect2(147,57,657,405),CARD)
	for y in range(150,372,32): _line(149,y,800,y,Color("#a5b6c0"))
	_line(202,58,202,460,Color("#bd8984"),1)
	for y in [96,236,405]:
		draw_circle(Vector2(169,y),6,BINDER,true,-1,true)
	_ink(213,105,"Reader’s field notes",31,headline)
	var entries: Array = state.notes
	if entries.is_empty():
		_para(215,210,546,"Observations you make along the route go here.",22,pencil,CARBON,32)
	else:
		var page := clampi(int(state.note_index),0,entries.size()-1)
		var entry: Dictionary = entries[page]
		_ink(633,101,"%02d / %02d" % [page+1,entries.size()],15,mono,SOFT,135,HORIZONTAL_ALIGNMENT_RIGHT)
		_ink(215,144,"NOV %d, 1991    SHIFT %d" % [17+int(entry.day),int(entry.day)],14,mono,RUST)
		_fit_ink(215,178,555,str(entry.location),24,headline,INK)
		_para(215,238,545,entry.text,21,pencil,CARBON,32)

func _watch() -> void:
	const GLASS_INK := Color("#273325")
	var segments := [0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07, 0x7f, 0x6f]
	var bars := [Vector2(4,2), Vector2(26,6), Vector2(26,30), Vector2(4,53),
		Vector2(1,30), Vector2(1,6), Vector2(4,27)]
	_block(411,35,138,430,Color("#272a2b"))
	_block(418,35,124,430,Color("#484942"))
	for y in range(43,461,12):
		_block(418,y,124,2,Color("#373b37"))
	_block(307,183,13,33,Color("#aaa69b"))
	_block(639,183,13,33,Color("#aaa69b"))
	var outline := PackedVector2Array([Vector2(340,130),Vector2(620,130),Vector2(645,154),
		Vector2(645,304),Vector2(621,328),Vector2(339,328),Vector2(315,304),Vector2(315,154)])
	draw_colored_polygon(outline,Color("#a7aaa4"))
	outline.append(outline[0])
	draw_polyline(outline,Color("#40474b"),4,true)
	_block(331,147,298,165,Color("#2a353d"))
	_line(344,181,616,181,Color("#c4a267"),2)
	_ink(346,172,"QUARTZ",16,sans,Color("#e1d9c3"))
	_block(345,192,270,81,Color("#18232b"))
	_block(349,196,262,73,Color("#b7bf9f"))
	var stamp := str(state.get("time","8:00 AM"))
	var digits := stamp.get_slice(" ",0)
	var x := 375 + (5 - digits.length()) * 33
	for digit in digits:
		if digit == ":":
			_block(x+2,216,4,5,GLASS_INK)
			_block(x+2,243,4,5,GLASS_INK)
			x += 13
			continue
		for i in 7:
			var at: Vector2 = Vector2(x,202) + bars[i]
			var vertical: bool = i in [1,2,4,5]
			var bar_size := Vector2(5,20) if vertical else Vector2(21,5)
			var lit: bool = (int(segments[digit.to_int()]) & (1 << i)) != 0
			draw_rect(Rect2(at,bar_size),GLASS_INK if lit else Color("#abb496"))
		x += 39
	_ink(564,251,stamp.get_slice(" ",1),15,sans,GLASS_INK)
	_ink(342,299,_date().to_upper(),14,mono,Color("#e1d9c3"),276,HORIZONTAL_ALIGNMENT_CENTER)

func _pause() -> void:
	_ticket(132,77,690,369,PAPER)
	_company(170,107)
	_line(170,148,783,148,INK,2)
	_ink(171,205,"On break",41,headline)
	_ink(171,259,state.district.name,27,serif,CARBON)
	_ink(172,290,_date(),16,mono,CARBON)
	_line(171,369,782,369)
	_ink(171,410,"Your filed readings and field position are saved.",17,serif,INK)

func _settings() -> void:
	_block(113,38,742,471,SHADOW)
	_block(109,36,742,470,Color("#c8ae7d"))
	_paper(Rect2(105,31,742,470),CARD)
	_ink(149,70,"CENTRAL WISCONSIN GAS & LIGHT",13,mono,SOFT)
	_ink(147,105,"Field settings",34,headline)
	_line(149,120,810,120,INK,2)
	var opts: Dictionary = state.get("settings",{})
	for item in [[159,"Look sensitivity","%.2f×" % float(opts.get("sensitivity",1.0))],[215,"Field of view","%d°" % int(opts.get("fov",75))],[271,"Volume","%d%%" % roundi(float(opts.get("volume",.8))*100)]]:
		_ink(149,item[0]+7,item[1],21,serif)
		_ink(715,item[0]+7,item[2],18,mono,CARBON,95,HORIZONTAL_ALIGNMENT_RIGHT)
		_line(149,item[0]+25,810,item[0]+25)
	_line(149,391,810,391,INK)
	_ink(149,439,"Preferences save automatically.",17,serif,SOFT)

func _report() -> void:
	_block(140,23,680,489,SHADOW)
	_paper(Rect2(136,19,680,489),CARD)
	for x in [154,798]:
		for y in range(32,505,20):
			draw_circle(Vector2(x,y),3.5,Color("#5e5950"),true,-1,true)
		var fold: int = x+15 if x<400 else x-15
		draw_dashed_line(Vector2(fold,19),Vector2(fold,508),RULE,1,3)
	_ink(193,58,"CENTRAL WISCONSIN GAS & LIGHT",21,MATRIX)
	_ink(193,85,"%s    /    %s" % [str(state.district.name).to_upper(),_date().to_upper()],15,mono,SOFT)
	draw_dashed_line(Vector2(193,101),Vector2(758,101),INK,1,5)
	_ink(194,132,"BOOK COMPLETE",15,MATRIX,RUST)
	_fit_ink(192,183,568,"DONE  "+str(state.get("finish","—")),45,MATRIX,INK)
	for i in 3:
		var top := 206 + i*38
		if i % 2 == 0: _block(171,top,610,33,Color("#e0e4cf"))
	var returned_reads := int(state.get("billing",0))
	var adjustment := "−$%d.00" % (2 * returned_reads) if returned_reads else "$0.00"
	var rows := [["ACTUAL READS",str(state.get("reads",0)).pad_zeros(2),"ESTIMATES",str(state.get("estimates",0)).pad_zeros(2)],
		["BEST FINISH",str(state.get("best","—")),"FREE TIME",str(state.get("free_time",""))],
		["BOOK RATE","$56.40","RETURNS",adjustment]]
	for i in rows.size():
		var y := 229+i*38
		var row: Array = rows[i]
		_ink(194,y,row[0],14,MATRIX)
		_ink(294,y,row[1],18,MATRIX,INK,129,HORIZONTAL_ALIGNMENT_RIGHT)
		_ink(458,y,row[2],14,MATRIX)
		_ink(599,y,row[3],18,MATRIX,INK,156,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_dashed_line(Vector2(193,332),Vector2(758,332),INK,1,5)
	_ink(194,368,"NET PAY",22,MATRIX)
	_ink(492,370,str(state.get("pay","$56.40")),29,MATRIX,INK,265,HORIZONTAL_ALIGNMENT_RIGHT)
	_para(194,406,325,state.assignment.report,17,serif,CARBON,20)
	_ink(194,481,"READER COPY",13,MATRIX,SOFT)

func _end() -> void:
	_block(37,44,887,448,SHADOW)
	_paper(Rect2(32,39,887,448),CARD)
	_company(60,61)
	_line(60,101,891,101,INK)
	_ink(61,133,"WEEK ENDING NOV. 22, 1991",15,mono,RUST)
	_ink(58,205,"Off the clock.",45,headline)
	_para(61,252,398,state.ending,19,serif,INK,25)
	_photo(Rect2(491,126,394,263))
	_box(491,126,394,263,INK)
	_ink(490,427,"READS     EST.      WEEK’S PAY",15,MATRIX,SOFT)
	_ink(490,455,"%02d        %02d        $%.2f" % [int(state.weekly_reads),int(state.weekly_estimates),float(state.weekly_pay)],19,MATRIX,INK)
