class_name Traffic extends Node3D
## Cars that follow the roads. Far from trouble they glide along their lane; close to a crash they become full rigid bodies.

const MIX := {
	"pk": [["suzuki-carry", 5], ["suzuki-swift", 5], ["toyota-corolla", 7], ["honda-city", 5], ["honda-civic", 3], ["toyota-hilux", 2], ["rickshaw", 6], ["truck", 2], ["honda-cd70", 9], ["honda-cg125", 7], ["yamaha-fz16", 1], ["kia-sportage", 2], ["toyota-land-cruiser", 1], ["vespa", 1]],
	"hunza": [["suzuki-carry", 5], ["toyota-hilux", 6], ["toyota-land-cruiser", 5], ["truck", 4], ["honda-cg125", 5], ["honda-cd70", 3]],
	"dubai": [["toyota-land-cruiser", 6], ["toyota-camry", 6], ["mercedes-gclass", 4], ["bmw-m4-f82", 2], ["ford-mustang", 2], ["lamborghini-revuelto", 1], ["kia-sportage", 3]],
	"london": [["vw-golf", 7], ["bus", 3], ["toyota-prius", 5], ["honda-civic", 3], ["bmw-m3-e30", 1], ["bmw-m4-f82", 1], ["kia-sportage", 3], ["vespa", 1]],
	"paris": [["vw-golf", 6], ["vespa", 5], ["toyota-prius", 4], ["suzuki-swift", 4], ["honda-civic", 2], ["bmw-m4-f82", 1]],
	"newyork": [["toyota-camry", 9], ["ford-mustang", 2], ["dodge-challenger", 2], ["toyota-prius", 3], ["kia-sportage", 4], ["toyota-hilux", 2], ["mercedes-gclass", 1]],
	"tokyo": [["toyota-prius", 6], ["suzuki-swift", 4], ["toyota-ae86", 1], ["nissan-skyline-r34", 1], ["honda-city", 3], ["toyota-supra-mk4", 1], ["suzuki-carry", 4], ["honda-cb750", 1]],
	"country": [["truck", 7], ["toyota-corolla", 5], ["suzuki-carry", 3], ["toyota-hilux", 4], ["honda-cg125", 4], ["honda-civic", 2], ["toyota-land-cruiser", 1]]}
const COLS := ["#e8e8e4", "#e8e8e4", "#c9ccd0", "#8b9095", "#3a3d42", "#15171a", "#7d1414", "#1b3a6b", "#5b4a34", "#c8b68e", "#2f5a3c"]
var g: Game
var all: Array[Car] = []
var cap := 20
var _t := 0.0

class Ai:
	var e := -1
	var s := 0.0
	var dir := 1
	var lane := 0.0
	var v := 10.0
	var want := 12.0
	var wait := 0.0
	var calm := 0.0
	var next := -1
	var goal: Object = null      ## chasers go for a Player
	var path := PackedVector3Array()
	var pi := 0
	var rep := 0.0
	var stuck := 0.0
	var back := 0.0
	var kind := "lane"           ## lane, chase, route, stop
	var top := 24.0
	var on_end := Callable()

var fresh := false

func pick(city: String) -> String:
	var k := city if MIX.has(city) else ("country" if city == "" else "pk")
	var m: Array = MIX[k]
	var n := 0
	for q: Array in m:
		n += q[1]
	var r := randi_range(0, n - 1)
	for q: Array in m:
		r -= q[1]
		if r < 0:
			return q[0]
	return m[0][0]

func add(c: Car) -> Car:
	add_child(c)
	all.append(c)
	return c

## Take away passing cars that stand where something important is about to appear.
func clear_at(p: Vector3, r: float, keep: Car = null) -> void:
	for c: Car in all.duplicate():
		if c != keep and c != g.player.car and not c.owned and not c.has_meta("keep") and c.global_position.distance_to(p) < r:
			drop(c)

func drop(c: Car) -> void:
	all.erase(c)
	for r in c.riders:
		if is_instance_valid(r) and r is Npc:
			g.crowd.all.erase(r)
	c.queue_free()

func paint(id: String, city: String) -> Variant:
	if id == "toyota-camry" and city == "newyork":
		return "#e9a800"
	if id in ["rickshaw", "truck", "bus"] or Car.spec_of(id).has("bike"):
		return null
	return COLS.pick_random()

func crew(c: Car, city: String) -> void:
	var lc := g.crowd.local(city, 0)
	var n := Npc.new()
	n._setup(lc[0], lc[1])
	n.setup(g)
	n.lang = g.crowd.tongue(city)
	g.crowd.all.append(n)
	n.car = c
	c.driver = n
	c.riders.append(n)
	c.root.add_child(n)
	g.seat(n, c, 0)

func lane_of(i: Dictionary, dir: int) -> float:
	var n := maxi(1, int(i.w / 2 / 3.2))
	var o: float
	if i.ow:
		o = (randf() - 0.5) * maxf(0.0, i.w - 4.4)
	else:
		o = (i.w * 0.25) if n == 1 else (1.75 + 3.4 * randi_range(0, n - 1))
		if i.w < 5.0:
			o = i.w * 0.2
		o *= (1.0 if i.left else -1.0) * dir
	return o

func at(a: Ai, s: float) -> Vector3:
	var p := g.world.core.edge_at(a.e, s)
	return Vector3(p[0] + p[4] * a.lane, p[1], p[2] - p[3] * a.lane)

func chaser(c: Car, target: Object, top := 40.0) -> Ai:
	var a := Ai.new()
	a.kind = "chase"
	a.goal = target
	a.top = top
	c.ai = a
	c.freeze = false
	c.engine_on = true
	c.parked = false
	return a

func along(c: Car, path: PackedVector3Array, top: float, done := Callable()) -> Ai:
	var a := chaser(c, null, top)
	a.kind = "route"
	a.path = path
	a.on_end = done
	return a

func bumped(c: Car, p: float) -> void:
	var a: Ai = c.ai
	if a and a.kind == "lane":
		a.wait = maxf(a.wait, 2.5 if p < 5 else 7.0)
		if p > 2.5:
			g.snd.at("horn_auto", c.global_position, -4)
		if p > 6.0 and c.driver is Npc and not c.bike:
			var n: Npc = c.driver
			a.kind = "stop"
			get_tree().create_timer(1.4).timeout.connect(func() -> void:
				if is_instance_valid(n) and n.car and not n.dead:
					c.riders.erase(n)
					n.leave_car()
					if randf() < n.brave:
						n.attack(g.player)
						g.voices.bark(n, "angry")
					else:
						n.flee(g.player.pos()))
		elif c.bike and p > 3.0 and c.driver is Npc:
			var n2: Npc = c.driver
			c.riders.erase(n2)
			n2.leave_car()
			n2.hurt(p * 5.0, null, n2.position + Vector3(0, 1, 0), c.linear_velocity + Vector3(0, 2, 0))
			c.ai = null

func rigid(c: Car) -> void:
	if not c.freeze:
		return
	var v := c.fwd() * c.speed
	c.freeze = false
	c.sleeping = false
	c.linear_velocity = v
	c.engine_on = true

func _physics_process(dt: float) -> void:
	if g == null or g.frozen():
		return
	var pp := g.player.pos()
	var pc := g.player.car
	for c: Car in all.duplicate():
		if c._jump > 0:
			c._jump -= 1
			if c._jump == 0 and c.ai:
				c.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		var d := c.global_position.distance_to(pp)
		if c != pc and not c.owned and not c.has_meta("keep"):
			var lim := 330.0 if not c.ai or (c.ai as Ai).kind == "lane" else 900.0
			if d > lim:
				drop(c)
				continue
		if c.ai == null:
			if c != pc and d > 120.0 and not c.freeze and c.linear_velocity.length() < 0.2:
				c.freeze = true
			elif c.freeze and c.parked and d < 60.0 and g.world.solid.has(g.world.key_at(c.global_position)):
				c.freeze = false
			continue
		if c.wreck or c.driver == null:
			c.thr = 0.0
			c.brk = 0.5
			if c.driver == null:
				c.ai = null
				c.parked = true
				c.engine_on = false
			continue
		var a: Ai = c.ai
		if a.kind == "lane":
			_lane(c, a, dt, pp, pc, d)
		elif a.kind == "stop":
			rigid(c)
			c.thr = 0.0
			c.brk = 1.0
			c.steer_in = 0.0
		else:
			_chase(c, a, dt)
	_t -= dt
	if _t <= 0.0:
		_t = 0.16
		_fill(pp)

func _advance(a: Ai, len_: float) -> bool:
	var i := g.edge(a.e)
	if (a.dir > 0 and a.s < i.len) or (a.dir < 0 and a.s > 0.0):
		return true
	var nd: int = i.b if a.dir > 0 else i.a
	var over: float = a.s - i.len if a.dir > 0 else -a.s
	var p0 := g.world.core.edge_at(a.e, clampf(a.s, 0.1, i.len - 0.1))
	var best := -1
	var bw := -1.0
	for q in g.world.core.node_edges(nd):
		if q == a.e:
			continue
		var j := g.edge(q)
		if not j.drive or j.rank > 5 and i.rank < 5:
			continue
		var dr := 1 if j.a == nd else -1
		if j.ow and dr < 0:
			continue
		var p := g.world.core.edge_at(q, minf(4.0, j.len * 0.5) if dr > 0 else j.len - minf(4.0, j.len * 0.5))
		var dot := (p[3] * p0[3] + p[4] * p0[4]) * dr * a.dir
		if dot < -0.6:
			continue
		var w: float = randf() * (1.0 + maxf(0.0, dot) * 1.4) * (6.0 - j.rank)
		if w > bw:
			bw = w
			best = q
	if best < 0:
		return false
	var j2 := g.edge(best)
	a.dir = 1 if j2.a == nd else -1
	a.e = best
	a.s = over if a.dir > 0 else j2.len - over
	var same: bool = j2.rank == i.rank and absf(j2.w - i.w) < 1.0
	if not same or randf() < 0.1:
		a.lane = lane_of(j2, a.dir)
	else:
		a.lane = absf(a.lane) * signf(lane_of(j2, a.dir)) if not j2.ow else a.lane
	return len_ > 0.0

func _lane(c: Car, a: Ai, dt: float, pp: Vector3, pc: Car, d: float) -> void:
	a.wait -= dt
	var i := g.edge(a.e)
	const LIM := [25.0, 21.0, 16.0, 13.5, 9.5, 7.0, 5.0, 4.0]
	var want: float = LIM[clampi(i.rank, 0, 7)] * a.want
	if i.hw:
		want = 24.0 * a.want
	# slow down for the next corner
	var left: float = i.len - a.s if a.dir > 0 else a.s
	if left < 22.0 and i.rank > 1 and not i.hw:
		want = minf(want, 7.5)
	want = minf(want, Car.spec_of(c.id).top / 3.6 * 0.85) * (1.0 - 0.3 * g.sky.wet)
	if a.wait > 0.0:
		want = 0.0
	var f := c.fwd()
	var p := c.global_position
	# keep a gap to whatever is ahead
	var gap := 6.0 + a.v * 1.15
	for o in all:
		if o == c:
			continue
		var r := o.global_position - p
		if absf(r.x) > gap + 6 or absf(r.z) > gap + 6:
			continue
		var x := r.dot(f)
		if x > 0.0 and x < gap + o.half.z and absf(r.x * f.z - r.z * f.x) < 1.7 and absf(r.y) < 3.0:
			var ov := maxf(0.0, o.linear_velocity.dot(f)) if not o.freeze else maxf(0.0, o.speed * o.fwd().dot(f))
			want = minf(want, ov * smoothstep(c.half.z + o.half.z + 0.8, gap + 2.0, x) if x < gap else want)
	for n in g.crowd.all:
		if n.car or n.dead:
			continue
		var r := n.position - p
		var x := r.dot(f)
		if x > 0.0 and x < gap and absf(r.x * f.z - r.z * f.x) < 1.35:
			want = 0.0 if x < 7.0 else minf(want, 3.0)
	if pc == null:
		var r := pp - p
		var x := r.dot(f)
		if x > 0.0 and x < gap + 2.0 and absf(r.x * f.z - r.z * f.x) < 1.5:
			want = 0.0
			if a.calm <= 0.0 and x < 6.0:
				a.calm = randf_range(2.5, 6.0)
				g.snd.at("horn_bike" if c.bike else "horn_auto", p, -7)
	a.calm -= dt
	a.v = move_toward(a.v, want, dt * (9.0 if want < a.v else 2.6))
	c.braking = want < a.v - 0.5 or a.v < 0.3
	# a crash is close: let the physics engine take over
	if pc:
		var rv := pc.linear_velocity - f * a.v
		var rp := p - pc.global_position
		var close := rp.length() - c.half.z - pc.half.z
		if close < 1.0 or (close < 9.0 and rp.dot(rv) > 0.0 and rv.length() > 3.0 and close < rv.length() * 0.35):
			rigid(c)
	if c.freeze:
		a.s += a.dir * a.v * dt
		if not _advance(a, 1.0):
			if d > 90.0:
				drop(c)
			else:
				a.dir = -a.dir
				a.lane = lane_of(g.edge(a.e), a.dir)
			return
		var ahead := 3.2 + a.v * 0.28
		var q := _peek(a, ahead)
		var to := q - p
		to.y = 0
		if to.length() > 0.3 and a.v > 0.05:
			var y0 := atan2(f.x, f.z)
			var y := lerp_angle(y0, atan2(to.x, to.z), 1.0 - exp(-dt * (2.2 + a.v * 0.42)))
			var np := p + Vector3(sin(y), 0, cos(y)) * a.v * dt
			# drift back if the body has fallen behind its marker
			var m := at(a, clampf(a.s, 0.0, g.edge(a.e).len))
			if Vector2(m.x - np.x, m.z - np.z).length() > 14.0:
				a.s -= a.dir * a.v * dt * 1.0
			var hl := (c.hub[0].z - c.hub[2].z) * 0.5
			var fx := sin(y)
			var fz := cos(y)
			var h0 := g.world.core.height(np.x + fx * hl, np.z + fz * hl)
			var h1 := g.world.core.height(np.x - fx * hl, np.z - fz * hl)
			np.y = lerpf(p.y, (h0 + h1) * 0.5 + 0.01, minf(1.0, dt * 14.0))
			var pit := -atan2(h0 - h1, hl * 2.0)
			c.global_transform = Transform3D(Basis.from_euler(Vector3(pit, y, 0)), np)
			c.steer = clampf(angle_difference(y0, atan2(to.x, to.z)) * 1.3, -0.5, 0.5)
		c.speed = a.v
	else:
		# driving by the pedals after a scare
		_steer(c, _peek_from(a, c), minf(want, 9.0))
		if a.wait > 0.0:
			c.brk = 1.0
			c.thr = 0.0
		var far := pc == null or p.distance_to(pc.global_position) > 26.0
		if far and c.health > 40 and not c.upside() and a.wait <= 0.0 and c.global_position.distance_to(at(a, clampf(a.s, 0, g.edge(a.e).len))) < 9.0:
			a.v = maxf(0.0, c.speed)
			c.freeze = true

func _peek(a: Ai, ahead: float) -> Vector3:
	var i := g.edge(a.e)
	var s := a.s + a.dir * ahead
	if s > i.len or s < 0.0:
		var over: float = s - i.len if s > i.len else -s
		var p := g.world.core.edge_at(a.e, clampf(s, 0.0, i.len))
		return Vector3(p[0] + p[4] * a.lane + p[3] * a.dir * over, p[1], p[2] - p[3] * a.lane + p[4] * a.dir * over)
	return at(a, s)

func _peek_from(a: Ai, c: Car) -> Vector3:
	var m := at(a, clampf(a.s, 0.0, g.edge(a.e).len))
	if c.global_position.distance_to(m) < 7.0:
		a.s += a.dir * 0.4
		_advance(a, 1.0)
	return m

func _steer(c: Car, to: Vector3, want: float) -> void:
	var q := c.global_transform.affine_inverse() * to
	var an := atan2(q.x, maxf(0.5, q.z) if q.z > 0 else q.z)
	c.steer_in = clampf(an * 2.1, -1, 1)
	want *= 1.0 - 0.62 * smoothstep(0.2, 1.0, absf(an))
	if c.speed < want - 0.5:
		c.thr = clampf((want - c.speed) * 0.35, 0.25, 1.0)
		c.brk = 0.0
	elif c.speed > want + 1.5:
		c.thr = 0.0
		c.brk = clampf((c.speed - want) * 0.14, 0.1, 1.0)
	else:
		c.thr = 0.12
		c.brk = 0.0

func _alone(c: Car) -> bool:
	for o in all:
		if o != c and o.global_position.distance_squared_to(c.global_position) < 30.0:
			return false
	return true

func _chase(c: Car, a: Ai, dt: float) -> void:
	c.sleeping = false
	var p := c.global_position
	if a.back > 0.0:
		a.back -= dt
		c.thr = 0.0
		c.brk = 1.0
		c.steer_in = -signf(c.steer_in) if c.steer_in != 0 else 0.6
		return
	# out of sight nothing holds a chaser up: it slips through traffic and steps past whatever it is caught on
	var away := p.distance_to(g.player.pos())
	var ghost: bool = c.collision_layer == 32
	if away > 75.0 and not g.on_screen(p) and not ghost and a.kind == "chase":
		c.collision_layer = 32
		c.collision_mask = 1
	elif ghost and (away < 60.0 or g.on_screen(p)) and _alone(c):
		c.collision_layer = 2
		c.collision_mask = 1 | 2 | 8
	a.stuck = a.stuck + dt if absf(c.speed) < 1.5 and c.thr > 0.4 else maxf(0.0, a.stuck - dt)
	if a.stuck > 1.2:
		a.stuck = 0.0
		if c.collision_layer == 32 and a.pi < a.path.size() - 1:
			var q0 := a.path[a.pi]
			var q1 := a.path[a.pi + 1]
			if q0.distance_to(g.player.pos()) > 60.0 and not g.on_screen(q0):
				c.place(q0, atan2(q1.x - q0.x, q1.z - q0.z))
				c.linear_velocity = c.fwd() * 9.0
				c._last_v = c.linear_velocity
				return
		a.back = 1.3
		return
	if c.upside() and absf(c.speed) < 1.0:
		c.place(p + Vector3(0, 0.6, 0), atan2(c.fwd().x, c.fwd().z))
	var goal := Vector3.ZERO
	var top := a.top
	if a.kind == "chase":
		var tp: Vector3 = g.player.pos()
		var d := p.distance_to(tp)
		if d < 45.0 and g.world.core.clear_line(p.x, p.z, tp.x, tp.z):
			var lead := g.player.vel() * clampf(d / 30.0, 0.0, 0.8)
			goal = tp + lead
			top = maxf(9.0 if d > 9.0 else 0.0, g.player.vel().length() + clampf((d - 7.0) * 0.7, -4.0, 12.0))
			if g.player.car == null:
				top = clampf(d - 9.0, 0.0, 14.0)
			_steer(c, goal, minf(top, a.top))
			return
		a.rep -= dt
		if a.rep <= 0.0 or a.path.size() < 2:
			a.rep = clampf(d / 90.0, 1.5, 6.0)
			a.path = g.world.core.route(p.x, p.z, tp.x, tp.z)
			a.pi = 0
			# do not turn back to a corner that is already behind
			while a.pi < a.path.size() - 1 and p.distance_to(a.path[a.pi + 1]) < a.path[a.pi].distance_to(a.path[a.pi + 1]) + 2.0:
				a.pi += 1
	if a.path.size() < 2:
		_steer(c, g.player.pos(), 8.0)
		return
	var look := 5.0 + maxf(0.0, c.speed) * 0.62
	while a.pi < a.path.size() - 1 and Vector2(a.path[a.pi].x - p.x, a.path[a.pi].z - p.z).length() < look:
		a.pi += 1
	if a.pi >= a.path.size() - 1 and p.distance_to(a.path[a.path.size() - 1]) < 9.0:
		c.thr = 0.0
		c.brk = 1.0
		if a.on_end.is_valid() and absf(c.speed) < 1.5:
			var cb := a.on_end
			a.on_end = Callable()
			a.kind = "stop"
			cb.call()
		return
	# read the road ahead and brake for bends
	var v := top
	for k in [3, 6, 9]:
		var j := mini(a.pi + k, a.path.size() - 1)
		var u := a.path[mini(a.pi + k - 2, a.path.size() - 1)]
		var w := a.path[j]
		if j <= a.pi or u.distance_to(w) < 0.5:
			continue
		var bend := absf(angle_difference(atan2(a.path[a.pi].x - p.x, a.path[a.pi].z - p.z), atan2(w.x - u.x, w.z - u.z)))
		v = minf(v, lerpf(top, 8.0, smoothstep(0.15, 1.0, bend)) + k * 1.2)
	var aim := a.path[a.pi]
	var nx := a.path[mini(a.pi + 1, a.path.size() - 1)]
	var dv := (nx - p).normalized()
	aim += Vector3(dv.z, 0, -dv.x) * 1.9
	# swing around cars in the way
	for o in all:
		if o == c or o == g.player.car or c.collision_layer == 32:
			continue
		var r := c.global_transform.affine_inverse() * o.global_position
		if r.z > 0.0 and r.z < 6.0 + c.speed * 0.8 and absf(r.x) < 2.0 and o.linear_velocity.length() < c.speed:
			aim += c.global_basis.x * (-3.2 if r.x > -0.2 else 3.2)
			break
	_steer(c, aim, v)

func _fill(pp: Vector3) -> void:
	var k := 0
	var pk := 0
	for c in all:
		if c.ai and (c.ai as Ai).kind == "lane":
			k += 1
		elif c.parked and not c.owned:
			pk += 1
	var city := g.world.city_name(pp)
	var h := g.sky.hour
	var busy := 1.0 if h > 7.0 and h < 22.0 else 0.45
	if city == "":
		busy *= 0.5
	if pk < 6 and city != "" and randf() < 0.3:
		_park(pp, city)
	if k >= int(cap * busy):
		return
	var fast := g.player.vel().length() > 14.0
	var l := g.world.core.edges_near(pp.x, pp.z, (0.0 if fresh else 90.0) if not fast else 150.0, 300.0 if not fresh else 200.0, 4)
	if l.is_empty():
		return
	for tr in 6:
		var e := l[randi() % l.size()]
		var i := g.edge(e)
		if i.rank == 4 and randf() < 0.6:
			continue
		var a := Ai.new()
		a.e = e
		a.dir = 1 if i.ow or randf() < 0.5 else -1
		a.s = randf() * i.len
		a.lane = lane_of(i, a.dir)
		var p := at(a, a.s)
		var d := p.distance_to(pp)
		if d < (22.0 if fresh else 80.0) or (not fresh and d < 190.0 and g.on_screen(p)):
			continue
		var ok := true
		for c in all:
			if c.global_position.distance_to(p) < 13.0:
				ok = false
				break
		if not ok:
			continue
		var id := pick(city)
		if Car.path_of(id, true) == "":
			continue
		var q := g.world.core.edge_at(e, a.s)
		var c := Car.make(id, paint(id, city), true)
		c.place(p, atan2(q[3] * a.dir, q[4] * a.dir))
		add(c)
		c.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		c.freeze = true
		a.want = randf_range(0.82, 1.12)
		a.v = 8.0
		c.ai = a
		c.engine_on = true
		c.headlights(g.sky.night > 0.35, false)
		crew(c, city)
		return

func _park(pp: Vector3, city: String) -> void:
	var l := g.world.core.edges_near(pp.x, pp.z, 40.0, 190.0, 5)
	if l.is_empty():
		return
	var e := l[randi() % l.size()]
	var i := g.edge(e)
	if i.rank < 3 or i.len < 30.0 or i.hw:
		return
	var s := randf_range(10.0, i.len - 10.0)
	var q := g.world.core.edge_at(e, s)
	var o: float = (i.w * 0.5 - 1.05) * (1.0 if i.left else -1.0)
	var p := Vector3(q[0] + q[4] * o, q[1], q[2] - q[3] * o)
	if not fresh and g.on_screen(p) and p.distance_to(pp) < 150.0:
		return
	for c in all:
		if c.global_position.distance_to(p) < 9.0:
			return
	var id := pick(city)
	if id in ["truck", "bus"]:
		return
	var c := Car.make(id, paint(id, city), true)
	c.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	c.freeze = true
	c.parked = true
	c.place(p, atan2(q[3], q[4]))
	add(c)
