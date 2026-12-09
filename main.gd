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

enum State { SPLASH, MENU, COUNTDOWN, RACE, FINISHED, RESULTS }

const PLAYER_CFG := {
	"frame": Color(0.82, 0.62, 0.26), "accent": Color(0.55, 0.22, 0.14),
	"jacket": Color(0.86, 0.16, 0.16), "pants": Color(0.16, 0.44, 0.54),
	"hair": Color(0.36, 0.2, 0.1), "hair_style": "puffy", "plate": "KEEP\nROLLING", "character": "rider", "mech": "sakura",
}

const RIVALS := [
	{
		"name": "JETT", "paint": Color(0.16, 0.16, 0.18), "base_rpm": 87.0, "plate": "1", "mech": "mono", "character": "biker", "char_height": 1.7,
		"frame": Color(0.78, 0.72, 0.55), "accent": Color(0.75, 0.15, 0.15), "jacket": Color(0.1, 0.1, 0.12),
		"pants": Color(0.2, 0.2, 0.25), "hair": Color(0.92, 0.92, 0.95), "hair_style": "bob", "tag": Color(0.92, 0.92, 1.0),
		"lines": {
			"start": ["Front row's mine. Always."], "passes_you": ["Keep up, rookie."],
			"you_pass": ["...Cute."], "wobble": ["Gravity's undefeated."], "final": ["See you at the podium. From the top."],
		},
	},
	{
		"name": "KNUCKS", "paint": Color(0.34, 0.4, 0.24), "base_rpm": 86.0, "plate": "2", "mech": "apoc", "character": "nomad", "char_height": 1.78,
		"frame": Color(0.7, 0.55, 0.25), "accent": Color(0.2, 0.2, 0.2), "jacket": Color(0.3, 0.42, 0.22),
		"pants": Color(0.28, 0.25, 0.2), "hair": Color(0.95, 0.82, 0.3), "hair_style": "spiky", "tag": Color(0.7, 1.0, 0.35),
		"lines": {
			"start": ["You're eating MY dust today!"], "passes_you": ["Out the way!", "Coming through, slowpoke!"],
			"you_pass": ["HEY! That's my line!"], "wobble": ["HAHA! Wobble wobble!"], "final": ["Final lap! Full steam!"],
		},
	},
	{
		"name": "PIXIE", "paint": Color(0.62, 0.3, 0.38), "base_rpm": 84.0, "plate": "77", "mech": "bunny", "character": "bunnygirl", "char_height": 1.65,
		"frame": Color(0.8, 0.45, 0.4), "accent": Color(0.95, 0.35, 0.6), "jacket": Color(0.12, 0.1, 0.14),
		"pants": Color(0.85, 0.4, 0.6), "hair": Color(1.0, 0.5, 0.75), "hair_style": "twin", "tag": Color(1.0, 0.55, 0.8),
		"lines": {
			"start": ["No rules, just roads!"], "passes_you": ["Bye-eee!"],
			"you_pass": ["Ooh, sneaky!"], "wobble": ["Puddle got ya?"], "final": ["Last lap, make it weird!"],
		},
	},
	{
		"name": "DIESEL", "paint": Color(0.6, 0.36, 0.18), "base_rpm": 81.0, "plate": "8", "mech": "viking", "character": "warrior", "char_height": 1.85,
		"frame": Color(0.5, 0.4, 0.3), "accent": Color(0.85, 0.5, 0.15), "jacket": Color(0.45, 0.28, 0.16),
		"pants": Color(0.2, 0.22, 0.3), "hair": Color(0.15, 0.12, 0.1), "hair_style": "buzz", "tag": Color(1.0, 0.65, 0.3),
		"lines": {
			"start": ["Hmph. Don't scratch my boiler."], "passes_you": ["Make way."],
			"you_pass": ["...Not bad, kid."], "wobble": ["Grip the seat, not your nerves."], "final": ["Pressure's up."],
		},
	},
	{
		"name": "MIKA", "paint": Color(0.24, 0.47, 0.5), "base_rpm": 83.0, "plate": "5", "mech": "koi", "character": "traveler", "char_height": 1.75,
		"frame": Color(0.75, 0.7, 0.6), "accent": Color(0.3, 0.75, 0.8), "jacket": Color(0.15, 0.55, 0.6),
		"pants": Color(0.9, 0.9, 0.92), "hair": Color(0.6, 0.35, 0.85), "hair_style": "puffy", "tag": Color(0.5, 0.95, 1.0),
		"lines": {
			"start": ["Good luck everyone!"], "passes_you": ["Sorry! Passing on your left!"],
			"you_pass": ["Great line!"], "wobble": ["Oh! Are you okay?"], "final": ["Final lap, let's go!"],
		},
	},
	{
		"name": "BEAN", "paint": Color(0.74, 0.6, 0.24), "base_rpm": 77.0, "plate": "99",
		"frame": Color(0.65, 0.6, 0.45), "accent": Color(0.4, 0.6, 0.25), "jacket": Color(0.95, 0.8, 0.25),
		"pants": Color(0.3, 0.35, 0.6), "hair": Color(0.95, 0.5, 0.15), "hair_style": "beanie", "tag": Color(1.0, 0.9, 0.35),
		"lines": {
			"start": ["Is it supposed to hiss like that?"], "passes_you": ["Wait, I'm winning?!"],
			"you_pass": ["Aw, beans."], "wobble": ["Me too! Me too!"], "final": ["Is it over yet?!"],
		},
	},
	{
		"name": "RAZ", "paint": Color(0.2, 0.27, 0.45), "base_rpm": 85.0, "plate": "7",
		"frame": Color(0.55, 0.5, 0.55), "accent": Color(0.95, 0.75, 0.2), "jacket": Color(0.8, 0.12, 0.15),
		"pants": Color(0.12, 0.12, 0.14), "hair": Color(0.2, 0.45, 0.95), "hair_style": "mohawk", "tag": Color(0.45, 0.65, 1.0),
		"lines": {
			"start": ["Hope your mech's insured."], "passes_you": ["Too slow! Too SLOW!"],
			"you_pass": ["Enjoy it. It won't last."], "wobble": ["Ha! Wobble-cycle!"], "final": ["Last lap, last chance!"],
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
var _autotest := false


func _ready() -> void:
	randomize()
	DisplayServer.screen_set_keep_on(true)
	_autotest = "--autotest" in OS.get_cmdline_user_args()

	track = HarbourTrack.new()
	add_child(track)
	track.build()
	track.setup_environment(self)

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
	hud.start_pressed.connect(_on_start)
	hud.scan_pressed.connect(func(): cadence.request_scan())
	hud.device_chosen.connect(func(addr: String, nm: String): cadence.connect_to(addr, nm))
	hud.again_pressed.connect(func(): _on_start(test_mode))
	hud.menu_pressed.connect(_go_menu)
	hud.quit_pressed.connect(_go_menu)
	hud.pedal_changed.connect(func(down: bool): cadence.sim_hold = down)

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
		var flail := 0.0
		var wob := 0.0
		if r.is_player:
			wob = clampf((55.0 - flow) / 55.0, 0.0, 1.0) * 0.8
		if r.stumble_t > 0.0:
			wob = 1.6
			flail = 1.0
		var lean := clampf(track.curvature_at(r.dist) * r.speed * r.speed * 0.22, -0.45, 0.45)
		r.model.transform = track.transform_at(r.dist, r.lane)
		r.model.animate(delta, r.speed, r.rpm, lean, wob, flail, r.boost_t > 0.0)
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
	hud.set_speed_fx(clampf((player.speed - 6.0) / 6.0, 0.0, 1.0) + (0.4 if player.boost_t > 0.0 else 0.0))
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
