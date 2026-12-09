class_name SunsetTrack
extends Track

## Sunset City Grand Prix — the original 1986 pink-sunset circuit.

var blimp: Node3D
var _blimp_t := 0.0

const PALETTE := [
	Color(0.93, 0.45, 0.62), Color(0.55, 0.38, 0.78), Color(0.25, 0.6, 0.68),
	Color(0.98, 0.66, 0.5), Color(0.42, 0.3, 0.6), Color(0.85, 0.35, 0.45),
	Color(0.32, 0.45, 0.72), Color(0.96, 0.8, 0.58),
]
const SLOGANS := [
	"RACE A BRIGHTER TOMORROW", "YOUTH DRIVE FURTHER", "RIDE WEIRD",
	"MECHANICS MAKE A BRIGHTER TOMORROW", "1986", "HIGHER  FASTER  WEIRDER",
	"SMALL WHEELS  BIG DREAMS", "SAME KIDS  DIFFERENT TOMORROW",
]
const NEON := [
	Color(1.0, 0.3, 0.75), Color(0.3, 0.95, 1.0), Color(1.0, 0.85, 0.3), Color(0.6, 1.0, 0.4),
]


func _init() -> void:
	track_name = "SUNSET CITY"


func _shape(th: float) -> Vector3:
	var r := 120.0 + 34.0 * sin(2.0 * th + 0.5) + 16.0 * sin(3.0 * th)
	return Vector3(cos(th) * r * 1.3, 3.5 * sin(2.0 * th + 1.2) + 1.8 * sin(5.0 * th + 1.0), sin(th) * r)


func _dress() -> void:
	_build_environment_ground()
	_build_road()
	_build_city()
	_build_skyline()
	_build_palms()
	_build_signs()
	_build_start_area()
	_build_blimp()

func setup_environment(parent: Node) -> DirectionalLight3D:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.2, 0.58)
	sky_mat.sky_horizon_color = Color(1.0, 0.56, 0.5)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_horizon_color = Color(1.0, 0.56, 0.5)
	sky_mat.ground_bottom_color = Color(0.2, 0.12, 0.28)
	sky_mat.sun_angle_max = 8.0
	sky_mat.sun_curve = 0.08
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.88, 0.5, 0.58)
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.55)
	sun.light_energy = 1.25
	sun.rotation = Vector3(deg_to_rad(-14.0), deg_to_rad(35.0), 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	parent.add_child(sun)
	return sun


func _building_material(energy := 1.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://building.gdshader")
	m.set_shader_parameter("window_energy", energy)
	return m


func _build_environment_ground() -> void:
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3000, 3000)
	ground.mesh = pm
	ground.position = Vector3(0, min_y - 3.5, 0)
	ground.material_override = Rider.toon_material(Color(0.22, 0.16, 0.3), false)
	add_child(ground)


func _build_road() -> void:
	var road_mat := ShaderMaterial.new()
	road_mat.shader = load("res://road.gdshader")
	var half := ROAD_W * 0.5
	_ribbon(-half, half, 0.02, 0.02, road_mat, true)
	var walk := Rider.toon_material(Color(0.78, 0.6, 0.68), false)
	_ribbon(half, half + WALK_W, 0.18, 0.18, walk)
	_ribbon(-half - WALK_W, -half, 0.18, 0.18, walk)
	var block := Rider.toon_material(Color(0.36, 0.3, 0.44), false)
	_ribbon(half + WALK_W, half + WALK_W + BLOCK_W, 0.1, 0.1, block)
	_ribbon(-half - WALK_W - BLOCK_W, -half - WALK_W, 0.1, 0.1, block)
	var wall := Rider.toon_material(Color(0.3, 0.24, 0.38), false)
	wall.cull_mode = BaseMaterial3D.CULL_DISABLED
	_skirt(half + WALK_W + BLOCK_W, min_y - 4.0, wall)
	_skirt(-half - WALK_W - BLOCK_W, min_y - 4.0, wall)


func _build_city() -> void:
	var xforms: Array = []
	var colors: Array = []
	var d := 0.0
	while d < length:
		for side: float in [-1.0, 1.0]:
			if _rng.randf() < 0.22:
				continue
			# keep the grandstand side clear around the start
			if side > 0.0 and (d < 45.0 or d > length - 35.0):
				continue
			var w := _rng.randf_range(8.0, 13.0)
			var dep := _rng.randf_range(8.0, 14.0)
			var h := _rng.randf_range(9.0, 26.0)
			if _rng.randf() < 0.25:
				h = _rng.randf_range(30.0, 55.0)
			var off := ROAD_W * 0.5 + WALK_W + 2.0 + dep * 0.5 + _rng.randf_range(0.0, 8.0)
			off *= side
			var c := pos_at(d)
			var r := right_at(d)
			var p := c + r * off
			if not _clear_of_track(p, ROAD_W * 0.5 + WALK_W + 0.5 + dep * 0.5):
				continue
			var b := _scaled(Basis.looking_at(forward_at(d), Vector3.UP), Vector3(w, h, dep))
			xforms.append(Transform3D(b, Vector3(p.x, c.y + h * 0.5, p.z)))
			colors.append(PALETTE[_rng.randi() % PALETTE.size()])
		d += _rng.randf_range(12.0, 16.0)
	var box := BoxMesh.new()
	_multimesh(box, _building_material(), xforms, colors)


func _build_skyline() -> void:
	var xforms: Array = []
	var colors: Array = []
	for i in 90:
		var a := TAU * float(i) / 90.0 + _rng.randf_range(-0.02, 0.02)
		var dist := _rng.randf_range(380.0, 520.0)
		var w := _rng.randf_range(18.0, 40.0)
		var h := _rng.randf_range(40.0, 150.0)
		if _rng.randf() < 0.15:
			h = _rng.randf_range(170.0, 240.0)
		var p := Vector3(cos(a) * dist * 1.3, min_y - 3.5 + h * 0.5, sin(a) * dist)
		var b := _scaled(Basis(Vector3.UP, -a), Vector3(w, h, w))
		xforms.append(Transform3D(b, p))
		var col: Color = PALETTE[_rng.randi() % PALETTE.size()]
		colors.append(col.darkened(0.45))
	_multimesh(BoxMesh.new(), _building_material(2.2), xforms, colors)


func _build_palms() -> void:
	var trunk_x: Array = []
	var trunk_c: Array = []
	var leaf_x: Array = []
	var leaf_c: Array = []
	var d := 8.0
	while d < length:
		for side: float in [-1.0, 1.0]:
			if side > 0.0 and (d < 45.0 or d > length - 35.0):
				continue
			var c := pos_at(d)
			var r := right_at(d)
			var base := c + r * side * (ROAD_W * 0.5 + 3.2) + Vector3(0, 0.18, 0)
			var h := _rng.randf_range(6.0, 9.0)
			var tilt := Basis(Vector3.FORWARD, _rng.randf_range(-0.12, 0.12))
			trunk_x.append(Transform3D(_scaled(tilt, Vector3(1, h, 1)), base + tilt * Vector3(0, h * 0.5, 0)))
			trunk_c.append(Color(0.45, 0.3, 0.25))
			var top := base + tilt * Vector3(0, h, 0)
			var spin := _rng.randf() * TAU
			for k in 6:
				var yaw := spin + TAU * float(k) / 6.0
				var lb := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.45)
				leaf_x.append(Transform3D(lb, top + lb * Vector3(0, 0, -1.3)))
				leaf_c.append(Color(0.12, 0.42, 0.38))
		d += _rng.randf_range(20.0, 28.0)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.26
	trunk.height = 1.0
	trunk.radial_segments = 8
	var trunk_mat := Rider.toon_material(Color(1, 1, 1), false)
	trunk_mat.vertex_color_use_as_albedo = true
	_multimesh(trunk, trunk_mat, trunk_x, trunk_c)
	var leaf := BoxMesh.new()
	leaf.size = Vector3(0.7, 0.08, 2.8)
	var leaf_mat := Rider.toon_material(Color(1, 1, 1), false)
	leaf_mat.vertex_color_use_as_albedo = true
	_multimesh(leaf, leaf_mat, leaf_x, leaf_c)


func _build_signs() -> void:
	var post_mat := Rider.toon_material(Color(0.2, 0.17, 0.25), false)
	var panel_mat := Rider.toon_material(Color(0.1, 0.07, 0.14), false)
	var count := SLOGANS.size()
	for i in count:
		var d := length * (float(i) + 0.55) / float(count)
		var side := 1.0 if i % 2 == 0 else -1.0
		var c := pos_at(d)
		var r := right_at(d)
		var f := forward_at(d)
		var root := Node3D.new()
		root.position = c + r * side * (ROAD_W * 0.5 + 4.0)
		# face oncoming riders
		root.basis = Basis.looking_at(-f, Vector3.UP).rotated(Vector3.UP, side * 0.5)
		add_child(root)
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.4, 7.0, 0.4)
		post.mesh = pm
		post.material_override = post_mat
		post.position = Vector3(0, 3.5, 0)
		root.add_child(post)
		var text: String = SLOGANS[i]
		var width := 3.0 + text.length() * 0.85
		var panel := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, 2.6, 0.3)
		panel.mesh = bm
		panel.material_override = panel_mat
		panel.position = Vector3(0, 8.2, 0)
		root.add_child(panel)
		var lbl := _sign_label(text, NEON[i % NEON.size()], 64)
		lbl.position = Vector3(0, 8.2, -0.2)
		lbl.rotation.y = PI
		root.add_child(lbl)


func _build_start_area() -> void:
	var f := forward_at(0.0)
	var r := right_at(0.0)
	var c := pos_at(0.0)
	var sb := Basis.looking_at(f, Vector3.UP)

	# Start gantry
	var gantry := Node3D.new()
	gantry.transform = Transform3D(sb, c)
	add_child(gantry)
	var post_mat := Rider.toon_material(Color(0.85, 0.2, 0.5), false)
	for side: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.6, 7.5, 0.6)
		post.mesh = pm
		post.material_override = post_mat
		post.position = Vector3(side * (ROAD_W * 0.5 + 0.8), 3.75, 0)
		gantry.add_child(post)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(ROAD_W + 2.2, 1.6, 0.6)
	beam.mesh = bm
	beam.material_override = Rider.toon_material(Color(0.1, 0.07, 0.14), false)
	beam.position = Vector3(0, 7.2, 0)
	gantry.add_child(beam)
	var title := _sign_label("UNICYCLONE GRAND PRIX", Color(1.0, 0.85, 0.3), 56)
	title.position = Vector3(0, 7.2, 0.35)
	gantry.add_child(title)
	var title_back := _sign_label("FINISH", Color(1.0, 0.3, 0.75), 64)
	title_back.position = Vector3(0, 7.2, -0.35)
	title_back.rotation.y = PI
	gantry.add_child(title_back)

	# Grandstand on the right of the start straight
	var stand := Node3D.new()
	stand.transform = Transform3D(sb, c + r * (ROAD_W * 0.5 + WALK_W + 3.0) + f * 5.0)
	add_child(stand)
	var stand_mat := Rider.toon_material(Color(0.55, 0.5, 0.62), false)
	var crowd_x: Array = []
	var crowd_c: Array = []
	for row in 4:
		var step := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(4.0, 1.0 + row * 1.1, 60.0)
		step.mesh = sm
		step.material_override = stand_mat
		step.position = Vector3(2.0 + row * 4.0, (1.0 + row * 1.1) * 0.5, 0)
		stand.add_child(step)
		for k in 34:
			var z := -28.0 + k * 1.7 + _rng.randf_range(-0.3, 0.3)
			var local := Vector3(2.0 + row * 4.0 + _rng.randf_range(-1.0, 1.0), 1.0 + row * 1.1 + 0.55, z)
			crowd_x.append(stand.transform * Transform3D(Basis.IDENTITY, local))
			crowd_c.append(Color.from_hsv(_rng.randf(), 0.6, 0.95))
	var person := CapsuleMesh.new()
	person.radius = 0.3
	person.height = 1.1
	var crowd_mat := Rider.toon_material(Color(1, 1, 1), false)
	crowd_mat.vertex_color_use_as_albedo = true
	_multimesh(person, crowd_mat, crowd_x, crowd_c)
	var banner := _sign_label("SPEED  ·  FRIENDSHIP  ·  PROGRESS", Color(0.3, 0.95, 1.0), 64)
	banner.position = Vector3(18.0, 7.5, 0)
	banner.rotation.y = -PI / 2
	stand.add_child(banner)


func _build_blimp() -> void:
	blimp = Node3D.new()
	add_child(blimp)
	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 10.0
	cm.height = 52.0
	body.mesh = cm
	body.rotation = Vector3(PI / 2, 0, 0)
	body.material_override = Rider.toon_material(Color(0.82, 0.8, 0.86), true)
	blimp.add_child(body)
	var fin := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.0, 12.0, 8.0)
	fin.mesh = fm
	fin.position = Vector3(0, 6.0, 24.0)
	fin.material_override = Rider.toon_material(Color(0.9, 0.3, 0.5), false)
	blimp.add_child(fin)
	for side: float in [-1.0, 1.0]:
		var l := _sign_label("HIGHER  FASTER  WEIRDER", Color(1.0, 0.4, 0.7), 96)
		l.pixel_size = 0.05
		l.position = Vector3(side * 10.3, 0, 0)
		l.rotation.y = side * PI / 2
		blimp.add_child(l)


func _process(delta: float) -> void:
	if blimp == null:
		return
	_blimp_t += delta * 0.025
	var p := Vector3(cos(_blimp_t) * 240.0, 85.0, sin(_blimp_t) * 170.0)
	var ahead := Vector3(cos(_blimp_t + 0.05) * 240.0, 85.0, sin(_blimp_t + 0.05) * 170.0)
	blimp.position = p
	blimp.look_at(ahead, Vector3.UP)
