class_name Rider
extends Node3D

## A cel-shaded unicycle and rider built from primitives. Animated from speed + cadence.

const WHEEL_R := 0.37
const CRANK_LEN := 0.14
const HIP_Y := 1.0
const THIGH := 0.43
const SHIN := 0.43

static var _outline: ShaderMaterial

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

var wheel_angle := 0.0
var crank_angle := 0.0
var t := 0.0
var bubble_time := 0.0


func setup(cfg: Dictionary) -> void:
	var frame_col: Color = cfg.get("frame", Color(0.85, 0.65, 0.25))
	var jacket: Color = cfg.get("jacket", Color(0.85, 0.15, 0.15))
	var pants: Color = cfg.get("pants", Color(0.15, 0.45, 0.55))
	var hair: Color = cfg.get("hair", Color(0.45, 0.25, 0.12))
	var skin: Color = cfg.get("skin", Color(0.98, 0.8, 0.66))
	var style: String = cfg.get("hair_style", "puffy")

	var m_frame := _toon(frame_col)
	var m_tyre := _toon(Color(0.1, 0.09, 0.12))
	var m_metal := _toon(Color(0.7, 0.72, 0.78))
	var m_jacket := _toon(jacket)
	var m_pants := _toon(pants)
	var m_hair := _toon(hair)
	var m_skin := _toon(skin)
	var m_shoe := _toon(Color(0.95, 0.95, 0.95))
	var m_goggle := _toon(Color(0.95, 0.6, 0.15))
	var m_light := StandardMaterial3D.new()
	m_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_light.albedo_color = Color(1.0, 0.95, 0.7)
	m_light.emission_enabled = true
	m_light.emission = Color(1.0, 0.9, 0.6)
	m_light.emission_energy_multiplier = 3.0

	lean_root = Node3D.new()
	add_child(lean_root)

	# --- Wheel ---------------------------------------------------------
	wheel_pivot = Node3D.new()
	wheel_pivot.position = Vector3(0, WHEEL_R, 0)
	lean_root.add_child(wheel_pivot)
	var tyre := TorusMesh.new()
	tyre.inner_radius = WHEEL_R - 0.075
	tyre.outer_radius = WHEEL_R
	tyre.rings = 32
	tyre.ring_segments = 10
	_part(tyre, m_tyre, wheel_pivot, Vector3.ZERO, Vector3(0, 0, PI / 2))
	var rim := TorusMesh.new()
	rim.inner_radius = WHEEL_R - 0.1
	rim.outer_radius = WHEEL_R - 0.07
	rim.rings = 32
	rim.ring_segments = 6
	_part(rim, m_frame, wheel_pivot, Vector3.ZERO, Vector3(0, 0, PI / 2))
	var spoke := BoxMesh.new()
	spoke.size = Vector3(0.025, (WHEEL_R - 0.09) * 2.0, 0.035)
	for i in 3:
		_part(spoke, m_metal, wheel_pivot, Vector3.ZERO, Vector3(i * PI / 3.0, 0, 0))
	var hub := CylinderMesh.new()
	hub.top_radius = 0.06
	hub.bottom_radius = 0.06
	hub.height = 0.2
	_part(hub, m_metal, wheel_pivot, Vector3.ZERO, Vector3(0, 0, PI / 2))

	# --- Armoured front cowl + exhausts (the Unicyclone look) -------------
	var cowl := BoxMesh.new()
	cowl.size = Vector3(0.22, 0.42, 0.16)
	_part(cowl, m_frame, lean_root, Vector3(0, WHEEL_R + 0.12, -WHEEL_R - 0.02), Vector3(-0.35, 0, 0))
	var lamp := SphereMesh.new()
	lamp.radius = 0.07
	lamp.height = 0.1
	_part(lamp, m_light, lean_root, Vector3(0, WHEEL_R + 0.26, -WHEEL_R - 0.1), Vector3.ZERO)
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.035
	pipe.bottom_radius = 0.045
	pipe.height = 0.55
	for side: float in [-1.0, 1.0]:
		_part(pipe, m_metal, lean_root, Vector3(0.13 * side, WHEEL_R + 0.18, WHEEL_R * 0.55), Vector3(-0.9, 0, 0))

	# --- Frame + seat ------------------------------------------------------
	var post := BoxMesh.new()
	post.size = Vector3(0.04, 0.6, 0.05)
	for side: float in [-1.0, 1.0]:
		_part(post, m_frame, lean_root, Vector3(0.09 * side, WHEEL_R + 0.3, 0), Vector3.ZERO)
	var seat := BoxMesh.new()
	seat.size = Vector3(0.2, 0.07, 0.34)
	_part(seat, m_tyre, lean_root, Vector3(0, HIP_Y - 0.04, 0.02), Vector3.ZERO)

	# --- Cranks ---------------------------------------------------------------
	crank_pivot = Node3D.new()
	crank_pivot.position = Vector3(0, WHEEL_R, 0)
	lean_root.add_child(crank_pivot)
	var arm := BoxMesh.new()
	arm.size = Vector3(0.03, CRANK_LEN, 0.035)
	_part(arm, m_metal, crank_pivot, Vector3(-0.13, CRANK_LEN / 2.0, 0), Vector3.ZERO)
	_part(arm, m_metal, crank_pivot, Vector3(0.13, -CRANK_LEN / 2.0, 0), Vector3.ZERO)

	# --- Legs (positioned every frame with simple IK) -----------------------
	var thigh_mesh := CapsuleMesh.new()
	thigh_mesh.radius = 0.075
	thigh_mesh.height = THIGH + 0.1
	var shin_mesh := CapsuleMesh.new()
	shin_mesh.radius = 0.06
	shin_mesh.height = SHIN + 0.08
	thigh_l = _part(thigh_mesh, m_pants, lean_root, Vector3.ZERO, Vector3.ZERO)
	thigh_r = _part(thigh_mesh, m_pants, lean_root, Vector3.ZERO, Vector3.ZERO)
	shin_l = _part(shin_mesh, m_pants, lean_root, Vector3.ZERO, Vector3.ZERO)
	shin_r = _part(shin_mesh, m_pants, lean_root, Vector3.ZERO, Vector3.ZERO)
	var shoe := BoxMesh.new()
	shoe.size = Vector3(0.11, 0.09, 0.24)
	shoe_l = _part(shoe, m_shoe, lean_root, Vector3.ZERO, Vector3.ZERO)
	shoe_r = _part(shoe, m_shoe, lean_root, Vector3.ZERO, Vector3.ZERO)

	# --- Torso, head, hair, arms ----------------------------------------------
	torso_root = Node3D.new()
	torso_root.position = Vector3(0, HIP_Y, 0.02)
	lean_root.add_child(torso_root)
	var torso := CapsuleMesh.new()
	torso.radius = 0.17
	torso.height = 0.62
	_part(torso, m_jacket, torso_root, Vector3(0, 0.3, 0), Vector3.ZERO)
	var head := SphereMesh.new()
	head.radius = 0.15
	head.height = 0.3
	_part(head, m_skin, torso_root, Vector3(0, 0.78, 0), Vector3.ZERO)
	var goggles := BoxMesh.new()
	goggles.size = Vector3(0.27, 0.07, 0.06)
	_part(goggles, m_goggle, torso_root, Vector3(0, 0.86, -0.12), Vector3(-0.3, 0, 0))
	_build_hair(style, m_hair)

	var upper := CapsuleMesh.new()
	upper.radius = 0.06
	upper.height = 0.36
	var hand := SphereMesh.new()
	hand.radius = 0.055
	hand.height = 0.11
	arm_l = Node3D.new()
	arm_r = Node3D.new()
	for pair in [[arm_l, -1.0], [arm_r, 1.0]]:
		var a: Node3D = pair[0]
		var side: float = pair[1]
		a.position = Vector3(0.2 * side, 0.52, 0)
		torso_root.add_child(a)
		_part(upper, m_jacket, a, Vector3(0.0, -0.16, 0), Vector3.ZERO)
		_part(upper, m_skin, a, Vector3(0.0, -0.46, 0), Vector3.ZERO)
		_part(hand, m_skin, a, Vector3(0.0, -0.66, 0), Vector3.ZERO)

	# --- Labels -------------------------------------------------------------
	bubble = Label3D.new()
	bubble.position = Vector3(0, 2.35, 0)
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
		name_tag.position = Vector3(0, 1.95, 0)
		name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_tag.fixed_size = true
		name_tag.pixel_size = 0.0016
		name_tag.font_size = 26
		name_tag.outline_size = 10
		name_tag.modulate = cfg.get("tag", Color(1, 1, 1))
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
		_:
			var bob := SphereMesh.new()
			bob.radius = 0.18
			bob.height = 0.32
			_part(bob, mat, torso_root, Vector3(0, 0.81, 0.04), Vector3.ZERO)


## speed m/s, rpm pedal cadence, turn_lean radians, wobble 0..1+, flail 0..1
func animate(delta: float, speed: float, rpm: float, turn_lean: float, wobble: float, flail: float) -> void:
	t += delta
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

	# Unicyclists ride with arms out for balance; flail when wobbling.
	var base_out := 0.9 + wobble * 0.3
	arm_l.rotation.z = -base_out - sin(t * 13.0) * flail * 0.9 - sin(t * 2.0) * 0.08
	arm_r.rotation.z = base_out + sin(t * 11.0 + 1.0) * flail * 0.9 + sin(t * 2.3) * 0.08
	arm_l.rotation.x = -0.2 + sin(t * 9.0) * flail * 0.5
	arm_r.rotation.x = -0.2 - sin(t * 8.0) * flail * 0.5

	_update_legs()

	if bubble_time > 0.0:
		bubble_time -= delta
		if bubble_time <= 0.0:
			bubble.visible = false


func say(text: String, seconds := 3.2) -> void:
	bubble.text = text
	bubble.visible = true
	bubble_time = seconds


func _update_legs() -> void:
	var c := cos(crank_angle)
	var s := sin(crank_angle)
	var hub := Vector3(0, WHEEL_R, 0)
	var pedal_l := hub + Vector3(-0.16, CRANK_LEN * c, CRANK_LEN * s)
	var pedal_r := hub + Vector3(0.16, -CRANK_LEN * c, -CRANK_LEN * s)
	_leg(Vector3(-0.1, HIP_Y, 0.02), pedal_l, thigh_l, shin_l, shoe_l)
	_leg(Vector3(0.1, HIP_Y, 0.02), pedal_r, thigh_r, shin_r, shoe_r)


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
