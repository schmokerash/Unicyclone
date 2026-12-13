class_name HarbourTrack
extends Track

## Harbour City — Dockside Run. Rain-wet quays, warehouses, container yards, cranes,
## a cargo ship, a rail bridge with a passing train, and graffiti.

const QUAY_W := 46.0   # concrete from road centre to the quay wall

const WAREHOUSE_COLS := [
	Color(0.62, 0.27, 0.18), Color(0.3, 0.5, 0.52), Color(0.55, 0.33, 0.25),
	Color(0.6, 0.58, 0.55), Color(0.75, 0.58, 0.25), Color(0.27, 0.34, 0.46),
]
const CONTAINER_COLS := [
	Color(0.86, 0.42, 0.15), Color(0.18, 0.36, 0.62), Color(0.24, 0.5, 0.33),
	Color(0.72, 0.18, 0.15), Color(0.2, 0.55, 0.58), Color(0.92, 0.72, 0.2), Color(0.55, 0.56, 0.58),
]
const GRAFFITI := [
	"SAME KIDS\nROUGHER ROADS", "RUST BELONGS\nTO DREAMERS", "KEEP\nROLLING", "NO RULES\nJUST ROADS",
	"BUILT BY\nHANDS", "HIGHER FURTHER\nDIRTIER", "PEOPLE\nMACHINES\nTOMORROW", "RIDE\nWEIRD",
	"SMALL WHEELS\nBIG DREAMS", "TEENS GEARS\nNO LIMITS",
]
const SPRAY_COLS := [
	Color(0.15, 0.15, 0.18), Color(0.95, 0.95, 0.92), Color(1.0, 0.35, 0.6),
	Color(0.2, 0.85, 0.95), Color(1.0, 0.82, 0.2),
]

var water_y := 0.0
var blimp: Node3D
var train: Node3D
var _blimp_t := 0.0
var _train_t := 0.0
var _bridge_d := 0.0
var _graffiti_used := 0
var _scrapkings := 0
# v0.44 props (Ash's models). Own RNG so adding props never reshuffles the scenery layout.
var _prop_rng := RandomNumberGenerator.new()
var _props := {}            # key -> Array of Transform3D, flushed as MultiMeshes in _props_flush()
var _prop_cache := {}
var _fires: Array[OmniLight3D] = []
var _fire_t := 0.0
var _shops := 0
# Ash's painted warehouses (v0.45): bay art on the long walls, numbered gable on the ends.
# ratio = wall height / depth that keeps the gable undistorted; R = roof rise / wall height;
# vE / vA = gable art rows (0 top .. 1 bottom) of the eaves line and the ridge apex.
const SHED_STYLES := {
	"teal": {"bay": "res://wh_teal_bay.jpg", "aspect": 1.0, "end": "res://wh_teal_end.jpg", "ratio": 0.624, "R": 0.277, "vE": 0.2186, "vA": 0.003},
	"concrete": {"bay": "res://wh_concrete_bay.jpg", "aspect": 0.812, "end": "res://wh_concrete_end.jpg", "ratio": 0.578, "R": 0.344, "vE": 0.2575, "vA": 0.003},
	"brick": {"bay": "res://wh_brick_bay.jpg", "aspect": 1.0, "end": "res://wh_brick_end.jpg", "ratio": 0.5256, "R": 0.4817, "vE": 0.326, "vA": 0.003},
}
var _sheds := {"teal": [], "concrete": [], "brick": []}
var _shed_cols := {"teal": [], "concrete": [], "brick": []}
var _train_len := 60.0
var _blocks: Array = []      # unit-cube transforms of containers, sheds and shops (v0.46: billboard clearance)
# Ash's shop fronts (v0.38): [texture, width / height]
# [texture, width / height, fraction of the art's height that is solid wall (the rest is roof/sky cut-out)]
const SHOPS := [
	["res://shop_arcade.jpg", 1.990, 1.0], ["res://shop_noodle.jpg", 1.108, 1.0],
	["res://shop_inkiron.jpg", 1.882, 1.0], ["res://shop_pawn.jpg", 1.786, 1.0],
]

# Ash's generated signage and decals (v0.27). Small pieces live in one atlas (deco_atlas.png,
# rects in DecoAtlas) and are merged into two meshes: one for walls, one for road stains.
const DECO_TINT := Color(1.0, 0.86, 0.76)      # sit the flat art in the golden-hour light
var _deco_wall: SurfaceTool
var deco_tint := DECO_TINT        ## per-track light tint for flat art (MarketTrack uses daylight)
var _deco_road: SurfaceTool


func _init() -> void:
	track_name = "DOCKSIDE RUN"
	wet = 1.0


func _shape(th: float) -> Vector3:
	var r := 128.0 + 36.0 * sin(3.0 * th + 0.4) + 10.0 * sin(5.0 * th + 1.0)
	return Vector3(cos(th) * r * 1.35, 1.0 * sin(2.0 * th + 0.3), sin(th) * r)


func setup_environment(parent: Node) -> DirectionalLight3D:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://harbour_sky.gdshader")
	sky_mat.set_shader_parameter("pano", load("res://harbour_sky.jpg"))
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.61, 0.35, 0.2)   # matches the painted horizon haze
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.74, 0.5)   # low golden-hour sun
	sun.light_energy = 1.45
	sun.rotation = Vector3(deg_to_rad(-16.0), deg_to_rad(140.0), 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	parent.add_child(sun)
	return sun


func _dress() -> void:
	water_y = min_y - 2.5
	_prop_rng.seed = 4242
	_build_water()
	_build_docks()
	_build_yards()
	_build_cranes()
	_build_ship()
	_build_bridge()
	_build_barriers()
	_build_poles()
	_build_start_area()
	_build_billboards()
	_build_far_ships()
	_build_road_stains()
	_deco_flush()
	_build_lamps()
	_props_flush()
	# 3D skyline removed in v0.25: the painted sky panorama has its own skyline.
	# blimp removed in v0.31


# ---------------------------------------------------------------- ground + water

func _build_water() -> void:
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4000, 4000)
	w.mesh = pm
	w.position = Vector3(0, water_y, 0)
	var wm := _shader_mat("res://water.gdshader")
	wm.set_shader_parameter("deep", Color(0.16, 0.09, 0.1))
	wm.set_shader_parameter("shallow", Color(0.34, 0.17, 0.14))
	wm.set_shader_parameter("glint", Color(1.0, 0.78, 0.5))
	w.material_override = wm
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)


func _build_docks() -> void:
	var road := _shader_mat("res://road.gdshader")
	road.set_shader_parameter("asphalt", Color(0.2, 0.2, 0.23))
	road.set_shader_parameter("line_color", Color(0.95, 0.88, 0.55))
	road.set_shader_parameter("curb_a", Color(0.92, 0.92, 0.9))
	road.set_shader_parameter("curb_b", Color(0.95, 0.55, 0.12))
	road.set_shader_parameter("puddles", 0.75)
	road.set_shader_parameter("asphalt_tex", load("res://tex_asphalt.jpg"))
	road.set_shader_parameter("use_tex", true)
	var half := ROAD_W * 0.5
	_ribbon(-half, half, 0.02, 0.02, road, true)
	var kerb := _ground("res://tex_concrete.jpg", 4.0, Color(1.0, 1.0, 1.0))
	_ribbon(half, half + WALK_W, 0.16, 0.16, kerb)
	_ribbon(-half - WALK_W, -half, 0.16, 0.16, kerb)
	var quay := _ground("res://tex_concrete.jpg", 6.5, Color(0.86, 0.85, 0.83))
	_ribbon(half + WALK_W, QUAY_W, 0.1, 0.1, quay)
	_ribbon(-QUAY_W, -half - WALK_W, 0.1, 0.1, quay)
	var wall := _ground("res://tex_concrete.jpg", 5.0, Color(0.6, 0.6, 0.62))
	_skirt(QUAY_W, water_y - 2.0, wall)
	_skirt(-QUAY_W, water_y - 2.0, wall)
	# yellow quay-edge line
	var edge := Rider.toon_material(Color(0.95, 0.78, 0.15), false)
	_ribbon(QUAY_W - 0.6, QUAY_W, 0.12, 0.12, edge)
	_ribbon(-QUAY_W, -QUAY_W + 0.6, 0.12, 0.12, edge)


# ---------------------------------------------------------------- warehouses + containers

func _build_yards() -> void:
	var sheds_x: Array = []
	var sheds_c: Array = []
	var brick_x: Array = []
	var brick_c: Array = []
	var box_x: Array = []
	var box_c: Array = []
	var barrel_x: Array = []
	var barrel_c: Array = []
	var d := 40.0
	while d < length - 30.0:
		var chunk := _rng.randf_range(26.0, 38.0)
		var mid := d + chunk * 0.5
		var c := pos_at(mid)
		var f := forward_at(mid)
		var r := right_at(mid)
		for side: float in [-1.0, 1.0]:
			if absf(mid - _bridge_guess()) < 25.0:
				continue
			var roll := _rng.randf()
			if roll < 0.5 and _shops < SHOPS.size() and _rng.randf() < 0.4 and _build_shop(c, r * side, f):
				continue
			if roll < 0.5:
				# Warehouse shed running along the road
				var w := chunk - 4.0
				var dep := _rng.randf_range(14.0, 22.0)
				var h := _rng.randf_range(8.0, 15.0)
				var roll_s := _prop_rng.randf()
				var style := "brick" if roll_s < 0.35 else ("teal" if roll_s < 0.7 else "concrete")
				h = clampf(dep * float(SHED_STYLES[style]["ratio"]), 7.5, 15.0)
				var off := ROAD_W * 0.5 + WALK_W + 2.0 + dep * 0.5 + _rng.randf_range(0.0, 3.0)
				var p := c + r * side * off
				var rad := ROAD_W * 0.5 + WALK_W + 0.5 + dep * 0.5
				if not (_clear_of_track(p, rad) and _clear_of_track(p + f * w * 0.5, rad) and _clear_of_track(p - f * w * 0.5, rad)):
					continue
				var b := _scaled(Basis.looking_at(f, Vector3.UP), Vector3(dep, h, w))
				_rng.randi()                                   # (was the shed colour) keeps the layout sequence
				if _rng.randf() < 0.35:
					_rng.randf(); _rng.randf(); _rng.randf()
				(_sheds[style] as Array).append(Transform3D(b, Vector3(p.x, c.y + 0.1 + h * 0.5, p.z)))
				_blocks.append((_sheds[style] as Array).back())
				(_shed_cols[style] as Array).append(Color(_prop_rng.randf(), 0, 0))
				_shed_decals(c, r * side, f, off - dep * 0.5, h, w, mid / length)
				_shed_props(c, r * side, f, off - dep * 0.5, Vector3(p.x, c.y + 0.1, p.z), h, w, dep, h * float(SHED_STYLES[style]["R"]))
			elif roll < 0.85:
				# Container yard: 2 rows of stacks
				if _prop_rng.randf() < 0.4:
					var fp := c + r * side * (ROAD_W * 0.5 + WALK_W + 1.2) + f * _prop_rng.randf_range(-chunk * 0.3, chunk * 0.3)
					if _clear_of_track(fp, ROAD_W * 0.5 + WALK_W + 0.4):
						_put("forklift", Transform3D(Basis.looking_at(f * (1.0 if _prop_rng.randf() < 0.5 else -1.0), Vector3.UP), Vector3(fp.x, c.y + 0.1, fp.z)))
				var cols := int((chunk - 4.0) / 6.6)
				for col in cols:
					for row in 2:
						var off := ROAD_W * 0.5 + WALK_W + 4.0 + row * 3.0
						var along := col * 6.6 - (chunk - 4.0) * 0.5 + 3.3
						var p := c + r * side * off + f * along
						if not _clear_of_track(p, ROAD_W * 0.5 + WALK_W + 2.0):
							continue
						var stack := _rng.randi_range(1, 3)
						var yaw := _rng.randf_range(-0.04, 0.04)
						for lvl in stack:
							var b := _scaled(Basis.looking_at(f, Vector3.UP).rotated(Vector3.UP, yaw), Vector3(2.44, 2.6, 6.06))
							box_x.append(Transform3D(b, Vector3(p.x, c.y + 0.1 + 1.3 + lvl * 2.6, p.z)))
							_blocks.append(box_x.back())
							box_c.append(CONTAINER_COLS[_rng.randi() % CONTAINER_COLS.size()])
			else:
				# Empty lot: barrels and junk
				for k in _rng.randi_range(5, 10):
					var off := ROAD_W * 0.5 + WALK_W + _rng.randf_range(2.0, 14.0)
					var p := c + r * side * off + f * _rng.randf_range(-chunk * 0.4, chunk * 0.4)
					if not _clear_of_track(p, ROAD_W * 0.5 + WALK_W + 0.8):
						continue
					var bb := Basis(Vector3.UP, _rng.randf() * TAU)
					_rng.randi()   # (was the barrel colour) keeps the layout sequence
					var gp := Vector3(p.x, c.y + 0.1, p.z)
					if _prop_rng.randf() < 0.2:
						# tipped over, lying on its side
						_put("drum%d" % _prop_rng.randi_range(0, 3), Transform3D(bb * Basis(Vector3.RIGHT, PI / 2), gp + Vector3(0, 0.3, 0)))
					else:
						_put("drum%d" % _prop_rng.randi_range(0, 3), Transform3D(bb, gp))
				_lot_props(c, r * side, f, chunk)
		d += chunk
	for st: String in SHED_STYLES:
		if not (_sheds[st] as Array).is_empty():
			var mm := _multimesh(_shed_mesh(st), null, _sheds[st], _shed_cols[st])
			mm.material_override = null
	var shed_mat := _shader_mat("res://warehouse.gdshader")
	shed_mat.set_shader_parameter("wall_tex", load("res://tex_corrugated.jpg"))
	shed_mat.set_shader_parameter("door_tex", load("res://tex_shutter.jpg"))
	shed_mat.set_shader_parameter("roof_tex", load("res://tex_corrugated.jpg"))
	if not sheds_x.is_empty():
		_multimesh(BoxMesh.new(), shed_mat, sheds_x, sheds_c)
	var brick_mat := _shader_mat("res://warehouse.gdshader")
	brick_mat.set_shader_parameter("wall_tex", load("res://tex_brick.jpg"))
	brick_mat.set_shader_parameter("door_tex", load("res://tex_shutter.jpg"))
	brick_mat.set_shader_parameter("roof_tex", load("res://tex_corrugated.jpg"))
	brick_mat.set_shader_parameter("tint", 0.0)
	brick_mat.set_shader_parameter("tile", 6.5)
	if not brick_x.is_empty():
		_multimesh(BoxMesh.new(), brick_mat, brick_x, brick_c)
	# v0.44: a quarter of the containers use Ash's textured container model (same unit-cube transforms)
	var keep_x: Array = []
	var keep_c: Array = []
	for bi in box_x.size():
		if _prop_rng.randf() < 0.25:
			_put("container", box_x[bi])
		else:
			keep_x.append(box_x[bi])
			keep_c.append(box_c[bi])
	box_x = keep_x
	box_c = keep_c
	var box_mat := _shader_mat("res://warehouse.gdshader")
	box_mat.set_shader_parameter("doors", false)
	box_mat.set_shader_parameter("wall_tex", load("res://tex_container.jpg"))
	box_mat.set_shader_parameter("roof_tex", load("res://tex_container.jpg"))
	box_mat.set_shader_parameter("tile", 2.6)
	_multimesh(BoxMesh.new(), box_mat, box_x, box_c)


func _graffiti(c: Vector3, away: Vector3, f: Vector3, face_off: float, h: float) -> void:
	if _graffiti_used >= 14:
		return
	var text: String = GRAFFITI[_graffiti_used % GRAFFITI.size()]
	_graffiti_used += 1
	var l := Label3D.new()
	l.text = text
	l.font_size = 110
	l.pixel_size = 0.022
	l.outline_size = 26
	var col: Color = SPRAY_COLS[_rng.randi() % SPRAY_COLS.size()]
	l.modulate = col
	l.outline_modulate = Color(0.05, 0.05, 0.07) if col.get_luminance() > 0.4 else Color(0.95, 0.95, 0.95)
	l.shaded = true
	l.double_sided = false
	l.line_spacing = -18.0
	add_child(l)
	var p := c + away * (face_off - 0.08) + Vector3(0, minf(h * 0.5, 4.5) + 0.4, 0)
	l.global_transform = Transform3D(Basis.looking_at(away, Vector3.UP), p)
	l.rotate_object_local(Vector3.FORWARD, _rng.randf_range(-0.06, 0.06))


func _bridge_guess() -> float:
	return length * 0.3


# ---------------------------------------------------------------- cranes + ship

func _build_cranes() -> void:
	var crane_scene: PackedScene = load("res://dock_crane.glb")
	var yellow := _steel(Color(1.0, 1.0, 1.0), 2.5)
	yellow.set_shader_parameter("tex", load("res://tex_yellowsteel.jpg"))
	var count := 6
	for i in count:
		var d := length * (float(i) + 0.15) / float(count)
		var c := pos_at(d)
		var r := right_at(d)
		var out := outward_at(d)
		var side := 1.0 if r.dot(out) > 0.0 else -1.0
		var base := c + r * side * (QUAY_W - 7.0)
		if not _clear_of_track(base, ROAD_W * 0.5 + WALK_W + 7.0):
			continue
		var crane := Node3D.new()
		crane.transform = Transform3D(Basis.looking_at(r * side, Vector3.UP), base)
		add_child(crane)
		# v0.43: Ash's 40 t lattice dock crane, scaled to ~35 m, chipped yellow paint; jib out over the water
		var m: Node3D = crane_scene.instantiate()
		m.scale = Vector3.ONE * (35.0 / 818.0)
		m.rotation = Vector3(0, PI + _rng.randf_range(-0.25, 0.25), 0)
		m.position = Vector3(0, 417.5 * 35.0 / 818.0, 0)
		crane.add_child(m)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = yellow
		_rng.randf_range(0.0, 8.0)   # keep the random sequence (scenery layout) unchanged
		for wz: float in [-13.0, 13.0]:
			if _prop_rng.randf() < 0.6:
				var wp := c + r * side * (QUAY_W - 2.6) + forward_at(d) * wz
				_put("winch", Transform3D(Basis.looking_at(r * side, Vector3.UP), Vector3(wp.x, c.y + 0.1, wp.z)))


func _build_ship() -> void:
	# Find the furthest-out point of the circuit and moor the ship there.
	var best_d := 0.0
	var best_r := 0.0
	var d := 0.0
	while d < length:
		var p := pos_at(d)
		var rr := Vector2(p.x, p.z).length()
		if rr > best_r:
			best_r = rr
			best_d = d
		d += 5.0
	var c := pos_at(best_d)
	var f := forward_at(best_d)
	var out := outward_at(best_d)
	var root := Node3D.new()
	root.transform = Transform3D(Basis.looking_at(f, Vector3.UP), Vector3(c.x, water_y, c.z) + out * (QUAY_W + 22.0))
	add_child(root)
	var hull := _steel(Color(0.36, 0.38, 0.42), 6.0)
	var red := _steel(Color(0.85, 0.42, 0.36), 6.0)
	var white := _ground("res://tex_corrugated.jpg", 6.0, Color(1.0, 1.0, 1.0))
	_box(root, Vector3(22.0, 5.0, 120.0), Vector3(0, 1.0, 0), red)
	_box(root, Vector3(22.2, 9.0, 118.0), Vector3(0, 7.5, 0), hull)
	_box(root, Vector3(18.0, 16.0, 16.0), Vector3(0, 20.0, 46.0), white)
	_box(root, Vector3(20.0, 3.0, 18.0), Vector3(0, 29.5, 46.0), white)
	var funnel := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.6
	cm.bottom_radius = 3.0
	cm.height = 9.0
	funnel.mesh = cm
	funnel.material_override = red
	funnel.position = Vector3(0, 34.0, 50.0)
	root.add_child(funnel)
	for k in 6:
		var col: Color = CONTAINER_COLS[(k * 3) % CONTAINER_COLS.size()]
		_box(root, Vector3(18.0, 5.2 + (k % 3) * 2.6, 12.0), Vector3(0, 14.6 + (k % 3) * 1.3, -44.0 + k * 13.5), Rider.toon_material(col, false))


# ---------------------------------------------------------------- rail bridge + train

func _build_bridge() -> void:
	_bridge_d = _bridge_guess()
	var c := pos_at(_bridge_d)
	var f := forward_at(_bridge_d)
	var r := right_at(_bridge_d)
	var steel := _steel(Color(0.75, 0.62, 0.56))
	var dark := _steel(Color(0.32, 0.3, 0.3))
	var root := Node3D.new()
	root.transform = Transform3D(Basis.looking_at(r, Vector3.UP), c)
	add_child(root)
	var deck_y := 9.5
	_box(root, Vector3(8.0, 1.2, 250.0), Vector3(0, deck_y, 0), dark)
	for sx: float in [-4.0, 4.0]:
		_box(root, Vector3(0.6, 0.8, 250.0), Vector3(sx, deck_y + 3.6, 0), steel)
		var z := -124.0
		while z <= 124.0:
			_box(root, Vector3(0.5, 3.6, 0.5), Vector3(sx, deck_y + 1.8, z), steel)
			z += 5.0
	for off: float in [-(ROAD_W * 0.5 + 3.0), ROAD_W * 0.5 + 3.0, -32.0, 32.0, -58.0, 58.0]:
		var p := c + r * off
		if absf(off) > ROAD_W and not _clear_of_track(p, ROAD_W * 0.5 + 2.0):
			continue
		var h := deck_y - (water_y - c.y) + 1.0
		_box(root, Vector3(2.4, h, 2.4), Vector3(0, deck_y - h * 0.5, -off), steel)

	# Train (v0.45): Ash's painted loco, boxcars and tankers. Each wagon is two cut-out side
	# cards round a dark core box; boxcars get painted end cards too.
	train = Node3D.new()
	root.add_child(train)
	var deck_top := deck_y + 0.6
	var cars := [["res://train_loco.png", 19.0], ["res://train_boxcar.png", 17.0], ["res://train_tanker.png", 17.0],
		["res://train_boxcar.png", 17.0], ["res://train_tanker.png", 17.0]]
	var core := Rider.toon_material(Color(0.1, 0.09, 0.09), false)
	var end_tex: Texture2D = load("res://train_end.png")
	var end_mat := _card_mat("res://train_end.png")
	var tz := 0.0
	for car_spec: Array in cars:
		var path: String = car_spec[0]
		var tex: Texture2D = load(path)
		var cl: float = car_spec[1]
		var ch := cl * float(tex.get_height()) / float(tex.get_width())
		var car := Node3D.new()
		car.position = Vector3(0, deck_top, tz - cl * 0.5)
		train.add_child(car)
		var mat := _card_mat(path)
		for sx: float in [-1.0, 1.0]:
			_card(car, mat, Vector2(cl, ch), Transform3D(Basis(Vector3.UP, sx * PI / 2.0), Vector3(sx * 1.5, ch * 0.5, 0)))
		var lo := 0.26 * ch
		var hi := (0.78 if path.ends_with("tanker.png") else 0.9) * ch
		_box(car, Vector3(2.9, hi - lo, cl * 0.92), Vector3(0, (lo + hi) * 0.5, 0), core)
		if path.ends_with("boxcar.png"):
			var eh := 3.0 * float(end_tex.get_height()) / float(end_tex.get_width())
			for sz: float in [-1.0, 1.0]:
				_card(car, end_mat, Vector2(3.0, eh), Transform3D(Basis(Vector3.UP, 0.0 if sz > 0.0 else PI), Vector3(0, eh * 0.5, sz * (cl * 0.5 - 0.25))))
		tz -= cl + 1.2
	_train_len = -tz
	train.position.z = 200.0


# ---------------------------------------------------------------- barriers, poles

func _build_barriers() -> void:
	var jx: Array = []
	var jc: Array = []
	var cx: Array = []
	var cc: Array = []
	var cone_x: Array = []
	var cone_c: Array = []
	var d := 0.0
	var i := 0
	while d < length:
		var k := curvature_at(d)
		if absf(k) > 0.009 and (d > 40.0 and d < length - 30.0):
			var side := 1.0 if k > 0.0 else -1.0   # outside of the corner
			var c := pos_at(d)
			var f := forward_at(d)
			var r := right_at(d)
			var p := c + r * side * (ROAD_W * 0.5 + 0.7)
			jx.append(Transform3D(_scaled(Basis.looking_at(f, Vector3.UP), Vector3(0.6, 0.9, 2.9)), p + Vector3(0, 0.6, 0)))
			jc.append(Color(0.95, 0.5, 0.12) if i % 2 == 0 else Color(0.92, 0.92, 0.9))
			if i % 2 == 0:
				var q := c + r * side * (ROAD_W * 0.5 + 2.4) + Vector3(0, 1.3, 0)
				cx.append(Transform3D(Basis.looking_at(r * side, Vector3.UP), q))
				cc.append(Color.WHITE)
			if _rng.randf() < 0.12:
				var cp := c + r * side * (ROAD_W * 0.5 + _rng.randf_range(1.5, 4.0)) + f * _rng.randf_range(-1.0, 1.0)
				cone_x.append(Transform3D(Basis.IDENTITY, cp + Vector3(0, 0.45, 0)))
				cone_c.append(Color(1.0, 0.45, 0.1))
			i += 1
		d += 3.0
	# v0.44: Ash's orange plastic and worn concrete barriers alternate (unit-cube transforms as before)
	for bi in jx.size():
		_put("barrier_orange" if bi % 2 == 0 else "barrier_worn", jx[bi])
	var board := BoxMesh.new()
	board.size = Vector3(2.8, 1.0, 0.15)
	_multimesh(board, _shader_mat("res://chevron.gdshader"), cx, cc)
	for cx2: Transform3D in cone_x:
		_put("cone", Transform3D(Basis(Vector3.UP, _prop_rng.randf() * TAU), cx2.origin - Vector3(0, 0.3, 0)))


func _build_poles() -> void:
	var px: Array = []
	var pc: Array = []
	var crown_x: Array = []
	var bat_x: Array = []
	var flag_i := 0
	var d := 20.0
	var flip := 1.0
	while d < length:
		if absf(d - _bridge_d) > 15.0 and d > 45.0 and d < length - 45.0:
			var c := pos_at(d)
			var f := forward_at(d)
			var r := right_at(d)
			var base := c + r * flip * (ROAD_W * 0.5 + 3.6)
			var b := Basis.looking_at(f, Vector3.UP)
			px.append(Transform3D(_scaled(b, Vector3(0.3, 10.0, 0.3)), base + Vector3(0, 5.1, 0)))
			pc.append(Color(0.35, 0.27, 0.2))
			var to_road := -r * flip
			px.append(Transform3D(_scaled(Basis.looking_at(f, Vector3.UP), Vector3(2.8, 0.2, 0.2)), base + to_road * 1.3 + Vector3(0, 9.2, 0)))
			pc.append(Color(0.3, 0.24, 0.18))
			# Tattered flag hanging from the arm, facing the road. The vampire-teeth crew
			# owns the back half of the lap; the crown flies everywhere else.
			var frac := d / length
			var bat := (frac > 0.5 and frac < 0.8) or flag_i % 3 == 2
			# flag plane hangs under the arm (x = towards the road), facing riders coming along the road
			var fb := Basis(to_road, Vector3.UP, to_road.cross(Vector3.UP))
			var fh := 2.5 * (1.725 if bat else 1.98)
			(bat_x if bat else crown_x).append(Transform3D(fb, base + to_road * 1.5 + Vector3(0, 9.1 - fh * 0.5, 0)))
			flag_i += 1
		d += 26.0
		flip = -flip
	var pole_mat := _steel(Color(1.0, 1.0, 1.0), 2.0)
	pole_mat.set_shader_parameter("use_color", true)
	_multimesh(BoxMesh.new(), pole_mat, px, pc)
	for pair: Array in [["res://deco_flag_crown.png", crown_x], ["res://deco_flag_bat.png", bat_x]]:
		var tex: Texture2D = load(pair[0])
		var qm := QuadMesh.new()
		qm.size = Vector2(2.5, 2.5 * float(tex.get_height()) / float(tex.get_width()))
		var cols: Array = []
		for _i in (pair[1] as Array).size():
			cols.append(Color.WHITE)
		_multimesh(qm, _card_mat(pair[0], false, true), pair[1], cols)


# ---------------------------------------------------------------- start area

func _build_start_area() -> void:
	var f := forward_at(0.0)
	var r := right_at(0.0)
	var c := pos_at(0.0)
	var sb := Basis.looking_at(f, Vector3.UP)
	var rust := _steel(Color(0.8, 0.7, 0.66), 2.0)

	var gantry := Node3D.new()
	gantry.transform = Transform3D(sb, c)
	add_child(gantry)
	for side: float in [-1.0, 1.0]:
		_box(gantry, Vector3(0.7, 8.0, 0.7), Vector3(side * (ROAD_W * 0.5 + 0.9), 4.0, 0), rust)
	_box(gantry, Vector3(ROAD_W + 2.6, 1.8, 0.7), Vector3(0, 7.6, 0), Rider.toon_material(Color(0.12, 0.1, 0.1), false))
	var bw := 10.0
	var bh := bw * 662.0 / 1600.0
	_card(gantry, _card_mat("res://deco_banner_dockside.png"), Vector2(bw, bh), Transform3D(Basis.IDENTITY, Vector3(0, 8.5 - bh * 0.5, 0.42)))
	var back := _sign_label("FINISH", Color(1.0, 0.4, 0.6), 64)
	back.position = Vector3(0, 7.6, -0.4)
	back.rotation.y = PI
	gantry.add_child(back)

	# Vertical banner
	var pole_p := c - r * (ROAD_W * 0.5 + 7.0) + f * 18.0
	var banner := Node3D.new()
	banner.transform = Transform3D(Basis.looking_at(r, Vector3.UP).rotated(Vector3.UP, -0.5), pole_p)
	add_child(banner)
	_box(banner, Vector3(0.3, 12.0, 0.3), Vector3(-2.0, 6.0, 0), rust)
	var ft: Texture2D = load("res://deco_flag_crown.png")
	_card(banner, _card_mat("res://deco_flag_crown.png", false, true), Vector2(3.6, 3.6 * float(ft.get_height()) / float(ft.get_width())), Transform3D(Basis.IDENTITY, Vector3(0, 7.6, 0)))


# ---------------------------------------------------------------- skyline + blimp

func _build_skyline() -> void:
	var xforms: Array = []
	var colors: Array = []
	var stack_x: Array = []
	var stack_c: Array = []
	for i in 110:
		var a := TAU * float(i) / 110.0 + _rng.randf_range(-0.02, 0.02)
		var dist := _rng.randf_range(420.0, 580.0)
		var w := _rng.randf_range(16.0, 36.0)
		var h := _rng.randf_range(30.0, 120.0)
		if _rng.randf() < 0.18:
			h = _rng.randf_range(140.0, 210.0)
		var p := Vector3(cos(a) * dist * 1.35, water_y + h * 0.5, sin(a) * dist)
		xforms.append(Transform3D(_scaled(Basis(Vector3.UP, -a), Vector3(w, h, w)), p))
		colors.append(Color(0.34, 0.4, 0.5).lerp(Color(0.5, 0.46, 0.44), _rng.randf()))
		if _rng.randf() < 0.18:
			var sp := Vector3(cos(a + 0.02) * (dist - 30.0) * 1.35, water_y, sin(a + 0.02) * (dist - 30.0))
			var sh := _rng.randf_range(60.0, 110.0)
			stack_x.append(Transform3D(_scaled(Basis.IDENTITY, Vector3(6.0, sh, 6.0)), sp + Vector3(0, sh * 0.5, 0)))
			stack_c.append(Color(0.55, 0.35, 0.3))
	var mat := _shader_mat("res://building.gdshader")
	mat.set_shader_parameter("window_energy", 0.25)
	mat.set_shader_parameter("lit_ratio", 0.3)
	_multimesh(BoxMesh.new(), mat, xforms, colors)
	var stack := CylinderMesh.new()
	stack.top_radius = 0.4
	stack.bottom_radius = 0.5
	stack.height = 1.0
	_multimesh(stack, _vc_toon(), stack_x, stack_c)


func _build_blimp() -> void:
	blimp = Node3D.new()
	add_child(blimp)
	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 10.0
	cm.height = 52.0
	body.mesh = cm
	body.rotation = Vector3(PI / 2, 0, 0)
	body.material_override = Rider.toon_material(Color(0.88, 0.87, 0.84), true)
	blimp.add_child(body)
	var fin := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.0, 12.0, 8.0)
	fin.mesh = fm
	fin.position = Vector3(0, 6.0, 24.0)
	fin.material_override = Rider.toon_material(Color(0.25, 0.25, 0.28), false)
	blimp.add_child(fin)


func _process(delta: float) -> void:
	if not _fires.is_empty():
		_fire_t += delta
		for fi in _fires.size():
			var fl: OmniLight3D = _fires[fi]
			fl.light_energy = 1.6 + sin(_fire_t * 13.0 + fi * 1.7) * 0.35 + sin(_fire_t * 29.0 + fi) * 0.2
	if blimp != null:
		_blimp_t += delta * 0.02
		var p := Vector3(cos(_blimp_t) * 260.0, 90.0, sin(_blimp_t) * 190.0)
		var ahead := Vector3(cos(_blimp_t + 0.05) * 260.0, 90.0, sin(_blimp_t + 0.05) * 190.0)
		blimp.position = p
		blimp.look_at(ahead, Vector3.UP)
	if train != null:
		# Cross every ~26 s: 14 s crossing, then a pause off-screen.
		_train_t = fmod(_train_t + delta, 26.0)
		if _train_t < 14.0:
			train.position.z = lerpf(-124.0 + _train_len, 124.0, _train_t / 14.0)
			train.visible = true
		else:
			train.visible = false


# ---------------------------------------------------------------- signage + decals (v0.27)

func _card_mat(path: String, blend := false, double := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.albedo_color = deco_tint
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if blend:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	elif path.ends_with(".png"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
	if double:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _card(parent: Node3D, mat: Material, size: Vector2, xf: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = xf
	parent.add_child(mi)
	return mi


## Queue one atlas sprite as a quad. xf: origin = centre, basis z = facing direction,
## basis y = the sprite's "up". height in metres; width follows the sprite's aspect.
func _deco(name: String, xf: Transform3D, height: float, road := false) -> void:
	if not DecoAtlas.RECTS.has(name):
		return
	var rc: Array = DecoAtlas.RECTS[name]
	var w := height * float(rc[4]) / float(rc[5])
	var st := _deco_road if road else _deco_wall
	if st == null:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if road:
			_deco_road = st
		else:
			_deco_wall = st
	var x := xf.basis.x.normalized() * w * 0.5
	var y := xf.basis.y.normalized() * height * 0.5
	var o := xf.origin
	var corners := [o - x + y, o + x + y, o + x - y, o - x - y]
	var uvs := [Vector2(rc[0], rc[1]), Vector2(rc[2], rc[1]), Vector2(rc[2], rc[3]), Vector2(rc[0], rc[3])]
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(xf.basis.z.normalized())
		st.set_uv(uvs[k])
		st.add_vertex(corners[k])


func _deco_flush() -> void:
	for pair: Array in [[_deco_wall, false], [_deco_road, true]]:
		var st: SurfaceTool = pair[0]
		if st == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := _card_mat("res://deco_atlas.png", pair[1], true)
		if pair[1]:
			m.albedo_color = Color(0.9, 0.82, 0.78, 0.85)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Posters, crests, stencils, stickers and rust streaks on a warehouse wall facing the road.
## away points from the road into the wall; the wall face is face_off from the road centre.
func _shed_decals(c: Vector3, away: Vector3, f: Vector3, face_off: float, h: float, w: float, frac := 0.0) -> void:
	# Sprite basis: z faces the road (-away), y up, x = y cross z so the art is not mirrored.
	var zf := -away.normalized()
	var wall := Basis(Vector3.UP.cross(zf).normalized(), Vector3.UP, zf)
	var layer := 0.0
	var items: Array = []    # [name, along, y, height]
	# The vampire crew owns the back half of the lap (same stretch as the bat flags).
	var bat_turf := frac > 0.5 and frac < 0.8
	var shop_half := 0.0
	for k in _rng.randi_range(1, 3):
		var rh := _rng.randf_range(3.0, 5.5)
		items.append(["rust_%d" % _rng.randi_range(0, 10), _rng.randf_range(-w * 0.45, w * 0.45), h - rh * 0.5 - 0.1, rh])
	if shop_half == 0.0 and h > 11.0 and _scrapkings < 2 and _rng.randf() < 0.5:
		_scrapkings += 1
		items.append(["scrapking", 0.0, h - 3.2, 4.6])
	# Big graffiti in the middle of the wall (when there is no shop there)
	if shop_half == 0.0 and _rng.randf() < 0.7:
		var gy := minf(h * 0.45, 4.2)
		if bat_turf:
			items.append([["vamp_bite", "vamp_bat", "vamp_mouth", "vamp_fangs"][_rng.randi() % 4], _rng.randf_range(-1.5, 1.5), gy, _rng.randf_range(3.0, 3.8)])
		elif w >= 16.0 and _rng.randf() < 0.3:
			items.append(["graf_dockside", 0.0, gy, 3.4])
		else:
			items.append([["kings_crown", "kings_wheel", "kings_kings", "kings_77"][_rng.randi() % 4], _rng.randf_range(-1.5, 1.5), gy, _rng.randf_range(2.6, 3.4)])
	# Street level at either end: rider poster runs, crew stencils, signs, stickers
	for end: float in [-1.0, 1.0]:
		var along := end * maxf(w * _rng.randf_range(0.22, 0.36), shop_half + 2.0)
		if absf(along) > w * 0.46:
			continue
		var roll := _rng.randf()
		if roll < 0.2 and _rng.randf() < 0.6:
			# posters: fewer and more spread out (v0.40) — a single sheet, sometimes a pair
			var n := 1 if _rng.randf() < 0.7 else 2
			for k in n:
				var pn: String
				if bat_turf and _rng.randf() < 0.5:
					pn = "poster_thorne"
				else:
					pn = ["poster", "poster_sakura", "poster_ravi", "poster_pixie", "poster_magnus", "poster_mika", "poster_thorne"][_rng.randi() % 7]
				items.append([pn, along + (k - (n - 1) * 0.5) * 3.4, 2.6, 3.2])
		elif roll < 0.6:
			items.append(["crest", along, 3.6, 4.6])
		elif roll < 0.7:
			items.append(["hazard_seven", along, 3.8, 4.6])
		elif roll < 0.8:
			items.append([["hazard_danger", "hazard_noentry"][_rng.randi() % 2], along, 2.2, 1.6])
		else:
			for k in _rng.randi_range(2, 4):
				var sn: String = "sticker_" + ["koi", "bunny", "viking", "crown", "piston"][_rng.randi() % 5]
				items.append([sn, along + _rng.randf_range(-1.6, 1.6), _rng.randf_range(1.0, 2.6), 0.9])
	# Scrawl: small tags dotted along the wall at hand height
	for k in _rng.randi_range(1, 4):
		var tn: String = "scrawl_" + ["arrows", "stars", "heart", "skull", "toy", "smiley", "rebel", "ghost"][_rng.randi() % 8]
		if bat_turf and _rng.randf() < 0.4:
			tn = ["vamp_fangs", "vamp_bite"][_rng.randi() % 2]
		items.append([tn, _rng.randf_range(-w * 0.45, w * 0.45), _rng.randf_range(1.0, 2.8), _rng.randf_range(0.9, 1.5)])
	for it: Array in items:
		layer += 0.004
		var p := c + away * (face_off - 0.03 - layer) + f * float(it[1]) + Vector3(0, float(it[2]), 0)
		_deco(it[0], Transform3D(wall, p), it[3])


## Big hoardings on posts at the back of the walkway, angled toward oncoming riders.
func _build_billboards() -> void:
	# v0.42: seven brands rotate round ten hoardings, alternating sides of the road
	var boards := ["res://deco_bb_piston.jpg", "res://deco_bb_rust.jpg", "res://deco_bb_pixel.jpg", "res://deco_bb_blacktide.jpg",
		"res://deco_bb_dragon.jpg", "res://deco_bb_wave.jpg", "res://deco_bb_gearhead.jpg"]
	var post := _steel(Color(0.6, 0.52, 0.48), 2.0)
	var back := _steel(Color(0.3, 0.28, 0.28), 2.0)
	var placed := 0
	var count := 10
	for k in count:
		var d := length * (0.06 + 0.88 * float(k) / float(count - 1))
		if absf(d - _bridge_d) < 30.0:
			d += 35.0
		var side := 1.0 if k % 2 == 0 else -1.0
		var c := pos_at(d)
		var f := forward_at(d)
		var r := right_at(d)
		var p := c + r * side * (ROAD_W * 0.5 + WALK_W + 1.2)
		var found := false
		for shift: float in [0.0, 8.0, -8.0, 16.0, -16.0, 24.0, -24.0, 32.0]:
			var dd := fposmod(d + shift, length)
			c = pos_at(dd)
			f = forward_at(dd)
			r = right_at(dd)
			p = c + r * side * (ROAD_W * 0.5 + WALK_W + 1.2)
			if absf(dd - _bridge_d) < 30.0 or not _clear_of_track(p, ROAD_W * 0.5 + WALK_W + 0.4):
				continue
			var n0 := (-r * side * 0.9 - f * 0.45).normalized()
			if _board_clear(Transform3D(Basis.looking_at(-n0, Vector3.UP), p)):
				found = true
				break
		if not found:
			continue
		var path: String = boards[placed % boards.size()]
		var tex: Texture2D = load(path)
		var n := (-r * side * 0.9 - f * 0.45).normalized()     # face the road and the riders coming
		var root := Node3D.new()
		root.transform = Transform3D(Basis.looking_at(-n, Vector3.UP), p)
		add_child(root)
		var bw := 10.0
		var bh := bw * float(tex.get_height()) / float(tex.get_width())
		var cy := 3.4 + bh * 0.5
		for sx: float in [-3.4, 3.4]:
			_box(root, Vector3(0.35, cy + bh * 0.5, 0.35), Vector3(sx, (cy + bh * 0.5) * 0.5, -0.35), post)
		_box(root, Vector3(bw + 0.3, bh + 0.3, 0.2), Vector3(0, cy, -0.12), back)
		_card(root, _card_mat(path), Vector2(bw, bh), Transform3D(Basis.IDENTITY, Vector3(0, cy, 0.0)))
		placed += 1


## Flat cut-out ships far out on the water: cheap scenery seen across the harbour.
func _build_far_ships() -> void:
	var mat := _card_mat("res://deco_ship.png")
	mat.albedo_color = Color(0.86, 0.72, 0.64)
	for frac: float in [0.2, 0.45, 0.66, 0.9]:
		var d := length * frac
		var c := pos_at(d)
		var out := outward_at(d)
		var w := 190.0
		var h := w * 645.0 / 2048.0
		var p := Vector3(c.x, water_y, c.z) + out * (QUAY_W + 260.0)
		if not _clear_of_track(p, 150.0):
			continue
		var n := Vector3(-out.x, 0, -out.z).normalized()
		var xf := Transform3D(Basis.looking_at(-n, Vector3.UP), p + Vector3(0, h * 0.5 - 2.5, 0))
		_card(self, mat, Vector2(w, h), xf)


## Oil splats on the straights and black skid marks through the corners.
func _build_road_stains() -> void:
	var d := 25.0
	while d < length - 10.0:
		var c := pos_at(d)
		var f := forward_at(d)
		var r := right_at(d)
		var k := curvature_at(d)
		var lat := _rng.randf_range(-ROAD_W * 0.38, ROAD_W * 0.38)
		var p := c + r * lat + Vector3(0, 0.05, 0)
		var a := _rng.randf() * TAU
		var nm := "oil_%d" % _rng.randi_range(0, 12)
		var hh := _rng.randf_range(0.9, 2.2)
		var step := _rng.randf_range(14.0, 26.0)
		if absf(k) > 0.009:
			# skids run along the road, drifting a little toward the outside of the corner
			a = _rng.randf_range(-0.12, 0.12) + signf(k) * 0.08
			nm = "skid_%d" % _rng.randi_range(0, 8)
			hh = _rng.randf_range(1.0, 1.6)
			step = _rng.randf_range(10.0, 18.0)
		var xa := f.rotated(Vector3.UP, a)
		# flat on the road: z = up, x along the mark, y = z cross x
		var b := Basis(xa, Vector3.UP.cross(xa).normalized(), Vector3.UP)
		_deco(nm, Transform3D(b, p), hh, true)
		d += step


# ---------------------------------------------------------------- painted textures (v0.30)

func _steel(tint: Color, tile := 3.0) -> ShaderMaterial:
	var m := _shader_mat("res://steel.gdshader")
	m.set_shader_parameter("tex", load("res://tex_steel.jpg"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("tile", tile)
	return m


func _ground(path: String, tile: float, tint: Color) -> ShaderMaterial:
	var m := _shader_mat("res://ground.gdshader")
	m.set_shader_parameter("tex", load(path))
	m.set_shader_parameter("tile", tile)
	m.set_shader_parameter("tint", tint)
	return m


## A shop as its own small building (v0.39): Ash's painted front facing the road, brick sides and back,
## corrugated roof, standing at the back of the pavement with open ground either side.
func _build_shop(c: Vector3, away: Vector3, f: Vector3) -> bool:
	var shop: Array = SHOPS[_shops]
	var sw := clampf(6.8 * float(shop[1]), 8.0, 13.5)   # ~6.8 m tall fronts
	var sh := sw / float(shop[1])
	var bh := sh * float(shop[2])
	var depth := 9.0
	var off := ROAD_W * 0.5 + WALK_W + 1.5 + depth * 0.5
	var p := c + away * off
	var rad := ROAD_W * 0.5 + WALK_W + 0.5 + depth * 0.5
	if not (_clear_of_track(p, rad) and _clear_of_track(p + f * sw * 0.5, rad) and _clear_of_track(p - f * sw * 0.5, rad)):
		return false
	_shops += 1
	var root := Node3D.new()
	root.transform = Transform3D(Basis.looking_at(-away, Vector3.UP), Vector3(p.x, c.y + 0.1, p.z))
	add_child(root)
	var brick := _shader_mat("res://warehouse.gdshader")
	brick.set_shader_parameter("wall_tex", load("res://tex_brick.jpg"))
	brick.set_shader_parameter("roof_tex", load("res://tex_corrugated.jpg"))
	brick.set_shader_parameter("tint", 0.0)
	brick.set_shader_parameter("tile", 3.5)
	brick.set_shader_parameter("doors", false)
	_box(root, Vector3(sw, bh, depth), Vector3(0, bh * 0.5, 0), brick)
	_blocks.append(Transform3D(root.transform.basis * Basis.from_scale(Vector3(sw, bh, depth)), root.transform * Vector3(0, bh * 0.5, 0)))
	var roof := _steel(Color(0.55, 0.5, 0.48), 3.0)
	_box(root, Vector3(sw + 0.4, 0.25, depth + 0.4), Vector3(0, bh + 0.12, 0), roof)
	# local -Z faces the road (looking_at(-away)); the card faces +Z, so turn it round
	var mat := _card_mat(shop[0])
	mat.albedo_color = Color(1.0, 0.94, 0.88)
	_card(root, mat, Vector2(sw, sh), Transform3D(Basis(Vector3.UP, PI), Vector3(0, sh * 0.5, -depth * 0.5 - 0.04)))
	if _prop_rng.randf() < 0.75:
		var pside := 1.0 if _prop_rng.randf() < 0.5 else -1.0
		var pp := p - away * (depth * 0.5 + 0.7) + f * pside * (sw * 0.5 + 1.0)
		_put("phone", Transform3D(Basis.looking_at(away, Vector3.UP), Vector3(pp.x, c.y + 0.1, pp.z)))
	return true


# ---------------------------------------------------------------- Ash's props (v0.44)

# key -> [file, mode, target, part]: mode "unit" = fitted to a unit cube (reuses box transforms),
# "h" = real proportions scaled to target height, "len" = scaled to target length; part = node index or -1.
const PROPS := {
	"container": ["res://prop_container.glb", "unit", 1.0, -1, 0.0],
	"barrier_orange": ["res://prop_orange_barrier.glb", "unit", 1.0, -1, PI / 2],
	"barrier_worn": ["res://prop_worn_barrier.glb", "unit", 1.0, -1, PI / 2],
	"cone": ["res://prop_cones.glb", "h", 0.7, -1, 0.0],
	"drum0": ["res://prop_barrels.glb", "h", 0.9, 0, 0.0],
	"drum1": ["res://prop_barrels.glb", "h", 0.9, 1, 0.0],
	"drum2": ["res://prop_barrels.glb", "h", 0.85, 2, 0.0],
	"drum3": ["res://prop_barrels.glb", "h", 0.75, 3, 0.0],
	"crates": ["res://prop_crates.glb", "h", 1.2, -1, 0.0],
	"car": ["res://prop_car.glb", "len", 5.3, -1, 0.0],
	"dumpster": ["res://prop_dumpster.glb", "h", 1.5, -1, 0.0],
	"forklift": ["res://prop_forklift.glb", "h", 2.4, -1, 0.0],
	"winch": ["res://prop_winch.glb", "h", 1.1, -1, 0.0],
	"phone": ["res://prop_phone.glb", "h", 2.3, -1, 0.0],
	"lamp": ["res://prop_lamp.glb", "h", 5.6, -1, 0.0],
	"watertower": ["res://prop_watertower.glb", "h", 9.0, -1, 0.0],
}


func _put(key: String, xf: Transform3D) -> void:
	if not _props.has(key):
		_props[key] = []
	(_props[key] as Array).append(xf)


func _local_xf(n: Node, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur := n
	while cur != null and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


## Load a prop scene and bake it into one ArrayMesh, normalised as PROPS describes.
func _prop_mesh(key: String) -> ArrayMesh:
	if _prop_cache.has(key):
		return _prop_cache[key]
	var spec: Array = PROPS[key]
	var root: Node = (load(spec[0]) as PackedScene).instantiate()
	var mis: Array = root.find_children("*", "MeshInstance3D", true, false)
	if int(spec[3]) >= 0:
		mis = [mis[int(spec[3])]]
	var pre := Basis(Vector3.UP, float(spec[4]))
	var parts: Array = []      # [arrays, material, xform]
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for m in mis:
		var mi := m as MeshInstance3D
		var xf := Transform3D(pre, Vector3.ZERO) * _local_xf(mi, root)
		if int(spec[3]) >= 0:
			xf.origin = pre * Vector3.ZERO   # single part: ignore its layout offset
		for si in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
				var w := xf * v
				lo = lo.min(w)
				hi = hi.max(w)
			parts.append([arr, mi.get_active_material(si), xf])
	root.free()
	var size := hi - lo
	var centre := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
	var post: Transform3D
	match str(spec[1]):
		"unit":
			centre.y = (lo.y + hi.y) * 0.5
			post = Transform3D(Basis.from_scale(Vector3(1.0 / size.x, 1.0 / size.y, 1.0 / size.z)), Vector3.ZERO)
		"len":
			post = Transform3D(Basis.from_scale(Vector3.ONE * float(spec[2]) / maxf(size.x, size.z)), Vector3.ZERO)
		_:
			post = Transform3D(Basis.from_scale(Vector3.ONE * float(spec[2]) / size.y), Vector3.ZERO)
	var am := ArrayMesh.new()
	for pt: Array in parts:
		var arr: Array = pt[0]
		var xf: Transform3D = post * Transform3D(Basis.IDENTITY, -centre) * pt[2]
		var nb := xf.basis.inverse().transposed()
		var verts := PackedVector3Array()
		for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
			verts.append(xf * v)
		arr[Mesh.ARRAY_VERTEX] = verts
		if arr[Mesh.ARRAY_NORMAL] != null:
			var ns := PackedVector3Array()
			for nv: Vector3 in arr[Mesh.ARRAY_NORMAL]:
				ns.append((nb * nv).normalized())
			arr[Mesh.ARRAY_NORMAL] = ns
		if arr[Mesh.ARRAY_TANGENT] != null:
			var ts: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			for ti in range(0, ts.size(), 4):
				var tv := (xf.basis * Vector3(ts[ti], ts[ti + 1], ts[ti + 2])).normalized()
				ts[ti] = tv.x
				ts[ti + 1] = tv.y
				ts[ti + 2] = tv.z
			arr[Mesh.ARRAY_TANGENT] = ts
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat: Material = pt[1]
		if key == "forklift":
			var fm := StandardMaterial3D.new()
			fm.albedo_color = Color(0.85, 0.62, 0.08)
			fm.roughness = 0.6
			fm.metallic = 0.3
			mat = fm
		am.surface_set_material(am.get_surface_count() - 1, mat)
	_prop_cache[key] = am
	return am


func _props_flush() -> void:
	# Split every prop type into 12 wedges round the harbour so off-screen ones are culled;
	# only big props cast shadows, and small clutter fades out with distance.
	const SECTORS := 12
	for key: String in _props:
		var xs: Array = _props[key]
		var buckets: Array = []
		for _b in SECTORS:
			buckets.append([])
		for xf: Transform3D in xs:
			var a := atan2(xf.origin.z, xf.origin.x)
			var bi := int(floor((a + PI) / TAU * SECTORS)) % SECTORS
			(buckets[bi] as Array).append(xf)
		var mesh := _prop_mesh(key)
		for bx: Array in buckets:
			if bx.is_empty():
				continue
			var cols: Array = []
			for _i in bx.size():
				cols.append(Color.WHITE)
			var mmi := _multimesh(mesh, null, bx, cols)
			mmi.material_override = null
			if not key in ["container", "watertower", "car"]:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if key in ["cone", "phone", "winch", "drum0", "drum1", "drum2", "drum3", "crates", "dumpster", "forklift"]:
				mmi.visibility_range_end = 150.0
				mmi.visibility_range_end_margin = 20.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


## Junk lot extras: a wrecked car, crate stacks, a dumpster and a fire barrel.
func _lot_props(c: Vector3, away: Vector3, f: Vector3, chunk: float) -> void:
	var y := c.y + 0.1
	var at := func(o: float, a: float) -> Vector3:
		var q := c + away * (ROAD_W * 0.5 + WALK_W + o) + f * a
		return Vector3(q.x, y, q.z)
	var clear := func(q: Vector3, rad: float) -> bool:
		return _clear_of_track(q, ROAD_W * 0.5 + WALK_W + rad)
	if _prop_rng.randf() < 0.55:
		var q: Vector3 = at.call(_prop_rng.randf_range(5.0, 11.0), _prop_rng.randf_range(-chunk * 0.3, chunk * 0.3))
		if clear.call(q, 2.0):
			_put("car", Transform3D(Basis(Vector3.UP, _prop_rng.randf() * TAU), q))
	if _prop_rng.randf() < 0.6:
		var q: Vector3 = at.call(_prop_rng.randf_range(4.0, 12.0), _prop_rng.randf_range(-chunk * 0.35, chunk * 0.35))
		if clear.call(q, 3.0):
			_put("crates", Transform3D(Basis(Vector3.UP, _prop_rng.randf() * TAU), q))
	if _fires.size() < 10 and _prop_rng.randf() < 0.75:
		var q: Vector3 = at.call(2.2, _prop_rng.randf_range(-chunk * 0.3, chunk * 0.3))
		if clear.call(q, 0.5):
			_fire_barrel(q)


## Against a warehouse wall: a dumpster now and then; water towers on some roofs.
func _shed_props(c: Vector3, away: Vector3, f: Vector3, face_off: float, base: Vector3, h: float, w: float, dep: float, rise := 0.0) -> void:
	if _prop_rng.randf() < 0.35:
		var end := 1.0 if _prop_rng.randf() < 0.5 else -1.0
		var q := c + away * (face_off - 0.8) + f * end * w * _prop_rng.randf_range(0.3, 0.42)
		_put("dumpster", Transform3D(Basis.looking_at(away, Vector3.UP), Vector3(q.x, c.y + 0.1, q.z)))
	if h > 9.0 and _prop_rng.randf() < 0.22:
		var k := _prop_rng.randf_range(-dep * 0.12, dep * 0.12)
		var q := base + away * k + f * _prop_rng.randf_range(-w * 0.3, w * 0.3)
		var roof_y := h + rise * (1.0 - 2.0 * absf(k) / dep) - 0.4
		_put("watertower", Transform3D(Basis(Vector3.UP, _prop_rng.randf() * TAU), q + Vector3(0, roof_y, 0)))


## A rusty drum with a fire in it: flames, embers and a flickering orange light.
func _fire_barrel(q: Vector3) -> void:
	_put("drum0", Transform3D(Basis(Vector3.UP, _prop_rng.randf() * TAU), q))
	var top := q + Vector3(0, 0.88, 0)
	var flames := GPUParticles3D.new()
	flames.amount = 34
	flames.lifetime = 0.7
	flames.position = top
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.18
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.3
	pm.gravity = Vector3(0, 0.8, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.1
	var sc := Curve.new()
	sc.add_point(Vector2(0, 1.0))
	sc.add_point(Vector2(1, 0.2))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.5, 1.0))
	g.add_point(0.4, Color(1.0, 0.45, 0.1, 0.9))
	g.set_color(g.get_point_count() - 1, Color(0.5, 0.1, 0.05, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	flames.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.65, 0.9)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.vertex_color_use_as_albedo = true
	fm.albedo_texture = Rider.soft_texture()
	fm.albedo_color = Color(2.2, 1.5, 1.0)
	quad.material = fm
	flames.draw_pass_1 = quad
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flames)
	var embers := flames.duplicate() as GPUParticles3D
	embers.amount = 10
	embers.lifetime = 1.8
	var em := pm.duplicate() as ParticleProcessMaterial
	em.initial_velocity_min = 1.2
	em.initial_velocity_max = 2.4
	em.spread = 30.0
	em.scale_min = 0.08
	em.scale_max = 0.14
	embers.process_material = em
	add_child(embers)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.omni_range = 7.0
	light.light_energy = 1.6
	light.position = top + Vector3(0, 0.4, 0)
	add_child(light)
	_fires.append(light)


## Gooseneck street lamps along the outer edge of the pavement, heads leaning over the road.
func _build_lamps() -> void:
	var d := 33.0
	var flip := -1.0
	while d < length - 20.0:
		if absf(d - _bridge_d) > 18.0 and d > 30.0:
			var c := pos_at(d)
			var r := right_at(d)
			var base := c + r * flip * (ROAD_W * 0.5 + WALK_W - 0.5)
			if _clear_of_track(base, ROAD_W * 0.5 + WALK_W - 1.0):
				# lamp head points along local +Z: aim it at the road
				_put("lamp", Transform3D(Basis.looking_at(r * flip, Vector3.UP), Vector3(base.x, c.y + 0.16, base.z)))
		d += 38.0
		flip = -flip


## Unit warehouse for one painted style: box walls (y -0.5..0.5) plus a pitched roof of height R.
## Surfaces: 0 long walls (bay art, repeated), 1 gable ends (end art), 2 roof slopes.
func _shed_mesh(style: String) -> ArrayMesh:
	var sp: Dictionary = SHED_STYLES[style]
	var R: float = sp["R"]
	var vE: float = sp["vE"]
	var vA: float = sp["vA"]
	var vB := 0.998
	var am := ArrayMesh.new()
	var tri := func(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, n: Vector3) -> void:
		# Godot front faces are clockwise from outside: flip if this one is counter-clockwise
		if (b - a).cross(c - a).dot(n) > 0.0:
			var t := b; b = c; c = t
			var tu := ub; ub = uc; uc = tu
		for pr: Array in [[a, ua], [b, ub], [c, uc]]:
			st.set_normal(n)
			st.set_uv(pr[1])
			st.add_vertex(pr[0])
	# 0: long walls (+X faces the road or the back; viewer right is -Z on +X, +Z on -X)
	var st0 := SurfaceTool.new()
	st0.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-1.0, 1.0]:
		var n := Vector3(sx, 0, 0)
		var u0 := 0.0
		var u1 := 1.0
		var a := Vector3(sx * 0.5, 0.5, 0.5 * sx)        # top, left as seen from outside
		var b := Vector3(sx * 0.5, 0.5, -0.5 * sx)       # top right
		var c := Vector3(sx * 0.5, -0.5, -0.5 * sx)      # bottom right
		var d := Vector3(sx * 0.5, -0.5, 0.5 * sx)       # bottom left
		tri.call(st0, a, b, c, Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), n)
		tri.call(st0, a, c, d, Vector2(u0, 0), Vector2(u1, 1), Vector2(u0, 1), n)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st0.commit_to_arrays())
	var m0 := _shader_mat("res://shed_paint.gdshader")
	m0.set_shader_parameter("tex", load(sp["bay"]))
	m0.set_shader_parameter("bay_aspect", sp["aspect"])
	am.surface_set_material(0, m0)
	# 1: gable ends (pentagon). On +Z viewer right is +X; on -Z it is -X.
	var st1 := SurfaceTool.new()
	st1.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sz: float in [-1.0, 1.0]:
		var n := Vector3(0, 0, sz)
		var bl := Vector3(-0.5 * sz, -0.5, sz * 0.5)
		var br := Vector3(0.5 * sz, -0.5, sz * 0.5)
		var er := Vector3(0.5 * sz, 0.5, sz * 0.5)
		var el := Vector3(-0.5 * sz, 0.5, sz * 0.5)
		var ap := Vector3(0, 0.5 + R, sz * 0.5)
		tri.call(st1, el, er, br, Vector2(0, vE), Vector2(1, vE), Vector2(1, vB), n)
		tri.call(st1, el, br, bl, Vector2(0, vE), Vector2(1, vB), Vector2(0, vB), n)
		tri.call(st1, el, ap, er, Vector2(0, vE), Vector2(0.5, vA), Vector2(1, vE), n)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st1.commit_to_arrays())
	var m1 := _shader_mat("res://shed_paint.gdshader")
	m1.set_shader_parameter("tex", load(sp["end"]))
	m1.set_shader_parameter("tiled", false)
	am.surface_set_material(1, m1)
	# 2: roof slopes with a little overhang
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ox := 0.53
	var ey := 0.5 + R - 2.0 * R * ox
	for sx: float in [-1.0, 1.0]:
		var e0 := Vector3(sx * ox, ey, -0.52)
		var e1 := Vector3(sx * ox, ey, 0.52)
		var r0 := Vector3(0, 0.5 + R + 0.005, -0.52)
		var r1 := Vector3(0, 0.5 + R + 0.005, 0.52)
		var n := Vector3(sx * 2.0 * R, 1.0, 0).normalized()
		tri.call(st2, r0, r1, e1, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n)
		tri.call(st2, r0, e1, e0, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st2.commit_to_arrays())
	am.surface_set_material(2, _ground("res://tex_corrugated.jpg", 4.0, Color(0.62, 0.55, 0.5)))
	return am


## True if a 10 m hoarding at xf (local x = along the board) stays clear of every container stack,
## warehouse and shop footprint, with a little margin.
func _board_clear(xf: Transform3D) -> bool:
	for bx: float in [-5.6, -4.0, -2.0, 0.0, 2.0, 4.0, 5.6]:
		for bz: float in [-0.8, 0.4]:
			var q := xf * Vector3(bx, 0, bz)
			for blk: Transform3D in _blocks:
				var sc := blk.basis.get_scale()
				var lq := blk.affine_inverse() * Vector3(q.x, blk.origin.y, q.z)
				if absf(lq.x) * sc.x < sc.x * 0.5 + 0.7 and absf(lq.z) * sc.z < sc.z * 0.5 + 0.7:
					return false
	return true
