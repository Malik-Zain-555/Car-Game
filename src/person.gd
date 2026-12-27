class_name Person extends Node3D
## A human body: clothes, held things, clips, lip movement and, when it all goes wrong, a ragdoll.

const KURTA_M := "male_adult_15"
const KURTA_F := "female_adult_06"  ## has its own head scarf, so only this head fits
## makes a head match the hands of the clothes it is put on
const TONE := {"male_adult_01": "#e5decf", "male_adult_03": "#e3dbcb", "male_adult_05": "#e4ddcd", "male_adult_06": "#e6dfd0", "male_adult_08": "#e3dccc", "male_adult_09": "#e2dbca", "male_adult_07": "#ede7d9", "gardener_male_01": "#e4ddcd", "business_male_01": "#e3dccc", "business_male_04": "#e4ddcd", "police_male_01": "#e4ddcd", "police_male_03": "#e4ddcd", "police_male_07": "#ebe4d6", "medical_male_01": "#e5decf", "female_adult_08": "#e8e1d3", "female_adult_05": "#e8e1d3", "female_adult_17": "#e8e1d3", "business_female_01": "#e8e1d3", "business_female_04": "#e8e1d3", "female_adult_06": "#efdfcf"}
static var _packed := {}
static var _mats := {}
static var _lib := {}
static var _once := {}
static var _att := {}
static var _json := {}
static var _parts := {}
static var _prop := {}

var pid := ""
var female := false
var skel: Skeleton3D
var ap: AnimationPlayer
var clip := ""
var mesh: MeshInstance3D
var face: MeshInstance3D
var held := ""
var hat := ""
var look := Vector3.INF
var hp := 100.0
var dead := false
var voice: AudioStreamPlayer3D
var sim: PhysicalBoneSimulator3D
var _hold: BoneAttachment3D
var _hatn: BoneAttachment3D
var _jaw := -1
var _lip := -1
var _head := -1
var _lids: Array[int] = []
var _jr: Quaternion
var _open := 0.0
var _blink := 2.0
var _t := 0.0
var _env := PackedFloat32Array()
var _yawh := 0.0
var far := false
var _acc := 0.0

static func _load_lib(f: bool) -> AnimationLibrary:
	var k := "f" if f else "m"
	if not _lib.has(k):
		var s: Node = (load("res://assets/anim/%s.glb" % k) as PackedScene).instantiate()
		var p: AnimationPlayer = s.find_child("AnimationPlayer", true, false)
		var l: AnimationLibrary = p.get_animation_library(p.get_animation_library_list()[0]).duplicate()
		var j: Dictionary = World.jload("res://assets/anim/%s.json" % k)
		_once[k] = j.once
		_att[k] = j.att
		for n in l.get_animation_list():
			l.get_animation(n).loop_mode = Animation.LOOP_NONE if int(j.once.get(n, 0)) == 1 else Animation.LOOP_LINEAR
		s.free()
		_lib[k] = l
	return _lib[k]

static func make(i: String, o := {}) -> Person:
	var p := Person.new()
	p._setup(i, o)
	return p

static func _mat(i: String, k: int, src: Material) -> ShaderMaterial:
	var key := "%s/%d" % [i, k]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/person.gdshader")
		var b := src as BaseMaterial3D
		if b:
			m.set_shader_parameter("tex", b.albedo_texture)
		m.set_shader_parameter("cutout", src.resource_name == "hair")
		var l: Array = _json[i].lum
		m.set_shader_parameter("lum", Vector4(l[0], l[1], l[2], l[3]))
		_mats[key] = m
	return _mats[key]

static func packed(i: String) -> PackedScene:
	if not _packed.has(i):
		_packed[i] = load("res://assets/people/%s.glb" % i)
		_json[i] = World.jload("res://assets/people/%s.json" % i)
	return _packed[i]

func _setup(i: String, o: Dictionary) -> void:
	female = "female" in i
	if female and o.get("kameez", false):
		i = KURTA_F
	pid = i
	var suit: String = (KURTA_F if female else KURTA_M) if o.get("kameez", false) else i
	var s: Node3D = packed(suit).instantiate()
	add_child(s)
	skel = s.find_child("Skeleton3D", true, false)
	mesh = skel.get_node("Mesh")
	if suit != i:
		# the clothes of one body, the head of another: every body shares one skeleton
		face = MeshInstance3D.new()
		skel.add_child(face)
		face.skeleton = NodePath("..")
		var other := packed(i).instantiate()
		var om: MeshInstance3D = other.find_child("Mesh", true, false)
		face.skin = om.skin
		face.mesh = _part(i, om.mesh, false)
		mesh.mesh = _part(suit, mesh.mesh, true)
		other.free()
		for k in face.mesh.get_surface_count():
			face.set_surface_override_material(k, _mat(i, k + 1, face.mesh.surface_get_material(k)))
		face.extra_cull_margin = 0.6
	for k in mesh.mesh.get_surface_count():
		mesh.set_surface_override_material(k, _mat(suit, k, mesh.mesh.surface_get_material(k)))
	mesh.extra_cull_margin = 0.6
	ap = AnimationPlayer.new()
	s.add_child(ap)
	ap.root_node = NodePath("..")
	ap.add_animation_library("", _load_lib(female))
	ap.playback_default_blend_time = 0.22
	_jaw = skel.find_bone("MJaw")
	_lip = skel.find_bone("MBottomLip")
	_head = skel.find_bone("Head")
	for n in ["LEyeBlinkTop", "REyeBlinkTop"]:
		_lids.append(skel.find_bone(n))
	_jr = skel.get_bone_rest(_jaw).basis.get_rotation_quaternion()
	process_priority = 20
	dress(o)
	if o.has("size"):
		s.scale = Vector3.ONE * o.size

func dress(o: Dictionary) -> void:
	var t: Variant = o.get("top")
	var l: Variant = o.get("low")
	if face:
		l = t   # the long shirt and the trousers are cut from one cloth
	if t != null:
		mesh.set_instance_shader_parameter("top", Color(t) if t is String else t)
	if l != null:
		mesh.set_instance_shader_parameter("low", Color(l) if l is String else l)
	var tn := Color(TONE.get(pid, "#ffffff")) if o.get("kameez", false) or o.get("desi", false) else Color.WHITE
	(face if face else mesh).set_instance_shader_parameter("skin", tn)
	if o.has("scarf"):
		mesh.set_instance_shader_parameter("scarf", Color(o.scarf))
	wear_hat(o.get("hat", ""))

## The clothes (first surface) or the head and hair (the rest) of a body, as a mesh of its own.
static func _part(i: String, m: Mesh, clothes: bool) -> Mesh:
	var key := "%s/%s" % [i, clothes]
	if not _parts.has(key):
		var im := ImporterMesh.new()
		for k in ([0] if clothes else range(1, m.get_surface_count())):
			var a := m.surface_get_arrays(k)
			var fl := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() == (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 8 else 0
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_material(k), "", fl)
		im.generate_lods(25.0, 60.0, [])
		_parts[key] = im.get_mesh()
	return _parts[key]

## A turban: turns of cloth laid crosswise around a cap, with the loose end hanging behind.
static func _pagri() -> Mesh:
	var st := SurfaceTool.new()
	for k in 7:
		var t := TorusMesh.new()
		var r := [0.097, 0.101, 0.1, 0.095, 0.088, 0.078, 0.064][k] as float
		t.inner_radius = r - 0.021
		t.outer_radius = r + 0.021
		t.rings = 26
		t.ring_segments = 8
		var a := (0.26 if k % 2 else -0.26) * (1.0 - k * 0.06)
		st.append_from(t, 0, Transform3D(Basis(Vector3(0.35, 0, 1).normalized(), a) * Basis.from_scale(Vector3(1.0, 0.95, 1.16)), Vector3(0, 0.055 + k * 0.0135, -0.005)))
	var c := SphereMesh.new()
	c.radius = 0.088
	c.height = 0.13
	c.radial_segments = 20
	c.rings = 8
	st.append_from(c, 0, Transform3D(Basis.from_scale(Vector3(1, 1, 1.15)), Vector3(0, 0.1, 0)))
	var e := BoxMesh.new()
	e.size = Vector3(0.075, 0.26, 0.012)
	st.append_from(e, 0, Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0.03, -0.045, -0.128)))
	var m := st.commit()
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#e6dcc4")
	mt.roughness = 0.95
	m.surface_set_material(0, mt)
	return m

static func prop(n: String) -> Mesh:
	if n == "pagri" and not _prop.has(n):
		_prop[n] = _pagri()
	if not _prop.has(n):
		var m := World.glb_mesh("res://assets/kits/p_%s.glb" % n) if ResourceLoader.exists("res://assets/kits/p_%s.glb" % n) else null
		if m:
			for s in m.get_surface_count():
				m.surface_set_material(s, World.vcol(0.55, 0.15))
		_prop[n] = m
	return _prop[n]

static func _m16(a: Array) -> Transform3D:
	return Transform3D(Vector3(a[0], a[1], a[2]), Vector3(a[4], a[5], a[6]), Vector3(a[8], a[9], a[10]), Vector3(a[12], a[13], a[14]))

func hold(n: String) -> void:
	if held == n:
		return
	held = n
	if _hold:
		_hold.queue_free()
		_hold = null
	if n == "" or prop(n) == null:
		return
	var h := skel.find_bone("R_Hand")
	_hold = BoneAttachment3D.new()
	skel.add_child(_hold)
	_hold.bone_name = "R_Hand"
	var m := MeshInstance3D.new()
	m.mesh = prop(n)
	m.transform = skel.get_bone_global_rest(h).affine_inverse() * _m16(_att["f" if female else "m"].R[1])
	_hold.add_child(m)

func hand() -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone("R_Hand")).origin

func head_pos() -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(_head).origin + Vector3(0, 0.08, 0)

func wear_hat(n: String) -> void:
	if hat == n:
		return
	hat = n
	if _hatn:
		_hatn.queue_free()
		_hatn = null
	if n == "" or prop(n) == null:
		return
	_hatn = BoneAttachment3D.new()
	skel.add_child(_hatn)
	_hatn.bone_name = "Head"
	var q: Array = _json[pid].H
	var c := Vector3((q[0] + q[3]) * 0.5, (q[1] + q[4]) * 0.5, (q[2] + q[5]) * 0.5) - Vector3(0, {"pakol": 0.035, "topi": 0.03}.get(n, 0.0), 0)
	var m := MeshInstance3D.new()
	m.mesh = prop(n)
	m.transform = skel.get_bone_global_rest(_head).affine_inverse() * Transform3D(Basis.from_scale(Vector3((q[3] - q[0]) / 0.18, (q[4] - q[1]) / 0.27, (q[5] - q[2]) / 0.25) * 1.02), c)
	_hatn.add_child(m)

func play(n: String, blend := 0.22, spd := 1.0, from := -1.0) -> void:
	if not ap.has_animation(n):
		n = "idle"
	if clip != n or not ap.is_playing():
		clip = n
		if n == "kneel":
			# the clip also kneels down and gets up: stay in the part between
			ap.play_section(n, 1.2, 3.9, blend)
			ap.speed_scale = spd
			return
		ap.play(n, blend)
		if from >= 0.0:
			ap.seek(from * ap.current_animation_length)
	ap.speed_scale = spd

func once(n: String, spd := 1.0) -> float:
	clip = n
	ap.stop(true)
	ap.play(n, 0.12)
	ap.speed_scale = spd
	return ap.get_animation(n).length / spd

func busy() -> bool:
	return ap.is_playing() and int(_once["f" if female else "m"].get(clip, 0)) == 1

func say(st: AudioStream, env := PackedFloat32Array(), vol := 0.0) -> void:
	if voice == null:
		voice = AudioStreamPlayer3D.new()
		voice.unit_size = 5.0
		voice.max_distance = 45.0
		voice.bus = "Voice"
		add_child(voice)
		voice.position = Vector3(0, 1.6, 0)
	voice.stream = st
	voice.volume_db = vol
	voice.play()
	_env = env

func talking() -> bool:
	return voice != null and voice.playing

func set_far(f: bool) -> void:
	if f == far:
		return
	far = f
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if f else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE

func _process(dt: float) -> void:
	if far:
		_acc += dt
		if _acc > 0.066:
			ap.advance(_acc)
			_acc = 0.0
		return
	if sim:
		return
	_t += dt
	# mouth follows the loudness of the voice that was measured when the lines were packed
	var o := 0.0
	if voice and voice.playing:
		var p := voice.get_playback_position()
		if _env.size():
			o = _env[clampi(int(p * 30.0), 0, _env.size() - 1)]
		else:
			o = 0.35 + 0.35 * sin(_t * 19.0) * sin(_t * 7.3)
	_open = lerpf(_open, o, 1.0 - exp(-dt * 26.0))
	if _open > 0.01 or clip.begins_with("talk"):
		skel.set_bone_pose_rotation(_jaw, _jr * Quaternion(Vector3(0, 0, 1), -_open * 0.24))
	_blink -= dt
	if _blink < 0.13:
		var b := sin(clampf(_blink / 0.13, 0, 1) * PI) if _blink > 0.0 else 0.0
		for l in _lids:
			if l >= 0:
				skel.set_bone_pose_rotation(l, skel.get_bone_rest(l).basis.get_rotation_quaternion() * Quaternion(Vector3(0, 0, 1), -b * 0.45))
		if _blink <= 0.0:
			_blink = randf_range(1.6, 5.0)
	if look != Vector3.INF and not dead:
		var d := global_basis.inverse() * (look - head_pos())
		var y := clampf(atan2(d.x, d.z), -1.0, 1.0) if d.z > -0.4 * d.length() else 0.0
		_yawh = lerpf(_yawh, y, 1.0 - exp(-dt * 5.0))
	else:
		_yawh = lerpf(_yawh, 0.0, 1.0 - exp(-dt * 5.0))
	if absf(_yawh) > 0.01:
		var g := skel.get_bone_global_pose(_head)
		var par := skel.get_bone_global_pose(skel.get_bone_parent(_head)).basis.get_rotation_quaternion()
		var q := Quaternion(Vector3.UP, _yawh * 0.8) * g.basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(_head, par.inverse() * q)

const RAG := [["Pelvis", "Spine1", 0.13, 12.0], ["Spine1", "Neck", 0.14, 16.0], ["Head", "", 0.1, 5.0], ["L_UpperArm", "L_Forearm", 0.045, 2.5], ["R_UpperArm", "R_Forearm", 0.045, 2.5], ["L_Forearm", "L_Hand", 0.04, 1.8], ["R_Forearm", "R_Hand", 0.04, 1.8],
	["L_Thigh", "L_Calf", 0.07, 7.0], ["R_Thigh", "R_Calf", 0.07, 7.0], ["L_Calf", "L_Foot", 0.05, 4.0], ["R_Calf", "R_Foot", 0.05, 4.0]]

## Hands the body over to the physics engine.
func ragdoll(push: Vector3) -> void:
	if sim:
		return
	ap.stop(true)
	sim = PhysicalBoneSimulator3D.new()
	skel.add_child(sim)
	var bones: Array[PhysicalBone3D] = []
	for r: Array in RAG:
		var b := skel.find_bone(r[0])
		var g := skel.get_bone_global_pose(b)
		var e: Vector3 = skel.get_bone_global_pose(skel.find_bone(r[1])).origin if r[1] != "" else g.origin + Vector3(0, 0.16, 0)
		var a: Vector3 = e - g.origin
		var pb := PhysicalBone3D.new()
		pb.bone_name = r[0]
		pb.name = "PB_" + (r[0] as String)
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = r[2]
		cap.height = maxf(a.length(), r[2] * 2.05)
		cs.shape = cap
		pb.add_child(cs)
		var up := a.normalized()
		var sd := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var tb := Transform3D(Basis(sd, up, sd.cross(up)), g.origin + a * 0.5)
		pb.body_offset = g.affine_inverse() * tb
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE if r[0] != "Pelvis" else PhysicalBone3D.JOINT_TYPE_NONE
		pb.joint_offset = tb.affine_inverse() * Transform3D(Basis.IDENTITY, g.origin)
		if pb.joint_type == PhysicalBone3D.JOINT_TYPE_CONE:
			pb.set("joint_constraints/swing_span", 38.0)
			pb.set("joint_constraints/twist_span", 18.0)
		pb.mass = r[3]
		pb.friction = 0.9
		pb.linear_damp = 0.15
		pb.angular_damp = 2.5
		pb.collision_layer = 8
		pb.collision_mask = 1 | 2
		sim.add_child(pb)
		bones.append(pb)
	sim.physical_bones_start_simulation()
	for b in bones:
		b.apply_central_impulse(push * b.mass)

func rag_pos() -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(0).origin if sim else global_position

func rag_stop() -> void:
	if sim:
		sim.physical_bones_stop_simulation()
		sim.queue_free()
		sim = null
