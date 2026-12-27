class_name World extends Node3D
## One map: all cities, the country between them, the sea and the islands. Chunks of 256 m are built by the C++ core on worker threads.

const CH := 256.0
const SEA := -1.7
## id, east km, south km, radius of the whole island or mainland patch in metres
const CITIES := [
	["hunza", 6.5, -19.0], ["islamabad", 0.0, -10.5], ["chakwal", -5.0, -5.5], ["lahore", 6.0, -3.0], ["faisalabad", 0.0, 1.0], ["karachi", -5.0, 9.0],
	["dubai", -12.0, 10.0], ["london", -12.0, 16.5], ["paris", -6.0, 17.0], ["newyork", 0.5, 16.5], ["tokyo", 7.0, 14.5]]
const LINKS := [["chakwal", "islamabad", 0.0], ["chakwal", "lahore", 0.0], ["faisalabad", "lahore", 0.0], ["karachi", "faisalabad", 0.0], ["islamabad", "hunza", 0.0],
	["karachi", "dubai", 9.0], ["dubai", "london", 9.0], ["london", "paris", 9.0], ["karachi", "paris", 10.0], ["paris", "newyork", 9.0], ["newyork", "tokyo", 9.0]]
const LAYER := 1

var core: WorldCore
var defs := {}          ## id -> data.json entry plus origin
var order: Array[String] = []
var origin := {}        ## id -> Vector3
var lines := {}         ## "a-b" -> PackedVector3Array of the highway
var chunks := {}        ## Vector2i -> Node3D or null while being built
var full := {}          ## Vector2i -> bool
var solid := {}         ## Vector2i -> StaticBody3D
var lamps := {}         ## Vector2i -> PackedFloat32Array
var land := {}          ## id -> Node3D of landmarks
var radius := 3
var far_radius := 6
var ready_ := false
var focus := Vector3.ZERO
var _busy := {}
var _done: Array = []
var _mx := Mutex.new()
var _mat := {}
var _gm := {}           ## ground material per city (-1 is the country)
var _bm := {}
var _kit := {}
var _water: MeshInstance3D
var _far: MeshInstance3D
var _data := {}

static func jload(p: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(p))

## Runs on a thread: reads every city and joins the road network. About as slow as loading gets.
func prepare() -> void:
	_data = jload("res://assets/data.json")
	core = WorldCore.new()
	var isl := PackedFloat32Array()
	var maps := {}
	for c: Array in CITIES:
		maps[c[0]] = jload("res://assets/maps/%s.json" % c[0])
		if c[2] > 9.5:
			isl.append_array([c[1] * 1000.0, c[2] * 1000.0, float(maps[c[0]].R) + 330.0])
	core.set_layout(isl)
	for d: Dictionary in _data.maps:
		defs[d.id] = d
	const BASE := {"dirt": 0, "grass": 1, "mountain": 2, "sand": 3, "paved": 4}
	const GLASS := {"dubai": 0.7, "newyork": 0.45, "tokyo": 0.4, "london": 0.2, "karachi": 0.15, "islamabad": 0.12, "lahore": 0.06}
	const FIR := {"hunza": 0.25, "islamabad": 0.3, "chakwal": 0.05}
	for c: Array in CITIES:
		var id: String = c[0]
		var d: Dictionary = defs[id]
		var o := Vector3(c[1] * 1000.0, 0, c[2] * 1000.0)
		origin[id] = o
		order.append(id)
		var ln: Dictionary = jload("res://assets/land/%s.json" % id)
		var tf := "res://assets/maps/%s.terrain.bin" % id
		var ter := FileAccess.get_file_as_bytes(tf) if FileAccess.file_exists(tf) else PackedByteArray()
		d.labels = ln.labels
		var def := {"x": o.x, "z": o.z, "pk": d.get("pk", 0) == 1, "base": BASE[d.base], "palm": float(d.get("palm", 0)), "fir": FIR.get(id, 0.0), "glass": GLASS.get(id, 0.0),
			"left": d.get("left", 0) == 1, "npal": (d.pal as Array).size(), "pitched": id in ["london", "paris", "hunza"], "walls": d.walls, "clear": ln.clear}
		d.index = core.add_city(id, maps[id], def, ter)
	var i := 0
	for l: Array in LINKS:
		i += 1
		var r: Dictionary = core.add_highway(order.find(l[0]), order.find(l[1]), 15.0 if l[2] == 0.0 else 13.0, l[2], i)
		if r.get("ok", false):
			lines["%s-%s" % [l[0], l[1]]] = r.line
		else:
			push_error("No road from %s to %s" % [l[0], l[1]])
	core.finalize()
	ready_ = true

func _tex(n: String) -> Texture:
	return load("res://assets/tex/%s" % n)

func _shader(n: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	for k: String in p:
		m.set_shader_parameter(k, p[k])
	return m

## Materials, far landscape and sea. Runs once on the main thread after prepare().
func setup() -> void:
	_mat.road = _shader("road", {"tex": _tex("asphalt.webp"), "worn": _tex("asphalt2.webp"), "nrm": _tex("asphalt_n.webp")})
	_mat.mark = _shader("mark")
	_mat.mark.render_priority = 1
	_mat.walk = _shader("walk", {"tex": _tex("pave.webp"), "pk": 1.0})
	_mat.walk2 = _shader("walk", {"tex": _tex("pave.webp"), "pk": 0.0})
	_mat.path = _shader("walk", {"tex": _tex("dirt.webp"), "pk": 0.0, "plain": 1.0})
	_mat.conc = _shader("walk", {"tex": _tex("pave.webp"), "pk": 0.0, "plain": 1.0})
	_mat.tree = _shader("tree", {"tex": _tex("trees.webp"), "palm": 0.0})
	_mat.palm = _shader("tree", {"tex": _tex("palm.png"), "palm": 1.0})
	var rail := StandardMaterial3D.new()
	rail.albedo_color = Color(0.62, 0.64, 0.66)
	rail.metallic = 0.7
	rail.roughness = 0.45
	_mat.rail = rail
	var wire := StandardMaterial3D.new()
	wire.albedo_color = Color(0.03, 0.03, 0.035)
	wire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.wire = wire
	var gp := {"tg": _tex("grass.webp"), "td": _tex("dirt.webp"), "tr": _tex("rock.webp"), "tp": _tex("pave.webp"), "tgn": _tex("grass_n.webp"), "trn": _tex("rock_n.webp")}
	_gm[-1] = _shader("ground", gp)
	const BASE := {"dirt": 0, "grass": 1, "mountain": 2, "sand": 3, "paved": 4}
	for id in order:
		var d: Dictionary = defs[id]
		var img: Image = core.mask_image(d.index)
		img.generate_mipmaps()
		var m := _shader("ground", gp)
		var o: Vector3 = origin[id]
		m.set_shader_parameter("tm", ImageTexture.create_from_image(img))
		m.set_shader_parameter("center", Vector2(o.x, o.z))
		m.set_shader_parameter("ext", core.mask_ext(d.index))
		m.set_shader_parameter("base", BASE[d.base])
		m.set_shader_parameter("cut", true)
		_gm[d.index] = m
		var pal: Array[Vector3] = []
		for k in 10:
			var c := Color(d.pal[k % d.pal.size()] as String).srgb_to_linear()
			pal.append(Vector3(c.r, c.g, c.b))
		_bm[d.index] = _shader("building", {"walls": _tex("walls.webp"), "signs": _tex("sign_%s.webp" % id), "pal": pal, "pk": float(d.get("pk", 0)), "stone": 0.0 if id in ["london"] else 1.0})
	_bm[-1] = _bm[defs.chakwal.index]
	_kits()
	# far landscape: a coarse mesh of the whole country that disappears where real chunks stand
	_far = MeshInstance3D.new()
	var hm := ArrayMesh.new()
	hm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, core.horizon(160.0, 25600.0))
	hm.custom_aabb = AABB(Vector3(-26000, -100, -26000), Vector3(52000, 3000, 52000))
	_far.mesh = hm
	var fm := _shader("ground", gp)
	fm.set_shader_parameter("far_r", float(far_radius))
	_far.material_override = fm
	_far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_far)
	_water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60000, 60000)
	_water.mesh = pm
	_water.material_override = _shader("water")
	_water.position.y = SEA
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)

func set_far(r: int, fr: int) -> void:
	radius = r
	far_radius = fr
	if _far:
		_far.material_override.set_shader_parameter("far_r", float(fr))

# ---- small meshes ------------------------------------------------------------
class Mb:
	var st := SurfaceTool.new()
	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	func part(m: Mesh, c: Color, p := Vector3.ZERO, r := Vector3.ZERO) -> Mb:
		var a := m.surface_get_arrays(0)
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		var cs := PackedColorArray()
		cs.resize(n)
		cs.fill(c)
		a[Mesh.ARRAY_COLOR] = cs
		a[Mesh.ARRAY_TANGENT] = null
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		st.append_from(am, 0, Transform3D(Basis.from_euler(r), p))
		return self
	func box(s: Vector3, c: Color, p := Vector3.ZERO, r := Vector3.ZERO) -> Mb:
		var b := BoxMesh.new()
		b.size = s
		return part(b, c, p, r)
	func cyl(r0: float, r1: float, h: float, c: Color, p := Vector3.ZERO, r := Vector3.ZERO, n := 8) -> Mb:
		var b := CylinderMesh.new()
		b.top_radius = r0
		b.bottom_radius = r1
		b.height = h
		b.radial_segments = n
		b.rings = 0
		return part(b, c, p, r)
	func done(m: Material) -> ArrayMesh:
		var a := st.commit()
		a.surface_set_material(0, m)
		return a

static func vcol(rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = metal
	return m

func _cross(w: float, h: float, u0: float, u1: float, mat: Material) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in 3:
		var a := k * PI / 3.0
		var d := Vector3(cos(a), 0, sin(a)) * w * 0.5
		var nn := Vector3(-sin(a), 0.35, cos(a)).normalized()
		var b := v.size()
		v.append_array([-d, d, d + Vector3(0, h, 0), -d + Vector3(0, h, 0)])
		n.append_array([nn, nn, nn, nn])
		u.append_array([Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0)])
		ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	return m

static func glb_mesh(path: String) -> Mesh:
	var s: Node = (load(path) as PackedScene).instantiate()
	var l := s.find_children("*", "MeshInstance3D", true, false)
	var m: Mesh = (l[0] as MeshInstance3D).mesh if l.size() else null
	s.free()
	return m

func _kits() -> void:
	var vm := vcol()
	var steel := Color(0.42, 0.44, 0.45)
	_kit = {
		"i_tree0": [_cross(8.6, 9.4, 0.0, 0.25, _mat.tree), 420.0, true], "i_tree1": [_cross(8.0, 13.0, 0.5, 0.75, _mat.tree), 420.0, true],
		"i_palm": [_cross(7.0, 9.0, 0.0, 1.0, _mat.palm), 420.0, true], "i_tree2": [_cross(9.0, 9.0, 0.25, 0.5, _mat.tree), 420.0, true]}
	var lampm := vcol(0.6, 0.4)
	_kit["i_lamp"] = [Mb.new().cyl(0.06, 0.1, 7.4, steel, Vector3(0, 3.7, 0)).cyl(0.04, 0.05, 2.1, steel, Vector3(0, 7.42, 1.0), Vector3(PI / 2 - 0.08, 0, 0)).box(Vector3(0.26, 0.1, 0.62), Color(0.3, 0.31, 0.32), Vector3(0, 7.48, 2.05)).done(lampm), 260.0, false]
	_kit["i_pole"] = [Mb.new().cyl(0.11, 0.17, 9.0, Color(0.55, 0.53, 0.5), Vector3(0, 4.5, 0)).box(Vector3(1.7, 0.1, 0.1), Color(0.35, 0.3, 0.26), Vector3(0, 8.3, 0)).cyl(0.04, 0.05, 0.16, Color(0.5, 0.25, 0.18), Vector3(-0.7, 8.42, 0)).cyl(0.04, 0.05, 0.16, Color(0.5, 0.25, 0.18), Vector3(0.7, 8.42, 0)).box(Vector3(0.4, 0.6, 0.3), Color(0.45, 0.47, 0.46), Vector3(0.0, 6.6, 0.25)).done(vm), 260.0, false]
	_kit["i_drum"] = [Mb.new().cyl(0.29, 0.29, 0.88, Color(0.12, 0.3, 0.5), Vector3(0, 0.44, 0), Vector3.ZERO, 14).cyl(0.3, 0.3, 0.03, Color(0.1, 0.2, 0.3), Vector3(0, 0.3, 0), Vector3.ZERO, 14).cyl(0.3, 0.3, 0.03, Color(0.1, 0.2, 0.3), Vector3(0, 0.6, 0), Vector3.ZERO, 14).done(vcol(0.5, 0.4)), 120.0, false]
	_kit["i_tank"] = [Mb.new().cyl(0.55, 0.6, 1.2, Color(0.12, 0.28, 0.55), Vector3(0, 0.75, 0), Vector3.ZERO, 14).cyl(0.2, 0.5, 0.18, Color(0.12, 0.28, 0.55), Vector3(0, 1.42, 0), Vector3.ZERO, 14).done(vm), 200.0, false]
	_kit["i_ac"] = [Mb.new().box(Vector3(0.8, 0.55, 0.3), Color(0.75, 0.74, 0.7)).cyl(0.2, 0.2, 0.02, Color(0.2, 0.2, 0.2), Vector3(-0.12, 0, 0.16), Vector3(PI / 2, 0, 0), 12).done(vm), 90.0, false]
	for q: Array in [["i_moto", "s_moto", 150.0], ["i_charpai", "s_charpai", 110.0], ["i_stall", "s_stall", 170.0], ["i_crate", "s_crate", 90.0], ["i_bench", "s_bench", 110.0], ["i_bin", "s_bin", 100.0], ["i_cone", "s_cone", 80.0], ["i_pots", "s_pots", 90.0], ["i_sign", "s_sign", 110.0]]:
		var p := "res://assets/kits/%s.glb" % q[1]
		if ResourceLoader.exists(p):
			var m := glb_mesh(p)
			if m:
				for s in m.get_surface_count():
					m.surface_set_material(s, vcol(0.6))
				_kit[q[0]] = [m, q[2], q[0] in ["i_stall", "i_moto"]]

# ---- streaming ---------------------------------------------------------------
func key_at(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CH), floori(p.z / CH))

func _build(k: Vector2i, f: bool, sol: bool) -> void:
	var d := core.build_chunk(k.x, k.y, f)
	var body: StaticBody3D = _solid(k, d) if sol else null
	_mx.lock()
	_done.append([k, f, d, body, d.get("lamps", PackedFloat32Array())])
	_mx.unlock()

func _surf(m: ArrayMesh, a: Variant, mat: Material) -> void:
	if a == null or (a as Array).is_empty() or a[Mesh.ARRAY_VERTEX] == null or (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		return
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(m.get_surface_count() - 1, mat)

## Meshes are made on the main thread, one small step at a time: making them on pool threads can lock up the renderer
## while it is compiling shaders. Returns the steps; the finished node is n.
func _make(n: Node3D, d: Dictionary, f: bool) -> Array[Callable]:
	var o: Array[Callable] = []
	var city: int = d.gcity
	var pk: bool = city < 0 or defs[order[city]].get("pk", 0) == 1
	var gm := ArrayMesh.new()
	for q: Array in [["ground", _gm[city]], ["road", _mat.road], ["mark", _mat.mark], ["walk", _mat.walk if pk else _mat.walk2], ["path", _mat.path], ["bank", _mat.conc]]:
		if d.get(q[0]):
			o.append(_surf.bind(gm, d[q[0]], q[1]))
	o.append(func() -> void:
		var g := MeshInstance3D.new()
		g.mesh = gm
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(g))
	var bm := ArrayMesh.new()
	var bl: Dictionary = d.get("bld", {})
	for c: int in bl:
		o.append(_surf.bind(bm, bl[c], _bm.get(c, _bm[-1])))
	for q: Array in [["conc", _mat.conc], ["rail", _mat.rail]]:
		if d.get(q[0]):
			o.append(_surf.bind(bm, d[q[0]], q[1]))
	o.append(func() -> void:
		if bm.get_surface_count():
			var b := MeshInstance3D.new()
			b.mesh = bm
			n.add_child(b))
	for q: String in d:
		if q.begins_with("i_") and _kit.has(q):
			o.append(_many.bind(n, d[q], _kit[q]))
	var w: PackedVector3Array = d.get("wire", PackedVector3Array())
	if w.size() and f:
		o.append(_wires.bind(n, w))
	return o

func _many(n: Node3D, buf: PackedFloat32Array, kit: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = kit[0]
	mm.instance_count = buf.size() / 12
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visibility_range_end = kit[1] + 180.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kit[2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)

func _wires(n: Node3D, w: PackedVector3Array) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = w
	var wm := ArrayMesh.new()
	wm.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, a)
	wm.surface_set_material(0, _mat.wire)
	var wi := MeshInstance3D.new()
	wi.mesh = wm
	wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wi.visibility_range_end = 280.0
	n.add_child(wi)

func _tris(out: PackedVector3Array, a: Variant, count := -1) -> void:
	if a == null or (a as Array).is_empty() or a[Mesh.ARRAY_VERTEX] == null:
		return
	out.append_array(core.triangles(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], count))

func _solid(_k: Vector2i, d: Dictionary) -> StaticBody3D:
	var t := PackedVector3Array()
	if d.has("wet_h"):
		t.append_array(core.height_triangles(d.wet_h, _k.x * CH, _k.y * CH))
	else:
		_tris(t, d.get("ground"), d.ginner)
	for q in ["road", "walk", "path", "conc", "rail"]:
		_tris(t, d.get(q))
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	b.physics_material_override = pm
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(t)
	var cs := CollisionShape3D.new()
	cs.shape = s
	b.add_child(cs)
	var h := PackedVector3Array()
	var bl: Dictionary = d.get("bld", {})
	for c: int in bl:
		_tris(h, bl[c])
	if h.size():
		var s2 := ConcavePolygonShape3D.new()
		s2.backface_collision = true
		s2.set_faces(h)
		var c2 := CollisionShape3D.new()
		c2.shape = s2
		b.add_child(c2)
	return b

var _tasks: Array[int] = []
var _ready_q: Array = []
var _land := {}

func _exit_tree() -> void:
	for id: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_tasks.clear()
	for id: String in _land:
		if not _land[id].is_inside_tree():
			_land[id].free()

func _process(_dt: float) -> void:
	if not ready_ or _mat.is_empty():
		return
	stream(false)

func stream(all: bool) -> void:
	RenderingServer.global_shader_parameter_set("g_focus", focus)
	_mx.lock()
	var take := _done
	_done = []
	_mx.unlock()
	_ready_q.append_array(take)
	var t0 := Time.get_ticks_usec()
	while _ready_q.size() and (all or Time.get_ticks_usec() - t0 < 2200):
		var r: Array = _ready_q[0]
		if r.size() < 6:
			var nn := Node3D.new()
			r.append(_make(nn, r[2], r[1]))
			r[2] = nn
		var st: Array[Callable] = r[5]
		if st.size():
			(st.pop_front() as Callable).call()
		else:
			_ready_q.pop_front()
			_place(r)
	var c := key_at(focus)
	var want: Array = []
	for x in range(-far_radius, far_radius + 1):
		for z in range(-far_radius, far_radius + 1):
			var k := c + Vector2i(x, z)
			var r := maxi(absi(x), absi(z))
			var f := r <= radius
			var need_solid := r <= 1
			if _busy.has(k):
				continue
			if not chunks.has(k) or (f and not full.get(k, false)) or (need_solid and not solid.has(k)):
				want.append([x * x + z * z, k, f or full.get(k, false), r <= 2])
	want.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var mx := 4 if not all else 12
	for w: Array in want:
		if _busy.size() >= mx:
			break
		_busy[w[1]] = true
		_tasks = _tasks.filter(func(i: int) -> bool: return not WorkerThreadPool.is_task_completed(i))
		_tasks.append(WorkerThreadPool.add_task(_build.bind(w[1], w[2], w[3]), w[0] <= 2))
	for k: Vector2i in chunks.keys():
		var r := maxi(absi(k.x - c.x), absi(k.y - c.y))
		if r > far_radius + 1:
			chunks[k].queue_free()
			chunks.erase(k)
			full.erase(k)
			lamps.erase(k)
		if r > 3 and solid.has(k):
			solid[k].queue_free()
			solid.erase(k)

func _place(r: Array) -> void:
	var k: Vector2i = r[0]
	_busy.erase(k)
	if chunks.has(k):
		chunks[k].queue_free()
	chunks[k] = r[2]
	full[k] = r[1]
	lamps[k] = r[4]
	add_child(r[2])
	if r[3]:
		if solid.has(k):
			solid[k].queue_free()
		solid[k] = r[3]
		add_child(r[3])

func settled() -> bool:
	var c := key_at(focus)
	for x in range(-1, 2):
		for z in range(-1, 2):
			if not solid.has(c + Vector2i(x, z)):
				return false
	return true

func complete() -> bool:
	return _busy.is_empty() and _done.is_empty()

## Loaded while the loading screen shows. Never load models on pool threads: the renderer can lock up.
func load_land(id: String) -> void:
	_land[id] = (load("res://assets/land/%s.glb" % id) as PackedScene).instantiate()
	for m: MeshInstance3D in _land[id].find_children("*", "MeshInstance3D", true, false):
		m.create_trimesh_collision()

## Landmarks of the nearest cities only.
func landmarks() -> void:
	for id: String in _land:
		var near: bool = Vector2(focus.x - origin[id].x, focus.z - origin[id].z).length() < 4200.0
		if near and not land.has(id):
			land[id] = null
		elif near and land[id] == null:
			var s: Node3D = _land[id]
			s.position = origin[id]
			add_child(s)
			land[id] = s
		elif not near and land.get(id) != null:
			remove_child(land[id])
			land.erase(id)

func city_name(p: Vector3) -> String:
	var i := core.city_at(p.x, p.z, 0.0)
	return order[i] if i >= 0 else ""

func ground_y(p: Vector3) -> float:
	return core.height(p.x, p.z)
