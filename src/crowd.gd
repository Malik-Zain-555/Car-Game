class_name Crowd extends Node3D
## People in the streets, dressed for the city they live in.

const SUIT := ["business_male_01", "business_male_02", "business_male_04", "business_male_05", "business_female_01", "business_female_03", "business_female_04"]
const WEST := ["male_adult_01", "male_adult_03", "male_adult_04", "male_adult_05", "male_adult_06", "male_adult_07", "male_adult_08", "male_adult_09", "male_adult_12", "male_adult_17", "male_adult_20", "female_adult_02", "female_adult_04", "female_adult_05", "female_adult_08", "female_adult_17"]
const KAM := ["#d9d2c0", "#cfc5ad", "#8f8a7c", "#5b5a52", "#3b4a5c", "#6d5a41", "#ece7da", "#4a5a4c", "#7a3f36", "#23303d", "#a39678", "#b9c4c9"]
const KAMF := ["#b3324a", "#2f7f79", "#d08a2e", "#6a3d7c", "#3c6fa8", "#c86a86", "#4f7f45", "#e2c34f", "#8a2f2f", "#ddd3c2"]
const KM := ["male_adult_01", "male_adult_05", "male_adult_06", "male_adult_07", "male_adult_08", "male_adult_15", "male_adult_17", "gardener_male_01", "business_male_01", "business_male_05", "police_male_07", "male_adult_09"]
const SCARF := ["#e9e4d8", "#d9c9a8", "#b8455c", "#4c7f7a", "#c99a3a", "#6d4d80", "#5b78a8", "#2b2b30", "#cf8fa3"]
var g: Game
var all: Array[Npc] = []
var cap := 26
var _t := 0.0
var _pq := PhysicsRayQueryParameters3D.new()
var bodies: Array[Npc] = []
var fresh := false

## id and clothes of a random local
func local(city: String, female := -1) -> Array:
	var r := randf()
	var f := randf() < 0.34 if female < 0 else female == 1
	var pk: bool = city == "" or g.world.defs.get(city, {}).get("pk", 0) == 1
	if pk:
		if f:
			if r < 0.12:
				return ["female_adult_16" if city == "hunza" or r < 0.03 else "female_adult_10", {}]
			if r < 0.2 and city in ["islamabad", "lahore", "karachi"]:
				return [["female_adult_08", "female_adult_17"].pick_random(), {"desi": true}]
			return ["female_adult_06", {"top": KAMF.pick_random(), "low": (KAMF if randf() < 0.5 else KAM).pick_random(), "kameez": true, "scarf": SCARF.pick_random()}]
		if r < 0.16:
			return ["male_adult_15", {}]
		var hat := ""
		var h := randf()
		if city == "hunza" and h < 0.6:
			hat = "pakol"
		elif h < 0.1:
			hat = "topi"
		elif h < 0.17 and city in ["chakwal", "faisalabad", "lahore", ""]:
			hat = "pagri"
		var kam := 0.82 if city in ["chakwal", "hunza", ""] else (0.6 if city in ["lahore", "faisalabad"] else 0.42)
		if r < kam:
			var c: String = KAM.pick_random()
			return [KM.pick_random(), {"top": c, "low": c, "kameez": true, "hat": hat}]
		if r > 0.95:
			return [SUIT.slice(0, 4).pick_random(), {"desi": true}]
		return [["male_adult_01", "male_adult_08", "male_adult_07", "male_adult_17", "male_adult_06"].pick_random(), {"desi": true}]
	if city == "dubai":
		if f:
			return ["female_adult_10", {}] if r < 0.5 else [SUIT.slice(4).pick_random() if r < 0.75 else WEST.slice(11).pick_random(), {}]
		return ["male_adult_19", {}] if r < 0.55 else ([SUIT.slice(0, 4).pick_random(), {}] if r < 0.75 else [KM.pick_random(), {"top": KAM.pick_random(), "low": KAM.pick_random()}])
	var su := {"london": 0.35, "newyork": 0.3, "tokyo": 0.55, "paris": 0.22}.get(city, 0.2) as float
	if r < su:
		return [SUIT.slice(4).pick_random() if f else SUIT.slice(0, 4).pick_random(), {}]
	return [WEST.slice(11).pick_random() if f else WEST.slice(0, 11).pick_random(), {}]

func tongue(city: String) -> String:
	return {"dubai": "ar", "london": "en", "paris": "fr", "newyork": "us", "tokyo": "ja"}.get(city, "ur")

func spawn(id: String, o: Dictionary, p: Vector3, y := 0.0) -> Npc:
	var n := Npc.new()
	n._setup(id, o)
	n.setup(g)
	add_child(n)
	n.put(p, y)
	n.play("idle", 0.0, 1.0, randf())
	all.append(n)
	return n

func drop(n: Npc) -> void:
	all.erase(n)
	bodies.erase(n)
	if is_instance_valid(n.car):
		n.car.riders.erase(n)
		if n.car.driver == n:
			n.car.driver = null
	n.queue_free()

## What the dead leave behind: money, rounds, sometimes their gun.
func loot(n: Npc) -> void:
	n.looted = true
	var got: Array = []
	if n.cash > 0:
		g.pay(n.cash)
	var d: Dictionary = g.data.weapons.get(n.weapon, {})
	var p := g.player
	if d.has("gun"):
		var k := randi_range(int(d.mag) / 2 + 2, int(d.mag) + 4)
		if p.owned.has(n.weapon):
			p.ammo[n.weapon].bag = int(p.ammo[n.weapon].bag) + k
			got.append("%d rounds" % k)
		else:
			g.shops.give(n.weapon, k)
			got.append(d.n)
	elif n.weapon == "bat" and not p.owned.has("bat"):
		g.shops.give("bat", 0)
		got.append(d.n)
	if n.role == "foe" and randf() < 0.18:
		g.st.med = int(g.st.med) + 1
		got.append("First aid kit")
	if got.size():
		g.hud.note("Picked up: " + ", ".join(got))
		g.snd.ui("cloth_1", -8)

func clear(everyone := false) -> void:
	for n: Npc in all.duplicate():
		if everyone or not n.keep and n.car == null:
			drop(n)

func push(n: Npc) -> Vector3:
	var v := Vector3.ZERO
	for o in all:
		if o == n or o.dead or o.car:
			continue
		var d := n.position - o.position
		var l := d.length_squared()
		if l < 0.7 and l > 0.0001:
			v += d / l * 0.3
	var q := n.position - g.player.global_position
	if q.length_squared() < 0.6 and not g.player.car:
		v += q.normalized()
	v.y = 0
	return v

func nearest(p: Vector3, r: float, f := Vector3.ZERO) -> Npc:
	var b: Npc = null
	var bd := r
	for n in all:
		if n.dead or n.car or n.role == "friend":
			continue
		var d := n.position - p
		var l := d.length()
		if f != Vector3.ZERO and l > 0.5 and d.normalized().dot(f) < 0.35:
			continue
		if l < bd:
			bd = l
			b = n
	return b

func threat(p: Vector3, r: float) -> Npc:
	for n in all:
		if not n.dead and n.state == "fight" and n.role in ["foe"] and n.position.distance_to(p) < r:
			return n
	return null

## Bullet against bodies: returns [npc, distance, point] of the closest one before `far`.
func ray(o: Vector3, d: Vector3, far: float, skip: Object) -> Array:
	var best: Array = []
	for n in all:
		if n == skip or n.dead:
			continue
		var c := n.global_position if n.car == null else n.global_position
		var m := c - o
		if m.length() > far + 2.0:
			continue
		var tt := m.dot(d)
		if tt < 0.0 or tt > far:
			continue
		var p := o + d * tt
		var y := p.y - c.y
		var hd := Vector2(p.x - c.x, p.z - c.z).length()
		var tall := 1.8 if n.car == null else 1.5
		if y < 0.0 or y > tall or hd > ((0.33 if skip is Player else 0.27) if y < 1.5 else 0.16):
			continue
		if best.is_empty() or tt < best[1]:
			best = [n, tt, p]
	return best

func scare(p: Vector3, r: float) -> void:
	for n in all:
		if n.role == "civ" and not n.dead and n.state in ["walk", "stand"] and not n.keep and n.position.distance_to(p) < r:
			if randf() < 0.22:
				n.state = "hands"
				n.t = randf_range(4, 9)
			else:
				n.flee(p)

func witnesses(p: Vector3, r: float) -> int:
	var k := 0
	for n in all:
		if not n.dead and n.role in ["civ", "keeper", "cop"] and n.global_position.distance_to(p) < r and g.world.core.clear_line(n.global_position.x, n.global_position.z, p.x, p.z):
			k += 1
	return k

func _physics_process(dt: float) -> void:
	if g == null or g.frozen():
		return
	var pp := g.player.pos()
	var movers: Array[Car] = []
	if g.player.car and absf(g.player.car.speed) > 2.2:
		movers.append(g.player.car)
	for c in g.traffic.all:
		if c != g.player.car and c.linear_velocity.length() > 2.5 and not c.freeze:
			movers.append(c)
	for n: Npc in all.duplicate():
		# people in cars come and go with their car (their own position is inside it)
		if n.car:
			n.tick(dt)
			continue
		var d := n.position.distance_to(pp)
		n.set_far(d > 38.0)
		n.visible = d < 170.0
		if d > (150.0 if n.dead else 210.0) and not n.keep:
			drop(n)
			continue
		n.tick(dt)
		if n.dead and not n.looted and g.player.car == null and g.player.mode == "foot" and n.t < -0.8 and n.rag_pos().distance_to(g.player.global_position + Vector3(0, 0.4, 0)) < 1.7:
			loot(n)
		if n.dead:
			continue
		for c in movers:
			var q := c.global_transform.affine_inverse() * (n.position + Vector3(0, 0.5, 0))
			if absf(q.x) < c.half.x + 0.22 and q.z < c.zf + 0.3 and q.z > c.zr - 0.3 and absf(q.y - 0.5) < 1.6:
				var v := c.linear_velocity
				var sp := v.length()
				g.snd.at("body_%d" % randi_range(1, 5), n.position, -4 + minf(8.0, sp * 0.5))
				var mine := c == g.player.car
				if sp > 6.0:
					n.hurt(sp * 7.5, g.player if mine else null, n.position + Vector3(0, 1, 0), v * 0.85 + Vector3(0, sp * 0.16, 0))
				else:
					n.hurt(sp * 1.5, null, n.position + Vector3(0, 1, 0), v)
					n.position += v.normalized() * 0.3
				c.apply_central_impulse(-v.normalized() * minf(c.mass * 0.9, 70.0 * sp))
				if mine:
					g.law.crime("hit" if not n.dead else "kill", n.position)
				break
		if n.state == "walk" and movers.size():
			for c in movers:
				var r := n.position - c.global_position
				var sp := c.linear_velocity.length()
				if sp > 8.0 and r.length() < sp * 0.9 and r.normalized().dot(c.linear_velocity / sp) > 0.96:
					n.goal = n.position + c.global_basis.x * (3.5 if r.dot(c.global_basis.x) > 0 else -3.5)
					n.state = "goto"
					n.spd = 5.0
					n.on_goal = func() -> void: n.state = "walk"
	_t -= dt
	if _t <= 0.0:
		_t = 0.25
		_fill(pp)

func _fill(pp: Vector3) -> void:
	var k := 0
	for n in all:
		if not n.keep and not n.dead and n.role == "civ" and n.car == null:
			k += 1
	var city := g.world.city_name(pp)
	var h := g.sky.hour
	var busy := 1.0 if h > 7.0 and h < 21.0 else (0.5 if h > 5.5 and h < 23.5 else 0.2)
	busy *= 0.55 if g.sky.cur.rain > 0.4 or g.sky.cur.snow > 0.6 else 1.0
	if city == "":
		busy *= 0.25
	if k >= cap * busy or g.player.vel().length() > 26.0:
		return
	var l := g.world.core.edges_near(pp.x, pp.z, 0.0 if k < 5 or fresh else 25.0, 120.0 if not fresh else 80.0, 6)
	if l.is_empty():
		return
	for tr in 5:
		var e := l[randi() % l.size()]
		var i := g.edge(e)
		if not i.pv or i.len < 14.0 or i.hw:
			continue
		var s: float = randf() * i.len
		var a := g.world.core.edge_at(e, s)
		var sd := 1 if randf() < 0.5 else -1
		var o: float = sd * (i.w * 0.5 + maxf(0.8, i.sw * 0.55))
		var p := Vector3(a[0] + a[4] * o, a[1], a[2] - a[3] * o)
		var d := p.distance_to(pp)
		if d < (7.0 if fresh else 28.0) or d > 125.0 or g.world.core.blocked(p.x, p.z, 0.4) or (not fresh and d < 75.0 and g.on_screen(p)):
			continue
		var lc := local(city)
		var n := spawn(lc[0], lc[1], p, randf() * TAU)
		n.e = e
		n.s = s
		n.sd = sd
		n.dir = 1 if randf() < 0.5 else -1
		n.spd = randf_range(1.15, 1.6)
		n.lang = tongue(city)
		n.brave = randf() * (0.5 if n.female else 0.8)
		n.cash = randi_range(5, 60) * 10
		var r := randf()
		if r < 0.16:
			n.state = "stand"
			n.idle_clip = ["phone", "text", "wait", "look", "idle2", "fold"].pick_random()
			if n.idle_clip in ["phone", "text"]:
				n.hold("phone")
			n.yaw = atan2(-a[4] * sd, a[3] * sd)
			n.rotation.y = n.yaw
		elif r < 0.27 and d > 40.0:
			# two friends talking
			var lc2 := local(city, 1 if n.female else 0)
			var y := randf() * TAU
			var m := spawn(lc2[0], lc2[1], p + Vector3(sin(y), 0, cos(y)) * 0.95, y + PI)
			n.put(p, y)
			n.state = "stand"
			m.state = "stand"
			n.idle_clip = ["talk", "talk2", "talk3", "talkrelax"].pick_random()
			m.idle_clip = ["listen", "laugh", "nod", "talk3"].pick_random() if randf() < 0.3 else "listen"
			m.lang = n.lang
		return
