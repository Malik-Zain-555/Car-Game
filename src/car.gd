class_name Car extends RigidBody3D
## Any vehicle: a rigid body on four sprung wheels. The tyres push the body, so weight, grip, rain and hits all come from the physics engine.

signal crashed(power: float, at: Vector3, other: Object)
const G := 9.81
static var _packed := {}
static var _info := {}
static var data := {}

var id := ""
var spec := {}
var bike := false
var root: Node3D
var wheels: Array[Node3D] = [null, null, null, null]
var hub: Array[Vector3] = []
var wr := 0.3
var half := Vector3(0.8, 0.7, 2.0)
var zf := 2.0
var zr := -2.0
var ratios: Array[float] = []
var fin := 1.0
var top := 40.0
var drag := 0.4
# input
var thr := 0.0
var brk := 0.0
var steer_in := 0.0
var hb := false
# state
var steer := 0.0
var gear := 1
var rpm := 900.0
var shift := 0.0
var speed := 0.0      ## along the nose, m/s
var side := 0.0
var slip := 0.0
var spin := 0.0
var grounded := 4
var kerb := 0.0
var health := 100.0
var fuel := 1.0
var engine_on := false
var lights := false
var siren := false
var braking := false
var burning := 0.0
var wreck := false
var owned := false
var plate := ""
var driver: Node = null
var riders: Array = []
var ai: Object = null
var parked := false
var color: Variant = null
var lean := 0.0
var assist := true
var grip_mul := 1.0
var up := 0           ## garage upgrades
var _comp := [0.09, 0.09, 0.09, 0.09]
var _surf := [0, 0, 0, 0]
var _load := [0.0, 0.0, 0.0, 0.0]
var _ray := PhysicsRayQueryParameters3D.new()
var _paint: BaseMaterial3D
var _tail: BaseMaterial3D
var _head: BaseMaterial3D
var _spot: Array[SpotLight3D] = []
var _bar: Array = []
var _last_v := Vector3.ZERO
var _smoke: GPUParticles3D
var _hitcd := 0.0
var _jump := 0

static func spec_of(i: String) -> Dictionary:
	if data.is_empty():
		var d: Dictionary = World.jload("res://assets/data.json")
		for l in ["cars", "bikes", "extra"]:
			for c: Dictionary in d[l]:
				data[c.id] = c
	return data.get(i, {"id": i, "name": "Patrol car", "kw": 220, "kg": 1750, "top": 235, "gears": 6, "red": 6200, "d": "r", "g": 1.1, "cls": "B"})

static func path_of(i: String, lod: bool) -> String:
	if i in ["rickshaw", "truck", "bus"]:
		return "res://assets/kits/v_%s.glb" % i
	var p := "res://assets/cars/%s%s.glb" % [i, "_lod" if lod else ""]
	if ResourceLoader.exists(p):
		return p
	p = "res://assets/cars/%s_lod.glb" % i
	return p if ResourceLoader.exists(p) else "res://assets/cars/%s.glb" % i

static func packed(i: String, lod: bool) -> PackedScene:
	var p := path_of(i, lod)
	if not _packed.has(p):
		_packed[p] = load(p)
	return _packed[p]

static func make(i: String, col: Variant = null, lod := false) -> Car:
	var c := Car.new()
	c._setup(i, col, lod)
	return c

func _aabb(n: Node, t: Transform3D) -> AABB:
	var b := AABB()
	var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var x := Transform3D.IDENTITY
		var q: Node = m
		while q != n.get_parent() and q is Node3D:
			x = (q as Node3D).transform * x
			q = q.get_parent()
		var a := (t * x) * m.get_aabb()
		b = a if first else b.merge(a)
		first = false
	return b

func _setup(i: String, col: Variant, lod: bool) -> void:
	id = i
	spec = spec_of(i)
	bike = spec.has("bike")
	color = col
	root = Node3D.new()
	add_child(root)
	var s: Node3D = packed(i, lod).instantiate()
	root.add_child(s)
	var body: Node3D = s.find_child("body", true, false)
	var names := ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]
	for k in 4:
		wheels[k] = s.find_child(names[k], true, false)
	var b := _aabb(body, Transform3D.IDENTITY)
	var wb := _aabb(wheels[0], Transform3D.IDENTITY)
	wr = maxf(0.18, wb.size.y * 0.5)
	half = Vector3(0.36 if bike else minf(1.3, maxf(b.end.x, -b.position.x)), b.end.y, maxf(b.end.z, -b.position.z))
	zf = b.end.z
	zr = b.position.z
	for k in 4:
		var w: Node3D = wheels[k] if wheels[k] else wheels[k - 1]
		var p := w.position
		if i in ["rickshaw"] and k < 2:
			p.x = 0.45 if k == 0 else -0.45
		if bike:
			p.x = 0.16 if k % 2 == 0 else -0.16
		hub.append(p)
	mass = spec.kg + (75 if not bike else 80)
	var n: int = spec.gears
	var g1 := 3.3 if spec.d == "a" else 3.6
	for k in n:
		ratios.append(pow(g1, 1.0 - k / float(n - 1)))
	top = spec.top / 3.6
	fin = spec.red * PI / 30.0 * wr / (top * 1.04)
	drag = maxf(0.22, (spec.kw * 860.0 / top - mass * G * 0.013) / (top * top))
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, clampf(half.y * 0.27, 0.3, 0.95), (hub[0].z + hub[2].z) * 0.5)
	var L := half.z * 2.0
	var wd := half.x * 2.0
	inertia = Vector3(mass * (L * L + 1.6) / 12.0, mass * (L * L + wd * wd) / 11.0, mass * (wd * wd + 1.9) / 9.0)
	if bike:
		inertia = Vector3(mass * 0.4, mass * 0.32, mass * 0.3)
	collision_layer = 2
	collision_mask = 1 | 2 | 8
	continuous_cd = true
	can_sleep = true
	contact_monitor = true
	max_contacts_reported = 4
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.35
	var pm := PhysicsMaterial.new()
	pm.friction = 0.28
	pm.bounce = 0.12
	physics_material_override = pm
	_shape(Vector3(half.x * 2 - 0.06, half.y * 0.46, L - 0.08), Vector3(0, half.y * 0.44 + 0.04, (zf + zr) * 0.5))
	if not bike:
		_shape(Vector3(half.x * 1.6, half.y * 0.36, L * (0.5 if not i in ["truck", "bus", "suzuki-carry"] else 0.94)), Vector3(0, half.y * 0.8, (zf + zr) * 0.5 - L * 0.04))
	_materials(s, lod)
	_ray.collision_mask = 1
	_ray.exclude = [get_rid()]
	body_entered.connect(_touch)

func _shape(sz: Vector3, p: Vector3) -> void:
	var s := BoxShape3D.new()
	s.size = sz
	var c := CollisionShape3D.new()
	c.shape = s
	c.position = p
	add_child(c)

func _materials(s: Node, lod: bool) -> void:
	var own := {}
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		if lod:
			m.visibility_range_end = 260.0
		for k in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_material(k)
			if a == null:
				continue
			var nm := a.resource_name
			if nm in ["paint", "tail", "head"]:
				if not own.has(nm):
					var d: BaseMaterial3D = a.duplicate()
					own[nm] = d
					if nm == "paint":
						_paint = d
						if color != null and id != "dodge-charger-police":
							d.albedo_color = Color(color as String) if color is String else color
							if id != "mitsubishi-lancer-evolution":
								d.albedo_texture = null
						d.metallic = 0.35
						d.roughness = 0.34
						d.metallic_specular = 0.6
						if not lod:
							d.clearcoat_enabled = true
							d.clearcoat = 1.0
							d.clearcoat_roughness = 0.05
					elif nm == "tail":
						_tail = d
						d.emission_enabled = true
						d.emission = Color(1, 0.07, 0.03)
						d.emission_energy_multiplier = 0.0
					else:
						_head = d
						d.emission_enabled = true
						d.emission = Color(1, 0.93, 0.8)
						d.emission_energy_multiplier = 0.0
				m.set_surface_override_material(k, own[nm])
			elif nm == "glass" and not lod and a is BaseMaterial3D:
				(a as BaseMaterial3D).roughness = 0.04
				(a as BaseMaterial3D).metallic_specular = 0.9

func set_color(c: Color) -> void:
	color = c
	if _paint:
		_paint.albedo_color = c

## A light bar for police cars and ambulances that have none of their own.
func add_bar(cols := [Color(1, 0.05, 0.05), Color(0.08, 0.25, 1)]) -> void:
	for k in 2:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.5, 0.13, 0.26)
		var mt := StandardMaterial3D.new()
		mt.albedo_color = cols[k]
		mt.emission_enabled = true
		mt.emission = cols[k]
		mt.emission_energy_multiplier = 0.2
		b.material = mt
		m.mesh = b
		m.position = Vector3(0.32 if k == 0 else -0.32, half.y + 0.06, -0.1)
		root.add_child(m)
		var l := OmniLight3D.new()
		l.light_color = cols[k]
		l.omni_range = 14.0
		l.light_energy = 0.0
		l.position = m.position + Vector3(0, 0.5, 0)
		root.add_child(l)
		_bar.append([mt, l])

func headlights(on: bool, real: bool) -> void:
	lights = on
	if _head:
		_head.emission_energy_multiplier = 3.0 if on else 0.0
	if real and on and _spot.is_empty():
		for x in ([0.0] if bike else [0.6, -0.6]):
			var l := SpotLight3D.new()
			l.position = Vector3(x * half.x, half.y * 0.48, zf - 0.05)
			l.rotation = Vector3(deg_to_rad(-5), PI, 0)
			l.spot_range = 55.0
			l.spot_angle = 34.0
			l.spot_angle_attenuation = 0.7
			l.light_energy = 7.0
			l.light_color = Color(1, 0.93, 0.8)
			l.light_specular = 0.6
			l.shadow_enabled = false
			root.add_child(l)
			_spot.append(l)
	for l in _spot:
		l.visible = on and real

func fwd() -> Vector3:
	return global_basis.z

func seat() -> Vector3:
	if bike:
		return Vector3(0, spec.bike[0], spec.bike[1])
	return Vector3((-1.0 if left_hand() else 1.0) * -0.36, 0.0, hub[2].z * 0.12)

func left_hand() -> bool:
	return true

func _touch(o: Node) -> void:
	if _hitcd > 0.0:
		return
	var dv := (linear_velocity - _last_v).length()
	if dv > 1.6:
		_hitcd = 0.18
		hurt(maxf(0.0, dv - 3.0) * (1.15 if not bike else 0.7))
		crashed.emit(dv, global_position + (o.global_position - global_position).limit_length(half.z) if o is RigidBody3D else global_position + fwd() * signf(speed) * half.z, o)

func hurt(a: float) -> void:
	health = maxf(0.0, health - minf(a, 60.0))
	if health < 28.0 and _smoke == null and is_inside_tree():
		_smoke = Fx.smoke(self, Vector3(0, half.y * 0.6, zf * 0.7))
	if health <= 0.0 and burning <= 0.0 and not wreck:
		burning = 5.0
		if _smoke:
			Fx.fire(self, Vector3(0, half.y * 0.6, zf * 0.6))

func repair() -> void:
	health = 100.0
	burning = 0.0
	wreck = false
	for n in get_children():
		if n is GPUParticles3D:
			n.queue_free()
	_smoke = null

func explode() -> void:
	wreck = true
	burning = 0.0
	engine_on = false
	apply_central_impulse(Vector3.UP * mass * 5.0)
	apply_torque_impulse(Vector3(randf() - 0.5, 0, randf() - 0.5) * mass * 3.0)
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var k := StandardMaterial3D.new()
		k.albedo_color = Color(0.03, 0.028, 0.026)
		k.roughness = 1.0
		m.material_override = k
	Fx.blast(get_parent(), global_position)

func place(p: Vector3, yaw: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, 0.06, 0))
	if not is_inside_tree():
		transform = t
		return
	if Game.i:
		Game.i.traffic.clear_at(p, 6.0, self)
	# a moving frozen body would hit others with the speed of the jump, so it is still while it jumps
	if freeze and freeze_mode == RigidBody3D.FREEZE_MODE_KINEMATIC:
		freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		_jump = 3
	global_transform = t
	linear_velocity = Vector3.ZERO
	_last_v = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	steer = 0.0
	gear = 1
	reset_physics_interpolation()

func _gears(dt: float, vf: float, t: float) -> void:
	var a := absf(vf)
	var k := fin * 30.0 / PI / wr
	var g := ratios[maxi(gear, 1) - 1]
	var w := a * k * g
	var red: float = spec.red
	if shift > 0.0:
		shift -= dt
	elif gear > 0:
		if w > red * 0.965 and gear < ratios.size() and slip < 0.9:
			gear += 1
			shift = 0.14
		elif gear > 1 and a * k * ratios[gear - 2] < red * (0.78 if t > 0.7 else 0.55):
			gear -= 1
			shift = 0.09
	var idle := 850.0 if not bike else 1300.0
	var tgt := maxf(w, idle + t * (red * 0.42 if a < 4.0 else 350.0))
	rpm = lerpf(rpm, minf(red * 1.01, tgt), 1.0 - exp(-dt * (26.0 if shift > 0.0 else 13.0)))

func _physics_process(dt: float) -> void:
	_hitcd -= dt
	if burning > 0.0:
		burning -= dt
		if burning <= 0.0:
			explode()
	if freeze:
		spin += speed / wr * dt
		return
	var B := global_basis
	var f := B.z
	var l := B.x          # the driver's left
	var v := linear_velocity
	speed = v.dot(f)
	side = v.dot(l)
	var sp := absf(speed)
	if sleeping and thr < 0.02 and brk < 0.02:
		return
	if thr > 0.02 or brk > 0.02:
		sleeping = false
	var mug: float = spec.g * (1.0 + up * 0.035) * grip_mul * 1.12
	# steering is quick at parking speed and calm at motorway speed
	var Lw := maxf(1.0, hub[0].z - hub[2].z)
	var mx := minf(0.62, Lw * mug * G / maxf(18.0, sp * sp) * 1.05 + 0.055) + minf(0.3, absf(atan2(side, maxf(4.0, sp))) * 0.8)
	var tgt := clampf(steer_in, -1, 1) * mx
	var rate := 7.0 if signf(tgt) != signf(steer) or absf(tgt) < absf(steer) else lerpf(4.0, 2.0, smoothstep(5, 45, sp))
	steer = move_toward(steer, tgt, rate * dt)
	var t := thr
	var b := brk
	if b > 0.05 and t < 0.05 and speed < 0.8:
		gear = 0
	if t > 0.05 and gear == 0 and speed > -1.5:
		gear = 1
	if gear == 0:
		var q := t
		t = b
		b = q
	if not engine_on or wreck or shift > 0.0:
		t = 0.0
	braking = b > 0.05 and sp > 0.4 or hb
	_gears(dt, speed, t)
	var x := clampf(rpm / spec.red, 0.12, 1.0)
	var tq := 0.5 + 1.42 * x - 1.02 * x * x
	var P: float = spec.kw * 860.0 * (1.0 + up * 0.11) * minf(1.0, x * 1.18) * tq / 0.93 * (1.0 - 0.45 * smoothstep(65.0, 0.0, health))
	var F := t * minf(P / maxf(3.0, sp), mass * G * 0.95)
	if gear == 0:
		F = -F * 0.6 if speed > -9.0 else 0.0
	elif sp > top * 1.02:
		F = 0.0
	var space := get_world_3d().direct_space_state
	grounded = 0
	var stat := mass * G / 4.0
	var k := stat / (0.085 if not bike else 0.07)
	var c := 2.0 * 0.42 * sqrt(k * mass / 4.0)
	var com := B * center_of_mass
	var o := global_position
	var fs := 1.0 if spec.d == "f" else (0.0 if spec.d == "r" else 0.42)
	var sk := 0.0
	var wet: float = Game.i.sky.wet if Game.i else 0.0
	var ice: float = Game.i.sky.snow if Game.i else 0.0
	for w in 4:
		var h := hub[w]
		var from := o + B * Vector3(h.x, wr + 0.42, h.z)
		var reach := wr + 0.42 + 0.14
		_ray.from = from
		_ray.to = from - B.y * reach
		var hit := space.intersect_ray(_ray)
		if hit.is_empty():
			_comp[w] = move_toward(_comp[w], -0.05, dt * 1.5)
			_load[w] = 0.0
			continue
		grounded += 1
		var n: Vector3 = hit.normal
		if n.dot(B.y) < 0.0:
			n = -n
		if n.y < 0.3:
			continue
		var d := from.distance_to(hit.position)
		var comp := 0.085 + (wr + 0.42) - d
		var r: Vector3 = hit.position - o
		var pv := v + angular_velocity.cross(r - com)
		var vz := pv.dot(n)
		var jolt: float = absf(comp - _comp[w]) / dt
		if jolt > 1.6 and sp > 1.5:
			kerb = maxf(kerb, minf(1.0, jolt * 0.12))
		_comp[w] = comp
		var N := k * comp - c * vz
		if comp > 0.2:
			N += (comp - 0.2) * k * 5.0
		N = clampf(N, 0.0, stat * 5.0)
		_load[w] = N
		apply_force(n * N, r)
		# tyre
		var front := w < 2
		var wf := f
		if front:
			wf = f.rotated(B.y, steer)
		wf = (wf - n * wf.dot(n)).normalized()
		var wl := n.cross(wf)
		var vlon := pv.dot(wf)
		var vlat := pv.dot(wl)
		var mu := mug * (1.0 - 0.3 * wet) * (1.0 - (0.28 if spec.get("off") else 0.42) * ice)
		if _surf[w] == 1:
			mu *= 0.74
		var maxf_ := mu * N
		if hb and not front:
			maxf_ *= 0.62
		var fx := F * (fs if front else 1.0 - fs) * 0.5
		var bf := b * mass * G * 1.05 * (0.31 if front else 0.19)
		if hb and not front:
			bf += maxf_ * 0.6
		bf += N * (0.013 if _surf[w] == 0 else 0.06) + (mass * 0.085 if t < 0.05 else 0.0)
		fx -= signf(vlon) * minf(bf, absf(vlon) * mass * 0.25 / dt * 0.7)
		var lim := maxf_ * (0.93 if assist else 1.0)
		if absf(fx) > lim:
			sk = maxf(sk, absf(fx) / maxf(1.0, maxf_) - 0.9)
			fx = signf(fx) * lim
		var sa := atan2(vlat, maxf(2.6, absf(vlon)))
		var fy := -maxf_ * sin(1.42 * atan((8.5 if front else 10.5) * sa)) * sqrt(maxf(0.15, 1.0 - pow(fx / maxf(1.0, maxf_), 2) * 0.82))
		var stopf := absf(vlat) * mass * 0.25 / dt * 0.85
		fy = clampf(fy, -stopf, stopf)
		if not front:
			sk = maxf(sk, smoothstep(0.13, 0.4, absf(sa)) * smoothstep(3.0, 8.0, sp))
		# forces act a little above the road so cars lean but rarely roll over
		apply_force(wf * fx + wl * fy, r + com * (0.55 if not bike else 0.96))
	slip = lerpf(slip, sk if grounded else 0.0, 1.0 - exp(-dt * 12.0))
	apply_central_force(-v * v.length() * drag - B.y * sp * sp * (1.1 if spec.g > 1.3 else 0.35) * float(grounded) * 0.25)
	if assist and grounded > 1:
		var yr := angular_velocity.dot(B.y)
		var lim2 := mug * G / maxf(5.0, sp) * (1.9 if hb else 1.15)
		if absf(yr) > lim2:
			angular_velocity -= B.y * (yr - signf(yr) * lim2) * minf(1.0, dt * (3.0 if hb else 11.0))
	if bike:
		var rl := B.x.y
		var pit := B.z.y if grounded == 0 else 0.0
		apply_torque(f * (-rl * mass * 60.0 - angular_velocity.dot(f) * mass * 5.0) * (0.0 if wreck else 1.0))
		apply_torque(l * (pit * mass * 12.0 - angular_velocity.dot(l) * mass * 1.5))
	elif grounded == 0:
		angular_velocity *= 1.0 - dt * 0.6
	elif grounded < 3 and absf(B.x.y) > 0.75 and v.length() < 1.5:
		apply_torque(f * -signf(B.x.y) * mass * 9.0)
	spin += (speed / wr + (signf(F) * 14.0 * sk if t > 0.3 and sk > 0.1 else 0.0)) * dt
	_last_v = linear_velocity

func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	# two bodies pushed into each other must not be thrown apart like a shell
	var d := st.linear_velocity - _last_v
	if d.length() > 32.0:
		st.linear_velocity = _last_v + d.limit_length(9.0)
		st.angular_velocity = st.angular_velocity.limit_length(3.0)
	if st.angular_velocity.length() > 9.0:
		st.angular_velocity = st.angular_velocity.limit_length(9.0)

func upside() -> bool:
	return global_basis.y.y < 0.35

func set_surface(k: int) -> void:
	for w in 4:
		_surf[w] = k

func _process(dt: float) -> void:
	for w in 4:
		var n := wheels[w]
		if n == null:
			continue
		n.rotation = Vector3(0 if (hb and w > 1) else fposmod(spin, TAU), steer if w < 2 else 0.0, 0)
		n.rotation_order = EULER_ORDER_YXZ
		if not freeze:
			n.position.y = lerpf(n.position.y, hub[w].y + clampf(_comp[w] - 0.085, -0.12, 0.12), minf(1.0, dt * 22.0))
	if bike and not wreck:
		var tgt := clampf(-speed * angular_velocity.y / G, -0.85, 0.85) if not freeze or parked == false else 0.0
		if parked or driver == null:
			tgt = 0.16
		lean = lerpf(lean, tgt, 1.0 - exp(-dt * 8.0))
		root.rotation.z = lean
	if _tail:
		_tail.emission_energy_multiplier = 5.0 if braking and engine_on else (1.3 if lights else 0.0)
	if _bar.size():
		var tm := Time.get_ticks_msec() * 0.001
		for i in 2:
			var on := siren and fposmod(tm * 5.0 + i, 2.0) < 1.0 and fposmod(tm * 20.0, 2.0) < 1.4
			_bar[i][0].emission_energy_multiplier = 8.0 if on else 0.15
			_bar[i][1].light_energy = 3.0 if on else 0.0
