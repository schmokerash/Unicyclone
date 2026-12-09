class_name Hud
extends CanvasLayer

## All 2D UI built in code: Pedal Power Games splash, menu, race HUD, results.

signal start_pressed(test_mode: bool)
signal scan_pressed
signal device_chosen(address: String, device_name: String)
signal again_pressed
signal menu_pressed
signal quit_pressed
signal pedal_changed(down: bool)

const PINK := Color(1.0, 0.25, 0.6)
const CYAN := Color(0.3, 0.95, 1.0)
const YELLOW := Color(1.0, 0.85, 0.25)
const INK := Color(0.08, 0.02, 0.14)

var theme_res: Theme
var root: Control

var splash: Control
var menu: Control
var race: Control
var results: Control

# menu widgets
var sensor_status: Label
var sensor_rpm: Label
var device_box: VBoxContainer
var start_btn: Button
var _device_sig := ""

# race widgets
var pos_label: Label
var lap_label: Label
var time_label: Label
var rpm_label: Label
var speed_label: Label
var flow_bar: ProgressBar
var flow_fill: StyleBoxFlat
var message_label: Label
var countdown_label: Label
var warning_label: Label
var pedal_btn: Button
var minimap: MiniMap

# results widgets
var res_title: Label
var res_stats: Label
var res_table: Label


func _ready() -> void:
	layer = 10
	_build_theme()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme_res
	add_child(root)
	_build_menu()
	_build_race()
	_build_results()
	_build_splash()
	show_screen("splash")


# ---------------------------------------------------------------- theme

func _build_theme() -> void:
	theme_res = Theme.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Impact", "Arial Black", "Roboto Condensed", "sans-serif-condensed", "sans-serif"])
	f.font_weight = 800
	f.font_italic = true
	theme_res.default_font = f
	theme_res.default_font_size = 30
	theme_res.set_constant("outline_size", "Label", 8)
	theme_res.set_color("font_outline_color", "Label", INK)
	theme_res.set_color("font_color", "Label", Color.WHITE)
	theme_res.set_constant("outline_size", "Button", 6)
	theme_res.set_color("font_outline_color", "Button", INK)
	theme_res.set_color("font_color", "Button", Color.WHITE)
	theme_res.set_color("font_hover_color", "Button", Color.WHITE)
	theme_res.set_color("font_pressed_color", "Button", YELLOW)
	theme_res.set_color("font_disabled_color", "Button", Color(0.7, 0.7, 0.7))
	theme_res.set_stylebox("normal", "Button", _btn_style(PINK))
	theme_res.set_stylebox("hover", "Button", _btn_style(PINK.lightened(0.15)))
	theme_res.set_stylebox("pressed", "Button", _btn_style(PINK.darkened(0.25)))
	theme_res.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme_res.set_stylebox("disabled", "Button", _btn_style(Color(0.35, 0.3, 0.4)))


func _btn_style(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.skew = Vector2(0.25, 0)
	s.border_color = INK
	s.set_border_width_all(4)
	s.set_corner_radius_all(4)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 1
	s.shadow_offset = Vector2(5, 5)
	return s


func _label(text: String, size: int, color := Color.WHITE, outline := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	return l


func _button(text: String, size := 34) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	return b


func _panel_style(alpha := 0.72) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.03, 0.12, alpha)
	s.border_color = PINK
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(18)
	return s


func show_screen(which: String) -> void:
	splash.visible = which == "splash"
	menu.visible = which == "menu"
	race.visible = which == "race"
	results.visible = which == "results"


# ---------------------------------------------------------------- splash

func _build_splash() -> void:
	splash = Control.new()
	splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(splash)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	splash.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	splash.add_child(box)
	var logo := _label("PEDAL POWER", 92, CYAN, 14)
	logo.name = "Logo"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(logo)
	var logo2 := _label("GAMES", 72, PINK, 14)
	logo2.name = "Logo2"
	logo2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(logo2)
	var presents := _label("PRESENTS", 30, YELLOW, 6)
	presents.name = "Presents"
	presents.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(presents)


func play_splash() -> void:
	var logo: Label = splash.find_child("Logo", true, false)
	var logo2: Label = splash.find_child("Logo2", true, false)
	var presents: Label = splash.find_child("Presents", true, false)
	logo.modulate.a = 0.0
	logo2.modulate.a = 0.0
	presents.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, 0.35)
	tw.tween_property(logo2, "modulate:a", 1.0, 0.3)
	tw.tween_property(presents, "modulate:a", 1.0, 0.3)
	tw.tween_interval(1.1)
	tw.tween_property(splash, "modulate:a", 0.0, 0.4)
	await tw.finished
	splash.modulate.a = 1.0


# ---------------------------------------------------------------- menu

func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu)

	var art := TextureRect.new()
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://title.png"):
		art.texture = load("res://title.png")
	menu.add_child(art)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(0.82))
	panel.anchor_left = 0.56
	panel.anchor_right = 0.98
	panel.anchor_top = 0.05
	panel.anchor_bottom = 0.95
	menu.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var title := _label("UNICYCLONE", 64, YELLOW, 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := _label("SUNSET CITY GRAND PRIX  ·  3 LAPS", 24, CYAN, 6)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)

	start_btn = _button("START RACE", 40)
	start_btn.pressed.connect(func(): start_pressed.emit(false))
	v.add_child(start_btn)
	var test_btn := _button("TEST MODE (NO SENSOR)", 26)
	test_btn.pressed.connect(func(): start_pressed.emit(true))
	v.add_child(test_btn)

	var sep := HSeparator.new()
	v.add_child(sep)
	v.add_child(_label("CADENCE SENSOR", 26, PINK, 6))
	sensor_status = _label("Not connected", 22)
	sensor_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sensor_status)
	sensor_rpm = _label("", 30, YELLOW)
	v.add_child(sensor_rpm)
	var scan_btn := _button("SCAN FOR SENSOR", 26)
	scan_btn.pressed.connect(func(): scan_pressed.emit())
	v.add_child(scan_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	device_box = VBoxContainer.new()
	device_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	device_box.add_theme_constant_override("separation", 8)
	scroll.add_child(device_box)


func set_sensor(status_text: String, rpm: float, connected: bool, source: String) -> void:
	sensor_status.text = status_text
	if connected:
		var src := "" if source == "" else "  (%s)" % source
		sensor_rpm.text = "%d RPM%s  — pedal to test" % [roundi(rpm), src]
	else:
		sensor_rpm.text = ""
	start_btn.text = "START RACE" if connected else "START RACE (connect sensor)"
	start_btn.disabled = not connected


func set_devices(devices: Array) -> void:
	var sig := ""
	for d in devices:
		sig += str(d.get("address", "")) + str(d.get("name", ""))
	if sig == _device_sig:
		return
	_device_sig = sig
	for c in device_box.get_children():
		c.queue_free()
	for d in devices:
		var addr: String = str(d.get("address", ""))
		var nm: String = str(d.get("name", "Unknown"))
		var star := "★ " if bool(d.get("csc", false)) else ""
		var b := _button("%s%s" % [star, nm], 24)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_stylebox_override("normal", _btn_style(Color(0.3, 0.2, 0.45)))
		b.pressed.connect(func(): device_chosen.emit(addr, nm))
		device_box.add_child(b)


# ---------------------------------------------------------------- race HUD

func _build_race() -> void:
	race = Control.new()
	race.set_anchors_preset(Control.PRESET_FULL_RECT)
	race.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(race)

	# Top-left: position + lap
	var tl := VBoxContainer.new()
	tl.position = Vector2(28, 14)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race.add_child(tl)
	pos_label = _label("4TH", 86, YELLOW, 14)
	tl.add_child(pos_label)
	lap_label = _label("LAP 1/3", 34, Color.WHITE, 8)
	tl.add_child(lap_label)

	# Top-centre: time
	time_label = _label("0:00.0", 44, Color.WHITE, 10)
	time_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	time_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.position.y = 16
	race.add_child(time_label)

	warning_label = _label("", 28, PINK, 8)
	warning_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	warning_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_label.position.y = 74
	race.add_child(warning_label)

	# Top-right: minimap + quit
	minimap = MiniMap.new()
	minimap.anchor_left = 1.0
	minimap.anchor_right = 1.0
	minimap.offset_left = -270
	minimap.offset_right = -20
	minimap.offset_top = 20
	minimap.offset_bottom = 200
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race.add_child(minimap)
	var quit := _button("✕", 26)
	quit.anchor_left = 1.0
	quit.anchor_right = 1.0
	quit.offset_left = -96
	quit.offset_right = -20
	quit.offset_top = 210
	quit.offset_bottom = 262
	quit.pressed.connect(func(): quit_pressed.emit())
	race.add_child(quit)

	# Bottom-left: cadence + speed
	var bl := VBoxContainer.new()
	bl.anchor_top = 1.0
	bl.anchor_bottom = 1.0
	bl.offset_left = 30
	bl.offset_top = -190
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race.add_child(bl)
	var rpm_row := HBoxContainer.new()
	bl.add_child(rpm_row)
	rpm_label = _label("0", 96, CYAN, 14)
	rpm_row.add_child(rpm_label)
	var rpm_unit := _label(" RPM", 34, CYAN, 8)
	rpm_unit.size_flags_vertical = Control.SIZE_SHRINK_END
	rpm_row.add_child(rpm_unit)
	speed_label = _label("0 KM/H", 34, Color.WHITE, 8)
	bl.add_child(speed_label)

	# Bottom-centre: flow meter
	var fm := VBoxContainer.new()
	fm.anchor_left = 0.5
	fm.anchor_right = 0.5
	fm.anchor_top = 1.0
	fm.anchor_bottom = 1.0
	fm.offset_left = -260
	fm.offset_right = 260
	fm.offset_top = -96
	fm.offset_bottom = -24
	fm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race.add_child(fm)
	var fl := _label("FLOW  ·  ride smooth to charge CYCLONE", 22, Color.WHITE, 6)
	fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fm.add_child(fl)
	flow_bar = ProgressBar.new()
	flow_bar.custom_minimum_size = Vector2(520, 30)
	flow_bar.show_percentage = false
	flow_bar.max_value = 100.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.03, 0.14, 0.85)
	bg.border_color = INK
	bg.set_border_width_all(3)
	bg.skew = Vector2(0.3, 0)
	flow_fill = StyleBoxFlat.new()
	flow_fill.bg_color = CYAN
	flow_fill.skew = Vector2(0.3, 0)
	flow_bar.add_theme_stylebox_override("background", bg)
	flow_bar.add_theme_stylebox_override("fill", flow_fill)
	fm.add_child(flow_bar)

	# Centre: messages + countdown
	message_label = _label("", 72, YELLOW, 16)
	message_label.set_anchors_preset(Control.PRESET_CENTER)
	message_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	message_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.position.y -= 120
	race.add_child(message_label)
	countdown_label = _label("", 180, YELLOW, 22)
	countdown_label.set_anchors_preset(Control.PRESET_CENTER)
	countdown_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	countdown_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	race.add_child(countdown_label)

	# Bottom-right: pedal button for test mode
	pedal_btn = _button("HOLD\nTO PEDAL", 34)
	pedal_btn.anchor_left = 1.0
	pedal_btn.anchor_right = 1.0
	pedal_btn.anchor_top = 1.0
	pedal_btn.anchor_bottom = 1.0
	pedal_btn.offset_left = -270
	pedal_btn.offset_right = -30
	pedal_btn.offset_top = -210
	pedal_btn.offset_bottom = -30
	pedal_btn.button_down.connect(func(): pedal_changed.emit(true))
	pedal_btn.button_up.connect(func(): pedal_changed.emit(false))
	race.add_child(pedal_btn)


func begin_race(test_mode: bool, track_points: PackedVector2Array) -> void:
	pedal_btn.visible = test_mode
	message_label.text = ""
	countdown_label.text = ""
	warning_label.text = ""
	minimap.set_track(track_points)
	show_screen("race")


func update_race(pos: int, total: int, lap: int, laps: int, time_s: float, rpm: float, kmh: float, flow: float, boosting: bool) -> void:
	pos_label.text = "%s" % ordinal(pos)
	pos_label.add_theme_font_size_override("font_size", 86)
	var lap_shown := mini(lap, laps)
	lap_label.text = "LAP %d/%d   ·   %d RACERS" % [lap_shown, laps, total]
	time_label.text = format_time(time_s)
	rpm_label.text = "%d" % roundi(rpm)
	speed_label.text = "%d KM/H" % roundi(kmh)
	flow_bar.value = flow
	if boosting:
		flow_fill.bg_color = YELLOW
	elif flow < 25.0:
		flow_fill.bg_color = PINK
	else:
		flow_fill.bg_color = CYAN


func set_warning(text: String) -> void:
	warning_label.text = text


func show_message(text: String, color := YELLOW, seconds := 1.6) -> void:
	message_label.text = text
	message_label.add_theme_color_override("font_color", color)
	message_label.pivot_offset = message_label.size * 0.5
	message_label.scale = Vector2(1.6, 1.6)
	message_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(message_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(seconds)
	tw.tween_property(message_label, "modulate:a", 0.0, 0.35)


func set_countdown(text: String) -> void:
	countdown_label.text = text


# ---------------------------------------------------------------- results

func _build_results() -> void:
	results = Control.new()
	results.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(results)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.0, 0.1, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	results.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(0.88))
	panel.anchor_left = 0.12
	panel.anchor_right = 0.88
	panel.anchor_top = 0.07
	panel.anchor_bottom = 0.93
	results.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	res_title = _label("1ST PLACE!", 80, YELLOW, 14)
	res_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(res_title)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 40)
	v.add_child(h)
	res_stats = _label("", 28, Color.WHITE, 6)
	res_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(res_stats)
	res_table = _label("", 28, CYAN, 6)
	res_table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(res_table)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 40)
	v.add_child(buttons)
	var again := _button("RACE AGAIN", 36)
	again.pressed.connect(func(): again_pressed.emit())
	buttons.add_child(again)
	var back := _button("MENU", 36)
	back.pressed.connect(func(): menu_pressed.emit())
	buttons.add_child(back)


func show_results(data: Dictionary) -> void:
	var pos: int = data.get("position", 1)
	res_title.text = "%s PLACE!" % ordinal(pos)
	res_title.add_theme_color_override("font_color", YELLOW if pos == 1 else (CYAN if pos <= 3 else PINK))
	res_stats.text = "TIME        %s\nBEST LAP   %s\nAVG CADENCE   %d RPM\nMAX CADENCE   %d RPM\nDISTANCE   %.2f KM\nCYCLONES   %d\nWOBBLES   %d" % [
		format_time(data.get("time", 0.0)), format_time(data.get("best_lap", 0.0)),
		roundi(data.get("avg_rpm", 0.0)), roundi(data.get("max_rpm", 0.0)),
		float(data.get("distance", 0.0)) / 1000.0, int(data.get("cyclones", 0)), int(data.get("wobbles", 0)),
	]
	var lines := "STANDINGS\n"
	var standings: Array = data.get("standings", [])
	for i in standings.size():
		var s: Dictionary = standings[i]
		lines += "%s  %s   %s\n" % [ordinal(i + 1), s.get("name", "?"), s.get("time", "")]
	res_table.text = lines
	show_screen("results")


# ---------------------------------------------------------------- utils

static func ordinal(n: int) -> String:
	var suffix := "TH"
	if n % 100 < 11 or n % 100 > 13:
		match n % 10:
			1:
				suffix = "ST"
			2:
				suffix = "ND"
			3:
				suffix = "RD"
	return "%d%s" % [n, suffix]


static func format_time(t: float) -> String:
	var m := int(t) / 60
	var s := fmod(t, 60.0)
	return "%d:%04.1f" % [m, s]


class MiniMap extends Control:
	var pts := PackedVector2Array()
	var dots: Array = []   # [{pos: Vector2 (world xz), color: Color, size: float}]
	var _min := Vector2.ZERO
	var _scale := 1.0
	var _offset := Vector2.ZERO

	func set_track(world_pts: PackedVector2Array) -> void:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p in world_pts:
			lo = Vector2(min(lo.x, p.x), min(lo.y, p.y))
			hi = Vector2(max(hi.x, p.x), max(hi.y, p.y))
		var area := size - Vector2(16, 16)
		var ext := hi - lo
		_scale = min(area.x / max(ext.x, 1.0), area.y / max(ext.y, 1.0))
		_min = lo
		_offset = Vector2(8, 8) + (area - ext * _scale) * 0.5
		pts = PackedVector2Array()
		for i in range(0, world_pts.size(), 4):
			pts.append(to_map(world_pts[i]))
		if pts.size() > 0:
			pts.append(pts[0])
		queue_redraw()

	func to_map(p: Vector2) -> Vector2:
		return _offset + (p - _min) * _scale

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.03, 0.12, 0.55))
		if pts.size() > 1:
			draw_polyline(pts, Color(0.08, 0.02, 0.14), 9.0)
			draw_polyline(pts, Color(1.0, 0.85, 0.9), 4.0)
		for d in dots:
			var dd: Dictionary = d
			draw_circle(to_map(dd["pos"]), float(dd["size"]) + 2.0, Color(0.08, 0.02, 0.14))
			draw_circle(to_map(dd["pos"]), float(dd["size"]), dd["color"])

	func set_dots(new_dots: Array) -> void:
		dots = new_dots
		queue_redraw()
