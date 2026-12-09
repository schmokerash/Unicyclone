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
var seat_z := 0.02
var bars := Vector3(0.17, 1.06, -0.08)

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
	mech_model = bool(cfg.get("mech_model", true)) and ResourceLoader.exists("res://chassis.glb") and ResourceLoader.exists("res://wheel.glb")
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

	wheel_pivot = Node3D.new()
	wheel_pivot.position = hub_pos
	lean_root.add_child(wheel_pivot)
	crank_pivot = Node3D.new()
	crank_pivot.position = hub_pos
	lean_root.add_child(crank_pivot)

	if mech_model:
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

	if cfg.has("character"):
		_build_hero(str(cfg["character"]))

	# --- Spray + sparks ------------------------------------------------------
	spray = _particles(48, 0.5, 0.36, Color(0.86, 0.9, 0.95, 0.5), Vector3(0, 0.5, 1), 22.0, 2.0, 4.5, Vector3(0, -7, 0), 2.2)
	spray.position = Vector3(0, 0.08, 0.32)
	lean_root.add_child(spray)
	sparks = _particles(32, 0.35, 0.07, Color(1.0, 0.65, 0.25, 1.0), Vector3(0, 0.4, 1), 35.0, 3.0, 7.0, Vector3(0, -9.8, 0), 0.3, true)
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
	var spraying := wet > 0.01 and speed > 1.5
	spray.emitting = spraying
	if spraying:
		spray.amount_ratio = clampf(speed / 9.0, 0.15, 1.0) * wet
	var sparking := (absf(turn_lean) > 0.16 and speed > 5.0) or flail > 0.5
	sparks.emitting = sparking
	for s in steam:
		s.amount_ratio = 1.0 if boosting else 0.45

	if bubble_time > 0.0:
		bubble_time -= delta
		if bubble_time <= 0.0:
			bubble.visible = false


# ================================================================ generated models

## Chassis model point (model units) -> rider (lean_root) space.
func _chassis_to_rider(p: Vector3) -> Vector3:
	var cs := CHASSIS_SCALE
	var hub_r := CHASSIS_WHEEL_R * cs
	# model faces -X; rotate -90 deg about Y so it faces -Z: (x, y, z) -> (-z, y, x)
	var rel := (p - CHASSIS_HUB) * cs
	return Vector3(-rel.z, rel.y + hub_r, rel.x)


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
	var k := CHAR_HEIGHT / CHAR_MODEL_HEIGHT
	hero.scale = Vector3.ONE * k
	hero.rotation = Vector3(0, PI, 0)
	# rig hips (thigh heads) are at model y -0.05, z 0.03
	hero.position = Vector3(0, HIP_Y + 0.05 * k, seat_z + 0.03 * k)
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
	# hide the primitive body
	torso_root.visible = false
	for n in [thigh_l, thigh_r, shin_l, shin_r, shoe_l, shoe_r]:
		(n as Node3D).visible = false


func _pose_hero(pedal_l: Vector3, pedal_r: Vector3) -> void:
	# lean_root space -> skeleton space
	var to_skel := skel.global_transform.affine_inverse() * lean_root.global_transform
	var lean := 0.38 + clampf(_speed * 0.02, 0.0, 0.2) + sin(t * 9.0) * 0.05 * _wobble
	var q_spine := Quaternion(Vector3.RIGHT, lean)
	_set_rot("spine", q_spine)
	_set_rot("hips", Quaternion.IDENTITY)
	# Legs: ankle sits above the pedal
	_ik_leg("n", to_skel * (pedal_r + Vector3(0, 0.16, 0.04)))
	_ik_leg("p", to_skel * (pedal_l + Vector3(0, 0.16, 0.04)))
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
	var hub := Vector3(0, WHEEL_R, 0)
	var pedal_l := hub + Vector3(-PEDAL_X, CRANK_LEN * c, CRANK_LEN * s)
	var pedal_r := hub + Vector3(PEDAL_X, -CRANK_LEN * c, -CRANK_LEN * s)
	if skel != null:
		_pose_hero(pedal_l, pedal_r)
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
