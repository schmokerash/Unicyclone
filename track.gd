class_name Track
extends Node3D

## Base race track: a closed loop path plus mesh helpers. Subclasses provide the shape
## (_shape), the scenery (_dress) and the lighting/sky (setup_environment).

const ROAD_W := 14.0
const WALK_W := 5.0
const BLOCK_W := 34.0
const N := 520

var track_name := "TRACK"
var wet := 0.0   ## road wetness 0..1 (spray, puddles)
var pts := PackedVector3Array()
var cum := PackedFloat32Array()
var length := 0.0
var min_y := 0.0
var map_points := PackedVector2Array()

var _rng := RandomNumberGenerator.new()


func build(seed_value := 1986) -> void:
	_rng.seed = seed_value
	_make_points()
	_dress()


## Override: position on the loop for angle th (0..TAU).
func _shape(th: float) -> Vector3:
	return Vector3(cos(th) * 150.0, 0.0, sin(th) * 150.0)


## Override: build scenery.
func _dress() -> void:
	pass


## Override: add WorldEnvironment + sun to parent, return the sun.
func setup_environment(_parent: Node) -> DirectionalLight3D:
	return null


# ---------------------------------------------------------------- path

func _make_points() -> void:
	pts.resize(N)
	for i in N:
		pts[i] = _shape(TAU * float(i) / float(N))
	cum.resize(N + 1)
	cum[0] = 0.0
	min_y = pts[0].y
	for i in N:
		var nxt := pts[(i + 1) % N]
		cum[i + 1] = cum[i] + pts[i].distance_to(nxt)
		min_y = min(min_y, pts[i].y)
	length = cum[N]
	map_points.resize(N)
	for i in N:
		map_points[i] = Vector2(pts[i].x, pts[i].z)


func pos_at(d: float) -> Vector3:
	d = fposmod(d, length)
	var idx := cum.bsearch(d, false) - 1
	idx = clampi(idx, 0, N - 1)
	var seg := cum[idx + 1] - cum[idx]
	var f := 0.0 if seg <= 0.0 else (d - cum[idx]) / seg
	return pts[idx].lerp(pts[(idx + 1) % N], f)


func forward_at(d: float) -> Vector3:
	var f := pos_at(d + 2.0) - pos_at(d - 2.0)
	f.y *= 0.5
	return f.normalized()


func right_at(d: float) -> Vector3:
	var f := forward_at(d)
	return Vector3(f.x, 0, f.z).normalized().cross(Vector3.UP).normalized()


## Signed turn rate in radians per metre (+ = turning left).
func curvature_at(d: float) -> float:
	var a := forward_at(d - 4.0)
	var b := forward_at(d + 4.0)
	a.y = 0.0
	b.y = 0.0
	return a.normalized().cross(b.normalized()).y / 8.0


## Rise over run (+ = uphill).
func grade_at(d: float) -> float:
	return (pos_at(d + 3.0).y - pos_at(d - 3.0).y) / 6.0


func transform_at(d: float, lane: float) -> Transform3D:
	var p := pos_at(d)
	var f := forward_at(d)
	var r := right_at(d)
	return Transform3D(Basis.looking_at(f, Vector3.UP), p + r * lane)


## Unit vector pointing away from the middle of the circuit.
func outward_at(d: float) -> Vector3:
	var p := pos_at(d)
	return Vector3(p.x, 0, p.z).normalized()


# ---------------------------------------------------------------- helpers

func _ribbon(off_a: float, off_b: float, y_a: float, y_b: float, mat: Material, road_uv := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N + 1:
		var k := i % N
		var d := cum[i]
		var c := pts[k]
		var r := right_at(d)
		var pa := c + r * off_a + Vector3(0, y_a, 0)
		var pb := c + r * off_b + Vector3(0, y_b, 0)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, d) if road_uv else Vector2(0.0, d / 10.0))
		st.add_vertex(pa)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1.0, d) if road_uv else Vector2(1.0, d / 10.0))
		st.add_vertex(pb)
	for i in N:
		var a0 := i * 2
		var b0 := a0 + 1
		var a1 := a0 + 2
		var b1 := a0 + 3
		# Godot treats clockwise triangles as front faces.
		st.add_index(a0)
		st.add_index(a1)
		st.add_index(b0)
		st.add_index(b0)
		st.add_index(a1)
		st.add_index(b1)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	return mi


func _skirt(off: float, bottom_y: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N + 1:
		var k := i % N
		var c := pts[k]
		var r := right_at(cum[i])
		var top := c + r * off + Vector3(0, 0.05, 0)
		var bottom := Vector3(top.x, bottom_y, top.z)
		var n := r if off > 0.0 else -r
		st.set_normal(n)
		st.set_uv(Vector2(cum[i] / 4.0, 0.0))
		st.add_vertex(top)
		st.set_normal(n)
		st.set_uv(Vector2(cum[i] / 4.0, 1.0))
		st.add_vertex(bottom)
	for i in N:
		var a0 := i * 2
		st.add_index(a0)
		st.add_index(a0 + 1)
		st.add_index(a0 + 2)
		st.add_index(a0 + 1)
		st.add_index(a0 + 3)
		st.add_index(a0 + 2)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _scaled(b: Basis, s: Vector3) -> Basis:
	return Basis(b.x * s.x, b.y * s.y, b.z * s.z)


func _clear_of_track(p: Vector3, radius: float) -> bool:
	var i := 0
	while i < N:
		var q := pts[i]
		if Vector2(p.x - q.x, p.z - q.z).length() < radius:
			return false
		i += 4
	return true


func _multimesh(mesh: Mesh, mat: Material, xforms: Array, colors: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	return mmi


func _shader_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


func _vc_toon() -> StandardMaterial3D:
	var m := Rider.toon_material(Color(1, 1, 1), false)
	m.vertex_color_use_as_albedo = true
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _sign_label(text: String, col: Color, size: int, glow := 1.6) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.02
	l.outline_size = 18
	l.modulate = Color(col.r * glow, col.g * glow, col.b * glow)
	l.outline_modulate = Color(col.r * 0.25, col.g * 0.15, col.b * 0.3)
	l.shaded = false
	l.double_sided = true
	return l
