class_name Npc extends Person
## Someone in the street with a mind of their own.

var g: Game
var state := "walk"      ## walk, stand, flee, fight, hands, follow, goto, sit, down
var role := "civ"        ## civ, cop, foe, friend, keeper
var e := -1
var s := 0.0
var dir := 1
var sd := 1
var spd := 1.4
var yaw := 0.0
var t := 0.0
var weapon := "fist"
var foe: Object = null   ## Player or Npc
var goal := Vector3.INF
var on_goal := Callable()
var cd := 0.0
var brave := 0.3
var idle_clip := "idle"
var talk_id := ""
var keep := false        ## belongs to a mission, never recycled
var name_ := ""
var seen := false
var acc := 1.0
var vel := Vector3.ZERO
var car: Car
var _rep := 0.0
var _hit_t := 0.0
var _swing := -1.0
var _path := PackedVector3Array()
var _pi := 0
var cash := 0
var looted := false
var hail := ""
var lang := "ur"
signal died(n: Npc)

func setup(game: Game) -> Npc:
	g = game
	t = randf() * 3.0
	return self

func put(p: Vector3, y := 0.0) -> Npc:
	position = p
	yaw = y
	rotation.y = y
	reset_physics_interpolation()
	return self

func arm(w: String) -> void:
	weapon = w
	hold(g.data.weapons.get(w, {}).get("hold", ""))

func walk_to(p: Vector3, sp := 1.5, cb := Callable()) -> void:
	goal = p
	spd = sp
	on_goal = cb
	state = "goto"

func attack(o: Object) -> void:
	foe = o
	state = "fight"
	cd = randf_range(0.4, 1.4)

func hurt(a: float, by: Object, at: Vector3, push := Vector3.ZERO) -> void:
	if dead:
		return
	hp -= a
	Fx.blood(g, at)
	_hit_t = 0.45
	if hp <= 0.0:
		kill(push)
		return
	once("hith" if at.y > position.y + 1.4 else "hit", 1.4)
	if by and state != "fight" and role != "keeper":
		if brave > randf() or role in ["foe", "cop"]:
			attack(by)
		else:
			flee(position - push)
	elif role == "keeper":
		g.law.crime("assault", position)

func kill(push := Vector3.ZERO) -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	state = "down"
	t = 0.0
	look = Vector3.INF
	set_far(false)
	if car:
		leave_car()
	if global_position.distance_to(g.player.pos()) < 60.0:
		ragdoll(push + vel * 0.6 + Vector3(0, 0.5, 0))
	else:
		once("die")
	died.emit(self)

func flee(from: Vector3) -> void:
	if state in ["down", "sit"] or keep:
		return
	state = "flee"
	t = randf_range(6.0, 12.0)
	var d := position - from
	d.y = 0
	goal = position + d.normalized() * 60.0
	spd = randf_range(4.2, 5.6)

func leave_car() -> void:
	if car == null:
		return
	var c := car
	car = null
	if c.driver == self:
		c.driver = null
		c.thr = 0.0
		c.brk = 1.0
		c.ai = null
	get_parent().remove_child(self)
	g.crowd.add_child(self)
	var p := c.global_position + c.global_basis.x * (c.half.x + 0.6)
	p.y = g.floor_y(p + Vector3(0, 1.5, 0))
	transform = Transform3D.IDENTITY
	put(p, atan2(c.fwd().x, c.fwd().z))
	play("idle")

func _turn(d: Vector3, dt: float, k := 8.0) -> void:
	if d.length_squared() > 0.0001:
		yaw = lerp_angle(yaw, atan2(d.x, d.z), 1.0 - exp(-dt * k))

func _go(to: Vector3, sp: float, dt: float) -> float:
	var d := to - position
	d.y = 0
	var l := d.length()
	if l < 0.05:
		vel = Vector3.ZERO
		return l
	d /= l
	# step around walls and parked cars
	var p := position + d * 0.7
	if g.world.core.blocked(p.x, p.z, 0.34):
		for a in [0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
			var q := d.rotated(Vector3.UP, a)
			var r := position + q * 0.75
			if not g.world.core.blocked(r.x, r.z, 0.34):
				d = q
				break
	d += g.crowd.push(self) * 0.8
	vel = vel.lerp(d.limit_length(1.0) * sp, 1.0 - exp(-dt * 7.0))
	var n := position + vel * dt
	if g.world.core.blocked(n.x, n.z, 0.24):
		vel *= 0.2
	else:
		position = n
	_turn(vel, dt)
	return l

func _anim() -> void:
	var h := vel.length()
	if h > 4.6:
		play("sprint", 0.25, h / 6.2)
	elif h > 2.2:
		play("run", 0.25, h / 3.7)
	elif h > 0.25:
		play("walk", 0.25, h / 1.42)

func tick(dt: float) -> void:
	if car or state == "down" and sim == null and not dead:
		return
	t -= dt
	_hit_t -= dt
	if dead:
		return
	if _hit_t > 0.0:
		return
	match state:
		"walk":
			_walk(dt)
		"stand", "sit":
			vel = Vector3.ZERO
			if not busy():
				play(idle_clip, 0.3)
		"goto":
			if _go(goal, spd, dt) < 0.45:
				state = "stand"
				var cb := on_goal
				on_goal = Callable()
				if cb.is_valid():
					cb.call()
			else:
				_anim()
		"follow":
			var p := g.player.global_position
			var d := position.distance_to(p)
			if g.player.car and d < 9.0 and not car and g.player.car.riders.size() < 3:
				g.board(self, g.player.car)
				return
			if d > 2.6:
				_go(p, clampf(d * 0.9, 1.4, 5.8), dt)
				_anim()
			else:
				vel = Vector3.ZERO
				look = g.player.body.head_pos()
				play(idle_clip, 0.3)
			var f := g.crowd.threat(position, 24.0)
			if f and weapon != "fist":
				attack(f)
		"flee":
			_go(goal, spd, dt)
			_anim()
			if t < 0.0:
				state = "walk"
				e = -1
		"hands":
			vel = Vector3.ZERO
			play("cower", 0.2)
			if t < 0.0:
				flee(g.player.global_position)
		"fight":
			_fight(dt)
	position.y = lerpf(position.y, g.world.core.height(position.x, position.z), minf(1.0, dt * 14.0))
	rotation.y = yaw

func _walk(dt: float) -> void:
	if e < 0:
		var l := g.world.core.edges_near(position.x, position.z, 0.0, 90.0, 6)
		if l.is_empty():
			play("idle2")
			return
		e = l[randi() % l.size()]
		s = g.world.core.edge_info(e).len * randf()
	var i := g.edge(e)
	s += dir * spd * dt
	if s < 2.0 or s > i.len - 2.0:
		var nd: int = i.b if dir > 0 else i.a
		var opts: Array = []
		for q in g.world.core.node_edges(nd):
			var j := g.edge(q)
			if q != e and j.pv and j.rank <= 6 and j.len > 12.0:
				opts.append(q)
		if opts.is_empty() or randf() < 0.15:
			dir = -dir
			s = clampf(s, 2.0, i.len - 2.0)
		else:
			e = opts[randi() % opts.size()]
			i = g.edge(e)
			dir = 1 if i.a == nd else -1
			s = 3.0 if dir > 0 else i.len - 3.0
			sd = 1 if randf() < 0.5 else -1
	var a := g.world.core.edge_at(e, s)
	var o: float = sd * (i.w * 0.5 + maxf(0.8, i.sw * 0.55))
	var p := Vector3(a[0] + a[4] * o, a[1], a[2] - a[3] * o)
	if _go(p, minf(3.0, spd * (1.0 + clampf(position.distance_to(p) - 1.0, 0.0, 1.0))), dt) > 24.0:
		e = -1
	_anim()

func foe_pos() -> Vector3:
	if foe is Player:
		return (foe as Player).pos()
	return (foe as Npc).global_position

func _fight(dt: float) -> void:
	if foe == null or not is_instance_valid(foe) or (foe is Npc and (foe as Npc).dead) or (foe is Player and (foe as Player).mode == "dead"):
		foe = null
		state = "stand" if keep or role != "civ" else "walk"
		if role == "friend":
			state = "follow"
		return
	var p := foe_pos()
	var d := position.distance_to(p)
	var w: Dictionary = g.data.weapons.get(weapon, g.data.weapons.fist)
	cd -= dt
	look = p + Vector3(0, 1.5, 0)
	if w.has("gun"):
		var sees := g.world.core.clear_line(position.x, position.z, p.x, p.z)
		if d > minf(w.r * 0.5, 30.0) or not sees:
			if d > 70.0 or not sees:
				_chase(p, dt)
			else:
				_go(p, 3.4, dt)
			_anim()
		else:
			vel = Vector3.ZERO
			_turn(p - position, dt, 10.0)
			if not busy():
				play("rifle" if w.has("long") else "aim", 0.15)
			if cd <= 0.0:
				cd = w.gap * randf_range(1.0, 1.5) if randf() < 0.65 and w.has("auto") else randf_range(0.7, 1.7)
				if foe is Player:
					# three guns at most keep firing, the others wait their turn
					var ahead := 0
					for o: Npc in g.crowd.all:
						if o != self and not o.dead and o.foe == foe and o.state == "fight" and o.car == null and o.position.distance_squared_to(p) < d * d:
							ahead += 1
					if ahead >= 3:
						cd *= 3.0
				var m := hand() + basis.z * 0.3
				var to: Vector3 = p + Vector3(0, 0.95, 0)
				var sp: float = 0.032 * acc * (1.0 + (foe as Player).vel().length() * 0.09 if foe is Player else 1.0)
				var dv := (to - m).normalized()
				dv = (dv + Vector3(randfn(0, sp), randfn(0, sp * 0.8), randfn(0, sp))).normalized()
				g.bullet(m, dv, w.r, w.dmg * (0.24 if foe is Player else 0.8), self, m)
				g.snd.at(w.snd, position, 2, randf_range(0.95, 1.05), 200.0)
	else:
		# only two at a time step in, the rest circle and wait for an opening
		if foe is Player and d < 4.5 and _swing <= 0.0 and role != "cop":
			var closer := 0
			for o: Npc in g.crowd.all:
				if o != self and not o.dead and o.state == "fight" and o.foe == foe and o.car == null and o.position.distance_squared_to(p) < d * d:
					closer += 1
			if closer >= 2:
				var out := (position - p).normalized()
				var side := out.cross(Vector3.UP) * (1.0 if get_instance_id() % 2 else -1.0)
				_go(p + out * 3.3 + side * 1.2, 1.3, dt)
				_turn(p - position, dt, 14.0)
				if not busy():
					play("guard", 0.2)
				return
		if _swing > 0.0:
			_swing -= dt
			if _swing <= 0.0:
				g.punch(self, position + Vector3(0, 1, 0), Vector3(sin(yaw), 0, cos(yaw)), w.r + 0.3, w.dmg * (0.24 if foe is Player else 0.6))
			return
		if d > w.r + 0.1:
			if d > 40.0:
				_chase(p, dt)
			else:
				_go(p, 4.4 if d > 4 else 2.2, dt)
			_anim()
			if foe is Player and (foe as Player).car and d < 4.0 and role == "cop" and (foe as Player).car.linear_velocity.length() < 2.0:
				g.law.bust()
		else:
			vel = Vector3.ZERO
			_turn(p - position, dt, 12.0)
			if cd <= 0.0:
				cd = randf_range(1.1, 2.2)
				_swing = 0.28
				once("swing" if weapon != "fist" else ["jab", "cross", "hook"][randi() % 3], 1.25)
				g.snd.at("batswing_%d" % randi_range(1, 3), position, -10)
			elif not busy():
				play("guard", 0.15)

func _chase(p: Vector3, dt: float) -> void:
	_rep -= dt
	if _rep <= 0.0:
		_rep = 2.5
		_path = g.world.core.route(position.x, position.z, p.x, p.z)
		_pi = 0
	if _path.size() < 3:
		_go(p, 4.4, dt)
		return
	while _pi < _path.size() - 1 and Vector2(_path[_pi].x - position.x, _path[_pi].z - position.z).length() < 4.0:
		_pi += 1
	_go(_path[_pi], 4.6, dt)
