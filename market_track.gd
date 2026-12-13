class_name MarketTrack
extends HarbourTrack

## Harbour City: MARKET DAY (v0.47). A bright late-morning race round a city block of
## terraced high-street shops (Ash's painted shop fronts with upper floors above), through
## a Saturday market square full of stalls, under bunting and a Victorian railway bridge.
## Reuses HarbourTrack's card, prop, lamp and decal helpers.

const SHOP_FRONTS := ["hardware", "newsagent", "diner", "bakery", "laundrette", "greengrocer", "butcher", "records"]
const UPPERS := ["washing", "dish"]
const STALLS := ["fish", "clothes", "flowers", "fruit"]
const UNIT := 9.0                  # shop front width along the street, metres
const SHOP_H := UNIT * 0.75        # 4:3 shop art
const BAY_W := UNIT * 0.5          # two upper-floor bays per shop
const FACE := ROAD_W * 0.5 + WALK_W  # street-face of the terraces from the road centre
const DEPTH := 12.0

var _path := PackedVector2Array()
var _path_cum := PackedFloat32Array()
var _cards := {}                  # texture path -> [size, transforms]
var _units: Array[Vector3] = []   # building centres, to stop terraces overlapping
var _square_d := 0.0
var _corners: Array = []           # [arc centre (Vector2), bisector towards the centre, a0, span]


func _init() -> void:
	track_name = "MARKET DAY"
	wet = 0.0
	deco_tint = Color(1.0, 0.98, 0.95)


# ---------------------------------------------------------------- loop shape

## An L-shaped city block with rounded right-angle corners, starting mid-way along the top street.
func _shape(th: float) -> Vector3:
	if _path.is_empty():
		_build_path()
	var s := fposmod(th / TAU, 1.0) * _path_cum[_path_cum.size() - 1]
	var i := clampi(_path_cum.bsearch(s, false) - 1, 0, _path.size() - 2)
	var seg := _path_cum[i + 1] - _path_cum[i]
	var t := 0.0 if seg <= 0.0 else (s - _path_cum[i]) / seg
	var p := _path[i].lerp(_path[i + 1], t)
	return Vector3(p.x, 0.0, p.y)


func _build_path() -> void:
	var v := [Vector2(-45, 95), Vector2(-135, 95), Vector2(-135, -95), Vector2(135, -95), Vector2(135, 5), Vector2(45, 5), Vector2(45, 95)]
	var rc := 17.0
	var pts2 := PackedVector2Array()
	pts2.append(v[0])
	for i in range(1, v.size()):
		var p: Vector2 = v[i]
		var a: Vector2 = v[i - 1]
		var b: Vector2 = v[(i + 1) % v.size()]
		var da := (a - p).normalized()
		var db := (b - p).normalized()
		var ang := acos(clampf(da.dot(db), -1.0, 1.0))
		var t := rc / tan(ang * 0.5)
		var s0 := p + da * t
		var s1 := p + db * t
		var centre := p + (da + db).normalized() * rc / sin(ang * 0.5)
		var a0 := (s0 - centre).angle()
		var a1 := (s1 - centre).angle()
		var span := wrapf(a1 - a0, -PI, PI)
		_corners.append([centre, (da + db).normalized(), a0, span])
		for k in 13:
			var aa := a0 + span * float(k) / 12.0
			pts2.append(centre + Vector2(cos(aa), sin(aa)) * rc)
	pts2.append(v[0])
	_path = pts2
	_path_cum.resize(pts2.size())
	_path_cum[0] = 0.0
	for i in range(1, pts2.size()):
		_path_cum[i] = _path_cum[i - 1] + pts2[i].distance_to(pts2[i - 1])


# ---------------------------------------------------------------- environment

func setup_environment(parent: Node) -> DirectionalLight3D:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://harbour_sky.gdshader")
	sky_mat.set_shader_parameter("pano", load("res://mk_sky.jpg"))
	sky_mat.set_shader_parameter("horizon_v", 0.65)
	sky_mat.set_shader_parameter("sun_u", 0.5)
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_hdr_threshold = 1.4
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.8, 0.9)
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.35
	sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(150.0), 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	parent.add_child(sun)
	return sun


# ---------------------------------------------------------------- scenery

func _dress() -> void:
	_prop_rng.seed = 777
	_bridge_d = _straight_mid(1) # left street (heading south)
	_square_d = _straight_mid(2) # bottom street (heading east)
	_build_ground()
	_build_square()
	_build_terraces()
	_build_rail_bridge()
	_build_market_start()
	_build_bunting()
	_build_barriers()
	_build_road_stains()
	_deco_flush()
	_build_lamps()
	_flush_cards()
	_props_flush()


## Distance along the loop of the middle of straight number n (0 = start street).
func _straight_mid(n: int) -> float:
	var mids := []
	var d := 0.0
	var run_start := -1.0
	while d < length + 4.0:
		var straight := absf(curvature_at(fposmod(d, length))) < 0.004
		if straight and run_start < 0.0:
			run_start = d
		elif not straight and run_start >= 0.0:
			mids.append((run_start + d) * 0.5)
			run_start = -1.0
		d += 2.0
	if run_start >= 0.0:
		mids.append((run_start + d) * 0.5)
	if mids.is_empty():
		return 0.0
	return fposmod(float(mids[n % mids.size()]), length)


func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	ground.mesh = pm
	ground.material_override = _ground("res://tex_concrete.jpg", 7.0, Color(0.5, 0.5, 0.49))
	ground.position = Vector3(0, -0.02, 0)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	var road := _shader_mat("res://road.gdshader")
	road.set_shader_parameter("asphalt", Color(0.22, 0.22, 0.24))
	road.set_shader_parameter("line_color", Color(0.98, 0.98, 0.95))
	road.set_shader_parameter("curb_a", Color(0.92, 0.92, 0.9))
	road.set_shader_parameter("curb_b", Color(0.95, 0.82, 0.2))
	road.set_shader_parameter("puddles", 0.0)
	road.set_shader_parameter("asphalt_tex", load("res://tex_asphalt.jpg"))
	road.set_shader_parameter("use_tex", true)
	var half := ROAD_W * 0.5
	_ribbon(-half, half, 0.02, 0.02, road, true)
	var kerb := _ground("res://tex_concrete.jpg", 4.0, Color(0.78, 0.77, 0.75))
	_ribbon(half, half + WALK_W, 0.16, 0.16, kerb)
	_ribbon(-half - WALK_W, -half, 0.16, 0.16, kerb)


## Queue a flat art card (one MultiMesh per texture).
func _queue(path: String, size: Vector2, xf: Transform3D) -> void:
	if not _cards.has(path):
		_cards[path] = [size, []]
	(_cards[path][1] as Array).append(xf)


func _flush_cards() -> void:
	for path: String in _cards:
		var entry: Array = _cards[path]
		var qm := QuadMesh.new()
		qm.size = entry[0]
		var cols: Array = []
		for _i in (entry[1] as Array).size():
			cols.append(Color.WHITE)
		var double := path.contains("stall") or path.contains("bunting") or path.contains("banner")
		var mmi := _multimesh(qm, _card_mat(path, false, double), entry[1], cols)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One terraced building: shop front at street level, two upper-floor bays, a brick box behind.
## c = street point, away = unit vector from road into the building, f = along the street.
func _terrace_unit(c: Vector3, away: Vector3, f: Vector3, face: float, shop: String, bricks: Array, check := true) -> bool:
	var centre := c + away * (face + DEPTH * 0.5)
	if not check:
		return _place_unit(c, away, f, face, shop, bricks, centre)
	# footprint test against every building already placed (other streets meet at corners)
	var fb := Basis.looking_at(f, Vector3.UP)
	for gx: float in [-0.45, 0.0, 0.45]:
		for gz: float in [-0.42, 0.0, 0.42]:
			var q := centre + fb.x * gx * DEPTH + fb.z * gz * UNIT
			for ub: Transform3D in _blocks:
				var lq := ub.affine_inverse() * Vector3(q.x, ub.origin.y, q.z)
				if absf(lq.x) < 0.5 and absf(lq.z) < 0.5:
					return false
	if not (_clear_of_track(centre, face + DEPTH * 0.5 - 0.5) and _clear_of_track(centre + f * UNIT * 0.45, face) and _clear_of_track(centre - f * UNIT * 0.45, face)):
		return false
	return _place_unit(c, away, f, face, shop, bricks, centre)


func _place_unit(c: Vector3, away: Vector3, f: Vector3, face: float, shop: String, bricks: Array, centre: Vector3) -> bool:
	_units.append(centre)
	# Card basis: z faces the road (-away), x = y cross z so the art reads left-to-right.
	var zf := -away.normalized()
	var b := Basis(Vector3.UP.cross(zf).normalized(), Vector3.UP, zf)
	var front := c + away * (face - 0.02)
	var y0 := c.y + 0.16
	_queue("res://mk_shop_%s.jpg" % shop, Vector2(UNIT, SHOP_H), Transform3D(b, front + Vector3(0, y0 + SHOP_H * 0.5, 0)))
	var up_h := BAY_W / 0.78
	for k in 2:
		var bay: String = UPPERS[_prop_rng.randi() % UPPERS.size()]
		var along := (float(k) - 0.5) * BAY_W
		_queue("res://mk_upper_%s.png" % bay, Vector2(BAY_W, up_h), Transform3D(b, front + f * along + Vector3(0, y0 + SHOP_H - 0.25 + up_h * 0.5, 0)))
	var box_h := SHOP_H + up_h * 0.86
	var bb := _scaled(Basis.looking_at(f, Vector3.UP), Vector3(DEPTH, box_h, UNIT))
	bricks.append(Transform3D(bb, Vector3(centre.x, y0 + box_h * 0.5, centre.z)))
	_blocks.append(bricks.back())
	return true


func _build_terraces() -> void:
	var bricks: Array = []
	for side: float in [-1.0, 1.0]:
		var last := ""
		var d := 4.0
		while d < length:
			var k0 := absf(curvature_at(d - UNIT * 0.6))
			var k1 := absf(curvature_at(d + UNIT * 0.6))
			var skip := k0 > 0.004 or k1 > 0.004 \
				or absf(wrapf(d - _bridge_d, -length * 0.5, length * 0.5)) < UNIT \
				or absf(wrapf(d, -length * 0.5, length * 0.5)) < UNIT * 0.6
			var c := pos_at(d)
			var f := forward_at(d)
			var r := right_at(d)
			var away := r * side
			var in_square := absf(wrapf(d - _square_d, -length * 0.5, length * 0.5)) < 48.0 and side * r.dot(Vector3(0, 0, -1)) > 0.0
			if not skip:
				var shop: String = SHOP_FRONTS[_prop_rng.randi() % SHOP_FRONTS.size()]
				if shop == last:
					shop = SHOP_FRONTS[(SHOP_FRONTS.find(shop) + 1) % SHOP_FRONTS.size()]
				# the market square opens up on the outer side of the bottom street:
				# its terrace stands at the back of the square instead
				var face := FACE + (30.0 if in_square else 0.0)
				if _terrace_unit(c, away, f, face, shop, bricks):
					last = shop
					if shop == "diner" and _prop_rng.randf() < 0.6:
						_pub_sign(c, away, f, face)
			d += UNIT
	_corner_units(bricks)
	var brick := _shader_mat("res://warehouse.gdshader")
	brick.set_shader_parameter("wall_tex", load("res://tex_brick.jpg"))
	brick.set_shader_parameter("roof_tex", load("res://tex_corrugated.jpg"))
	brick.set_shader_parameter("tint", 0.0)
	brick.set_shader_parameter("tile", 3.5)
	brick.set_shader_parameter("doors", false)
	var cols: Array = []
	for _i in bricks.size():
		cols.append(Color(_prop_rng.randf(), 0, 0))
	_multimesh(BoxMesh.new(), brick, bricks, cols)


## The Red Lion's hanging sign, sticking out from the wall over the pavement.
func _pub_sign(c: Vector3, away: Vector3, f: Vector3, face: float) -> void:
	var p := c + away * (face - 1.3) + f * (UNIT * 0.5 - 0.3)
	var h := 2.2
	var w := h * 0.667
	for s: float in [1.0, -1.0]:
		var zf := -f * s
		var b := Basis(Vector3.UP.cross(zf).normalized(), Vector3.UP, zf)
		_queue("res://mk_pubsign.png", Vector2(w, h), Transform3D(b, p + zf * 0.02 + Vector3(0, SHOP_H + 1.4, 0)))


## Saturday market: stalls in two rows on the open square, crates beside them.
func _build_square() -> void:
	var d := _square_d - 40.0
	var row := 0
	while d < _square_d + 40.0:
		var c := pos_at(d)
		var f := forward_at(d)
		var r := right_at(d)
		var side := 1.0 if r.dot(Vector3(0, 0, -1)) > 0.0 else -1.0
		var away := r * side
		for depth_row in 2:
			var off := FACE + 4.0 + depth_row * 11.0 + _prop_rng.randf_range(-0.6, 0.6)
			var p := c + away * off + f * _prop_rng.randf_range(-0.8, 0.8)
			var stall: String = STALLS[(row + depth_row * 2) % STALLS.size()]
			var w := 4.6
			var h := w / 1.38
			var zf := (-away).rotated(Vector3.UP, _prop_rng.randf_range(-0.12, 0.12))
			var b := Basis(Vector3.UP.cross(zf).normalized(), Vector3.UP, zf)
			_queue("res://mk_stall_%s.png" % stall, Vector2(w, h), Transform3D(b, Vector3(p.x, c.y + 0.1 + h * 0.5, p.z)))
			if _prop_rng.randf() < 0.45:
				var cp := p + f * (w * 0.5 + 0.9) * (1.0 if _prop_rng.randf() < 0.5 else -1.0)
				_put("crates", Transform3D(Basis(Vector3.UP, _prop_rng.randf() * TAU), Vector3(cp.x, c.y + 0.1, cp.z)))
		row += 1
		d += 7.5
	# Market banner strung across the road at the square
	_across("res://mk_banner.png", _square_d - 46.0, 6.6, 6.0, 1.0)


## A flat card strung across the road between the terraces, facing oncoming riders.
func _across(path: String, d: float, y: float, w: float, repeat: float) -> void:
	var c := pos_at(d)
	var f := forward_at(d)
	var tex: Texture2D = load(path)
	var h := w / repeat * float(tex.get_height()) / float(tex.get_width())
	var zf := -f
	var b := Basis(Vector3.UP.cross(zf).normalized(), Vector3.UP, zf)
	_queue(path, Vector2(w, h), Transform3D(b, c + Vector3(0, y, 0)))


## Bunting across the street every ~40 m on the straights (three swags per string).
func _build_bunting() -> void:
	var d := 30.0
	var k := 0
	while d < length - 20.0:
		if absf(curvature_at(d)) < 0.004 and absf(wrapf(d - _bridge_d, -length * 0.5, length * 0.5)) > 20.0:
			var path := "res://mk_bunting_a.png" if k % 2 == 0 else "res://mk_bunting_b.png"
			_across_tiled(path, d, 7.8 + (k % 3) * 0.4)
			k += 1
		d += 40.0


func _across_tiled(path: String, d: float, y: float) -> void:
	# three copies side by side so each flag is a sensible size
	var c := pos_at(d)
	var f := forward_at(d)
	var r := right_at(d)
	var tex: Texture2D = load(path)
	var w := FACE * 2.0 / 3.0
	var h := w * float(tex.get_height()) / float(tex.get_width())
	var zf := -f
	var b := Basis(Vector3.UP.cross(zf).normalized(), Vector3.UP, zf)
	for i in 3:
		var along := (float(i) - 1.0) * w
		_queue(path, Vector2(w, h), Transform3D(b, c + r * along + Vector3(0, y - h * 0.3, 0)))


## Victorian railway bridge over the street: painted front and back faces with the arch cut out,
## a brick vault through the middle, and the train crossing on top.
func _build_rail_bridge() -> void:
	var c := pos_at(_bridge_d)
	var f := forward_at(_bridge_d)
	var r := right_at(_bridge_d)
	var tex: Texture2D = load("res://mk_bridge.png")
	var aspect := float(tex.get_width()) / float(tex.get_height())
	# arch opening (fractions of the art): x 0.3055..0.5885, crown 0.568, springing 0.758 from the top
	var open_frac := 0.5885 - 0.3055
	var bw := 26.0 / open_frac
	var bh := bw / aspect
	var arch_cx := ((0.3055 + 0.5885) * 0.5 - 0.5) * bw   # arch centre offset from the card centre
	var spring_y := bh * (1.0 - 0.758)
	var crown_y := bh * (1.0 - 0.568)
	var half_open := open_frac * bw * 0.5
	var depth := 9.0
	var root := Node3D.new()
	# local: x across the road (= r), z along the road (= -f is "towards the rider")
	root.transform = Transform3D(Basis(r, Vector3.UP, -f), Vector3(c.x, c.y, c.z) - r * arch_cx)
	add_child(root)
	var mat := _card_mat("res://mk_bridge.png")
	_card(root, mat, Vector2(bw, bh), Transform3D(Basis.IDENTITY, Vector3(0, bh * 0.5, depth * 0.5)))
	_card(root, mat, Vector2(bw, bh), Transform3D(Basis(Vector3.UP, PI), Vector3(0, bh * 0.5, -depth * 0.5)))
	# vault: jamb walls + semi-elliptical barrel, brick inside
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ax := arch_cx
	var prof: Array[Vector2] = []
	prof.append(Vector2(ax - half_open, 0.0))
	for k in 17:
		var a := PI - PI * float(k) / 16.0
		prof.append(Vector2(ax + cos(a) * half_open, spring_y + sin(a) * (crown_y - spring_y)))
	prof.append(Vector2(ax + half_open, 0.0))
	for i in prof.size() - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		var tang := (p1 - p0).normalized()
		var n := Vector3(tang.y, -tang.x, 0)      # points into the opening
		var q := [Vector3(p0.x, p0.y, -depth * 0.5), Vector3(p1.x, p1.y, -depth * 0.5), Vector3(p1.x, p1.y, depth * 0.5), Vector3(p0.x, p0.y, depth * 0.5)]
		for idx: int in [0, 2, 1, 0, 3, 2]:
			st.set_normal(n)
			st.add_vertex(q[idx])
	var vault := MeshInstance3D.new()
	vault.mesh = st.commit()
	vault.material_override = _ground("res://tex_brick.jpg", 3.0, Color(0.6, 0.55, 0.52))
	root.add_child(vault)
	# solid core between the two faces so nothing shows through around the arch
	var core := Rider.toon_material(Color(0.18, 0.13, 0.12), false)
	var left_w := (ax - half_open) + bw * 0.5
	var right_w := bw * 0.5 - (ax + half_open)
	_box(root, Vector3(left_w, bh * 0.85, depth - 0.1), Vector3(-bw * 0.5 + left_w * 0.5, bh * 0.85 * 0.5, 0), core)
	_box(root, Vector3(right_w, bh * 0.85, depth - 0.1), Vector3(bw * 0.5 - right_w * 0.5, bh * 0.85 * 0.5, 0), core)
	_box(root, Vector3(half_open * 2.0, bh * 0.85 - crown_y, depth - 0.1), Vector3(ax, crown_y + (bh * 0.85 - crown_y) * 0.5, 0), core)
	_blocks.append(Transform3D(root.transform.basis * Basis.from_scale(Vector3(bw, bh, depth)), root.transform * Vector3(0, bh * 0.5, 0)))


## Start/finish: the Saturday Market banner on a scaffold gantry over the grid.
func _build_market_start() -> void:
	var f := forward_at(0.0)
	var c := pos_at(0.0)
	var gantry := Node3D.new()
	gantry.transform = Transform3D(Basis.looking_at(f, Vector3.UP), c)
	add_child(gantry)
	var steel := _steel(Color(0.75, 0.75, 0.78), 2.0)
	for side: float in [-1.0, 1.0]:
		_box(gantry, Vector3(0.5, 8.4, 0.5), Vector3(side * (ROAD_W * 0.5 + 0.9), 4.2, 0), steel)
	_box(gantry, Vector3(ROAD_W + 2.4, 0.4, 0.4), Vector3(0, 8.2, 0), steel)
	var w := 8.0
	var h := w * 690.0 / 931.0
	# looking_at(f): local -Z is forward, so the side facing the grid is +Z
	_card(gantry, _card_mat("res://mk_banner.png", false, false), Vector2(w, h), Transform3D(Basis.IDENTITY, Vector3(0, 8.0 - h * 0.5, 0.06)))
	_card(gantry, _card_mat("res://mk_banner.png", false, false), Vector2(w, h), Transform3D(Basis(Vector3.UP, PI), Vector3(0, 8.0 - h * 0.5, -0.06)))


## Shops wrapped round the outside of every corner, and one across the inside, so the
## street never opens onto empty paving.
func _corner_units(bricks: Array) -> void:
	var rc := 17.0
	for cn: Array in _corners:
		var cen: Vector2 = cn[0]
		var bis: Vector2 = cn[1]
		var a0: float = cn[2]
		var span: float = cn[3]
		var rf := rc + FACE
		var n := maxi(2, int(round(absf(span) * rf / UNIT)))
		for k in n:
			var a := a0 + span * (float(k) + 0.5) / float(n)
			var dir := Vector2(cos(a), sin(a))
			var front := cen + dir * rf
			var away := Vector3(dir.x, 0, dir.y)
			var along := Vector3(-dir.y, 0, dir.x)
			var shop: String = SHOP_FRONTS[_prop_rng.randi() % SHOP_FRONTS.size()]
			_terrace_unit(Vector3(front.x, 0, front.y), away, along, 0.0, shop, bricks, false)
		# inside of the corner: one shop across the corner, facing the apex of the bend
		var mid := cen - bis * rc
		var front_in := mid + bis * FACE
		var away_in := Vector3(bis.x, 0, bis.y)
		var along_in := Vector3(-bis.y, 0, bis.x)
		var shop_in: String = SHOP_FRONTS[_prop_rng.randi() % SHOP_FRONTS.size()]
		_terrace_unit(Vector3(front_in.x, 0, front_in.y), away_in, along_in, 0.0, shop_in, bricks, false)
