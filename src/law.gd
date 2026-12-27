class_name Law extends Node
## Police. Nothing happens until somebody sees a crime and phones it in; then cars drive over from far away.

const HEAT := {"shots": 14.0, "assault": 12.0, "hit": 22.0, "kill": 45.0, "theft": 16.0, "cop": 55.0, "robbery": 38.0, "blast": 40.0}
var g: Game
var heat := 0.0
var level := 0
var calls: Array = []        ## [seconds left, heat, place]
var units: Array[Car] = []
var officers: Array[Npc] = []
var last_seen := Vector3.ZERO
var unseen := 0.0
var off := false             ## scenes and some missions keep the police away
var _cd := {}
var _t := 0.0
var _send := 0.0
var arrived := false
var _bust := 0.0

func crime(k: String, p: Vector3) -> void:
	if off or g.now - _cd.get(k, -9.0) < 2.5:
		return
	_cd[k] = g.now
	if k in ["shots", "kill", "blast", "hit"]:
		g.crowd.scare(p, 45.0 if k == "shots" else 30.0)
	var w := g.crowd.witnesses(p, 55.0 if k != "shots" else 110.0)
	if w == 0 and level == 0:
		return
	if level > 0:
		add(HEAT[k] * 0.6, p)
	else:
		calls.append([randf_range(5.0, 9.0), HEAT[k], p])
		if calls.size() == 1:
			g.hud.note("Someone is calling the police")

func add(h: float, p: Vector3) -> void:
	heat = minf(260.0, heat + h)
	last_seen = p
	unseen = 0.0
	var l := 0 if heat < 10 else (1 if heat < 40 else (2 if heat < 85 else (3 if heat < 140 else (4 if heat < 205 else 5))))
	if l > level:
		if level == 0:
			g.snd.ui("radio_1")
		level = l
		g.hud.wanted(level)

func clear() -> void:
	heat = 0.0
	level = 0
	arrived = false
	calls.clear()
	g.hud.wanted(0)
	for c in units:
		if is_instance_valid(c):
			c.siren = false
			c.remove_meta("keep") if c.has_meta("keep") else null
			if c.ai:
				(c.ai as Traffic.Ai).kind = "stop"
	units.clear()
	for o in officers:
		if is_instance_valid(o) and not o.dead:
			o.keep = false
			o.role = "civ"
			o.hold("")
			o.state = "walk"
			o.foe = null
	officers.clear()

func bust() -> void:
	_bust += 0.4
	if _bust > 1.6 and level > 0 and level < 4:
		_bust = 0.0
		g.busted()

func _spawn(pp: Vector3) -> void:
	var l := g.world.core.edges_near(pp.x, pp.z, 200.0, 420.0, 4)
	if l.is_empty():
		return
	for tr in 12:
		var e := l[randi() % l.size()]
		var a := g.world.core.edge_at(e, g.edge(e).len * randf())
		var p := Vector3(a[0], a[1], a[2])
		if p.distance_to(pp) < 200.0 or g.on_screen(p):
			continue
		var city := g.world.city_name(pp)
		var id: String = {"newyork": "dodge-charger-police", "dubai": "bmw-m4-f82", "london": "vw-golf", "paris": "vw-golf", "tokyo": "toyota-corolla", "hunza": "toyota-hilux"}.get(city, "toyota-corolla" if randf() < 0.6 else "toyota-hilux")
		var c := g.traffic.add(Car.make(id, {"dubai": "#e9efe9", "tokyo": "#e8e8e8", "london": "#e8e8e8", "paris": "#e8e8e8"}.get(city, "#1b3f6e"), true))
		if id != "dodge-charger-police":
			c.add_bar()
		c.set_meta("keep", true)
		c.place(p, atan2(a[3], a[4]))
		c.siren = true
		c.up = 2
		for k in (1 if level < 2 else 2):
			var n := Npc.new()
			n._setup(["police_male_01", "police_male_03", "police_male_01"].pick_random() if level < 4 else "police_male_02", {})
			n.setup(g)
			n.role = "cop"
			n.keep = true
			n.brave = 1.0
			n.hp = 110.0 if level < 4 else 160.0
			n.weapon = "fist" if level < 2 else ("pistol" if level < 4 else "rifle")
			n.acc = 1.5 if level < 3 else 1.1
			n.lang = g.crowd.tongue(city)
			n.car = c
			n.died.connect(func(_x: Npc) -> void: crime("cop", _x.global_position))
			c.riders.append(n)
			g.crowd.all.append(n)
			officers.append(n)
			c.root.add_child(n)
			g.seat(n, c, k)
			if k == 0:
				c.driver = n
		g.traffic.chaser(c, g.player, 30.0 + level * 4.0)
		units.append(c)
		return

func _physics_process(dt: float) -> void:
	if g == null or g.frozen():
		return
	_bust = maxf(0.0, _bust - dt * 0.2)
	for c: Array in calls.duplicate():
		c[0] -= dt
		if c[0] <= 0.0:
			calls.erase(c)
			add(c[1], c[2])
	if level == 0:
		return
	var pp := g.player.pos()
	_t -= dt
	if _t <= 0.0:
		_t = 0.3
		var seen := false
		for o in officers:
			if is_instance_valid(o) and not o.dead and o.global_position.distance_to(pp) < 75.0 and g.world.core.clear_line(o.global_position.x, o.global_position.z, pp.x, pp.z):
				seen = true
				break
		if seen:
			last_seen = pp
			unseen = 0.0
		else:
			# they cannot lose someone they have not reached yet
			for o in officers:
				if is_instance_valid(o) and o.global_position.distance_to(last_seen) < 90.0:
					arrived = true
			unseen += 0.3 if arrived else 0.07
		g.hud.search(unseen)
		if unseen > 14.0 + level * 7.0:
			clear()
			g.hud.note("You lost the police")
			return
	units = units.filter(func(c: Variant) -> bool: return is_instance_valid(c) and not c.wreck)
	officers = officers.filter(func(o: Variant) -> bool: return is_instance_valid(o) and not o.dead)
	_send -= dt
	var want := [0, 1, 2, 3, 4, 5][level] as int
	if _send <= 0.0 and units.size() < want:
		_send = 7.0 - level * 0.7
		_spawn(pp)
	for c in units:
		var d := c.global_position.distance_to(pp)
		if d > 700.0 or (c.upside() and d > 80.0):
			c.remove_meta("keep")
			units.erase(c)
			break
		var slow := g.player.vel().length() < 3.0
		if d < (17.0 if g.player.car else 24.0) and slow and absf(c.speed) < 5.0 and c.riders.size():
			c.thr = 0.0
			c.brk = 1.0
			(c.ai as Traffic.Ai).kind = "stop" if c.ai else ""
			for n: Npc in c.riders.duplicate():
				c.riders.erase(n)
				if is_instance_valid(n) and not n.dead:
					n.leave_car()
					n.arm(n.weapon)
					n.attack(g.player)
			g.voices.bark(officers.back() if officers.size() else null, "police")
		elif c.riders.is_empty() and d > 55.0:
			# officers run back when the chase goes on
			for n in officers:
				if n.car == null and n.global_position.distance_to(c.global_position) < 30.0 and c.riders.size() < 2:
					g.board(n, c)
			if c.riders.size():
				c.driver = c.riders[0]
				g.traffic.chaser(c, g.player, 30.0 + level * 4.0)
