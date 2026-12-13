extends Node3D

## Unicyclone — Harbour City, Dockside Run. Cadence (BLE sensor or test mode) drives a
## steampunk mech unicycle around the docks against seven rivals.

const LAPS := 3
const GEAR := 2.6                 # fictional geared hub: wheel turns per pedal turn
const WHEEL_R := 0.42
const MAX_RPM := 140.0
const MECH_SPEED := 3.4           # display multiplier: 85 rpm reads ~105 km/h
const FLOW_GRACE := 6.0           # seconds at the start with no flow drain
const FLOW_SMOOTH_LIMIT := 16.0   # rpm/s change that still counts as "smooth"

enum State { SPLASH, MENU, COUNTDOWN, RACE, FINISHED, RESULTS, VIEWER }

const VIEW_POS := Vector3(0, 400, 0)   # turntable floats high above the docks
const BIKE_NAMES := {
	"sakura_combo": "SAKURA #77", "mono": "FLAME HOG", "thorne_combo": "NIGHTBLOOM", "diesel_combo": "VIKING", "ravi_combo": "NO RULES", "pixie_combo": "BAD BUNNY",
	"viking": "VIKING", "koi": "KOI", "koi_combo": "KOI", "art": "SCRAP MECH",
}

const PLAYER_CFG := {
	"frame": Color(0.82, 0.62, 0.26), "accent": Color(0.55, 0.22, 0.14),
	"jacket": Color(0.86, 0.16, 0.16), "pants": Color(0.16, 0.44, 0.54),
	"hair": Color(0.36, 0.2, 0.1), "hair_style": "puffy", "plate": "KEEP\nROLLING", "mech": "sakura_combo", "crew": "crown",
}

const RIVALS := [
	{
		"name": "RAVI", "crew": "piston", "paint": Color(0.34, 0.4, 0.24), "base_rpm": 86.0, "plate": "2", "mech": "ravi_combo",
		"frame": Color(0.7, 0.55, 0.25), "accent": Color(0.2, 0.2, 0.2), "jacket": Color(0.3, 0.42, 0.22),
		"pants": Color(0.28, 0.25, 0.2), "hair": Color(0.95, 0.82, 0.3), "hair_style": "spiky", "tag": Color(0.7, 1.0, 0.35),
		"lines": {
			"start": ["You're eating MY dust today!"], "passes_you": ["Out the way!", "Coming through, slowpoke!"],
			"you_pass": ["HEY! That's my line!"], "wobble": ["HAHA! Wobble wobble!"], "final": ["Final lap! Full steam!"],
		},
	},
	{
		"name": "PIXIE", "crew": "bunny", "paint": Color(0.62, 0.3, 0.38), "base_rpm": 84.0, "plate": "77", "mech": "pixie_combo",
		"frame": Color(0.8, 0.45, 0.4), "accent": Color(0.95, 0.35, 0.6), "jacket": Color(0.12, 0.1, 0.14),
		"pants": Color(0.85, 0.4, 0.6), "hair": Color(1.0, 0.5, 0.75), "hair_style": "twin", "tag": Color(1.0, 0.55, 0.8),
		"lines": {
			"start": ["No rules, just roads!"], "passes_you": ["Bye-eee!"],
			"you_pass": ["Ooh, sneaky!"], "wobble": ["Puddle got ya?"], "final": ["Last lap, make it weird!"],
		},
	},
	{
		"name": "MAGNUS", "crew": "viking", "paint": Color(0.6, 0.36, 0.18), "base_rpm": 81.0, "plate": "8", "mech": "diesel_combo",
		"frame": Color(0.5, 0.4, 0.3), "accent": Color(0.85, 0.5, 0.15), "jacket": Color(0.45, 0.28, 0.16),
		"pants": Color(0.2, 0.22, 0.3), "hair": Color(0.15, 0.12, 0.1), "hair_style": "buzz", "tag": Color(1.0, 0.65, 0.3),
		"lines": {
			"start": ["Hmph. Don't scratch my boiler."], "passes_you": ["Make way."],
			"you_pass": ["...Not bad, kid."], "wobble": ["Grip the seat, not your nerves."], "final": ["Pressure's up."],
		},
	},
	{
		"name": "MIKA", "crew": "koi", "paint": Color(0.24, 0.47, 0.5), "base_rpm": 83.0, "plate": "5", "mech": "koi_combo", "char_height": 1.75,
		"frame": Color(0.75, 0.7, 0.6), "accent": Color(0.3, 0.75, 0.8), "jacket": Color(0.15, 0.55, 0.6),
		"pants": Color(0.9, 0.9, 0.92), "hair": Color(0.6, 0.35, 0.85), "hair_style": "puffy", "tag": Color(0.5, 0.95, 1.0),
		"lines": {
			"start": ["Good luck everyone!"], "passes_you": ["Sorry! Passing on your left!"],
			"you_pass": ["Great line!"], "wobble": ["Oh! Are you okay?"], "final": ["Final lap, let's go!"],
		},
	},
	{
		"name": "THORNE", "crew": "bat", "paint": Color(0.12, 0.14, 0.12), "base_rpm": 87.0, "plate": "13", "mech": "thorne_combo",
		"frame": Color(0.6, 0.5, 0.3), "accent": Color(0.6, 0.08, 0.12), "jacket": Color(0.1, 0.14, 0.1),
		"pants": Color(0.08, 0.08, 0.1), "hair": Color(0.95, 0.93, 0.88), "hair_style": "spiky", "tag": Color(0.95, 0.25, 0.3),
		"lines": {
			"start": ["Your blood's running fast tonight."], "passes_you": ["Too slow. Too warm."],
			"you_pass": ["Enjoy it while it lasts."], "wobble": ["Careful. I can smell fear."], "final": ["Last lap. Last chance."],
		},
	},
]

# Grid slots (distance behind the line, lane). Player starts in slot PLAYER_SLOT.
const GRID := [[-2.0, -2.5], [-2.0, 2.5], [-6.0, -2.5], [-6.0, 2.5], [-10.0, -2.5], [-10.0, 2.5]]
const PLAYER_SLOT := 4
const RIVALS_PER_RACE := 5   # drawn from the RIVALS roster each race


class Racer:
	var name := ""
	var is_player := false
	var model: Rider
	var dist := 0.0
	var speed := 0.0
	var rpm := 0.0
	var lane := 0.0
	var lane_target := 0.0
	var base_rpm := 80.0
	var phase := 0.0
	var finished := false
	var finish_time := 0.0
	var stumble_t := 0.0
	var boost_t := 0.0
	var next_stumble := 60.0
	var next_boost := 30.0
	var lines: Dictionary = {}
	var talk_cooldown := 0.0


var state: State = State.SPLASH
var cadence: CadenceSource
var track: Track
var track_idx := 0
var _env_nodes: Array[Node] = []
const TRACK_NAMES := ["DOCKSIDE RUN", "MARKET DAY"]
const SETTINGS := "user://settings.cfg"
var hud: Hud
var camera: Camera3D

var racers: Array[Racer] = []      # active this race (player first)
var roster: Array[Racer] = []      # every rival, built once
var player: Racer
var test_mode := false
var race_time := 0.0
var countdown := 0.0
var finish_timer := 0.0
var _last_count := -1
var _menu_t := 0.0
var _ahead_of_player: Dictionary = {}

# player stats
var flow := 60.0
var rpm_rate := 0.0
var _last_rpm := 0.0
var lap_start := 0.0
var best_lap := 0.0
var current_lap := 1
var rpm_sum := 0.0
var max_rpm := 0.0
var cyclones := 0
var wobbles := 0
var crew_of := {}          # racer name -> crew emblem key
var _autotest := false

# rider viewer
var turntable: Node3D
var view_idx := 0
var view_yaw := 0.7
var view_pitch := 0.12
var view_dist := 3.6
var view_pedal := true
var _view_idle := 0.0


func _ready() -> void:
	randomize()
	DisplayServer.screen_set_keep_on(true)
	_autotest = "--autotest" in OS.get_cmdline_user_args()

	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		track_idx = int(cfg.get_value("game", "track", 0)) % TRACK_NAMES.size()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--track="):
			track_idx = int(a.substr(8)) % TRACK_NAMES.size()
	_make_track()

	camera = Camera3D.new()
	camera.far = 1800.0
	camera.fov = 70.0
	add_child(camera)
	camera.current = true

	cadence = CadenceSource.new()
	add_child(cadence)

	_create_racers()

	hud = Hud.new()
	add_child(hud)
	hud.emblems = crew_of
	hud.start_pressed.connect(_on_start)
	hud.scan_pressed.connect(func(): cadence.request_scan())
	hud.device_chosen.connect(func(addr: String, nm: String): cadence.connect_to(addr, nm))
	hud.again_pressed.connect(func(): _on_start(test_mode))
	hud.menu_pressed.connect(_go_menu)
	hud.quit_pressed.connect(_go_menu)
	hud.pedal_changed.connect(func(down: bool): cadence.sim_hold = down)
	hud.riders_pressed.connect(_open_viewer)
	hud.track_pressed.connect(_next_track)
	hud.viewer_back.connect(_close_viewer)
	hud.viewer_step.connect(func(dir: int): _view_select(view_idx + dir))
	hud.viewer_pedal_toggled.connect(func():
		view_pedal = not view_pedal
		_view_select(view_idx))
	hud.viewer_drag.connect(func(d: Vector2):
		view_yaw -= d.x * 0.008
		view_pitch = clampf(view_pitch + d.y * 0.005, -0.15, 1.1)
		_view_idle = 0.0)
	hud.viewer_zoom.connect(func(f: float): view_dist = clampf(view_dist * f, 1.4, 7.0))
	_build_turntable()

	_place_racers_on_grid()
	_update_camera_menu(0.0)

	if _autotest:
		print("[autotest] track length %.1f m" % track.length)
		_on_start(true)
		cadence.sim_hold = true
		return
	await hud.play_splash()
	cadence.try_auto_connect()
	_go_menu()
	if "--viewshot" in OS.get_cmdline_user_args():
		_open_viewer()
		view_yaw = PI / 2
		view_pitch = 0.05
		view_dist = 3.4
		for k in _view_list().size():
			_view_select(k)
			_view_idle = -100.0
			await get_tree().create_timer(0.4).timeout
			get_viewport().get_texture().get_image().save_png(OS.get_user_data_dir() + "/view_%d.png" % k)
		get_tree().quit()
	if "--menushot" in OS.get_cmdline_user_args():
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_user_data_dir() + "/menu.png")
		get_tree().quit()


# ---------------------------------------------------------------- setup

func _create_racers() -> void:
	player = Racer.new()
	player.name = "YOU"
	player.is_player = true
	player.model = Rider.new()
	add_child(player.model)
	player.model.setup(PLAYER_CFG)
	player.model.tag_color = Hud.YELLOW
	player.model.wet = track.wet
	racers.append(player)
	crew_of["YOU"] = str(PLAYER_CFG.get("crew", ""))
	for cfg in RIVALS:
		var r := Racer.new()
		r.name = cfg["name"]
		r.base_rpm = cfg["base_rpm"]
		r.lines = cfg["lines"]
		r.model = Rider.new()
		add_child(r.model)
		r.model.setup(cfg)
		r.model.wet = track.wet
		roster.append(r)
		crew_of[r.name] = str(cfg.get("crew", ""))
	_pick_field()


## Choose this race's rivals from the roster; hide the rest.
func _pick_field() -> void:
	var pool := roster.duplicate()
	pool.shuffle()
	racers = [player]
	for r: Racer in pool:
		var active := racers.size() <= RIVALS_PER_RACE
		r.model.visible = active
		if active:
			racers.append(r)


func _place_racers_on_grid() -> void:
	var slot := 0
	for r in racers:
		var g: Array
		if r.is_player:
			g = GRID[PLAYER_SLOT]
		else:
			if slot == PLAYER_SLOT:
				slot += 1
			g = GRID[slot]
			slot += 1
		r.dist = g[0]
		r.lane = g[1]
		r.lane_target = r.lane
		r.speed = 0.0
		r.rpm = 0.0
		r.finished = false
		r.finish_time = 0.0
		r.stumble_t = 0.0
		r.boost_t = 0.0
		r.phase = randf() * TAU
		r.next_stumble = randf_range(45.0, 110.0)
		r.next_boost = randf_range(20.0, 45.0)
		r.talk_cooldown = 0.0
		r.model.transform = track.transform_at(r.dist, r.lane)
		r.model.animate(0.016, 0.0, 0.0, 0.0, 0.0, 0.0)


# ---------------------------------------------------------------- flow

func _go_menu() -> void:
	state = State.MENU
	hud.set_menu_subtitle("HARBOUR CITY · %s" % track.track_name)
	cadence.use_sim = false
	cadence.sim_hold = false
	hud.show_screen("menu")


func _on_start(sim: bool) -> void:
	test_mode = sim
	cadence.use_sim = sim
	cadence.sim_hold = false
	_pick_field()
	_place_racers_on_grid()
	race_time = 0.0
	countdown = 3.99
	_last_count = -1
	finish_timer = 0.0
	flow = 60.0
	rpm_rate = 0.0
	_last_rpm = 0.0
	lap_start = 0.0
	best_lap = 0.0
	current_lap = 1
	rpm_sum = 0.0
	max_rpm = 0.0
	cyclones = 0
	wobbles = 0
	_ahead_of_player.clear()
	state = State.COUNTDOWN
	hud.begin_race(sim, track.map_points, track.track_name.capitalize(), racers.size())
	hud.show_message("HARBOUR CITY\n%s" % track.track_name, Hud.CYAN, 1.6)


func _process(delta: float) -> void:
	match state:
		State.MENU:
			_update_menu(delta)
		State.COUNTDOWN:
			_update_countdown(delta)
		State.RACE, State.FINISHED:
			_update_race(delta)
		State.RESULTS:
			_update_camera_menu(delta)
		State.VIEWER:
			_update_viewer(delta)


func _update_menu(delta: float) -> void:
	_update_camera_menu(delta)
	hud.set_sensor(cadence.status_text(), cadence.cadence, cadence.is_connected_sensor(), cadence.source)
	hud.set_devices(cadence.devices)


func _update_camera_menu(delta: float) -> void:
	_menu_t += delta
	var a := _menu_t * 0.15
	var target := track.pos_at(0.0) + Vector3(0, 1.5, 0)
	camera.global_position = target + Vector3(cos(a) * 14.0, 5.0, sin(a) * 14.0)
	camera.look_at(target, Vector3.UP)


func _update_countdown(delta: float) -> void:
	countdown -= delta
	var n := int(ceil(countdown - 1.0))
	if n != _last_count:
		_last_count = n
		if n >= 1:
			hud.set_countdown(str(n))
		if n == 3:
			var talkers := [1, 2, racers.size() - 1]
			for i in talkers:
				var lines: Array = racers[i].lines["start"]
				racers[i].model.say(lines[randi() % lines.size()], 2.6)
	for r in racers:
		var rpm := cadence.cadence if r.is_player else 0.0
		r.model.animate(delta, 0.0, rpm, 0.0, 0.15, 0.0)
	var k := clampf(1.0 - (countdown - 1.0) / 3.0, 0.0, 1.0)
	var tr := track.transform_at(player.dist, player.lane)
	var front := tr.origin - tr.basis.z * 6.0 + Vector3.UP * 1.8
	var behind := tr.origin + tr.basis.z * 3.4 + Vector3.UP * 1.75
	var e := k * k * (3.0 - 2.0 * k)
	camera.global_position = front.lerp(behind, e) + tr.basis.x * sin(e * PI) * 6.0
	camera.look_at(tr.origin + Vector3.UP * 1.1, Vector3.UP)
	camera.fov = 64.0
	if countdown <= 1.0:
		hud.set_countdown("")
		state = State.RACE
		hud.show_message("GO!", Hud.CYAN, 0.7)
		if cadence.cadence > 60.0:
			player.speed = 4.0
			hud.show_message("ROLLING START!", Hud.CYAN, 0.9)


func _update_race(delta: float) -> void:
	race_time += delta
	var rpm := minf(cadence.cadence, MAX_RPM)
	if not player.finished:
		rpm_sum += rpm * delta
		max_rpm = maxf(max_rpm, cadence.cadence)

	_update_flow(delta, rpm)
	player.rpm = rpm
	_move_speed(player, rpm, delta)
	for i in range(1, racers.size()):
		_update_rival(racers[i], delta)
	_resolve_lanes(delta)

	var total_dist := track.length * LAPS
	for r in racers:
		if not r.finished and r.dist >= total_dist:
			r.finished = true
			r.finish_time = race_time
			if r.is_player:
				_on_player_finish()

	var order := _standings()
	var pos := order.find(player) + 1
	_check_overtakes(order)
	_check_laps()

	for r in racers:
		# Wobble/flail animation removed (v0.24): riders stay steady; the wobble speed penalty still applies.
		var lean := clampf(track.curvature_at(r.dist) * r.speed * r.speed * 0.22, -0.45, 0.45)
		r.model.transform = track.transform_at(r.dist, r.lane)
		r.model.animate(delta, r.speed, r.rpm, lean, 0.0, 0.0, r.boost_t > 0.0)
		if r.model.name_tag != null:
			# Only label nearby rivals, and stagger heights so bunched tags don't overlap.
			var gap := absf(r.dist - player.dist)
			r.model.name_tag.visible = gap < 30.0
			r.model.name_tag.position.y = 2.1 + float(racers.find(r) % 3) * 0.32
		if r.talk_cooldown > 0.0:
			r.talk_cooldown -= delta

	_update_chase_camera(delta)

	var lap := clampi(int(floor(player.dist / track.length)) + 1, 1, LAPS)
	var names: Array = []
	var cols: Array = []
	for r: Racer in order:
		names.append(r.name)
		cols.append(r.model.tag_color)
	var live_best := best_lap
	hud.update_race(pos, lap, LAPS, race_time if not player.finished else player.finish_time, live_best,
		cadence.cadence, player.speed * 3.6 * MECH_SPEED, flow, player.boost_t > 0.0, names, cols)
	# v0.47: speed lines only while boosting, and faint
	hud.set_speed_fx(0.35 if player.boost_t > 0.0 else 0.0)
	var dots: Array = []
	for r in racers:
		var p := track.pos_at(r.dist)
		dots.append({"pos": Vector2(p.x, p.z), "color": Hud.YELLOW if r.is_player else r.model.tag_color, "size": 7.0 if r.is_player else 4.5})
	hud.minimap.set_dots(dots)

	if not test_mode and cadence.status != "connected":
		hud.set_warning("SENSOR: " + cadence.status_text())
	else:
		hud.set_warning("")

	if _autotest and "--shot" in OS.get_cmdline_user_args() and int(race_time / 6.0) != int((race_time - delta) / 6.0) and race_time < 40.0:
		var img := get_viewport().get_texture().get_image()
		var path := OS.get_user_data_dir() + "/shot_%d.png" % int(race_time)
		img.save_png(path)
		print("[autotest] saved ", path)
	if _autotest and "--shot" in OS.get_cmdline_user_args() and race_time > 37.0:
		get_tree().quit()
	if _autotest and int(race_time / 10.0) != int((race_time - delta) / 10.0):
		print("[autotest] t=%.1f dist=%.1f speed=%.1f pos=%d flow=%.0f" % [race_time, player.dist, player.speed, pos, flow])

	if state == State.FINISHED:
		finish_timer += delta
		var all_done := true
		for r in racers:
			if not r.finished:
				all_done = false
		if finish_timer > 8.0 or (all_done and finish_timer > 3.0):
			_show_results()


func _update_flow(delta: float, rpm: float) -> void:
	var instant := absf(rpm - _last_rpm) / maxf(delta, 0.001)
	_last_rpm = rpm
	rpm_rate = lerpf(rpm_rate, instant, 1.0 - exp(-delta * 2.5))
	if player.stumble_t > 0.0 or player.finished:
		return
	if rpm >= 45.0 and rpm_rate < FLOW_SMOOTH_LIMIT:
		flow += 3.6 * delta
	elif rpm_rate >= FLOW_SMOOTH_LIMIT and race_time > FLOW_GRACE:
		flow -= (rpm_rate - FLOW_SMOOTH_LIMIT) * 1.1 * delta
	if rpm < 30.0 and player.speed > 2.0 and race_time > FLOW_GRACE:
		flow -= 9.0 * delta   # unicycles hate being ridden slowly
	if flow <= 0.0:
		flow = 45.0
		player.stumble_t = 1.4
		wobbles += 1
		hud.show_message("WOBBLE!", Hud.PINK, 0.9)
		_rival_comment("wobble")
	elif flow >= 100.0:
		flow = 50.0
		player.boost_t = 3.0
		cyclones += 1
		hud.show_message("CYCLONE!", Hud.YELLOW, 1.2)
	flow = clampf(flow, 0.0, 100.0)


func _move_speed(r: Racer, rpm: float, delta: float) -> void:
	var target := rpm / 60.0 * TAU * WHEEL_R * GEAR
	var grade := track.grade_at(r.dist)
	target *= clampf(1.0 - grade * 2.0, 0.75, 1.15)
	if r.boost_t > 0.0:
		target *= 1.2
		r.boost_t -= delta
	if r.stumble_t > 0.0:
		target *= 0.4
		r.stumble_t -= delta
	var rate := 2.6 if target > r.speed else 1.8
	if r.stumble_t > 0.0:
		rate = 6.0
	r.speed = move_toward(r.speed, target, rate * delta)
	r.dist += r.speed * delta


func _update_rival(r: Racer, delta: float) -> void:
	var gap := r.dist - player.dist
	var rubber := clampf(-gap * 0.08, -12.0, 12.0)
	if player.finished:
		rubber = 4.0
	var ramp := clampf(race_time / 3.0, 0.0, 1.0)
	r.rpm = (r.base_rpm + sin(race_time * 0.35 + r.phase) * 5.0 + sin(race_time * 1.3 + r.phase) * 2.0 + rubber) * ramp
	if race_time > r.next_stumble and not r.finished:
		r.stumble_t = 1.1
		r.next_stumble = race_time + randf_range(50.0, 120.0)
	if race_time > r.next_boost and not r.finished and r.stumble_t <= 0.0:
		r.boost_t = 3.0
		r.next_boost = race_time + randf_range(25.0, 50.0)
	_move_speed(r, r.rpm, delta)


func _resolve_lanes(delta: float) -> void:
	for r in racers:
		for o in racers:
			if o == r:
				continue
			var gap := o.dist - r.dist
			if gap > 0.0 and gap < 4.0 and absf(o.lane - r.lane_target) < 1.8 and r.speed > o.speed:
				r.lane_target = o.lane + (2.2 if o.lane <= 0.0 else -2.2)
		r.lane_target = clampf(r.lane_target, -5.2, 5.2)
		r.lane = move_toward(r.lane, r.lane_target, 1.6 * delta)


func _standings() -> Array:
	var order: Array = racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.finished and b.finished:
			return a.finish_time < b.finish_time
		if a.finished != b.finished:
			return a.finished
		return a.dist > b.dist)
	return order


func _check_overtakes(order: Array) -> void:
	var player_idx := order.find(player)
	for i in range(1, racers.size()):
		var r := racers[i]
		var idx := order.find(r)
		var ahead := idx < player_idx
		if _ahead_of_player.has(r.name) and race_time > 4.0 and absi(idx - player_idx) <= 1:
			var was: bool = _ahead_of_player[r.name]
			if was and not ahead:
				_say(r, "you_pass")
			elif not was and ahead:
				_say(r, "passes_you")
		_ahead_of_player[r.name] = ahead


func _check_laps() -> void:
	if player.finished:
		return
	var lap := int(floor(player.dist / track.length)) + 1
	if lap > current_lap and lap <= LAPS:
		var lap_time := race_time - lap_start
		lap_start = race_time
		if best_lap == 0.0 or lap_time < best_lap:
			best_lap = lap_time
		current_lap = lap
		if lap == LAPS:
			hud.show_message("FINAL LAP!", Hud.PINK, 1.4)
			_rival_comment("final")
		else:
			hud.show_message("LAP %d  ·  %s" % [lap, Hud.format_time(lap_time)], Hud.CYAN, 1.4)


func _on_player_finish() -> void:
	var lap_time := race_time - lap_start
	if best_lap == 0.0 or lap_time < best_lap:
		best_lap = lap_time
	state = State.FINISHED
	finish_timer = 0.0
	var pos := _standings().find(player) + 1
	hud.show_message("FINISH!  %s" % Hud.ordinal(pos), Hud.YELLOW, 2.5)


func _show_results() -> void:
	state = State.RESULTS
	var order := _standings()
	var standings: Array = []
	for r: Racer in order:
		var t := ""
		if r.finished:
			t = Hud.format_time(r.finish_time)
		else:
			var remaining := track.length * LAPS - r.dist
			t = "~" + Hud.format_time(race_time + remaining / maxf(r.speed, 3.0))
		standings.append({"name": r.name, "time": t})
	hud.show_results({
		"position": order.find(player) + 1,
		"time": player.finish_time,
		"best_lap": best_lap,
		"avg_rpm": rpm_sum / maxf(player.finish_time, 1.0),
		"max_rpm": max_rpm,
		"distance": track.length * LAPS,
		"cyclones": cyclones,
		"wobbles": wobbles,
		"standings": standings,
	})
	if _autotest:
		print("[autotest] standings ", standings)
		print("[autotest] finished: pos=%d time=%.1f best=%.1f" % [order.find(player) + 1, player.finish_time, best_lap])
		get_tree().quit()


func _say(r: Racer, kind: String) -> void:
	if r.talk_cooldown > 0.0 or not r.lines.has(kind):
		return
	var lines: Array = r.lines[kind]
	r.model.say(lines[randi() % lines.size()])
	r.talk_cooldown = 8.0


func _rival_comment(kind: String) -> void:
	var best: Racer = null
	var best_gap := 1e9
	for i in range(1, racers.size()):
		var g := absf(racers[i].dist - player.dist)
		if g < best_gap:
			best_gap = g
			best = racers[i]
	if best != null and best_gap < 60.0:
		_say(best, kind)


func _update_chase_camera(delta: float) -> void:
	var tr := track.transform_at(player.dist, player.lane * 0.6)
	var behind := tr.origin + tr.basis.z * 3.4 + Vector3.UP * 1.75
	camera.global_position = camera.global_position.lerp(behind, 1.0 - exp(-delta * 10.0))
	var look := tr.origin - tr.basis.z * 4.0 + Vector3.UP * 1.15
	camera.look_at(look, Vector3.UP)
	var target_fov := 62.0 + player.speed * 0.6 + (6.0 if player.boost_t > 0.0 else 0.0)
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-delta * 3.0))


# ---------------------------------------------------------------- rider viewer

func _build_turntable() -> void:
	turntable = Node3D.new()
	turntable.position = VIEW_POS
	turntable.visible = false
	add_child(turntable)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.6
	cm.bottom_radius = 1.7
	cm.height = 0.12
	cm.radial_segments = 48
	disc.mesh = cm
	disc.position.y = -0.06
	disc.material_override = Rider.toon_material(Color(0.16, 0.14, 0.18), false)
	turntable.add_child(disc)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.6
	tm.outer_radius = 1.66
	tm.rings = 64
	ring.mesh = tm
	var neon := StandardMaterial3D.new()
	neon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	neon.albedo_color = Color(1.6, 0.4, 1.0)
	ring.material_override = neon
	turntable.add_child(ring)
	var fill := OmniLight3D.new()
	fill.position = Vector3(1.5, 2.5, 2.5)
	fill.omni_range = 8.0
	fill.light_energy = 0.8
	turntable.add_child(fill)


func _view_list() -> Array:
	var list: Array = [player]
	list.append_array(roster)
	return list


func _open_viewer() -> void:
	state = State.VIEWER
	cadence.use_sim = false
	turntable.visible = true
	hud.show_screen("viewer")
	_view_select(view_idx)


func _view_select(i: int) -> void:
	var list := _view_list()
	_place_racers_on_grid()   # put everyone back first
	for r: Racer in list:
		r.model.visible = true
	view_idx = posmod(i, list.size())
	var r: Racer = list[view_idx]
	r.model.transform = Transform3D(Basis.IDENTITY, VIEW_POS)
	if r.model.name_tag != null:
		r.model.name_tag.visible = false
	r.model.bubble.visible = false
	var cfg: Dictionary = PLAYER_CFG if r.is_player else RIVALS[view_idx - 1]
	var bike: String = BIKE_NAMES.get(str(cfg.get("mech", "art")), "MECH")
	hud.set_viewer_info(r.name, bike, view_pedal, str(cfg.get("crew", "")))


func _close_viewer() -> void:
	turntable.visible = false
	_pick_field()
	_place_racers_on_grid()
	_go_menu()


func _update_viewer(delta: float) -> void:
	var r: Racer = _view_list()[view_idx]
	r.model.transform = Transform3D(Basis.IDENTITY, VIEW_POS)
	var rpm := 70.0 if view_pedal else 0.0
	r.model.animate(delta, 0.0, rpm, 0.0, 0.0, 0.0)
	_view_idle += delta
	if _view_idle > 3.0:
		view_yaw += delta * 0.25   # slow auto-spin when left alone
	var target := VIEW_POS + Vector3(0, 0.95, 0)
	var dir := Vector3(sin(view_yaw) * cos(view_pitch), sin(view_pitch), cos(view_yaw) * cos(view_pitch))
	camera.global_position = target + dir * view_dist
	camera.look_at(target, Vector3.UP)
	camera.fov = 45.0


# ---------------------------------------------------------------- track select (v0.47)

func _make_track() -> void:
	track = HarbourTrack.new() if track_idx == 0 else MarketTrack.new()
	add_child(track)
	track.build()
	var before := get_children()
	track.setup_environment(self)
	_env_nodes.clear()
	for n in get_children():
		if not before.has(n):
			_env_nodes.append(n)


func _next_track() -> void:
	if state != State.MENU:
		return
	track_idx = (track_idx + 1) % TRACK_NAMES.size()
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("game", "track", track_idx)
	cfg.save(SETTINGS)
	for n in _env_nodes:
		n.queue_free()
	track.queue_free()
	_make_track()
	for r: Racer in racers:
		r.model.wet = track.wet
	hud.set_menu_subtitle("HARBOUR CITY · %s" % track.track_name)
	_place_racers_on_grid()
	_update_camera_menu(0.0)
