class_name Rider
extends Node3D

## A cel-shaded steampunk mech unicycle and teen rider built from primitives.
## Animated from speed + cadence, with road spray, corner sparks and exhaust steam.

const THIGH := 0.46
const SHIN := 0.46

# Generated-model assembly (chassis.glb / wheel.glb / rider.glb, see README)
const CHASSIS_SCALE := 0.62
const CHASSIS_HUB := Vector3(-0.075, -0.375, 0.0)   # wheel centre in chassis model units
const CHASSIS_WHEEL_R := 0.55                        # wheel radius in chassis model units
const CHASSIS_SEAT := Vector3(0.2, 0.4, 0.0)        # seat top in chassis model units
const CHASSIS_BARS := Vector3(-0.2, 0.78, 0.28)     # handlebar grip in chassis model units
const CHASSIS_EXHAUST := Vector3(0.82, 0.72, 0.0)
const WHEEL_MODEL_R := 0.95
const CHAR_HEIGHT := 1.65
const CHAR_MODEL_HEIGHT := 1.9

var WHEEL_R := 0.42
var CRANK_LEN := 0.14
var HIP_Y := 1.12
var PEDAL_X := 0.17
var mech_model := false
var mech_kind := "art"
var char_height := 1.65
var crank_center := Vector3.ZERO   # pedal circle centre (lean_root space); defaults to the hub

## Generated mech models. hub/r_model are model units; hip (= seat top), peg and bars were
## measured by hand in metres at the original fit scale and get multiplied by BIKE_SCALE.
const BIKE_SCALE := 0.85
var peg := Vector3(0.3, 0.35, 0.0)
const GLB_MECHS := {
	"sakura": {
		"body": "res://sakura_body.glb", "wheel": "",   # tyre left in the body: static wheel
		"hub": Vector3(-0.19, -0.225, 0.0), "r_model": 0.73, "tyre_hw": 0.199, "r": 0.55,
		"hip": Vector3(0.0, 1.080, 0.400), "bars": Vector3(0.330, 1.210, -0.050),
		"peg": Vector3(0.300, 0.355, 0.300), "crank_len": 0.08, "pedal_x": 0.3,
		"exhaust": Vector3(0.0, 1.07, 0.81), "char_height": 1.75,
	},
	"diesel_combo": {
		"body": "res://diesel_combo.glb", "wheel": "", "yaw": PI, "rider_included": true,
		"hub": Vector3(0.0, -0.420, 0.210), "r_model": 0.530, "tyre_hw": 0.170, "r": 0.583,
		"hip": Vector3(0.0, 1.0, 0.3), "bars": Vector3(0.33, 1.2, 0.0),
		"peg": Vector3(0.3, 0.35, 0.0), "crank_len": 0.08, "pedal_x": 0.3,
		"exhaust": Vector3(0.0, 1.485, 0.840), "char_height": 1.85,
	},
	"thorne_combo": {
		"body": "res://thorne_combo.glb", "wheel": "", "yaw": PI, "rider_included": true,
		"hub": Vector3(0.0, -0.426, 0.199), "r_model": 0.529, "tyre_hw": 0.122, "r": 0.55,
		"hip": Vector3(0.0, 1.0, 0.3), "bars": Vector3(0.33, 1.2, 0.0),
		"peg": Vector3(0.3, 0.35, 0.0), "crank_len": 0.08, "pedal_x": 0.3,
		"exhaust": Vector3(0.0, 1.36, 0.94), "char_height": 1.8,
	},
	"pixie_combo": {
		"body": "res://pixie_combo.glb", "wheel": "", "yaw": PI, "rider_included": true,
		"hub": Vector3(0.0, -0.354, 0.098), "r_model": 0.605, "tyre_hw": 0.147, "r": 0.605,
		"hip": Vector3(0.0, 1.0, 0.3), "bars": Vector3(0.33, 1.2, 0.0),
		"peg": Vector3(0.3, 0.35, 0.0), "crank_len": 0.08, "pedal_x": 0.3,
		"exhaust": Vector3(0.0, 0.91, 0.81), "char_height": 1.65,
	},
	"koi_combo": {
		"body": "res://koi_combo.glb", "wheel": "", "yaw": PI, "rider_included": true,
		"hub": Vector3(0.0, -0.432, 0.185), "r_model": 0.518, "tyre_hw": 0.142, "r": 0.539,
		"hip": Vector3(0.0, 1.0, 0.3), "bars": Vector3(0.33, 1.2, 0.0),
		"peg": Vector3(0.3, 0.35, 0.0), "crank_len": 0.08, "pedal_x": 0.3,
		"exhaust": Vector3(-0.26, 1.14, 0.81), "char_height": 1.75,
	},
	"mono": {
		"body": "res://bike_mono.glb", "wheel": "", "yaw": -PI / 2,
		"hub": Vector3(-0.151, -0.135, 0.000), "r_model": 0.791, "r": 0.567,
		"hip": Vector3(0.0, 1.030, 0.380), "bars": Vector3(0.330, 1.220, 0.050),
		"peg": Vector3(0.280, 0.355, -0.270), "crank_len": 0.08, "pedal_x": 0.280,
		"exhaust": Vector3(0.000, 1.249, 0.788), "char_height": 1.75,
	},
	"apoc": {
		"body": "res://bike_apoc.glb", "wheel": "", "yaw": -PI / 2,
		"hub": Vector3(-0.121, -0.114, 0.000), "r_model": 0.838, "tyre_hw": 0.205, "r": 0.617,
		"hip": Vector3(0.0, 0.990, 0.400), "bars": Vector3(0.300, 1.170, 0.120),
		"peg": Vector3(0.300, 0.355, -0.200), "crank_len": 0.08, "pedal_x": 0.280,
		"exhaust": Vector3(0.000, 1.169, 0.767), "char_height": 1.75,
	},
	"viking": {
		"body": "res://bike_viking.glb", "wheel": "", "yaw": PI,
		"hub": Vector3(0.000, -0.156, 0.282), "r_model": 0.710, "r": 0.640,
		"hip": Vector3(0.0, 1.000, 0.380), "bars": Vector3(0.360, 1.220, 0.120),
		"peg": Vector3(0.350, 0.300, 0.250), "crank_len": 0.08, "pedal_x": 0.325,
		"exhaust": Vector3(0.000, 1.417, 1.105), "char_height": 1.75,
	},
	"koi": {
		"body": "res://bike_koi.glb", "wheel": "", "yaw": -PI / 2,
		"hub": Vector3(-0.226, -0.320, 0.000), "r_model": 0.632, "r": 0.489,
		"hip": Vector3(0.0, 0.990, 0.320), "bars": Vector3(0.330, 1.130, 0.050),
		"peg": Vector3(0.320, 0.300, 0.000), "crank_len": 0.08, "pedal_x": 0.282,
		"exhaust": Vector3(0.000, 1.393, 0.898), "char_height": 1.75,
	},
}

# Code-built mech from the concept sheet
const ART_R := 0.5          # wheel radius (m)
const ART_W := 0.46           # tyre width (m)
const ART_SEAT_Y := 1.07
const ART_SEAT_Z := 0.24
var seat_z := 0.02
var bars := Vector3(0.17, 1.06, -0.08)

## Characters generated already in a seated riding pose: mounted rigidly, no rig needed.
## unit = metres per model unit (from head size vs the standing model); contact = the point
## that rests on the saddle, in model units (model faces +Z).
const SEATED := {
	"knucks_seated": {"file": "res://knucks_seated.glb", "unit": 0.747, "contact": Vector3(0.0, -0.28, -0.30), "shift": Vector3(0.0, 0.0, 0.07)},
}
var seated_model: Node3D

# Skinned hero character
var hero: Node3D
var skel: Skeleton3D
var _b := {}            # bone name -> index
var _rest := {}         # bone name -> rest head position (skeleton space)
var exhaust_pos := Vector3.ZERO

static var _outline: ShaderMaterial
static var _soft_tex: GradientTexture2D

var lean_root: Node3D
var wheel_pivot: Node3D
var crank_pivot: Node3D
var torso_root: Node3D
var arm_l: Node3D
var arm_r: Node3D
var thigh_l: MeshInstance3D
var thigh_r: MeshInstance3D
var shin_l: MeshInstance3D
var shin_r: MeshInstance3D
var shoe_l: MeshInstance3D
var shoe_r: MeshInstance3D
var bubble: Label3D
var name_tag: Label3D
var tag_color := Color.WHITE

var spray: GPUParticles3D
var sparks: GPUParticles3D
var steam: Array[GPUParticles3D] = []

var wet := 0.0          ## 0 dry road, 1 soaked (spray amount)
var wheel_angle := 0.0
var wheel_fx: Array[ShaderMaterial] = []   ## fake-spin overlays on fused tyres (v0.29)
var _spin_phase := 0.0
var _spark_t := 0.0
var _spark_on := false
var crank_angle := 0.0
var t := 0.0
var bubble_time := 0.0
var _speed := 0.0
var _wobble := 0.0
var _flail := 0.0


func setup(cfg: Dictionary) -> void:
	var frame_col: Color = cfg.get("frame", Color(0.85, 0.65, 0.25))
	var accent: Color = cfg.get("accent", Color(0.55, 0.22, 0.14))
	var jacket: Color = cfg.get("jacket", Color(0.85, 0.15, 0.15))
	var pants: Color = cfg.get("pants", Color(0.15, 0.45, 0.55))
	var hair: Color = cfg.get("hair", Color(0.45, 0.25, 0.12))
	var skin: Color = cfg.get("skin", Color(0.98, 0.8, 0.66))
	var style: String = cfg.get("hair_style", "puffy")
	var plate_text: String = cfg.get("plate", "")
	tag_color = cfg.get("tag", Color.WHITE)

	var m_frame := _toon(frame_col)
	var m_accent := _toon(accent)
	var m_tyre := _toon(Color(0.1, 0.09, 0.12))
	var m_metal := _toon(Color(0.62, 0.62, 0.66))
	var m_dark := _toon(Color(0.18, 0.16, 0.16))
	var m_jacket := _toon(jacket)
	var m_pants := _toon(pants)
	var m_hair := _toon(hair)
	var m_skin := _toon(skin)
	var m_shoe := _toon(Color(0.95, 0.95, 0.95))
	var m_goggle := _toon(Color(0.95, 0.6, 0.15))
	var m_gauge := _toon(Color(0.95, 0.93, 0.85))
	var m_light := StandardMaterial3D.new()
	m_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_light.albedo_color = Color(1.0, 0.95, 0.7)
	m_light.emission_enabled = true
	m_light.emission = Color(1.0, 0.9, 0.6)
	m_light.emission_energy_multiplier = 3.0

	lean_root = Node3D.new()
	add_child(lean_root)
	mech_kind = str(cfg.get("mech", "art"))
	if GLB_MECHS.has(mech_kind):
		var md: Dictionary = GLB_MECHS[mech_kind]
		if not ResourceLoader.exists(md["body"]) or (str(md["wheel"]) != "" and not ResourceLoader.exists(md["wheel"])):
			mech_kind = "art"
	if mech_kind == "glb" and not (ResourceLoader.exists("res://chassis.glb") and ResourceLoader.exists("res://wheel.glb")):
		mech_kind = "art"
	mech_model = mech_kind == "glb"
	if mech_kind == "art":
		WHEEL_R = ART_R
		CRANK_LEN = 0.09
		PEDAL_X = ART_W * 0.5 + 0.15
		HIP_Y = ART_SEAT_Y + 0.05
		seat_z = ART_SEAT_Z
		bars = Vector3(0.3, 1.27, -0.1)
		exhaust_pos = Vector3(0.13, 1.38, 0.98)
	if GLB_MECHS.has(mech_kind):
		var md: Dictionary = GLB_MECHS[mech_kind]
		var bs := BIKE_SCALE
		WHEEL_R = float(md["r"]) * bs
		var seat_top: Vector3 = md["hip"]
		HIP_Y = seat_top.y * bs + 0.08      # hip joint sits a little above the saddle
		seat_z = seat_top.z * bs
		bars = (md["bars"] as Vector3) * bs
		peg = (md["peg"] as Vector3) * bs
		crank_center = Vector3(0, peg.y, peg.z)
		CRANK_LEN = 0.0
		PEDAL_X = peg.x
		exhaust_pos = (md["exhaust"] as Vector3) * bs
		char_height = md["char_height"]
	if mech_model:
		var cs := CHASSIS_SCALE
		WHEEL_R = CHASSIS_WHEEL_R * cs
		CRANK_LEN = 0.1
		PEDAL_X = 0.2
		var seat := _chassis_to_rider(CHASSIS_SEAT)
		HIP_Y = seat.y + 0.06
		seat_z = seat.z
		var g := _chassis_to_rider(CHASSIS_BARS)
		bars = Vector3(absf(g.x), g.y, g.z)
		exhaust_pos = _chassis_to_rider(CHASSIS_EXHAUST)
	var hub_pos := Vector3(0, WHEEL_R, 0)
	if crank_center == Vector3.ZERO:
		crank_center = hub_pos

	wheel_pivot = Node3D.new()
	wheel_pivot.position = hub_pos
	lean_root.add_child(wheel_pivot)
	crank_pivot = Node3D.new()
	crank_pivot.position = crank_center
	lean_root.add_child(crank_pivot)

	if GLB_MECHS.has(mech_kind):
		_build_glb_mech(GLB_MECHS[mech_kind])
	elif mech_kind == "art":
		_build_art_mech(cfg)
	elif mech_model:
		_build_mech_model()
	else:
		# --- Wheel ---------------------------------------------------------
		var tyre := TorusMesh.new()
		tyre.inner_radius = WHEEL_R - 0.11
		tyre.outer_radius = WHEEL_R
		tyre.rings = 36
		tyre.ring_segments = 10
		_part(tyre, m_tyre, wheel_pivot, Vector3.ZERO, Vector3(0, 0, PI / 2))
		var spoke := BoxMesh.new()
		spoke.size = Vector3(0.03, (WHEEL_R - 0.1) * 2.0, 0.05)
		for i in 3:
			_part(spoke, m_metal, wheel_pivot, Vector3.ZERO, Vector3(i * PI / 3.0, 0, 0))

		# --- Mech armour: hub covers, front/top plates, headlight, gauge --------
		var disc := CylinderMesh.new()
		disc.top_radius = WHEEL_R * 0.62
		disc.bottom_radius = WHEEL_R * 0.66
		disc.height = 0.04
		disc.radial_segments = 20
		for side: float in [-1.0, 1.0]:
			_part(disc, m_frame, lean_root, hub_pos + Vector3(0.085 * side, 0, 0), Vector3(0, 0, PI / 2))
		var rp := WHEEL_R + 0.07
		var plate := BoxMesh.new()
		plate.size = Vector3(0.3, 0.05, 0.25)
		for k in 6:
			var a := -0.25 + 2.25 * float(k) / 5.0
			_part(plate, m_accent if k == 0 else m_frame, lean_root, hub_pos + Vector3(0, sin(a), -cos(a)) * rp, Vector3(a - PI / 2, 0, 0))
		var nose := BoxMesh.new()
		nose.size = Vector3(0.34, 0.07, 0.3)
		_part(nose, m_accent, lean_root, hub_pos + Vector3(0, sin(0.25), -cos(0.25)) * (rp + 0.03), Vector3(0.25 - PI / 2, 0, 0))
		var lamp := SphereMesh.new()
		lamp.radius = 0.08
		lamp.height = 0.12
		_part(lamp, m_light, lean_root, hub_pos + Vector3(0, 0.2, -(rp + 0.06)), Vector3.ZERO)
		var lamp_ring := TorusMesh.new()
		lamp_ring.inner_radius = 0.075
		lamp_ring.outer_radius = 0.1
		_part(lamp_ring, m_metal, lean_root, hub_pos + Vector3(0, 0.2, -(rp + 0.05)), Vector3(PI / 2, 0, 0))
		var gauge := CylinderMesh.new()
		gauge.top_radius = 0.075
		gauge.bottom_radius = 0.085
		gauge.height = 0.04
		var ga := 1.25
		_part(gauge, m_gauge, lean_root, hub_pos + Vector3(0, sin(ga), -cos(ga)) * (rp + 0.04), Vector3(ga - PI / 2, 0, 0))
		var needle := BoxMesh.new()
		needle.size = Vector3(0.012, 0.012, 0.06)
		_part(needle, m_accent, lean_root, hub_pos + Vector3(0, sin(ga), -cos(ga)) * (rp + 0.065), Vector3(ga - PI / 2, 0.6, 0))
		if plate_text != "":
			var pl := Label3D.new()
			pl.text = plate_text
			pl.font_size = 48
			pl.pixel_size = 0.0035
			pl.outline_size = 8
			pl.modulate = Color(0.1, 0.08, 0.06)
			pl.outline_modulate = Color(0.95, 0.9, 0.75)
			pl.position = hub_pos + Vector3(0, -0.02, -(rp + 0.07))
			pl.rotation = Vector3(0.2, PI, 0)
			lean_root.add_child(pl)

		# --- Engine block, coiled pipes, exhaust stacks -----------------------
		var engine := BoxMesh.new()
		engine.size = Vector3(0.2, 0.2, 0.22)
		_part(engine, m_dark, lean_root, Vector3(0, HIP_Y - 0.2, 0.14), Vector3.ZERO)
		var coil := TorusMesh.new()
		coil.inner_radius = 0.055
		coil.outer_radius = 0.08
		for side: float in [-1.0, 1.0]:
			_part(coil, m_frame, lean_root, Vector3(0.12 * side, HIP_Y - 0.24, 0.12), Vector3(0, 0, PI / 2))
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.045
		pipe.bottom_radius = 0.035
		pipe.height = 0.6
		var cap := CylinderMesh.new()
		cap.top_radius = 0.06
		cap.bottom_radius = 0.05
		cap.height = 0.07
		var axis := Vector3(0, cos(0.7), sin(0.7))
		for side: float in [-1.0, 1.0]:
			var centre := Vector3(0.17 * side, WHEEL_R + 0.15, 0.28)
			_part(pipe, m_metal, lean_root, centre, Vector3(0.7, 0, 0))
			_part(cap, m_dark, lean_root, centre + axis * 0.31, Vector3(0.7, 0, 0))
			var s := _particles(14, 1.1, 0.3, Color(0.95, 0.95, 0.95, 0.42), Vector3(0, 1, 0.3), 15.0, 0.8, 1.6, Vector3(0, 0.6, 0), 3.5)
			s.position = centre + axis * 0.36
			s.emitting = true
			lean_root.add_child(s)
			steam.append(s)

		# --- Frame + seat ------------------------------------------------------
		var post := BoxMesh.new()
		post.size = Vector3(0.045, HIP_Y - 0.04 - WHEEL_R, 0.05)
		for side: float in [-1.0, 1.0]:
			_part(post, m_frame, lean_root, Vector3(0.1 * side, WHEEL_R + (HIP_Y - 0.04 - WHEEL_R) * 0.5, 0), Vector3.ZERO)
		var seat := BoxMesh.new()
		seat.size = Vector3(0.22, 0.08, 0.36)
		_part(seat, m_tyre, lean_root, Vector3(0, HIP_Y - 0.04, 0.02), Vector3.ZERO)

		# --- Cranks ---------------------------------------------------------------
		var arm := BoxMesh.new()
		arm.size = Vector3(0.03, CRANK_LEN, 0.035)
		_part(arm, m_metal, crank_pivot, Vector3(-0.14, CRANK_LEN / 2.0, 0), Vector3.ZERO)
		_part(arm, m_metal, crank_pivot, Vector3(0.14, -CRANK_LEN / 2.0, 0), Vector3.ZERO)

	# --- Legs (positioned every frame with simple IK) -----------------------
	var thigh_mesh := CapsuleMesh.new()
	thigh_mesh.radius = 0.075
	thigh_mesh.height = THIGH + 0.1
	var shin_mesh := CapsuleMesh.new()
	shin_mesh.radius = 0.062
	shin_mesh.height = SHIN + 0.08
	thigh_l = _part(thigh_mesh, m_pants, lean_root, Vector3.ZERO, Vector3.ZERO)
	thigh_r = _part(thigh_mesh, m_pants, lean_root, Vector3.ZERO, Vector3.ZERO)
	shin_l = _part(shin_mesh, m_pants, lean_root, Vector3.ZERO, Vector3.ZERO)
	shin_r = _part(shin_mesh, m_pants, lean_root, Vector3.ZERO, Vector3.ZERO)
	var shoe := BoxMesh.new()
	shoe.size = Vector3(0.12, 0.1, 0.26)
	shoe_l = _part(shoe, m_shoe, lean_root, Vector3.ZERO, Vector3.ZERO)
	shoe_r = _part(shoe, m_shoe, lean_root, Vector3.ZERO, Vector3.ZERO)

	# --- Torso, head, hair, arms ----------------------------------------------
	torso_root = Node3D.new()
	torso_root.position = Vector3(0, HIP_Y, seat_z)
	lean_root.add_child(torso_root)
	var torso := CapsuleMesh.new()
	torso.radius = 0.18
	torso.height = 0.62
	_part(torso, m_jacket, torso_root, Vector3(0, 0.3, 0), Vector3.ZERO)
	var collar := TorusMesh.new()
	collar.inner_radius = 0.09
	collar.outer_radius = 0.15
	_part(collar, m_jacket, torso_root, Vector3(0, 0.6, 0), Vector3.ZERO)
	var head := SphereMesh.new()
	head.radius = 0.15
	head.height = 0.3
	_part(head, m_skin, torso_root, Vector3(0, 0.78, 0), Vector3.ZERO)
	var goggles := BoxMesh.new()
	goggles.size = Vector3(0.28, 0.07, 0.06)
	_part(goggles, m_goggle, torso_root, Vector3(0, 0.86, -0.12), Vector3(-0.3, 0, 0))
	_build_hair(style, m_hair)

	var upper := CapsuleMesh.new()
	upper.radius = 0.065
	upper.height = 0.36
	var hand := SphereMesh.new()
	hand.radius = 0.06
	hand.height = 0.12
	arm_l = Node3D.new()
	arm_r = Node3D.new()
	for pair in [[arm_l, -1.0], [arm_r, 1.0]]:
		var a: Node3D = pair[0]
		var side: float = pair[1]
		a.position = Vector3(0.21 * side, 0.52, 0)
		torso_root.add_child(a)
		_part(upper, m_jacket, a, Vector3(0.0, -0.16, 0), Vector3.ZERO)
		_part(upper, m_skin, a, Vector3(0.0, -0.46, 0), Vector3.ZERO)
		_part(hand, m_dark, a, Vector3(0.0, -0.66, 0), Vector3.ZERO)

	if GLB_MECHS.has(mech_kind) and bool((GLB_MECHS[mech_kind] as Dictionary).get("rider_included", false)):
		# Rider is part of the bike model: hide the stand-in body.
		torso_root.visible = false
		for n in [thigh_l, thigh_r, shin_l, shin_r, shoe_l, shoe_r]:
			(n as Node3D).visible = false
	elif cfg.has("seated") and SEATED.has(str(cfg["seated"])) and ResourceLoader.exists(SEATED[str(cfg["seated"])]["file"]):
		_build_seated(SEATED[str(cfg["seated"])])
	elif cfg.has("character"):
		if cfg.has("char_height"):
			char_height = float(cfg["char_height"])
		_build_hero(str(cfg["character"]))

	# --- Spray + sparks ------------------------------------------------------
	spray = _particles(48, 0.5, 0.36, Color(0.86, 0.9, 0.95, 0.5), Vector3(0, 0.5, 1), 22.0, 2.0, 4.5, Vector3(0, -7, 0), 2.2)
	spray.position = Vector3(0, 0.08, 0.32)
	lean_root.add_child(spray)
	sparks = _spark_emitter()
	sparks.position = Vector3(0, 0.03, 0.1)
	lean_root.add_child(sparks)

	# --- Labels -------------------------------------------------------------
	bubble = Label3D.new()
	bubble.position = Vector3(0, 2.5, 0)
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.no_depth_test = true
	bubble.fixed_size = true
	bubble.pixel_size = 0.0019
	bubble.font_size = 30
	bubble.outline_size = 14
	bubble.modulate = Color(1, 1, 1)
	bubble.outline_modulate = Color(0.12, 0.03, 0.2)
	bubble.width = 600
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.visible = false
	add_child(bubble)

	if cfg.has("name"):
		name_tag = Label3D.new()
		name_tag.text = str(cfg["name"])
		name_tag.position = Vector3(0, 2.1, 0)
		name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_tag.fixed_size = true
		name_tag.pixel_size = 0.0016
		name_tag.font_size = 26
		name_tag.outline_size = 10
		name_tag.modulate = tag_color
		name_tag.outline_modulate = Color(0.08, 0.02, 0.12)
		add_child(name_tag)

	_update_legs()


func _build_hair(style: String, mat: Material) -> void:
	match style:
		"puffy":
			var puff := SphereMesh.new()
			puff.radius = 0.22
			puff.height = 0.36
			_part(puff, mat, torso_root, Vector3(0, 0.86, 0.05), Vector3.ZERO)
			var tail := SphereMesh.new()
			tail.radius = 0.16
			tail.height = 0.36
			_part(tail, mat, torso_root, Vector3(0, 0.72, 0.24), Vector3(0.6, 0, 0))
		"spiky":
			var spike := CylinderMesh.new()
			spike.top_radius = 0.0
			spike.bottom_radius = 0.07
			spike.height = 0.26
			for i in 7:
				var a := (i - 3) * 0.32
				_part(spike, mat, torso_root, Vector3(sin(a) * 0.09, 0.93, 0.05 + abs(a) * 0.02), Vector3(0.5, 0, -a * 0.9))
		"mohawk":
			var fin := CylinderMesh.new()
			fin.top_radius = 0.0
			fin.bottom_radius = 0.06
			fin.height = 0.24
			for i in 5:
				_part(fin, mat, torso_root, Vector3(0, 0.95, -0.08 + i * 0.06), Vector3(0.25 + i * 0.12, 0, 0))
		"twin":
			var cap := SphereMesh.new()
			cap.radius = 0.17
			cap.height = 0.28
			_part(cap, mat, torso_root, Vector3(0, 0.84, 0.02), Vector3.ZERO)
			var bun := SphereMesh.new()
			bun.radius = 0.09
			bun.height = 0.18
			for side: float in [-1.0, 1.0]:
				_part(bun, mat, torso_root, Vector3(0.14 * side, 0.95, 0.04), Vector3.ZERO)
		"beanie":
			var hat := SphereMesh.new()
			hat.radius = 0.17
			hat.height = 0.24
			_part(hat, mat, torso_root, Vector3(0, 0.86, 0.01), Vector3.ZERO)
			var bobble := SphereMesh.new()
			bobble.radius = 0.05
			bobble.height = 0.1
			_part(bobble, mat, torso_root, Vector3(0, 1.0, 0.03), Vector3.ZERO)
		"buzz":
			var cut := SphereMesh.new()
			cut.radius = 0.158
			cut.height = 0.25
			_part(cut, mat, torso_root, Vector3(0, 0.82, 0.01), Vector3.ZERO)
		_:
			var bob := SphereMesh.new()
			bob.radius = 0.18
			bob.height = 0.32
			_part(bob, mat, torso_root, Vector3(0, 0.81, 0.04), Vector3.ZERO)


## speed m/s, rpm pedal cadence, turn_lean radians, wobble 0..1+, flail 0..1
func animate(delta: float, speed: float, rpm: float, turn_lean: float, wobble: float, flail: float, boosting := false) -> void:
	t += delta
	_speed = speed
	_wobble = wobble
	_flail = flail
	wheel_angle -= speed / WHEEL_R * delta
	wheel_pivot.rotation.x = wheel_angle
	crank_angle -= rpm / 60.0 * TAU * delta
	crank_pivot.rotation.x = crank_angle

	var wob := (sin(t * 7.3) * 0.18 + sin(t * 3.1) * 0.1) * wobble
	var target_roll := turn_lean + wob
	lean_root.rotation.z = lerp(lean_root.rotation.z, target_roll, 1.0 - exp(-delta * 9.0))
	var pitch := -0.08 - clampf(speed * 0.012, 0.0, 0.18) + sin(t * 9.0) * 0.06 * wobble
	lean_root.rotation.x = lerp(lean_root.rotation.x, pitch * 0.5, 1.0 - exp(-delta * 6.0))
	torso_root.rotation.x = lerp(torso_root.rotation.x, pitch, 1.0 - exp(-delta * 6.0))

	var base_out := 0.9 + wobble * 0.3
	arm_l.rotation.z = -base_out - sin(t * 13.0) * flail * 0.9 - sin(t * 2.0) * 0.08
	arm_r.rotation.z = base_out + sin(t * 11.0 + 1.0) * flail * 0.9 + sin(t * 2.3) * 0.08
	arm_l.rotation.x = -0.2 + sin(t * 9.0) * flail * 0.5
	arm_r.rotation.x = -0.2 - sin(t * 8.0) * flail * 0.5

	_update_legs()

	# Effects
	spray.emitting = false      # wheel spray removed (v0.29)
	if not wheel_fx.is_empty():
		var w := speed / WHEEL_R
		_spin_phase += minf(w, 5.0) * delta    # capped so the streaks never strobe backwards
		var bl := clampf(w / 14.0, 0.0, 1.0)
		for m in wheel_fx:
			m.set_shader_parameter("phase", _spin_phase)
			m.set_shader_parameter("blur", bl)
	# Sparks come in short, random bursts (v0.32): mostly when leaning hard through a corner,
	# with the odd scrape on the straights at speed.
	var cornering := (absf(turn_lean) > 0.16 and speed > 5.0) or flail > 0.5
	_spark_t -= delta
	if _spark_t <= 0.0:
		var chance := 0.45 if cornering else (0.06 if speed > 9.0 else 0.0)
		_spark_on = randf() < chance
		_spark_t = randf_range(0.06, 0.16) if _spark_on else randf_range(0.15, 0.5)
	sparks.emitting = _spark_on
	for s in steam:
		s.emitting = boosting          # exhaust steam only on boost (v0.29)
		s.amount_ratio = 1.0

	if bubble_time > 0.0:
		bubble_time -= delta
		if bubble_time <= 0.0:
			bubble.visible = false


# ================================================================ concept-art mech (code built)

func _paint_mat(paint: Color, rust_amount := 0.42, metal := 0.15, rough := 0.55, outline := 0.012) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://mech_paint.gdshader")
	m.set_shader_parameter("paint", paint)
	m.set_shader_parameter("rust_amount", rust_amount)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("rough", rough)
	if outline > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://outline.gdshader")
		o.set_shader_parameter("thickness", outline)
		m.next_pass = o
	return m


func _tex_mat(path: String, alpha := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.5
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Cylinder between two points.
func _tube(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, r_top := -1.0) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if r_top < 0.0 else r_top
	cm.height = a.distance_to(b)
	cm.radial_segments = 10
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	var y := (b - a).normalized()
	var x := Vector3.RIGHT if absf(y.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var z := x.cross(y).normalized()
	x = y.cross(z).normalized()
	mi.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)
	parent.add_child(mi)
	return mi


## Flat disc in the YZ plane facing +X (or -X), UV-mapped as a circle.
func _disc(radius: float, facing: float, segs := 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var pts := [Vector3.ZERO, Vector3(0, sin(a0), cos(a0)) * radius, Vector3(0, sin(a1), cos(a1)) * radius]
		if facing < 0.0:
			pts = [pts[0], pts[2], pts[1]]
		for p: Vector3 in pts:
			st.set_normal(Vector3(facing, 0, 0))
			st.set_uv(Vector2(0.5 - p.z / radius * 0.5 * facing, 0.5 - p.y / radius * 0.5))
			st.add_vertex(p)
	return st.commit()


## Lathe a tyre profile [(x, r)...] around the X axis.
func _lathe(profile: Array, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := profile.size()
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		for k in n - 1:
			var p0: Vector2 = profile[k]
			var p1: Vector2 = profile[k + 1]
			var v00 := Vector3(p0.x, sin(a0) * p0.y, cos(a0) * p0.y)
			var v01 := Vector3(p0.x, sin(a1) * p0.y, cos(a1) * p0.y)
			var v10 := Vector3(p1.x, sin(a0) * p1.y, cos(a0) * p1.y)
			var v11 := Vector3(p1.x, sin(a1) * p1.y, cos(a1) * p1.y)
			for v: Vector3 in [v00, v10, v01, v01, v10, v11]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Curved armour shell around the wheel: outer skin from angle a0..a1 (0 = straight ahead,
## PI/2 = top) plus side plates down to r_in. Width spans x0..x1.
func _shell(x0: float, x1: float, r_in: float, r_out: float, a0: float, a1: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var t0 := a0 + (a1 - a0) * float(i) / segs
		var t1 := a0 + (a1 - a0) * float(i + 1) / segs
		var d0 := Vector3(0, sin(t0), -cos(t0))
		var d1 := Vector3(0, sin(t1), -cos(t1))
		# outer skin
		for q: Array in [[Vector3(x0, 0, 0) + d0 * r_out, d0], [Vector3(x1, 0, 0) + d0 * r_out, d0], [Vector3(x0, 0, 0) + d1 * r_out, d1],
				[Vector3(x0, 0, 0) + d1 * r_out, d1], [Vector3(x1, 0, 0) + d0 * r_out, d0], [Vector3(x1, 0, 0) + d1 * r_out, d1]]:
			st.set_normal(q[1])
			st.add_vertex(q[0])
		# side plates
		for side: float in [x0, x1]:
			var nrm := Vector3(signf(side), 0, 0)
			for v: Vector3 in [d0 * r_in, d0 * r_out, d1 * r_in, d1 * r_in, d0 * r_out, d1 * r_out]:
				st.set_normal(nrm)
				st.add_vertex(Vector3(side, v.y, v.z))
	return st.commit()


func _build_art_mech(cfg: Dictionary) -> void:
	var R := ART_R
	var W := ART_W
	var hub := Vector3(0, R, 0)
	var paint: Color = cfg.get("paint", Color(0.42, 0.45, 0.27))
	var m_paint := _paint_mat(paint, 0.4, 0.15, 0.55, 0.012)
	var m_shell := _paint_mat(paint, 0.4, 0.15, 0.55, 0.0)      # open shells: no ink hull
	var m_shell_brass := _paint_mat(Color(0.78, 0.6, 0.27), 0.22, 0.6, 0.3, 0.0)
	var m_brass := _paint_mat(Color(0.78, 0.6, 0.27), 0.22, 0.6, 0.3, 0.008)
	var m_steel := _paint_mat(Color(0.64, 0.62, 0.58), 0.3, 0.55, 0.35, 0.008)
	var m_dark := _paint_mat(Color(0.18, 0.17, 0.16), 0.2, 0.3, 0.5, 0.0)
	var m_rubber := toon_material(Color(0.13, 0.12, 0.12), true)
	m_rubber.roughness = 0.85
	var m_lug := toon_material(Color(0.19, 0.18, 0.17), false)
	var m_leather := _paint_mat(Color(0.55, 0.27, 0.15), 0.12, 0.0, 0.7, 0.01)

	# --- Wheel (rotates) ------------------------------------------------------
	var tyre := MeshInstance3D.new()
	var hw := W * 0.5
	tyre.mesh = _lathe([Vector2(-hw, R * 0.7), Vector2(-hw, R * 0.84), Vector2(-hw + 0.03, R * 0.89),
		Vector2(hw - 0.03, R * 0.89), Vector2(hw, R * 0.84), Vector2(hw, R * 0.7)], 40)
	tyre.material_override = m_rubber
	wheel_pivot.add_child(tyre)
	# chunky block tread
	var lug_x: Array = []
	var lug_c: Array = []
	var count := 16
	for i in count:
		for row in 3:
			var th := TAU * (float(i) + (0.5 if row == 1 else 0.0)) / count
			var phi := PI / 2 - th
			var x := (row - 1) * 0.13
			var r := R * 0.89 + 0.028
			lug_x.append(Transform3D(Basis(Vector3.RIGHT, phi) * Basis.from_scale(Vector3(0.115, 0.06, 0.12)), Vector3(x, sin(th) * r, cos(th) * r)))
			lug_c.append(Color.WHITE)
		for side: float in [-1.0, 1.0]:
			var th2 := TAU * (float(i) + 0.25 + (0.5 if side > 0.0 else 0.0)) / count
			var r2 := R * 0.84
			lug_x.append(Transform3D(Basis(Vector3.RIGHT, PI / 2 - th2) * Basis.from_scale(Vector3(0.06, 0.11, 0.1)), Vector3(side * (hw + 0.005), sin(th2) * r2, cos(th2) * r2)))
			lug_c.append(Color.WHITE)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = lug_x.size()
	for i in lug_x.size():
		mm.set_instance_transform(i, lug_x[i])
	var lugs := MultiMeshInstance3D.new()
	lugs.multimesh = mm
	lugs.material_override = m_lug
	wheel_pivot.add_child(lugs)
	# brass rim rings + crown hub caps from the concept sheet
	var hub_mat := _tex_mat("res://hub.png", true)
	hub_mat.metallic = 0.5
	var rim := TorusMesh.new()
	rim.inner_radius = R * 0.66
	rim.outer_radius = R * 0.74
	rim.rings = 32
	rim.ring_segments = 6
	for side: float in [-1.0, 1.0]:
		var cap := MeshInstance3D.new()
		cap.mesh = _disc(R * 0.7, side)
		cap.material_override = hub_mat
		cap.position = Vector3(side * (hw - 0.02), 0, 0)
		wheel_pivot.add_child(cap)
		var ring := MeshInstance3D.new()
		ring.mesh = rim
		ring.material_override = m_brass
		ring.rotation = Vector3(0, 0, PI / 2)
		ring.position = Vector3(side * (hw - 0.01), 0, 0)
		ring.scale = Vector3(1, 0.4, 1)
		wheel_pivot.add_child(ring)

	# --- Armour cowl over the front/top of the wheel -------------------------
	var cw := hw + 0.07
	var cowl := MeshInstance3D.new()
	cowl.mesh = _shell(-cw, cw, R * 0.6, R + 0.08, -0.35, 1.95, 22)
	cowl.material_override = m_shell
	cowl.position = hub
	lean_root.add_child(cowl)
	for side: float in [-1.0, 1.0]:
		var trim := MeshInstance3D.new()
		trim.mesh = _shell(side * cw - 0.02, side * cw + 0.02, R + 0.02, R + 0.1, -0.35, 1.95, 22)
		trim.material_override = m_shell_brass
		trim.position = hub
		lean_root.add_child(trim)
		# crown emblem on each side
		var crown := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.17, 0.17)
		crown.mesh = q
		crown.material_override = _tex_mat("res://crown.png", true)
		var ca := 0.55
		crown.position = hub + Vector3(side * (cw + 0.006), sin(ca) * R * 0.86, -cos(ca) * R * 0.86)
		crown.rotation = Vector3(0, side * PI / 2, 0)
		lean_root.add_child(crown)
	# rivets
	var rv_x: Array = []
	for side: float in [-1.0, 1.0]:
		for k in 10:
			var a := -0.3 + 2.2 * float(k) / 9.0
			rv_x.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.022), hub + Vector3(side * (cw + 0.004), sin(a) * (R + 0.04), -cos(a) * (R + 0.04))))
	var rmm := MultiMesh.new()
	rmm.transform_format = MultiMesh.TRANSFORM_3D
	var rs := SphereMesh.new()
	rs.radial_segments = 6
	rs.rings = 3
	rmm.mesh = rs
	rmm.instance_count = rv_x.size()
	for i in rv_x.size():
		rmm.set_instance_transform(i, rv_x[i])
	var rivets := MultiMeshInstance3D.new()
	rivets.multimesh = rmm
	rivets.material_override = m_brass
	lean_root.add_child(rivets)

	# --- Caged headlight -------------------------------------------------------
	var ha := 0.42
	var hdir := Vector3(0, sin(ha) * 0.55, -cos(ha)).normalized()
	var hpos := hub + Vector3(0, sin(ha), -cos(ha)) * (R + 0.13)
	var head_root := Node3D.new()
	head_root.transform = Transform3D(Basis.looking_at(hdir, Vector3.UP).scaled(Vector3.ONE * 1.3), hpos)
	lean_root.add_child(head_root)
	var housing := CylinderMesh.new()
	housing.top_radius = 0.14
	housing.bottom_radius = 0.12
	housing.height = 0.14
	housing.radial_segments = 16
	_part(housing, m_brass, head_root, Vector3(0, 0, -0.02), Vector3(-PI / 2, 0, 0))
	var lens_m := StandardMaterial3D.new()
	lens_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lens_m.albedo_color = Color(1.0, 0.92, 0.65)
	lens_m.emission_enabled = true
	lens_m.emission = Color(1.0, 0.85, 0.5)
	lens_m.emission_energy_multiplier = 2.5
	var lens := SphereMesh.new()
	lens.radius = 0.125
	lens.height = 0.08
	_part(lens, lens_m, head_root, Vector3(0, 0, -0.09), Vector3(PI / 2, 0, 0))
	var bar := BoxMesh.new()
	bar.size = Vector3(0.014, 0.25, 0.014)
	for k in 3:
		_part(bar, m_dark, head_root, Vector3((k - 1) * 0.06, 0, -0.13), Vector3.ZERO)
	_part(bar, m_dark, head_root, Vector3(0, 0, -0.13), Vector3(0, 0, PI / 2))
	var bezel := TorusMesh.new()
	bezel.inner_radius = 0.12
	bezel.outer_radius = 0.15
	_part(bezel, m_brass, head_root, Vector3(0, 0, -0.1), Vector3(PI / 2, 0, 0))

	# --- Engine block behind/under the seat --------------------------------------
	var eng := Vector3(0, 0.8, 0.56)
	var block := BoxMesh.new()
	block.size = Vector3(0.3, 0.24, 0.24)
	_part(block, m_paint, lean_root, eng, Vector3.ZERO)
	var fin := CylinderMesh.new()
	fin.top_radius = 0.09
	fin.bottom_radius = 0.09
	fin.height = 0.36
	fin.radial_segments = 12
	for k in 4:
		var f_mi := _part(fin, m_steel, lean_root, eng + Vector3(0, 0.15, -0.08 + k * 0.055), Vector3(0, 0, PI / 2))
		f_mi.scale = Vector3(1, 1, 0.35)
	for side: float in [-1.0, 1.0]:
		var plaque := MeshInstance3D.new()
		var pq := QuadMesh.new()
		pq.size = Vector2(0.15, 0.15)
		plaque.mesh = pq
		plaque.material_override = _tex_mat("res://crown.png", true)
		plaque.position = eng + Vector3(side * 0.156, 0, 0)
		plaque.rotation = Vector3(0, side * PI / 2, 0)
		lean_root.add_child(plaque)
		# brass pipework from engine round to the hub
		_tube(lean_root, eng + Vector3(side * 0.12, -0.08, -0.1), hub + Vector3(side * (hw + 0.03), 0.12, 0.18), 0.028, m_brass)
		# exhaust stacks
		var base := eng + Vector3(side * 0.1, 0.0, 0.12)
		var tip := Vector3(side * 0.13, 1.38, 0.98)
		_tube(lean_root, base, tip, 0.05, m_steel, 0.06)
		_tube(lean_root, tip - (tip - base).normalized() * 0.06, tip + (tip - base).normalized() * 0.03, 0.068, m_dark)
		var st := _particles(14, 1.1, 0.3, Color(0.95, 0.95, 0.95, 0.42), Vector3(0, 1, 0.3), 15.0, 0.8, 1.6, Vector3(0, 0.6, 0), 3.5)
		st.position = tip + Vector3(0, 0.05, 0.02)
		st.emitting = true
		lean_root.add_child(st)
		steam.append(st)
		# seat stays and hub axle supports
		_tube(lean_root, hub + Vector3(side * (hw + 0.05), 0, 0), Vector3(side * 0.12, ART_SEAT_Y - 0.08, ART_SEAT_Z), 0.03, m_paint)

	# --- Seat ----------------------------------------------------------------------
	var seat_mesh := SphereMesh.new()
	seat_mesh.radius = 0.18
	seat_mesh.height = 0.16
	var seat := _part(seat_mesh, m_leather, lean_root, Vector3(0, ART_SEAT_Y - 0.05, ART_SEAT_Z + 0.02), Vector3.ZERO)
	seat.scale = Vector3(1.0, 1.0, 1.35)
	var pan := BoxMesh.new()
	pan.size = Vector3(0.28, 0.04, 0.42)
	_part(pan, m_dark, lean_root, Vector3(0, ART_SEAT_Y - 0.1, ART_SEAT_Z + 0.02), Vector3.ZERO)

	# --- Handlebars + gauge --------------------------------------------------------
	var stem_base := hub + Vector3(0, sin(1.45), -cos(1.45)) * (R + 0.08)
	var stem_top := Vector3(0, bars.y + 0.02, bars.z - 0.04)
	_tube(lean_root, stem_base, stem_top, 0.035, m_brass)
	for side: float in [-1.0, 1.0]:
		var mid := Vector3(side * 0.14, bars.y + 0.03, bars.z - 0.05)
		var end := Vector3(side * (bars.x + 0.06), bars.y, bars.z)
		_tube(lean_root, stem_top, mid, 0.022, m_steel)
		_tube(lean_root, mid, end - Vector3(side * 0.08, 0, 0), 0.022, m_steel)
		_tube(lean_root, end - Vector3(side * 0.1, 0, 0), end + Vector3(side * 0.02, 0, 0), 0.03, m_dark)
	var gauge_root := Node3D.new()
	gauge_root.position = stem_top + Vector3(0, 0.09, 0.0)
	gauge_root.rotation = Vector3(-0.5, 0, 0)
	lean_root.add_child(gauge_root)
	var gh := CylinderMesh.new()
	gh.top_radius = 0.075
	gh.bottom_radius = 0.075
	gh.height = 0.05
	gh.radial_segments = 16
	_part(gh, m_brass, gauge_root, Vector3.ZERO, Vector3(PI / 2, 0, 0))
	var face := MeshInstance3D.new()
	face.mesh = _disc(0.066, 1.0)
	face.material_override = _tex_mat("res://gauge.png", true)
	face.rotation = Vector3(0, -PI / 2, 0)
	face.position = Vector3(0, 0, 0.027)
	gauge_root.add_child(face)

	# --- Axle, cranks and pedals ----------------------------------------------------
	_tube(lean_root, hub - Vector3(PEDAL_X - 0.02, 0, 0), hub + Vector3(PEDAL_X - 0.02, 0, 0), 0.03, m_dark)
	var arm := BoxMesh.new()
	arm.size = Vector3(0.03, CRANK_LEN, 0.04)
	_part(arm, m_steel, crank_pivot, Vector3(-(PEDAL_X - 0.04), CRANK_LEN / 2.0, 0), Vector3.ZERO)
	_part(arm, m_steel, crank_pivot, Vector3(PEDAL_X - 0.04, -CRANK_LEN / 2.0, 0), Vector3.ZERO)
	var pedal := BoxMesh.new()
	pedal.size = Vector3(0.1, 0.025, 0.07)
	_part(pedal, m_dark, crank_pivot, Vector3(-PEDAL_X, CRANK_LEN, 0), Vector3.ZERO)
	_part(pedal, m_dark, crank_pivot, Vector3(PEDAL_X, -CRANK_LEN, 0), Vector3.ZERO)


# ================================================================ generated models

## Chassis model point (model units) -> rider (lean_root) space.
func _chassis_to_rider(p: Vector3) -> Vector3:
	var cs := CHASSIS_SCALE
	var hub_r := CHASSIS_WHEEL_R * cs
	# model faces -X; rotate -90 deg about Y so it faces -Z: (x, y, z) -> (-z, y, x)
	var rel := (p - CHASSIS_HUB) * cs
	return Vector3(-rel.z, rel.y + hub_r, rel.x)


func _build_glb_mech(md: Dictionary) -> void:
	var s: float = WHEEL_R / float(md["r_model"])
	var hub_m: Vector3 = md["hub"]
	var yaw: float = md.get("yaw", -PI / 2)       # turn the model so it faces -Z
	var rot := Basis(Vector3.UP, yaw)
	var body: Node3D = (load(md["body"]) as PackedScene).instantiate()
	body.scale = Vector3.ONE * s
	body.rotation = Vector3(0, yaw, 0)
	body.position = Vector3(0, WHEEL_R, 0) - rot * (hub_m * s)
	lean_root.add_child(body)
	_toonify(body, 0.0)
	if str(md["wheel"]) != "":
		var wheel: Node3D = (load(md["wheel"]) as PackedScene).instantiate()
		wheel.scale = Vector3.ONE * s
		wheel.rotation = Vector3(0, yaw, 0)
		wheel.position = -(rot * (hub_m * s))
		wheel_pivot.add_child(wheel)
		_toonify(wheel, 0.0)
	elif md.has("tyre_hw"):
		_build_wheel_fx(float(md["tyre_hw"]) * s)
	for side: float in [-1.0, 1.0]:
		var st := _particles(14, 1.1, 0.3, Color(0.95, 0.95, 0.95, 0.42), Vector3(0, 0.6, 1), 15.0, 0.8, 1.6, Vector3(0, 0.6, 0), 3.5)
		st.position = exhaust_pos + Vector3(0.06 * side, 0, 0)
		st.emitting = true
		lean_root.add_child(st)
		steam.append(st)


func _build_mech_model() -> void:
	var cs := CHASSIS_SCALE
	var chassis: Node3D = (load("res://chassis.glb") as PackedScene).instantiate()
	chassis.scale = Vector3.ONE * cs
	chassis.rotation = Vector3(0, -PI / 2, 0)
	chassis.position = Vector3(0, WHEEL_R, 0) - (Basis(Vector3.UP, -PI / 2) * (CHASSIS_HUB * cs))
	lean_root.add_child(chassis)
	_toonify(chassis, 0.018)
	var wheel: Node3D = (load("res://wheel.glb") as PackedScene).instantiate()
	var ws := WHEEL_R / WHEEL_MODEL_R
	wheel.rotation = Vector3(0, PI / 2, 0)        # model axle is Z -> rider X
	wheel.scale = Vector3(ws, ws, ws * 0.5)
	wheel_pivot.add_child(wheel)
	_toonify(wheel, 0.012)
	for side: float in [-1.0, 1.0]:
		var st := _particles(14, 1.1, 0.3, Color(0.95, 0.95, 0.95, 0.42), Vector3(0, 1, 0.3), 15.0, 0.8, 1.6, Vector3(0, 0.6, 0), 3.5)
		st.position = exhaust_pos + Vector3(0.05 * side, 0, 0)
		st.emitting = true
		lean_root.add_child(st)
		steam.append(st)


## Give imported PBR materials the cel-shaded look + ink outline.
func _toonify(root: Node, outline := 0.02) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var src := mi.get_active_material(si)
			var m: StandardMaterial3D
			if src is StandardMaterial3D:
				m = (src as StandardMaterial3D).duplicate()
			else:
				m = StandardMaterial3D.new()
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			m.specular_mode = BaseMaterial3D.SPECULAR_TOON
			m.metallic = minf(m.metallic, 0.35)
			m.rim_enabled = true
			m.rim = 0.35
			m.rim_tint = 0.6
			m.cull_mode = BaseMaterial3D.CULL_BACK
			if outline > 0.0:
				var o := ShaderMaterial.new()
				o.shader = load("res://outline.gdshader")
				o.set_shader_parameter("thickness", outline)
				m.next_pass = o
			mi.set_surface_override_material(si, m)


func _build_seated(sd: Dictionary) -> void:
	seated_model = (load(sd["file"]) as PackedScene).instantiate()
	var u: float = sd["unit"]
	var contact: Vector3 = sd["contact"]
	seated_model.scale = Vector3.ONE * u
	seated_model.rotation = Vector3(0, PI, 0)
	var seat_point := Vector3(0, HIP_Y - 0.08, seat_z) + (sd.get("shift", Vector3.ZERO) as Vector3)   # saddle top
	seated_model.position = seat_point - Basis(Vector3.UP, PI) * (contact * u)
	lean_root.add_child(seated_model)
	_toonify(seated_model, 0.012)
	torso_root.visible = false
	for n in [thigh_l, thigh_r, shin_l, shin_r, shoe_l, shoe_r]:
		(n as Node3D).visible = false


func _build_hero(char_name: String) -> void:
	var path := "res://%s.glb" % char_name
	if not ResourceLoader.exists(path):
		return
	hero = (load(path) as PackedScene).instantiate()
	var found := hero.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		hero.free()
		hero = null
		return
	skel = found[0] as Skeleton3D
	var k := char_height / CHAR_MODEL_HEIGHT
	hero.scale = Vector3.ONE * k
	hero.rotation = Vector3(0, PI, 0)
	lean_root.add_child(hero)
	_toonify(hero, 0.012)
	for i in skel.get_bone_count():
		var nm := skel.get_bone_name(i)
		_b[nm] = i
	for nm in _b:
		var i: int = _b[nm]
		var p := Vector3.ZERO
		var j := i
		while j >= 0:
			p += skel.get_bone_rest(j).origin
			j = skel.get_bone_parent(j)
		_rest[nm] = p
	# Sit the hip joints (midpoint of the thigh heads) on the seat.
	var hip_model: Vector3 = (_rest.get("thigh_n", Vector3.ZERO) + _rest.get("thigh_p", Vector3.ZERO)) * 0.5
	hero.position = Vector3(0, HIP_Y, seat_z) - Basis(Vector3.UP, PI) * (hip_model * k)
	# hide the primitive body
	torso_root.visible = false
	for n in [thigh_l, thigh_r, shin_l, shin_r, shoe_l, shoe_r]:
		(n as Node3D).visible = false


func _pose_hero(pedal_l: Vector3, pedal_r: Vector3) -> void:
	# lean_root space -> skeleton space
	var to_skel := skel.global_transform.affine_inverse() * lean_root.global_transform
	var lean := 0.22 + clampf(_speed * 0.015, 0.0, 0.15) + sin(t * 9.0) * 0.05 * _wobble
	var q_spine := Quaternion(Vector3.RIGHT, lean)
	_set_rot("spine", q_spine)
	_set_rot("hips", Quaternion.IDENTITY)
	# Legs: ankle sits above the pedal
	# Seated riding pose in model space (+Z = forward): thighs forward and a little down,
	# knees bent, shins angled forward. Feet land near the footpegs.
	for tag: String in ["n", "p"]:
		var side := -1.0 if tag == "n" else 1.0
		var a: Vector3 = _rest["thigh_" + tag]
		var l1: float = a.distance_to(_rest["shin_" + tag])
		var l2: float = (_rest["shin_" + tag] as Vector3).distance_to(_rest["foot_" + tag])
		var thigh_dir := Vector3(side * 0.2, -0.38, 0.9).normalized()
		var shin_dir := Vector3(side * 0.06, -0.93, 0.3).normalized()
		_ik_leg(tag, a + thigh_dir * l1 + shin_dir * (l2 * 0.995))
	# Arms: hands on the bars, flail when wobbling
	var flail := clampf(_flail, 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		var tag := "p" if side > 0.0 else "n"
		# model +X is the rider's left after the 180 turn, so mirror the bar side
		var grip := Vector3(-side * bars.x, bars.y, bars.z)
		var up := Vector3(-side * 0.5, HIP_Y + 0.55 + sin(t * 12.0 + side) * 0.15, seat_z)
		_ik_arm(tag, to_skel * grip.lerp(up, flail), q_spine)
	_set_rot("head", Quaternion(Vector3.RIGHT, -lean * 0.6))


func _set_rot(bone: String, q: Quaternion) -> void:
	if _b.has(bone):
		skel.set_bone_pose_rotation(_b[bone], q)


func _ik_leg(tag: String, target: Vector3) -> void:
	var a: Vector3 = _rest["thigh_" + tag]
	var b: Vector3 = _rest["shin_" + tag]
	var c: Vector3 = _rest["foot_" + tag]
	var pole := Vector3(0.0, 0.6, 1.0).normalized()   # knees forward/up (+Z is model forward)
	var sol := _two_bone(a, target, a.distance_to(b), b.distance_to(c), pole)
	var w1 := _frame_rot(b - a, pole, sol[0] - a, pole)
	var w2 := _frame_rot(c - b, pole, sol[1] - sol[0], pole)
	_set_rot("thigh_" + tag, w1)
	_set_rot("shin_" + tag, w1.inverse() * w2)
	_set_rot("foot_" + tag, w2.inverse())


func _ik_arm(tag: String, target: Vector3, q_chest: Quaternion) -> void:
	var s_side := 1.0 if tag == "p" else -1.0
	var spine_head: Vector3 = _rest["spine"]
	var a0: Vector3 = _rest["upperarm_" + tag]
	var b: Vector3 = _rest["forearm_" + tag]
	var c: Vector3 = _rest["hand_" + tag]
	var a := spine_head + q_chest * (a0 - spine_head)
	var pole := Vector3(s_side, -0.2, -0.6).normalized()
	var sol := _two_bone(a, target, a0.distance_to(b), b.distance_to(c), pole)
	var w1 := _frame_rot(b - a0, pole, sol[0] - a, pole)
	var w2 := _frame_rot(c - b, pole, sol[1] - sol[0], pole)
	_set_rot("upperarm_" + tag, q_chest.inverse() * w1)
	_set_rot("forearm_" + tag, w1.inverse() * w2)
	_set_rot("hand_" + tag, Quaternion.IDENTITY)


## Returns [mid, end] joint positions.
func _two_bone(a: Vector3, t: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var d := t - a
	var dist := clampf(d.length(), 0.01, l1 + l2 - 0.002)
	var dir := d.normalized()
	var x := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var p := (pole - dir * pole.dot(dir)).normalized()
	return [a + dir * x + p * h, a + dir * dist]


## Rotation taking a rest bone direction (with a pole for twist) to a new one.
func _frame_rot(rest_u: Vector3, rest_pole: Vector3, new_u: Vector3, new_pole: Vector3) -> Quaternion:
	var fa := _frame(rest_u, rest_pole)
	var fb := _frame(new_u, new_pole)
	return (fb * fa.transposed()).get_rotation_quaternion()


func _frame(u: Vector3, pole: Vector3) -> Basis:
	var x := u.normalized()
	var y := (pole - x * pole.dot(x)).normalized()
	var z := x.cross(y)
	return Basis(x, y, z)


func say(text: String, seconds := 3.2) -> void:
	bubble.text = text
	bubble.visible = true
	bubble_time = seconds


func _update_legs() -> void:
	var c := cos(crank_angle)
	var s := sin(crank_angle)
	var hub := crank_center
	var pedal_l := hub + Vector3(-PEDAL_X, CRANK_LEN * c, CRANK_LEN * s)
	var pedal_r := hub + Vector3(PEDAL_X, -CRANK_LEN * c, -CRANK_LEN * s)
	if skel != null:
		# Feet rest on the footpegs (motorised mech: no pedalling animation)
		_pose_hero(Vector3(-peg.x, peg.y, peg.z), Vector3(peg.x, peg.y, peg.z))
		return
	_leg(Vector3(-0.1, HIP_Y, seat_z), pedal_l, thigh_l, shin_l, shoe_l)
	_leg(Vector3(0.1, HIP_Y, seat_z), pedal_r, thigh_r, shin_r, shoe_r)


func _leg(hip: Vector3, foot: Vector3, thigh: MeshInstance3D, shin: MeshInstance3D, shoe: MeshInstance3D) -> void:
	var d := foot - hip
	var dist: float = clamp(d.length(), 0.05, THIGH + SHIN - 0.001)
	var dir := d.normalized()
	var a := (THIGH * THIGH - SHIN * SHIN + dist * dist) / (2.0 * dist)
	var h := sqrt(max(THIGH * THIGH - a * a, 0.0))
	var bend := Vector3.RIGHT.cross(dir).normalized()   # knees point forward (-Z)
	var knee := hip + dir * a + bend * h
	_limb(thigh, hip, knee)
	_limb(shin, knee, foot)
	shoe.position = foot + Vector3(0, 0.03, -0.03)


func _limb(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized()
	var x := Vector3.RIGHT
	var z := x.cross(y).normalized()
	x = y.cross(z).normalized()
	mi.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)


func _part(mesh: Mesh, mat: Material, parent: Node3D, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _particles(amount: int, lifetime: float, size: float, color: Color, dir: Vector3, spread: float,
		vmin: float, vmax: float, gravity: Vector3, grow: float, hdr := false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir
	pm.spread = spread
	pm.initial_velocity_min = vmin
	pm.initial_velocity_max = vmax
	pm.gravity = gravity
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	var curve := Curve.new()
	curve.max_value = maxf(grow, 1.0)
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, grow))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, color)
	grad.set_color(1, Color(color.r, color.g, color.b, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = soft_texture()
	if hdr:
		m.albedo_color = Color(3.0, 2.0, 1.2)
	q.material = m
	p.draw_pass_1 = q
	return p


static func soft_texture() -> Texture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 64
		_soft_tex.height = 64
	return _soft_tex


static func outline_material() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = load("res://outline.gdshader")
	return _outline


static func toon_material(c: Color, with_outline := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.55
	m.rim_enabled = true
	m.rim = 0.4
	m.rim_tint = 0.7
	if with_outline:
		m.next_pass = outline_material()
	return m


func _toon(c: Color) -> StandardMaterial3D:
	return toon_material(c, true)


## Fake spin for a tyre that is fused into the body mesh: a streak disc on each side of the
## tyre plus a thin streak shell round the tread (wheel_blur.gdshader). hw = tyre half width, m.
func _build_wheel_fx(hw: float) -> void:
	var shader: Shader = load("res://wheel_blur.gdshader")
	var hub := Vector3(0, WHEEL_R, 0)
	for side: float in [-1.0, 1.0]:
		var m := ShaderMaterial.new()
		m.shader = shader
		var q := QuadMesh.new()
		q.size = Vector2(WHEEL_R * 2.0, WHEEL_R * 2.0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = hub + Vector3(side * (hw + 0.012), 0, 0)
		mi.rotation = Vector3(0, PI / 2, 0)
		lean_root.add_child(mi)
		wheel_fx.append(m)
	var mb := ShaderMaterial.new()
	mb.shader = shader
	mb.set_shader_parameter("band", true)
	var cyl := CylinderMesh.new()
	cyl.top_radius = WHEEL_R * 1.012
	cyl.bottom_radius = WHEEL_R * 1.012
	cyl.height = hw * 1.5
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.radial_segments = 48
	cyl.rings = 1
	var mc := MeshInstance3D.new()
	mc.mesh = cyl
	mc.material_override = mb
	mc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mc.position = hub
	mc.rotation = Vector3(0, 0, PI / 2)
	lean_root.add_child(mc)
	wheel_fx.append(mb)


## Thin hot streaks that stretch along their flight path (two crossed quads aligned to velocity),
## white-yellow at the head, fading through orange to red. Additive, so they glow at dusk.
func _spark_emitter() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.32
	p.local_coords = false
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.particle_flag_align_y = true
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.07, 0.01, 0.05)
	pm.direction = Vector3(0, 0.45, 1)
	pm.spread = 38.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 9.5
	pm.gravity = Vector3(0, -12.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
	grad.add_point(0.35, Color(1.0, 0.6, 0.15, 0.9))
	grad.set_color(grad.get_point_count() - 1, Color(0.9, 0.2, 0.05, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	# two crossed thin quads along +Y (the velocity axis): bright head, transparent tail
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.011
	var head := 0.05
	var tail := -0.17
	for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var a := axis * w
		var quad := [Vector3(0, head, 0) - a, Vector3(0, head, 0) + a, Vector3(0, tail, 0) + a, Vector3(0, tail, 0) - a]
		var cols := [Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0), Color(1, 1, 1, 0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(cols[k])
			st.add_vertex(quad[k])
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.7, 1.1, 0.6)
	mesh.surface_set_material(0, m)
	p.draw_pass_1 = mesh
	return p
