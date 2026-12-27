class_name Story extends Node3D
## The story and the side jobs. A mission is a list of steps, written in story/story.txt.

const NEAR := 7.0
var g: Game
var places := {}
var missions: Array = []
var endings := {}
var cur := {}            ## running mission or job
var si := -1             ## step number
var step := {}
var cp := 0
var target := Vector3.INF
var text := ""
var car: Car
var foes: Array[Npc] = []
var chasers: Array[Car] = []
var mark: MeshInstance3D
var route := PackedVector3Array()
var timer := 0.0
var _rt := 0.0
var busy := false
var _n := 0
var _phase := 0
var _wait := 0.0
var friend: Npc
var _say: Array = []
var _say_t := 0.0
var failed := false

func build() -> void:
	var d: Dictionary = World.jload("res://assets/story.json")
	missions = d.missions
	endings = d.endings
	for k: String in d.places:
		var a: Array = d.places[k]
		var o: Vector3 = g.world.origin[a[0]]
		var s := g.world.core.spot(o.x + a[1], o.z + a[2], 5, 5.0)
		places[k] = s.pos if s.has("pos") else o
	mark = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.6
	c.bottom_radius = 1.6
	c.height = 2.4
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 32
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;render_mode unshaded,cull_disabled,blend_add,depth_draw_never;void fragment(){float y=1.-UV.y;ALBEDO=vec3(1.,.62,.1);ALPHA=pow(1.-y,2.2)*.32*(.8+.2*sin(TIME*3.));}"
	m.shader = sh
	c.material = m
	mark.mesh = c
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.visible = false
	add_child(mark)

func home() -> Vector3:
	return places.grave

func place(k: String) -> Vector3:
	if k.begins_with("@"):
		var a := k.substr(1).split(",")
		return Vector3(float(a[0]), g.world.core.height(float(a[0]), float(a[1])), float(a[1]))
	return places[k]

func no_save() -> bool:
	return g.film.on

func resume(cont: bool) -> void:
	var n := int(g.st.mission)
	if n < missions.size():
		if not cont:
			g.hud.title("CHAKKAR", "Everything has a price")
			await get_tree().create_timer(3.5).timeout
		begin(missions[n])
	else:
		g.hud.goal("")

func begin(m: Dictionary) -> void:
	cleanup()
	cur = m
	failed = false
	cp = 0
	si = -1
	if m.has("id"):
		g.hud.title(m.name, "Chapter %d" % (int(m.id)))
	next()

func next() -> void:
	si += 1
	target = Vector3.INF
	route = PackedVector3Array()
	mark.visible = false
	timer = 0.0
	g.hud.timer(-1.0)
	if cur.is_empty():
		return
	if si >= cur.steps.size():
		_won()
		return
	step = cur.steps[si]
	_phase = 0
	_n = 0
	if step.k in ["go", "scene", "car", "fight", "carry", "chase", "race"]:
		cp = si
	_enter()

func _goal(p: Vector3, t: String, m := true) -> void:
	target = p
	text = t
	mark.visible = m
	mark.global_position = p + Vector3(0, 0.9, 0)
	g.hud.goal(t)
	_rt = 0.0

func _enter() -> void:
	match step.k:
		"note":
			g.hud.card(step.text)
			next()
		"go":
			_goal(place(step.at), step.text)
		"scene":
			_goal(place(step.at), "Go to the meeting")
		"carry":
			_goal(place(step.at), step.text)
		"pay":
			g.pay(step.n, step.text)
			next()
		"say":
			_say = (step.lines as Array).duplicate()
			_say_t = 0.0
			next()
		"car":
			_car(step.id, place(step.at), step.get("locked", false))
			next()
		"drive", "race":
			if step.k == "race" and (car == null or not is_instance_valid(car)):
				_car(step.id, place(step.at), false)
			_goal(place(step.at if step.k == "drive" else step.to), step.text)
			timer = step.time
		"with":
			friend = g.film.actor(step.who)
			var p := g.player.global_position
			friend.put(p + Vector3(1, 0, 1))
			friend.state = "follow"
			friend.hp = 180
			friend.died.connect(func(x: Npc) -> void:
				if friend == x:
					fail("%s is dead" % x.name_))
			next()
		"drop":
			friend = null
			next()
		"fight":
			_goal(place(step.at), step.text if step.text != "" else "Get there")
		"give":
			g.shops.give(step.what, step.n)
			g.hud.note("You have a %s" % g.data.weapons[step.what].n.to_lower())
			next()
		"heat":
			g.law.add(step.n, g.player.pos())
			next()
		"lose":
			text = step.text
			g.hud.goal(text)
		"hour":
			if absf(angle_difference(g.sky.hour / 24.0 * TAU, step.h / 24.0 * TAU)) > 0.35:
				_skip_to(step.h)
			else:
				next()
		"chase":
			_goal(place(step.at), "Find a vehicle and get to the marker" if g.player.car == null else "Get to the marker")
		"choice":
			_choice()
		"keepcar":
			if car and is_instance_valid(car):
				car.owned = true
				if not g.garage.has(car):
					g.garage.append(car)
				car.remove_meta("keep") if car.has_meta("keep") else null
				g.hud.note("The %s is yours" % car.spec.name)
				car = null
			next()
		"fly":
			_fly(step.to)
		"house":
			if not g.world.city_name(place(step.at)) in g.st.homes:
				g.st.homes.append(g.world.city_name(place(step.at)))
			g.hud.card(step.text)
			next()

func _skip_to(h: float) -> void:
	busy = true
	g.hud.fade(1.0, 0.5)
	await get_tree().create_timer(0.8).timeout
	g.sky.skip(fposmod(h - g.sky.hour, 24.0))
	g.hud.fade(0.0, 0.7)
	g.hud.title(g.sky.clock(), g.world.defs.get(g.world.city_name(g.player.pos()), {"name": "Pakistan"}).name)
	busy = false
	next()

func _fly(id: String) -> void:
	busy = true
	await g.shops.trip(id)
	busy = false
	next()

func _car(id: String, p: Vector3, locked: bool) -> void:
	if car and is_instance_valid(car) and car.id == id and not car.wreck and car.global_position.distance_to(g.player.pos()) < 60.0:
		return
	var s := g.world.core.spot(p.x, p.z, 5, 5.0)
	var q: Vector3 = s.pos
	var y := atan2(s.dir.x, s.dir.z)
	var side := Vector3(s.dir.z, 0, -s.dir.x) * maxf(1.6, float(g.edge(s.e).w) * 0.5 - 1.2)
	car = g.traffic.add(Car.make(id, {"honda-civic": "#8d1420", "toyota-corolla": "#c9ccd0", "suzuki-carry": "#e8e8e4", "mercedes-gclass": "#15171a", "toyota-supra-mk4": "#dfe3e6"}.get(id)))
	car.set_meta("keep", true)
	car.set_meta("full", true)
	car.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	car.freeze = true
	car.parked = true
	car.place(q + side, y)
	if locked:
		car.set_meta("alarm", true)

func block_car(c: Car) -> bool:
	if c.has_meta("alarm"):
		c.remove_meta("alarm")
		g.law.crime("theft", c.global_position)
		g.snd.at("horn_hold", c.global_position)
	return false

func _choice() -> void:
	busy = true
	var a: Array = []
	for x: Array in step.a:
		a.append(x[0])
	var k: int = await g.hud.choice(step.text, a)
	var v: PackedStringArray = (step.a[k][1] as String).split(" ")
	g.st.seen.append(step.a[k][1])
	busy = false
	match v[0]:
		"kill":
			g.hud.fade(1.0, 0.08)
			g.snd.ui("pistol", 0)
			await get_tree().create_timer(1.8).timeout
			for n: Npc in g.crowd.all.duplicate():
				if n.talk_id == v[1]:
					n.keep = false
					n.kill(Vector3(0, 0, 0))
			g.st.rep = int(g.st.rep) - 1
			g.hud.fade(0.0, 1.0)
		"hard", "sell":
			g.pay(8000 if v[0] == "hard" else 60000)
			g.st.rep = int(g.st.rep) - 1
		"kind":
			var c := mini(int(g.st.money), 3000)
			g.pay(-c) if c > 0 else null
			g.st.rep = int(g.st.rep) + 1
		"spare", "save":
			g.st.rep = int(g.st.rep) + 1
		"end":
			await _ending(v[1])
	g.film.leave([v[1]])
	next()

func _ending(k: String) -> void:
	busy = true
	g.hud.fade(1.0, 1.6)
	await get_tree().create_timer(2.0).timeout
	await g.hud.epilogue(endings[k])
	g.hud.fade(0.0, 1.5)
	busy = false

func use() -> bool:
	if failed:
		failed = false
		si = cp - 1
		# enough rounds to have a fair second try
		for w: String in g.player.ammo:
			var a: Dictionary = g.player.ammo[w]
			var m := int(g.data.weapons[w].mag)
			if int(a.mag) + int(a.bag) < m * 4:
				a.bag = m * 4 - int(a.mag)
		g.hud.banner("", "")
		next()
		return true
	if cur.is_empty() or busy:
		return false
	if step.k == "carry" and _phase in [1, 2]:
		return _carry_use()
	return false

func _carry_use() -> bool:
	var p := g.player.global_position
	if not g.player.carried and p.distance_to(target) < 2.6:
		g.player.carried = true
		g.player._acttime = g.player.body.once("pickup", 1.2)
		g.player.body.hold("bag")
		_goal(_b, "Put them on the cart  (%d of %d)" % [_n + 1, step.n])
		return true
	if g.player.carried and p.distance_to(target) < 2.6:
		g.player.carried = false
		g.player.body.hold("")
		g.snd.at("bags", p)
		_n += 1
		if _n >= step.n:
			next()
		else:
			_goal(_a, "Take more bricks  (%d of %d)" % [_n + 1, step.n])
		return true
	return false

var _a := Vector3.ZERO
var _b := Vector3.ZERO

func fail(why: String) -> void:
	if cur.is_empty() or failed or g.film.on:
		return
	var jobs: bool = not cur.has("id")
	g.player.carried = false
	cleanup()
	mark.visible = false
	target = Vector3.INF
	route = PackedVector3Array()
	g.hud.timer(-1.0)
	if jobs:
		g.hud.note("Job failed. %s" % why)
		_back()
		return
	failed = true
	# a drive needs its vehicle again
	var k := cp
	while k > 0 and cur.steps[si].k in ["drive", "race"] and cur.steps[k].k != "car":
		k -= 1
		if cur.steps[k].k == "scene":
			k = cp
			break
	cp = k
	g.hud.goal("%s. Press E to try again" % why)

func cleanup() -> void:
	for n in foes:
		if is_instance_valid(n):
			n.keep = false
			if not n.dead:
				n.flee(g.player.pos()) if n.car == null else null
	foes.clear()
	for c in chasers:
		if is_instance_valid(c):
			c.remove_meta("keep") if c.has_meta("keep") else null
			if c.ai:
				(c.ai as Traffic.Ai).kind = "stop"
	chasers.clear()
	if car and is_instance_valid(car):
		car.remove_meta("keep") if car.has_meta("keep") else null
	car = null
	if friend and is_instance_valid(friend) and not friend.dead:
		g.film.leave([friend.talk_id])
		if friend.car:
			friend.car.riders.erase(friend)
			friend.leave_car()
	friend = null

func _won() -> void:
	var m := cur
	cleanup()
	g.film.leave([])
	if int(m.get("pay", 0)) > 0:
		g.pay(int(m.pay), "")
	g.hud.banner("DONE", m.name)
	g.snd.ui("bell_1", -8)
	cur = {}
	g.hud.goal("")
	mark.visible = false
	if m.has("id"):
		g.st.mission = int(m.id)
	g.save()
	await get_tree().create_timer(4.0).timeout
	g.hud.banner("", "")
	if cur.is_empty():
		_back()

func _back() -> void:
	cur = {}
	si = -1
	var n := int(g.st.mission)
	if n < missions.size():
		begin(missions[n])
	else:
		g.hud.goal("")

func foe(p: Vector3, arm: String, k: int) -> Npc:
	var city := g.world.city_name(p)
	var pk: bool = city == "" or g.world.defs[city].get("pk", 0) == 1
	var lc: Array = [["male_adult_01", "male_adult_06", "male_adult_07", "male_adult_08"].pick_random(), {"top": "#17181b", "low": "#23262b", "kameez": pk}] if k % 3 else [["male_adult_04", "male_adult_18", "male_adult_10"].pick_random(), {}]
	var n := g.crowd.spawn(lc[0], lc[1], p, randf() * TAU)
	n.role = "foe"
	n.keep = true
	n.hp = {"fist": 60.0, "bat": 65.0}.get(arm, 80.0) as float
	n.brave = 1.0
	n.lang = g.crowd.tongue(city)
	n.acc = 1.5
	n.arm(arm if arm != "rifle" or k % 2 == 0 else "smg")
	n.state = "stand"
	n.cash = randi_range(2, 20) * 100
	foes.append(n)
	return n

func _spawn_foes(p: Vector3, n: int, arm: String) -> void:
	var tries := 0
	while foes.size() < n and tries < 200:
		tries += 1
		var a := randf() * TAU
		var r := randf_range(7.0, 13.0) if arm in ["fist", "bat"] else randf_range(14.0, 30.0)
		var q := p + Vector3(cos(a) * r, 0, sin(a) * r)
		if g.world.core.blocked(q.x, q.z, 0.5) or g.world.core.water_at(q.x, q.z) > 0.3:
			continue
		q.y = g.world.core.height(q.x, q.z)
		var f := foe(q, arm, foes.size())
		f.attack(g.player)
		f.cd = randf_range(1.0, 2.6)

func chase_cars(n: int) -> void:
	var pp := g.player.pos()
	for k in n:
		var l := g.world.core.edges_near(pp.x, pp.z, 90.0, 190.0, 5)
		if l.is_empty():
			return
		var e := l[randi() % l.size()]
		var a := g.world.core.edge_at(e, g.edge(e).len * 0.5)
		var c := g.traffic.add(Car.make("toyota-hilux" if k % 2 == 0 else "toyota-corolla", "#17181b", true))
		c.set_meta("keep", true)
		c.up = 2
		c.place(Vector3(a[0], a[1], a[2]), atan2(a[3], a[4]))
		for q in 2:
			var f := foe(Vector3(a[0], a[1], a[2]), "pistol", q)
			f.car = c
			f.get_parent().remove_child(f)
			c.riders.append(f)
			c.root.add_child(f)
			g.seat(f, c, q)
			if q == 0:
				c.driver = f
		g.traffic.chaser(c, g.player, 31.0)
		chasers.append(c)

func _physics_process(dt: float) -> void:
	_talk(dt)
	if cur.is_empty() or g.frozen() or busy or failed or si < 0 or si >= cur.steps.size():
		return
	var pp := g.player.pos()
	_rt -= dt
	if target != Vector3.INF and _rt <= 0.0:
		_rt = 2.5
		var need := route.is_empty() or pp.distance_to(route[0]) > 45.0
		if need and pp.distance_to(target) > 25.0:
			route = g.world.core.route(pp.x, pp.z, target.x, target.z)
		while route.size() > 2 and pp.distance_to(route[1]) < pp.distance_to(route[0]) + 6.0 and pp.distance_to(route[0]) < 60.0:
			route = route.slice(1)
	mark.visible = target != Vector3.INF and pp.distance_to(target) < 160.0
	var there := target != Vector3.INF and Vector2(pp.x - target.x, pp.z - target.z).length() < (NEAR if g.player.car else 4.5)
	if chasers.size():
		_chasers(pp)
	match step.k:
		"go":
			if there and g.player.vel().length() < 9.0:
				next()
		"scene":
			if there and g.player.vel().length() < 9.0:
				if g.law.level > 0:
					g.hud.goal("Lose the police first")
					return
				_scene()
		"carry":
			_carry(there)
		"drive", "race":
			if car == null or not is_instance_valid(car) or car.wreck:
				fail("The vehicle is gone")
				return
			if g.player.car != car:
				g.hud.goal("Get in the %s" % car.spec.name)
				mark.visible = true
				mark.global_position = car.global_position + Vector3(0, 0.9, 0)
				if _phase == 0:
					target = car.global_position
				return
			if _phase == 0:
				_phase = 1
				_goal(place(step.at if step.k == "drive" else step.to), step.text)
				_wait = 9.0
			if step.get("chase", 0) > 0 and _phase == 1:
				_wait -= dt
				if _wait < 0.0:
					_phase = 2
					chase_cars(step.chase)
			if step.time > 0:
				# the clock starts when you do and allows for the real distance
				if _n == 0:
					_n = 1
					var L := 0.0
					var r := g.world.core.route(pp.x, pp.z, target.x, target.z)
					for q in r.size() - 1:
						L += r[q].distance_to(r[q + 1])
					timer = maxf(step.time, L / 12.5 + 25.0) if step.k == "drive" else maxf(step.time, L / 19.0 + 15.0)
				timer -= dt
				g.hud.timer(timer)
				if timer <= 0.0:
					fail("Too late")
					return
			if there and g.player.vel().length() < 6.0:
				next()
		"fight":
			if _phase == 0:
				if Vector2(pp.x - target.x, pp.z - target.z).length() < 38.0:
					_phase = 1
					_spawn_foes(target, step.n, step.arm)
					target = Vector3.INF
			else:
				var alive := foes.filter(func(n: Variant) -> bool: return is_instance_valid(n) and not n.dead)
				g.hud.goal("Enemies left: %d" % alive.size())
				for n: Npc in alive:
					if n.state in ["stand", "walk"]:
						n.attack(g.player)
					if n.global_position.distance_to(pp) > 170.0:
						n.put(g.safe_spot(pp + (n.global_position - pp).normalized() * 40.0))
				if alive.is_empty():
					foes.clear()
					next()
		"lose":
			_wait = _wait + dt if _phase == 0 else _wait
			if g.law.level == 0 and g.law.calls.is_empty():
				next()
		"chase":
			_hunt(there, pp)

func _scene() -> void:
	busy = true
	mark.visible = false
	var keep: Array = []
	for q: Array in step.cast:
		keep.append(q[0])
	await g.film.play(step, place(step.at))
	# those who are finished go their own way, unless the next steps still need them
	var later: Array = []
	for k in range(si + 1, mini(si + 4, cur.steps.size())):
		var s: Dictionary = cur.steps[k]
		if s.k == "choice":
			for a: Array in s.a:
				later.append((a[1] as String).split(" ")[1])
		elif s.k == "scene":
			for q: Array in s.cast:
				later.append(q[0])
	g.film.leave(keep.filter(func(x: String) -> bool: return not x in later))
	busy = false
	next()

func _carry(there: bool) -> void:
	if _phase == 0:
		if there:
			_phase = 1
			var st := g.film.stage(target)
			_a = st[0]
			var f := Vector3(sin(st[1] + 1.57), 0, cos(st[1] + 1.57))
			_b = _a
			for d in [16.0, 12.0, 8.0, -16.0, -12.0, -8.0]:
				var q = _a + f * d
				if not g.world.core.blocked(q.x, q.z, 0.8):
					_b = q
					break
			_b.y = g.world.core.height(_b.x, _b.z)
			for q: Array in [[_a, "i_crate"], [_b, "i_stall"]]:
				var m := MeshInstance3D.new()
				m.mesh = g.world._kit[q[1]][0]
				add_child(m)
				m.global_position = q[0]
				get_tree().create_timer(240.0).timeout.connect(m.queue_free)
			_goal(_a, "Pick up the bricks with E")
	else:
		var d := g.player.global_position.distance_to(target)
		g.hud.prompt("carry", "E   " + ("Put down" if g.player.carried else "Pick up") if d < 2.6 else "")

func _hunt(there: bool, pp: Vector3) -> void:
	if _phase == 0:
		if there and g.player.car:
			_phase = 1
			var to := place(step.to)
			var r := g.world.core.route(pp.x, pp.z, to.x, to.z)
			var k := 0
			while k < r.size() - 1 and r[k].distance_to(pp) < 42.0:
				k += 1
			var d := (r[mini(k + 1, r.size() - 1)] - r[k]).normalized()
			car = g.traffic.add(Car.make(step.id, "#e8e8e4" if step.id != "bmw-m4-f82" else "#1b3a6b"))
			car.set_meta("keep", true)
			car.place(r[k], atan2(d.x, d.z))
			var f := foe(r[k], "pistol", 1)
			f.get_parent().remove_child(f)
			f.car = car
			car.driver = f
			car.riders.append(f)
			car.root.add_child(f)
			g.seat(f, car, 0)
			car.health = 70.0
			g.traffic.along(car, r.slice(k), 23.0, func() -> void: fail("They got away"))
			target = Vector3.INF
			g.hud.goal(step.text)
		elif there:
			g.hud.goal("You need a vehicle")
		return
	if car == null or not is_instance_valid(car):
		fail("They got away")
		return
	target = car.global_position
	mark.visible = false
	g.hud.goal(step.text)
	if car.global_position.distance_to(pp) > 420.0:
		fail("They got away")
		return
	var d: Object = car.driver
	if car.health < 22.0 or car.wreck or d == null or (d is Npc and (d as Npc).dead):
		if car.ai:
			(car.ai as Traffic.Ai).kind = "stop"
		if d is Npc and not (d as Npc).dead and not car.wreck:
			var n: Npc = d
			car.riders.erase(n)
			n.leave_car()
			n.keep = false
			n.flee(pp)
		car.remove_meta("keep")
		car = null
		foes.clear()
		next()

func _chasers(pp: Vector3) -> void:
	for c: Car in chasers.duplicate():
		if not is_instance_valid(c) or c.wreck:
			chasers.erase(c)
			continue
		if c.riders.size() and c.global_position.distance_to(pp) < 20.0 and g.player.vel().length() < 3.0 and absf(c.speed) < 4.0:
			for n: Npc in c.riders.duplicate():
				c.riders.erase(n)
				if not n.dead:
					n.leave_car()
					n.arm(n.weapon)
					n.attack(g.player)

## Lines spoken while playing, over the phone or beside you.
func _talk(dt: float) -> void:
	if _say.is_empty() or g.film.on or g.paused:
		return
	_say_t -= dt
	if _say_t > 0.0:
		return
	var l: Array = _say.pop_front()
	var d := g.voices.length(int(l[0]))
	if l[1] == "me":
		g.voices.say(g.player.body, int(l[0]), 2.0)
	elif friend and is_instance_valid(friend) and friend.talk_id == l[1]:
		g.voices.say(friend, int(l[0]), 4.0)
	else:
		g.voices.phone.stream = g.voices.stream(int(l[0]))
		g.voices.phone.volume_db = -3.0
		g.voices.phone.play()
	g.hud.sub(g.film.cast[l[1]].name, l[2] if g.opt.lang != "en" else l[3], l[3] if l[2] != l[3] else "", d + 0.6)
	_say_t = d + 0.45

# ---- side work ---------------------------------------------------------------
const JOBS := [["courier", "Courier", "Three parcels around town, against the clock"], ["taxi", "Taxi", "Take a passenger where they need to go"], ["debt", "Debt collector", "Somebody has not paid. Neither have you"], ["steal", "Steal to order", "Bring a car to the garage"], ["truck", "Long haul", "A truck to another city. Good money, bad road"], ["race", "Street race", "Get there first"]]

func _spot(r0: float, r1: float) -> String:
	var p := g.player.pos()
	for i in 20:
		var a := randf() * TAU
		var r := randf_range(r0, r1)
		var s := g.world.core.spot(p.x + cos(a) * r, p.z + sin(a) * r, 5, 5.0)
		if s.has("pos") and p.distance_to(s.pos) > r0 * 0.6 and g.world.city_name(s.pos) == g.world.city_name(p):
			return "@%f,%f" % [s.pos.x, s.pos.z]
	var q := g.safe_spot(p)
	return "@%f,%f" % [q.x, q.z]

func job(k: String) -> void:
	if g.film.on or busy or (cur.size() and si > 0 and step.k != "go"):
		g.hud.note("Finish what you are doing first")
		return
	var here := "@%f,%f" % [g.player.pos().x, g.player.pos().z]
	var st: Array = []
	var pay := 0
	var lv := int(g.st.job.get(k, 0))
	var nm := ""
	match k:
		"courier":
			st = [{"k": "car", "id": "honda-cg125", "at": here}]
			for i in 3:
				st.append({"k": "drive", "at": _spot(350, 900), "text": "Deliver parcel %d of 3" % (i + 1), "time": 40, "chase": 0})
			pay = 1800 + lv * 250
			nm = "Courier"
		"taxi":
			st = [{"k": "car", "id": "suzuki-swift", "at": here}, {"k": "drive", "at": _spot(200, 500), "text": "Pick up the passenger", "time": 0, "chase": 0}, {"k": "drive", "at": _spot(500, 1300), "text": "Drop the passenger off", "time": 60, "chase": 0}]
			pay = 1500 + lv * 200
			nm = "Taxi"
		"debt":
			st = [{"k": "fight", "at": _spot(200, 600), "n": 3 + mini(4, lv), "arm": "fist" if lv < 2 else ("bat" if lv < 5 else "pistol"), "text": "Find the man who owes"}]
			pay = 4000 + lv * 900
			nm = "Debt collector"
		"steal":
			var id: String = ["honda-civic", "toyota-corolla", "toyota-hilux", "vw-golf", "bmw-m3-e30", "toyota-land-cruiser"][mini(5, lv)]
			var gp := g.shops.nearest("garage", g.player.pos())
			st = [{"k": "car", "id": id, "at": _spot(300, 700), "locked": true}, {"k": "drive", "at": "@%f,%f" % [gp.x, gp.z], "text": "Bring the car to the garage", "time": 0, "chase": 0}, {"k": "lose", "text": "Shake off the police"}]
			pay = 7000 + lv * 2500
			nm = "Steal to order"
		"truck":
			var o: Array = g.world.order.slice(0, 6).filter(func(x: String) -> bool: return x != g.world.city_name(g.player.pos()))
			var id: String = o.pick_random()
			var p := g.shops.nearest("travel", g.world.origin[id])
			st = [{"k": "car", "id": "truck", "at": here}, {"k": "drive", "at": "@%f,%f" % [p.x, p.z], "text": "Take the truck to %s" % g.world.defs[id].name, "time": 0, "chase": 0}]
			pay = 14000 + lv * 1500
			nm = "Long haul"
		"race":
			var id: String = ["honda-cg125", "honda-civic", "toyota-ae86", "nissan-skyline-r34"][mini(3, lv)]
			st = [{"k": "race", "id": id, "at": here, "to": _spot(1000, 1700), "text": "Get to the finish", "time": 30}]
			pay = 6000 + lv * 2200
			nm = "Street race"
	g.st.job[k] = lv + 1
	g.hud.close()
	begin({"name": nm, "steps": st, "pay": pay})

func quit_job() -> void:
	if cur.size() and not cur.has("id"):
		cleanup()
		_back()
