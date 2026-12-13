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
signal riders_pressed
signal track_pressed
signal viewer_drag(delta: Vector2)
signal viewer_zoom(factor: float)
signal viewer_step(dir: int)
signal viewer_pedal_toggled
signal viewer_back

const PINK := Color(1.0, 0.25, 0.6)
const CYAN := Color(0.3, 0.95, 1.0)
const YELLOW := Color(1.0, 0.85, 0.25)
const INK := Color(0.06, 0.03, 0.1)

var theme_res: Theme
var root: Control

var splash: Control
var menu: Control
var race: Control
var results: Control
var viewer: Control
var view_name: Label
var view_bike: Label
var view_pedal_btn: Button
var _touches := {}
var _pinch_dist := 0.0

# menu widgets
var menu_sub: Label
var sensor_status: Label
var sensor_rpm: Label
var device_box: VBoxContainer
var start_btn: Button
var _device_sig := ""

# race widgets
var speed_fx: ColorRect
var pos_big: Label
var standings_box: VBoxContainer
var _standings_sig := ""
var emblems := {}                  ## racer name -> crew key (emblem_<crew>.png), set by main (v0.32)
var _emblem_cache := {}
var view_emblem: TextureRect
var lap_label: Label
var time_label: Label
var best_label: Label
var dial: SpeedDial
var boost_bar: ProgressBar
var boost_fill: StyleBoxFlat
var boost_label: Label
var message_label: Label
var countdown_label: Label
var warning_label: Label
var pedal_btn: Button
var minimap: MiniMap
var map_name: Label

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
	_build_viewer()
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


func _tag_style(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.skew = Vector2(0.3, 0)
	s.content_margin_left = 14
	s.content_margin_right = 18
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	return s


func _label(text: String, size: int, color := Color.WHITE, outline := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	viewer.visible = which == "viewer"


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

var _title_art: TextureRect


func _fit_title_art() -> void:
	if _title_art == null or _title_art.texture == null:
		return
	var sz := menu.size
	var tex := _title_art.texture
	var aspect := float(tex.get_width()) / float(tex.get_height())
	var w := maxf(sz.x, sz.y * aspect)       # cover: at least as wide and as tall as the screen
	var h := w / aspect
	_title_art.position = Vector2((sz.x - w) * 0.5, 0.0)
	_title_art.size = Vector2(w, h)


func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu)

	# Key art: fill the screen width and pin to the top, so faces stay in view on wide phones;
	# whatever overflows is at the bottom, behind the menu bar (v0.31).
	menu.clip_contents = true
	_title_art = TextureRect.new()
	_title_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_art.stretch_mode = TextureRect.STRETCH_SCALE
	if ResourceLoader.exists("res://title.png"):
		_title_art.texture = load("res://title.png")
	menu.add_child(_title_art)
	menu.resized.connect(_fit_title_art)
	_fit_title_art.call_deferred()

	# Bottom bar so the key art stays visible
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(0.74))
	panel.anchor_left = 0.015
	panel.anchor_right = 0.985
	panel.anchor_top = 0.72
	panel.anchor_bottom = 0.975
	menu.add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	panel.add_child(h)

	var col1 := VBoxContainer.new()
	col1.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(col1)
	col1.add_child(_label("UNICYCLONE", 44, YELLOW, 12))
	menu_sub = _label("HARBOUR CITY · DOCKSIDE RUN", 18, CYAN, 6)
	col1.add_child(menu_sub)
	var track_btn := _button("CHANGE TRACK", 18)
	track_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	track_btn.pressed.connect(func(): track_pressed.emit())
	col1.add_child(track_btn)
	var riders_btn := _button("RIDERS", 20)
	riders_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	riders_btn.pressed.connect(func(): riders_pressed.emit())
	col1.add_child(riders_btn)

	var col2 := VBoxContainer.new()
	col2.alignment = BoxContainer.ALIGNMENT_CENTER
	col2.add_theme_constant_override("separation", 10)
	h.add_child(col2)
	start_btn = _button("START RACE", 32)
	start_btn.pressed.connect(func(): start_pressed.emit(false))
	col2.add_child(start_btn)
	var test_btn := _button("TEST MODE", 22)
	test_btn.pressed.connect(func(): start_pressed.emit(true))
	col2.add_child(test_btn)

	var col3 := VBoxContainer.new()
	col3.alignment = BoxContainer.ALIGNMENT_CENTER
	col3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(col3)
	col3.add_child(_label("CADENCE SENSOR", 20, PINK, 6))
	sensor_status = _label("Not connected", 18)
	sensor_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sensor_status.custom_minimum_size = Vector2(200, 0)
	col3.add_child(sensor_status)
	sensor_rpm = _label("", 24, YELLOW)
	col3.add_child(sensor_rpm)

	var col4 := VBoxContainer.new()
	col4.alignment = BoxContainer.ALIGNMENT_CENTER
	col4.custom_minimum_size = Vector2(250, 0)
	h.add_child(col4)
	var scan_btn := _button("SCAN FOR SENSOR", 20)
	scan_btn.pressed.connect(func(): scan_pressed.emit())
	col4.add_child(scan_btn)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(250, 90)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col4.add_child(scroll)
	device_box = VBoxContainer.new()
	device_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	device_box.add_theme_constant_override("separation", 6)
	scroll.add_child(device_box)


func set_menu_subtitle(text: String) -> void:
	menu_sub.text = text


func set_sensor(status_text: String, rpm: float, connected: bool, source: String) -> void:
	sensor_status.text = status_text
	if connected:
		var src := "" if source == "" else "  (%s)" % source
		sensor_rpm.text = "%d RPM%s  — pedal to test" % [roundi(rpm), src]
	else:
		sensor_rpm.text = ""
	start_btn.text = "START RACE"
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
		var b := _button("%s%s" % [star, nm], 18)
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

	# Speed streaks overlay (behind everything else)
	speed_fx = ColorRect.new()
	speed_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	speed_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://speedlines.gdshader")
	speed_fx.material = sm
	race.add_child(speed_fx)

	# Left: position + standings
	var left := VBoxContainer.new()
	left.position = Vector2(22, 10)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation", 2)
	race.add_child(left)
	var pos_row := HBoxContainer.new()
	pos_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(pos_row)
	pos_big = _label("4", 104, YELLOW, 16)
	pos_row.add_child(pos_big)
	var pos_col := VBoxContainer.new()
	pos_col.alignment = BoxContainer.ALIGNMENT_END
	pos_row.add_child(pos_col)
	var of_lbl := _label("/8", 44, Color.WHITE, 10)
	of_lbl.name = "Of"
	pos_col.add_child(of_lbl)
	var pos_word := PanelContainer.new()
	pos_word.add_theme_stylebox_override("panel", _tag_style(Color(0.06, 0.04, 0.08, 0.85)))
	pos_word.add_child(_label("POSITION", 18, Color.WHITE, 0))
	pos_col.add_child(pos_word)
	standings_box = VBoxContainer.new()
	standings_box.add_theme_constant_override("separation", 3)
	standings_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(standings_box)

	# Top-right: lap, time, best
	var tr := VBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -300
	tr.offset_right = -22
	tr.offset_top = 12
	tr.alignment = BoxContainer.ALIGNMENT_BEGIN
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race.add_child(tr)
	lap_label = _label("LAP 1/3", 52, Color.WHITE, 12)
	lap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr.add_child(lap_label)
	var time_panel := PanelContainer.new()
	time_panel.add_theme_stylebox_override("panel", _tag_style(Color(0.06, 0.04, 0.08, 0.85)))
	time_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	tr.add_child(time_panel)
	time_label = _label("00:00.000", 34, Color.WHITE, 0)
	time_panel.add_child(time_label)
	var best_panel := PanelContainer.new()
	best_panel.add_theme_stylebox_override("panel", _tag_style(Color(0.1, 0.3, 0.4, 0.9)))
	best_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	tr.add_child(best_panel)
	best_label = _label("BEST  --:--.---", 22, CYAN, 0)
	best_panel.add_child(best_label)
	var quit := _button("✕", 22)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_END
	quit.pressed.connect(func(): quit_pressed.emit())
	tr.add_child(quit)

	warning_label = _label("", 28, PINK, 8)
	warning_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	warning_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_label.position.y = 20
	race.add_child(warning_label)

	# Bottom-left: round minimap + track name
	minimap = MiniMap.new()
	minimap.anchor_top = 1.0
	minimap.anchor_bottom = 1.0
	minimap.offset_left = 18
	minimap.offset_right = 218
	minimap.offset_top = -236
	minimap.offset_bottom = -36
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race.add_child(minimap)
	map_name = _label("Dockside Run", 26, Color.WHITE, 8)
	map_name.anchor_top = 1.0
	map_name.anchor_bottom = 1.0
	map_name.offset_left = 24
	map_name.offset_top = -44
	race.add_child(map_name)

	# Bottom-right: speedometer + boost bar
	dial = SpeedDial.new()
	dial.anchor_left = 1.0
	dial.anchor_right = 1.0
	dial.anchor_top = 1.0
	dial.anchor_bottom = 1.0
	dial.offset_left = -258
	dial.offset_right = -28
	dial.offset_top = -300
	dial.offset_bottom = -70
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race.add_child(dial)
	var bb := VBoxContainer.new()
	bb.anchor_left = 1.0
	bb.anchor_right = 1.0
	bb.anchor_top = 1.0
	bb.anchor_bottom = 1.0
	bb.offset_left = -330
	bb.offset_right = -28
	bb.offset_top = -72
	bb.offset_bottom = -14
	bb.add_theme_constant_override("separation", 0)
	bb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race.add_child(bb)
	var bl := PanelContainer.new()
	bl.add_theme_stylebox_override("panel", _tag_style(Color(0.06, 0.04, 0.08, 0.85)))
	bl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bb.add_child(bl)
	boost_label = _label("BOOST", 22, CYAN, 0)
	bl.add_child(boost_label)
	boost_bar = ProgressBar.new()
	boost_bar.custom_minimum_size = Vector2(300, 26)
	boost_bar.show_percentage = false
	boost_bar.max_value = 100.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.04, 0.1, 0.88)
	bg.border_color = Color(0.9, 0.9, 0.95)
	bg.set_border_width_all(3)
	bg.skew = Vector2(0.35, 0)
	boost_fill = StyleBoxFlat.new()
	boost_fill.bg_color = CYAN
	boost_fill.skew = Vector2(0.35, 0)
	boost_bar.add_theme_stylebox_override("background", bg)
	boost_bar.add_theme_stylebox_override("fill", boost_fill)
	bb.add_child(boost_bar)

	# Centre: messages + countdown
	message_label = _label("", 72, YELLOW, 16)
	message_label.set_anchors_preset(Control.PRESET_CENTER)
	message_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	message_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.position.y -= 130
	race.add_child(message_label)
	countdown_label = _label("", 180, YELLOW, 22)
	countdown_label.set_anchors_preset(Control.PRESET_CENTER)
	countdown_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	countdown_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	race.add_child(countdown_label)

	# Test-mode pedal button (right, middle)
	pedal_btn = _button("HOLD\nTO PEDAL", 30)
	pedal_btn.anchor_left = 1.0
	pedal_btn.anchor_right = 1.0
	pedal_btn.anchor_top = 0.5
	pedal_btn.anchor_bottom = 0.5
	pedal_btn.offset_left = -250
	pedal_btn.offset_right = -30
	pedal_btn.offset_top = -120
	pedal_btn.offset_bottom = 20
	pedal_btn.modulate.a = 0.85
	pedal_btn.button_down.connect(func(): pedal_changed.emit(true))
	pedal_btn.button_up.connect(func(): pedal_changed.emit(false))
	race.add_child(pedal_btn)


func begin_race(test_mode: bool, track_points: PackedVector2Array, track_label: String, racer_count: int) -> void:
	pedal_btn.visible = test_mode
	message_label.text = ""
	countdown_label.text = ""
	warning_label.text = ""
	map_name.text = track_label
	_standings_sig = ""
	var of_lbl: Label = race.find_child("Of", true, false)
	of_lbl.text = "/%d" % racer_count
	show_screen("race")
	minimap.set_track.call_deferred(track_points)


func update_race(pos: int, lap: int, laps: int, time_s: float, best_lap: float, rpm: float, kmh: float,
		flow: float, boosting: bool, order_names: Array, order_colors: Array) -> void:
	pos_big.text = str(pos)
	lap_label.text = "LAP %d/%d" % [mini(lap, laps), laps]
	time_label.text = format_time_ms(time_s)
	best_label.text = "BEST  " + (format_time_ms(best_lap) if best_lap > 0.0 else "--:--.---")
	dial.value = kmh
	dial.rpm = rpm
	dial.boost = boosting
	dial.queue_redraw()
	boost_bar.value = flow
	if boosting:
		boost_fill.bg_color = YELLOW
		boost_label.text = "CYCLONE!"
	elif flow < 25.0:
		boost_fill.bg_color = PINK
		boost_label.text = "STEADY!"
	else:
		boost_fill.bg_color = CYAN
		boost_label.text = "BOOST"
	_set_standings(order_names, order_colors)


func _set_standings(names: Array, colors: Array) -> void:
	var sig := ",".join(PackedStringArray(names))
	if sig == _standings_sig:
		return
	_standings_sig = sig
	for c in standings_box.get_children():
		c.queue_free()
	for i in names.size():
		var nm: String = names[i]
		var is_you := nm == "YOU"
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _tag_style(YELLOW if is_you else Color(0.06, 0.04, 0.08, 0.78)))
		row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		row.custom_minimum_size = Vector2(212, 0)
		var h := HBoxContainer.new()
		row.add_child(h)
		var num := _label("%d" % (i + 1), 22, INK if is_you else Color.WHITE, 0)
		num.custom_minimum_size = Vector2(30, 0)
		h.add_child(num)
		var em := _emblem_rect(str(emblems.get(nm, "")), 30)
		if em != null:
			h.add_child(em)
		var col: Color = colors[i]
		h.add_child(_label(nm, 22, INK if is_you else col, 0))
		standings_box.add_child(row)


func set_speed_fx(intensity: float) -> void:
	var sm: ShaderMaterial = speed_fx.material
	sm.set_shader_parameter("intensity", intensity)
	var vs := speed_fx.get_viewport_rect().size
	sm.set_shader_parameter("aspect", Vector2(vs.x / maxf(vs.y, 1.0), 1.0))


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
	panel.anchor_left = 0.1
	panel.anchor_right = 0.9
	panel.anchor_top = 0.05
	panel.anchor_bottom = 0.95
	results.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	res_title = _label("1ST PLACE!", 72, YELLOW, 14)
	res_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(res_title)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 40)
	v.add_child(h)
	res_stats = _label("", 26, Color.WHITE, 6)
	res_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(res_stats)
	res_table = _label("", 24, CYAN, 6)
	res_table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(res_table)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 40)
	v.add_child(buttons)
	var again := _button("RACE AGAIN", 34)
	again.pressed.connect(func(): again_pressed.emit())
	buttons.add_child(again)
	var back := _button("MENU", 34)
	back.pressed.connect(func(): menu_pressed.emit())
	buttons.add_child(back)


func show_results(data: Dictionary) -> void:
	var pos: int = data.get("position", 1)
	res_title.text = "%s PLACE!" % ordinal(pos)
	res_title.add_theme_color_override("font_color", YELLOW if pos == 1 else (CYAN if pos <= 3 else PINK))
	res_stats.text = "TIME        %s\nBEST LAP   %s\nAVG CADENCE   %d RPM\nMAX CADENCE   %d RPM\nDISTANCE   %.2f KM\nCYCLONES   %d\nWOBBLES   %d" % [
		format_time_ms(data.get("time", 0.0)), format_time_ms(data.get("best_lap", 0.0)),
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


# ---------------------------------------------------------------- rider viewer

func _build_viewer() -> void:
	viewer = Control.new()
	viewer.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewer.mouse_filter = Control.MOUSE_FILTER_STOP
	viewer.gui_input.connect(_on_viewer_input)
	root.add_child(viewer)

	var info := VBoxContainer.new()
	info.position = Vector2(30, 20)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewer.add_child(info)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(name_row)
	view_emblem = TextureRect.new()
	view_emblem.custom_minimum_size = Vector2(72, 72)
	view_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view_emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	view_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(view_emblem)
	view_name = _label("YOU", 64, YELLOW, 14)
	name_row.add_child(view_name)
	view_bike = _label("SAKURA #77", 28, CYAN, 8)
	info.add_child(view_bike)
	var hint := _label("Drag to spin  ·  pinch or +/- to zoom", 20, Color.WHITE, 6)
	info.add_child(hint)

	var back := _button("BACK", 26)
	back.anchor_left = 1.0
	back.anchor_right = 1.0
	back.offset_left = -190
	back.offset_right = -24
	back.offset_top = 20
	back.offset_bottom = 76
	back.pressed.connect(func(): viewer_back.emit())
	viewer.add_child(back)

	var zoom := VBoxContainer.new()
	zoom.anchor_left = 1.0
	zoom.anchor_right = 1.0
	zoom.anchor_top = 0.5
	zoom.anchor_bottom = 0.5
	zoom.offset_left = -110
	zoom.offset_right = -24
	zoom.offset_top = -80
	zoom.add_theme_constant_override("separation", 12)
	viewer.add_child(zoom)
	var zin := _button("+", 40)
	zin.pressed.connect(func(): viewer_zoom.emit(0.82))
	zoom.add_child(zin)
	var zout := _button("−", 40)
	zout.pressed.connect(func(): viewer_zoom.emit(1.22))
	zoom.add_child(zout)

	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -300
	bar.offset_right = 300
	bar.offset_top = -100
	bar.offset_bottom = -24
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 24)
	viewer.add_child(bar)
	var prev := _button("◀", 36)
	prev.pressed.connect(func(): viewer_step.emit(-1))
	bar.add_child(prev)
	view_pedal_btn = _button("PEDAL: ON", 26)
	view_pedal_btn.pressed.connect(func(): viewer_pedal_toggled.emit())
	view_pedal_btn.visible = false   # riders now rest on footpegs
	bar.add_child(view_pedal_btn)
	var nxt := _button("▶", 36)
	nxt.pressed.connect(func(): viewer_step.emit(1))
	bar.add_child(nxt)


func set_viewer_info(rider_name: String, bike: String, pedal_on: bool, crew := "") -> void:
	view_name.text = rider_name
	var tex := _emblem_tex(crew)
	view_emblem.texture = tex
	view_emblem.visible = tex != null
	view_bike.text = bike
	view_pedal_btn.text = "PEDAL: ON" if pedal_on else "PEDAL: OFF"


func _on_viewer_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		if t.pressed:
			_touches[t.index] = t.position
		else:
			_touches.erase(t.index)
		_pinch_dist = 0.0
	elif ev is InputEventScreenDrag:
		var d := ev as InputEventScreenDrag
		_touches[d.index] = d.position
		if _touches.size() >= 2:
			var pts: Array = _touches.values()
			var dist: float = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			if _pinch_dist > 0.0 and dist > 1.0:
				viewer_zoom.emit(_pinch_dist / dist)
			_pinch_dist = dist
		else:
			viewer_drag.emit(d.relative)
	elif ev is InputEventMouseMotion:
		var m := ev as InputEventMouseMotion
		if m.button_mask & MOUSE_BUTTON_MASK_LEFT and DisplayServer.is_touchscreen_available() == false:
			viewer_drag.emit(m.relative)
	elif ev is InputEventMouseButton:
		var b := ev as InputEventMouseButton
		if b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			viewer_zoom.emit(0.9)
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			viewer_zoom.emit(1.1)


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


static func format_time_ms(t: float) -> String:
	var m := int(t) / 60
	var s := fmod(t, 60.0)
	return "%02d:%06.3f" % [m, s]


class SpeedDial extends Control:
	var value := 0.0
	var max_value := 160.0
	var rpm := 0.0
	var boost := false

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 8.0
		var a0 := deg_to_rad(135.0)
		var a1 := deg_to_rad(405.0)
		draw_circle(c, r + 6.0, Color(0.05, 0.03, 0.08, 0.88))
		draw_arc(c, r + 6.0, 0.0, TAU, 64, Color(0.9, 0.9, 0.95), 3.0)
		draw_arc(c, r - 6.0, a0, a1, 64, Color(0.25, 0.25, 0.3), 12.0)
		var f := clampf(value / max_value, 0.0, 1.0)
		var col := Color(1.0, 0.85, 0.25) if boost else Color(0.3, 0.95, 1.0)
		if f > 0.001:
			draw_arc(c, r - 6.0, a0, a0 + (a1 - a0) * f, 64, col, 12.0)
		for i in 9:
			var a := a0 + (a1 - a0) * float(i) / 8.0
			var dir := Vector2(cos(a), sin(a))
			draw_line(c + dir * (r - 26.0), c + dir * (r - 16.0), Color.WHITE, 3.0)
		var na := a0 + (a1 - a0) * f
		var nd := Vector2(cos(na), sin(na))
		draw_line(c, c + nd * (r - 24.0), Color(1.0, 0.25, 0.6), 4.0)
		draw_circle(c, 7.0, Color(1.0, 0.25, 0.6))
		var font := get_theme_font("font", "Label")
		var w := r * 2.0
		var big := "%d" % roundi(value)
		draw_string_outline(font, Vector2(c.x - r, c.y + 38.0), big, HORIZONTAL_ALIGNMENT_CENTER, w, 60, 10, Color(0.06, 0.03, 0.1))
		draw_string(font, Vector2(c.x - r, c.y + 38.0), big, HORIZONTAL_ALIGNMENT_CENTER, w, 60, Color.WHITE)
		draw_string(font, Vector2(c.x - r, c.y + 64.0), "KM/H", HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.8, 0.85, 0.9))
		draw_string(font, Vector2(c.x - r, c.y - 22.0), "%d RPM" % roundi(rpm), HORIZONTAL_ALIGNMENT_CENTER, w, 22, col)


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
		var area := size * 0.72
		var ext := hi - lo
		_scale = min(area.x / max(ext.x, 1.0), area.y / max(ext.y, 1.0))
		_min = lo
		_offset = (size - ext * _scale) * 0.5
		pts = PackedVector2Array()
		for i in range(0, world_pts.size(), 4):
			pts.append(to_map(world_pts[i]))
		if pts.size() > 0:
			pts.append(pts[0])
		queue_redraw()

	func to_map(p: Vector2) -> Vector2:
		return _offset + (p - _min) * _scale

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		draw_circle(c, r, Color(0.05, 0.03, 0.08, 0.7))
		draw_arc(c, r - 1.5, 0.0, TAU, 64, Color(0.9, 0.9, 0.95), 3.0)
		if pts.size() > 1:
			draw_polyline(pts, Color(0.06, 0.03, 0.1), 9.0)
			draw_polyline(pts, Color(0.95, 0.95, 0.95), 4.0)
		for d in dots:
			var dd: Dictionary = d
			draw_circle(to_map(dd["pos"]), float(dd["size"]) + 2.0, Color(0.06, 0.03, 0.1))
			draw_circle(to_map(dd["pos"]), float(dd["size"]), dd["color"])

	func set_dots(new_dots: Array) -> void:
		dots = new_dots
		queue_redraw()


# ---------------------------------------------------------------- crew emblems (v0.32)

func _emblem_tex(crew: String) -> Texture2D:
	if crew == "":
		return null
	if not _emblem_cache.has(crew):
		var path := "res://emblem_%s.png" % crew
		_emblem_cache[crew] = load(path) if ResourceLoader.exists(path) else null
	return _emblem_cache[crew]


func _emblem_rect(crew: String, px: int) -> TextureRect:
	var tex := _emblem_tex(crew)
	if tex == null:
		return null
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
