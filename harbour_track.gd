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
var _shops := 0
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
				var off := ROAD_W * 0.5 + WALK_W + 2.0 + dep * 0.5 + _rng.randf_range(0.0, 3.0)
				var p := c + r * side * off
				var rad := ROAD_W * 0.5 + WALK_W + 0.5 + dep * 0.5
				if not (_clear_of_track(p, rad) and _clear_of_track(p + f * w * 0.5, rad) and _clear_of_track(p - f * w * 0.5, rad)):
					continue
				var b := _scaled(Basis.looking_at(f, Vector3.UP), Vector3(dep, h, w))
				var shed_col: Color = WAREHOUSE_COLS[_rng.randi() % WAREHOUSE_COLS.size()]
				if _rng.randf() < 0.35:
					brick_x.append(Transform3D(b, Vector3(p.x, c.y + 0.1 + h * 0.5, p.z)))
					brick_c.append(Color(_rng.randf(), _rng.randf(), _rng.randf()))   # only offsets the texture
				else:
					sheds_x.append(Transform3D(b, Vector3(p.x, c.y + 0.1 + h * 0.5, p.z)))
					sheds_c.append(shed_col)
				_shed_decals(c, r * side, f, off - dep * 0.5, h, w, mid / length)
			elif roll < 0.85:
				# Container yard: 2 rows of stacks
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
							box_c.append(CONTAINER_COLS[_rng.randi() % CONTAINER_COLS.size()])
			else:
				# Empty lot: barrels and junk
				for k in _rng.randi_range(5, 10):
					var off := ROAD_W * 0.5 + WALK_W + _rng.randf_range(2.0, 14.0)
					var p := c + r * side * off + f * _rng.randf_range(-chunk * 0.4, chunk * 0.4)
					if not _clear_of_track(p, ROAD_W * 0.5 + WALK_W + 0.8):
						continue
					barrel_x.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(p.x, c.y + 0.1 + 0.45, p.z)))
					barrel_c.append([Color(0.55, 0.25, 0.15), Color(0.2, 0.35, 0.6), Color(0.85, 0.65, 0.15)][_rng.randi() % 3])
		d += chunk
	var shed_mat := _shader_mat("res://warehouse.gdshader")
	shed_mat.set_shader_parameter("wall_tex", load("res://tex_corrugated.jpg"))
	shed_mat.set_shader_parameter("door_tex", load("res://tex_shutter.jpg"))
	shed_mat.set_shader_parameter("roof_tex", load("res://tex_corrugated.jpg"))
	_multimesh(BoxMesh.new(), shed_mat, sheds_x, sheds_c)
	var brick_mat := _shader_mat("res://warehouse.gdshader")
	brick_mat.set_shader_parameter("wall_tex", load("res://tex_brick.jpg"))
	brick_mat.set_shader_parameter("door_tex", load("res://tex_shutter.jpg"))
	brick_mat.set_shader_parameter("roof_tex", load("res://tex_corrugated.jpg"))
	brick_mat.set_shader_parameter("tint", 0.0)
	brick_mat.set_shader_parameter("tile", 6.5)
	if not brick_x.is_empty():
		_multimesh(BoxMesh.new(), brick_mat, brick_x, brick_c)
	var box_mat := _shader_mat("res://warehouse.gdshader")
	box_mat.set_shader_parameter("doors", false)
	box_mat.set_shader_parameter("wall_tex", load("res://tex_container.jpg"))
	box_mat.set_shader_parameter("roof_tex", load("res://tex_container.jpg"))
	box_mat.set_shader_parameter("tile", 2.6)
	_multimesh(BoxMesh.new(), box_mat, box_x, box_c)
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.3
	barrel.bottom_radius = 0.3
	barrel.height = 0.9
	barrel.radial_segments = 10
	_multimesh(barrel, _vc_toon(), barrel_x, barrel_c)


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
	var steel := _steel(Color(1.0, 1.0, 1.0))
	var dark := _steel(Color(0.35, 0.33, 0.33))
	var house := _steel(Color(0.85, 0.85, 0.85), 2.0)
	var cable := Rider.toon_material(Color(0.1, 0.1, 0.1), false)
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
		for lx: float in [-5.0, 5.0]:
			for lz: float in [-5.0, 5.0]:
				_box(crane, Vector3(1.0, 30.0, 1.0), Vector3(lx, 15.0, lz), steel)
		for y: float in [12.0, 29.0]:
			_box(crane, Vector3(11.0, 1.0, 1.0), Vector3(0, y, -5.0), steel)
			_box(crane, Vector3(11.0, 1.0, 1.0), Vector3(0, y, 5.0), steel)
			_box(crane, Vector3(1.0, 1.0, 11.0), Vector3(-5.0, y, 0), steel)
			_box(crane, Vector3(1.0, 1.0, 11.0), Vector3(5.0, y, 0), steel)
		_box(crane, Vector3(8.0, 5.0, 9.0), Vector3(0, 32.5, 0), house)
		_box(crane, Vector3(2.2, 2.2, 52.0), Vector3(0, 31.0, -26.0), steel, Vector3(0.03, 0, 0))
		_box(crane, Vector3(2.0, 2.0, 16.0), Vector3(0, 31.0, 12.0), steel)
		_box(crane, Vector3(4.0, 4.0, 4.0), Vector3(0, 29.5, 18.0), dark)
		_box(crane, Vector3(0.6, 12.0, 0.6), Vector3(0, 37.0, 0), steel)
		var hang := 12.0 + _rng.randf_range(0.0, 8.0)
		_box(crane, Vector3(0.15, hang, 0.15), Vector3(0, 30.0 - hang * 0.5, -40.0), cable)
		var cont := _box(crane, Vector3(2.44, 2.6, 6.06), Vector3(0, 30.0 - hang - 1.3, -40.0), Rider.toon_material(CONTAINER_COLS[i % CONTAINER_COLS.size()], false), Vector3(0, 0.6, 0))
		cont.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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

	# Train
	train = Node3D.new()
	root.add_child(train)
	var body_cols := [Color(0.25, 0.4, 0.3), Color(0.55, 0.22, 0.16), Color(0.25, 0.4, 0.3), Color(0.55, 0.22, 0.16)]
	var glass := Rider.toon_material(Color(0.2, 0.26, 0.32), false)
	for k in 4:
		var z := float(k) * 15.0
		_box(train, Vector3(3.2, 3.4, 14.0), Vector3(0, deck_y + 2.4, z), Rider.toon_material(body_cols[k], false))
		_box(train, Vector3(3.3, 1.0, 12.0), Vector3(0, deck_y + 2.9, z), glass)
		_box(train, Vector3(2.6, 0.5, 13.0), Vector3(0, deck_y + 4.3, z), dark)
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
	_multimesh(BoxMesh.new(), _vc_toon(), jx, jc)
	var board := BoxMesh.new()
	board.size = Vector3(2.8, 1.0, 0.15)
	_multimesh(board, _shader_mat("res://chevron.gdshader"), cx, cc)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = 0.24
	cone.height = 0.6
	cone.radial_segments = 8
	_multimesh(cone, _vc_toon(), cone_x, cone_c)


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
			px.append(Transform3D(_scaled(b, Vector3(2.6, 0.2, 0.2)), base + Vector3(0, 9.2, 0)))
			pc.append(Color(0.3, 0.24, 0.18))
			# Tattered flag hanging from the arm, facing the road. The vampire-teeth crew
			# owns the back half of the lap; the crown flies everywhere else.
			var frac := d / length
			var bat := (frac > 0.5 and frac < 0.8) or flag_i % 3 == 2
			var fb := Basis(f, Vector3.UP, f.cross(Vector3.UP))
			(bat_x if bat else crown_x).append(Transform3D(fb, base + Vector3(0, 6.6, 0)))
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
			train.position.z = lerpf(-124.0, 80.0, _train_t / 14.0)
			train.visible = true
		else:
			train.visible = false


# ---------------------------------------------------------------- signage + decals (v0.27)

func _card_mat(path: String, blend := false, double := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.albedo_color = DECO_TINT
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
		if not _clear_of_track(p, ROAD_W * 0.5 + WALK_W + 0.4):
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
	var roof := _steel(Color(0.55, 0.5, 0.48), 3.0)
	_box(root, Vector3(sw + 0.4, 0.25, depth + 0.4), Vector3(0, bh + 0.12, 0), roof)
	# local -Z faces the road (looking_at(-away)); the card faces +Z, so turn it round
	var mat := _card_mat(shop[0])
	mat.albedo_color = Color(1.0, 0.94, 0.88)
	_card(root, mat, Vector2(sw, sh), Transform3D(Basis(Vector3.UP, PI), Vector3(0, sh * 0.5, -depth * 0.5 - 0.04)))
	return true
