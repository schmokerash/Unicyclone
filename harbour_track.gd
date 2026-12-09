class_name HarbourTrack
extends Track

## Harbour City — Dockside Run. Rain-wet quays, warehouses, container yards, cranes,
## a cargo ship, a rail bridge with a passing train, graffiti and a big crowd.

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
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.75, 0.86)
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.35
	sun.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(140.0), 0)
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
	_build_skyline()
	_build_blimp()


# ---------------------------------------------------------------- ground + water

func _build_water() -> void:
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4000, 4000)
	w.mesh = pm
	w.position = Vector3(0, water_y, 0)
	w.material_override = _shader_mat("res://water.gdshader")
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)


func _build_docks() -> void:
	var road := _shader_mat("res://road.gdshader")
	road.set_shader_parameter("asphalt", Color(0.2, 0.2, 0.23))
	road.set_shader_parameter("line_color", Color(0.95, 0.88, 0.55))
	road.set_shader_parameter("curb_a", Color(0.92, 0.92, 0.9))
	road.set_shader_parameter("curb_b", Color(0.95, 0.55, 0.12))
	road.set_shader_parameter("puddles", 0.75)
	var half := ROAD_W * 0.5
	_ribbon(-half, half, 0.02, 0.02, road, true)
	var kerb := Rider.toon_material(Color(0.66, 0.65, 0.63), false)
	kerb.roughness = 0.35
	_ribbon(half, half + WALK_W, 0.16, 0.16, kerb)
	_ribbon(-half - WALK_W, -half, 0.16, 0.16, kerb)
	var quay := Rider.toon_material(Color(0.5, 0.49, 0.47), false)
	quay.roughness = 0.5
	_ribbon(half + WALK_W, QUAY_W, 0.1, 0.1, quay)
	_ribbon(-QUAY_W, -half - WALK_W, 0.1, 0.1, quay)
	var wall := Rider.toon_material(Color(0.36, 0.36, 0.37), false)
	wall.cull_mode = BaseMaterial3D.CULL_DISABLED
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
				sheds_x.append(Transform3D(b, Vector3(p.x, c.y + 0.1 + h * 0.5, p.z)))
				sheds_c.append(WAREHOUSE_COLS[_rng.randi() % WAREHOUSE_COLS.size()])
				if _rng.randf() < 0.6:
					_graffiti(c, r * side, f, off - dep * 0.5, h)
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
	_multimesh(BoxMesh.new(), shed_mat, sheds_x, sheds_c)
	var box_mat := _shader_mat("res://warehouse.gdshader")
	box_mat.set_shader_parameter("doors", false)
	box_mat.set_shader_parameter("rib", 3.0)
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
	var steel := Rider.toon_material(Color(0.86, 0.42, 0.16), false)
	var dark := Rider.toon_material(Color(0.2, 0.18, 0.18), false)
	var house := Rider.toon_material(Color(0.82, 0.8, 0.75), false)
	var cable := Rider.toon_material(Color(0.1, 0.1, 0.1), false)
	var count := 6
	var labels := ["HARBOR CITY", "BUILT BY HANDS", "", "DOCK 7", "", "HARBOR CITY"]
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
		var text: String = labels[i]
		if text != "":
			var l := _sign_label(text, Color(0.15, 0.12, 0.1), 72, 1.0)
			l.shaded = true
			l.outline_modulate = Color(0.9, 0.88, 0.82)
			l.outline_size = 8
			l.pixel_size = 0.028
			l.position = Vector3(0, 32.5, 4.56)
			crane.add_child(l)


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
	var hull := Rider.toon_material(Color(0.2, 0.24, 0.3), false)
	var red := Rider.toon_material(Color(0.62, 0.16, 0.12), false)
	var white := Rider.toon_material(Color(0.9, 0.88, 0.84), false)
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
	var side := 1.0 if (-out).dot(root.transform.basis.x) > 0.0 else -1.0
	var l := _sign_label("PEOPLE  MACHINES  TOMORROW", Color(0.95, 0.95, 0.92), 96, 1.0)
	l.shaded = true
	l.pixel_size = 0.05
	l.outline_size = 6
	l.outline_modulate = Color(0.1, 0.1, 0.12)
	l.position = Vector3(11.2 * side, 7.5, -8.0)
	l.rotation.y = PI / 2 * side
	root.add_child(l)


# ---------------------------------------------------------------- rail bridge + train

func _build_bridge() -> void:
	_bridge_d = _bridge_guess()
	var c := pos_at(_bridge_d)
	var f := forward_at(_bridge_d)
	var r := right_at(_bridge_d)
	var steel := Rider.toon_material(Color(0.42, 0.3, 0.26), false)
	var dark := Rider.toon_material(Color(0.22, 0.2, 0.2), false)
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
	var l := _sign_label("RUST BELONGS TO DREAMERS", Color(0.95, 0.92, 0.85), 80, 1.0)
	l.shaded = true
	l.outline_size = 10
	l.outline_modulate = Color(0.1, 0.08, 0.08)
	l.pixel_size = 0.03
	add_child(l)
	l.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), c - f * 4.4 + Vector3(0, deck_y + 2.0, 0))
	var l2 := _sign_label("RIDE WEIRD", Color(1.0, 0.35, 0.6), 80, 1.0)
	l2.shaded = true
	l2.pixel_size = 0.03
	add_child(l2)
	l2.global_transform = Transform3D(Basis.looking_at(-f, Vector3.UP), c + f * 4.4 + Vector3(0, deck_y + 2.0, 0))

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
		d += 26.0
		flip = -flip
	_multimesh(BoxMesh.new(), _vc_toon(), px, pc)


# ---------------------------------------------------------------- start area + crowd

func _build_start_area() -> void:
	var f := forward_at(0.0)
	var r := right_at(0.0)
	var c := pos_at(0.0)
	var sb := Basis.looking_at(f, Vector3.UP)
	var rust := Rider.toon_material(Color(0.5, 0.3, 0.22), false)

	var gantry := Node3D.new()
	gantry.transform = Transform3D(sb, c)
	add_child(gantry)
	for side: float in [-1.0, 1.0]:
		_box(gantry, Vector3(0.7, 8.0, 0.7), Vector3(side * (ROAD_W * 0.5 + 0.9), 4.0, 0), rust)
	_box(gantry, Vector3(ROAD_W + 2.6, 1.8, 0.7), Vector3(0, 7.6, 0), Rider.toon_material(Color(0.12, 0.1, 0.1), false))
	var title := _sign_label("DOCKSIDE RUN", Color(1.0, 0.82, 0.25), 64)
	title.position = Vector3(0, 7.6, 0.4)
	gantry.add_child(title)
	var back := _sign_label("FINISH", Color(1.0, 0.4, 0.6), 64)
	back.position = Vector3(0, 7.6, -0.4)
	back.rotation.y = PI
	gantry.add_child(back)

	# Crowds both sides of the start straight
	var crowd_x: Array = []
	var crowd_c: Array = []
	for side: float in [-1.0, 1.0]:
		var d := -40.0
		while d < 45.0:
			var cc := pos_at(d)
			var rr := right_at(d)
			for row in 3:
				var off := ROAD_W * 0.5 + 1.6 + row * 1.1 + _rng.randf_range(-0.2, 0.2)
				var p := cc + rr * side * off
				crowd_x.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.75 + row * 0.15, 0)))
				crowd_c.append(Color.from_hsv(_rng.randf(), _rng.randf_range(0.3, 0.75), _rng.randf_range(0.45, 0.95)))
			d += 1.25
	var person := CapsuleMesh.new()
	person.radius = 0.28
	person.height = 1.4
	_multimesh(person, _vc_toon(), crowd_x, crowd_c)
	# Crowd barrier rails
	var rail_x: Array = []
	var rail_c: Array = []
	for side: float in [-1.0, 1.0]:
		var d := -40.0
		while d < 45.0:
			var cc := pos_at(d)
			var rr := right_at(d)
			rail_x.append(Transform3D(_scaled(Basis.looking_at(forward_at(d), Vector3.UP), Vector3(0.12, 1.0, 2.4)), cc + rr * side * (ROAD_W * 0.5 + 0.9) + Vector3(0, 0.65, 0)))
			rail_c.append(Color(0.75, 0.75, 0.78))
			d += 2.5
	_multimesh(BoxMesh.new(), _vc_toon(), rail_x, rail_c)

	# Vertical banner
	var pole_p := c - r * (ROAD_W * 0.5 + 7.0) + f * 18.0
	var banner := Node3D.new()
	banner.transform = Transform3D(Basis.looking_at(r, Vector3.UP).rotated(Vector3.UP, -0.5), pole_p)
	add_child(banner)
	_box(banner, Vector3(0.3, 12.0, 0.3), Vector3(-2.0, 6.0, 0), rust)
	_box(banner, Vector3(3.6, 7.0, 0.1), Vector3(0, 7.8, 0), Rider.toon_material(Color(0.9, 0.88, 0.8), false))
	var bl := _sign_label("CLEAN\nFUEL\nBRIGHTER\nFUTURES\n\nMAYBE", Color(0.12, 0.12, 0.14), 56, 1.0)
	bl.shaded = true
	bl.outline_size = 0
	bl.pixel_size = 0.018
	bl.position = Vector3(0, 7.8, 0.08)
	banner.add_child(bl)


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
	for side: float in [-1.0, 1.0]:
		var l := _sign_label("HIGHER  FURTHER  DIRTIER", Color(0.2, 0.2, 0.22), 96, 1.0)
		l.shaded = true
		l.outline_size = 4
		l.outline_modulate = Color(0.9, 0.9, 0.9)
		l.pixel_size = 0.05
		l.position = Vector3(side * 10.3, 0, 0)
		l.rotation.y = side * PI / 2
		blimp.add_child(l)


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
