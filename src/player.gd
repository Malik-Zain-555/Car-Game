class_name Player extends CharacterBody3D
## The person you play: walking, fighting, shooting, driving, swimming and the camera that follows.

signal entered(c: Car)
signal left_car(c: Car)
const EYE := 1.55
var body: Person
var car: Car
var mode := "foot"       ## foot, car, dead, scene, busy
var yaw := 0.0
var cyaw := PI
var cpitch := -0.12
var cdist := 3.4
var _cd := 3.4
var hp := 100.0
var stam := 1.0
var weapon := "fist"
var ammo := {}           ## weapon -> {mag, bag}
var owned := {"fist": true}
var aiming := false
var combo := 0
var _acttime := 0.0
var _calm := 0.0
var _stag := -9.0
var _gap := 0.0
var _vy := 0.0
var _hurt := 0.0
var _step := 0.0
var _swing := {}
var kick := 0.0
var shake := 0.0
var swimming := false
var free_mouse := 0.0
var carried := false     ## missions can load your arms with something
var cam: Camera3D
var g: Game
var last_shot := -99.0
var _q := PhysicsRayQueryParameters3D.new()
var fall := 0.0
var bot := {}            ## tests drive the player through this

func _init() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(52)
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.28
	c.height = 1.75
	cs.shape = c
	cs.position.y = 0.88
	add_child(cs)

func set_body(id: String, o := {}) -> void:
	var h := body.held if body else ""
	if body:
		body.queue_free()
	body = Person.make(id, o)
	add_child(body)
	body.rotation.y = yaw
	body.play("idle")
	if h != "":
		body.hold(h)
	if car:
		car.remove_meta("rider") if car.has_meta("rider") else null
		_sit(car)

func pos() -> Vector3:
	return car.global_position if car else global_position

func vel() -> Vector3:
	return car.linear_velocity if car else velocity

func ax(neg: String, posi: String) -> float:
	if bot.size():
		return bot.get(posi, 0.0) - bot.get(neg, 0.0)
	return Input.get_action_strength(posi) - Input.get_action_strength(neg)

func act(n: String) -> bool:
	return bot.get(n, 0.0) > 0.5 if bot.size() else Input.is_action_pressed(n)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not g.frozen():
		var s: float = 0.0022 * g.opt.sens * (0.6 if aiming else 1.0)
		cyaw -= e.relative.x * s
		cpitch = clampf(cpitch - e.relative.y * s * (-1.0 if g.opt.invert else 1.0), -1.15, 0.85)
		free_mouse = 1.6
	elif g.frozen() or mode in ["dead", "scene"]:
		return
	elif e.is_action_pressed("enter"):
		if car:
			leave()
		else:
			g.use_vehicle()
	elif e.is_action_pressed("use"):
		g.use()
	elif e.is_action_pressed("reload"):
		reload()
	elif e.is_action_pressed("roll") and mode == "foot":
		dodge()
	elif e.is_action_pressed("next_weapon"):
		cycle(1)
	elif e.is_action_pressed("prev_weapon"):
		cycle(-1)
	elif e.is_action_pressed("attack") and mode == "foot" and not aiming and not is_gun():
		melee()
	elif e.is_action_pressed("eat"):
		g.eat_best()
	elif e.is_action_pressed("camera"):
		cdist = 5.2 if cdist < 4.0 else (2.4 if cdist > 5.0 else 3.4)

func wdef() -> Dictionary:
	return g.data.weapons.get(weapon, g.data.weapons.fist)

func is_gun() -> bool:
	return wdef().has("gun")

func equip(w: String) -> void:
	if not owned.has(w):
		return
	weapon = w
	body.hold(wdef().get("hold", ""))
	g.hud.flash_weapon()

func cycle(d: int) -> void:
	var l: Array = (g.data.weapons as Dictionary).keys().filter(func(k: String) -> bool: return owned.has(k))
	equip(l[posmod(l.find(weapon) + d, l.size())])

func reload() -> void:
	if not is_gun() or _acttime > 0.0:
		return
	var a: Dictionary = ammo.get(weapon, {"mag": 0, "bag": 0})
	var need: int = int(wdef().mag) - int(a.mag)
	if need <= 0 or a.bag <= 0:
		return
	var n := mini(need, a.bag)
	a.mag += n
	a.bag -= n
	_acttime = body.once("reload", 1.0)
	g.snd.at(wdef().get("rel", "rel_pistol"), global_position)

func dodge() -> void:
	if _acttime > 0.15 or stam < 0.2 or not is_on_floor():
		return
	stam -= 0.2
	var d := _wish()
	if d.length() > 0.2:
		yaw = atan2(d.x, d.z)
	_acttime = body.once("roll", 1.25) * 0.8
	_swing = {"roll": true}

func melee() -> void:
	if _acttime > 0.12 or carried:
		return
	var w := wdef()
	var t := g.crowd.nearest(global_position, 3.2, _flat_fwd())
	if t:
		var d := t.global_position - global_position
		yaw = atan2(d.x, d.z)
	var n: String = "swing" if weapon in ["bat", "knife"] else ["jab", "cross", "hook"][combo % 3]
	combo += 1
	_acttime = body.once(n, 1.25) * 0.78
	_swing = {"dmg": w.dmg * (1.25 if n == "hook" else 1.0), "r": w.r + 0.6, "t": _acttime * 0.45}
	g.snd.at("batswing_%d" % randi_range(1, 3), global_position, -8)

func _flat_fwd() -> Vector3:
	return Vector3(-sin(cyaw), 0, -cos(cyaw))

func _wish() -> Vector3:
	var f := _flat_fwd()
	var r := Vector3(-f.z, 0, f.x)
	return (f * ax("back", "forward") + r * ax("left", "right")).limit_length(1.0)

func shoot() -> void:
	var w := wdef()
	if not w.has("gun") or _gap > 0.0 or _acttime > 0.0:
		return
	var a: Dictionary = ammo.get(weapon, {"mag": 0, "bag": 0})
	if a.mag <= 0:
		if a.bag > 0:
			reload()
		else:
			_gap = 0.4
			g.snd.at("dry", global_position, -6)
		return
	a.mag -= 1
	_gap = w.gap
	last_shot = g.now
	body.once("shoot", 1.6) if not w.has("long") else null
	g.snd.at(w.snd, global_position, 4, randf_range(0.96, 1.04), 220.0)
	kick += 0.012 if w.has("long") and w.has("auto") else 0.03
	var o := cam.global_position
	for i in int(w.get("pel", 1)):
		var sp: float = w.sp * (0.6 if aiming else 1.7) * (1.0 + velocity.length() * 0.12)
		var d := (-cam.global_basis.z + cam.global_basis.x * randfn(0, sp) + cam.global_basis.y * randfn(0, sp)).normalized()
		g.bullet(o + d * (_cd * 0.9), d, w.r, w.dmg, self, muzzle())
	g.law.crime("shots", global_position)

func muzzle() -> Vector3:
	return body.hand() + body.global_basis.z * wdef().get("L", 0.3) + Vector3(0, 0.05, 0)

func damage(a: float, from := Vector3.INF, why := "") -> void:
	if mode in ["dead", "scene"] or g.god:
		return
	if car:
		a *= 0.55
	hp -= a
	_hurt = 1.0
	_calm = 0.0
	shake = maxf(shake, minf(0.5, a * 0.02))
	g.hud.hurt(a)
	if hp <= 0.0:
		die(why, from)
	elif not car and a > 9 and _acttime <= 0.0 and g.now - _stag > 1.6:
		_stag = g.now
		_acttime = body.once("hit" if randf() < 0.6 else "hith", 1.4) * 0.6
		_swing = {}

func die(why: String, from := Vector3.INF) -> void:
	hp = 0.0
	mode = "dead"
	if car:
		var c := car
		_eject(c)
	var d := (global_position - from).normalized() * 3.0 if from != Vector3.INF else Vector3(randf() - 0.5, 0.4, randf() - 0.5)
	body.ragdoll(velocity * 0.7 + d + Vector3(0, 0.6, 0))
	g.wasted(why)

func revive(p: Vector3, y := 0.0) -> void:
	body.rag_stop()
	var id := body.pid
	var o: Dictionary = g.look()
	body.queue_free()
	body = null
	set_body(id, o)
	hp = 100.0
	mode = "foot"
	teleport(p, y)

func teleport(p: Vector3, y := 0.0) -> void:
	global_position = p + Vector3(0, 0.1, 0)
	velocity = Vector3.ZERO
	yaw = y
	cyaw = y + PI
	cpitch = -0.12
	if body:
		body.rotation.y = y
	reset_physics_interpolation()

# ---- vehicles ----------------------------------------------------------------
func _sit(c: Car) -> void:
	c.set_meta("rider", body)
	if body.get_parent():
		body.get_parent().remove_child(body)
	c.root.add_child(body)
	g.seat(body, c, 0)
	body.hold("")

func enter_car(c: Car) -> void:
	if car or mode != "foot":
		return
	mode = "busy"
	var side := c.global_basis.x * (c.half.x + 0.35)
	var from := c.global_position + (side if (global_position - c.global_position).dot(c.global_basis.x) > 0 else -side)
	var d := c.global_position - global_position
	yaw = atan2(d.x, d.z)
	body.rotation.y = yaw
	body.play("interact", 0.1, 1.6)
	g.snd.at("car_door_open_1" if not c.bike else "cloth_1", c.global_position)
	var tw := create_tween()
	tw.tween_property(self, "global_position", Vector3(from.x, global_position.y, from.z), 0.28)
	await tw.finished
	await get_tree().create_timer(0.16).timeout
	if mode != "busy" or not is_instance_valid(c):
		return
	seat_in(c)
	if not c.bike:
		g.snd.at("car_door_close_1", c.global_position)

func seat_in(c: Car) -> void:
	car = c
	mode = "car"
	c.driver = self
	c.parked = false
	c.freeze = false
	c.sleeping = false
	c.engine_on = not c.wreck
	for q in get_children():
		if q is CollisionShape3D:
			q.disabled = true
	_sit(c)
	aiming = false
	c.headlights(g.sky.night > 0.35, true)
	if not c.crashed.is_connected(_crash):
		c.crashed.connect(_crash)
	g.snd.engine(c)
	entered.emit(c)

func leave(force := false) -> void:
	if car == null or (not force and absf(car.speed) > 12.0 and not car.bike):
		return
	var c := car
	_eject(c)
	mode = "foot"
	g.snd.at("car_door_close_1" if not c.bike else "cloth_1", c.global_position)

func _eject(c: Car) -> void:
	c.thr = 0.0
	c.brk = 0.3
	c.steer_in = 0.0
	c.hb = false
	c.driver = null
	c.engine_on = false
	c.parked = true
	c.remove_meta("rider")
	c.root.remove_child(body)
	add_child(body)
	body.transform = Transform3D.IDENTITY
	var y := atan2(c.fwd().x, c.fwd().z)
	var best := c.global_position + c.global_basis.x * (c.half.x + 0.6)
	for s in [1.0, -1.0]:
		var p: Vector3 = c.global_position + c.global_basis.x * s * (c.half.x + 0.6)
		if not g.world.core.blocked(p.x, p.z, 0.35):
			best = p
			break
	best.y = maxf(g.floor_y(best + Vector3(0, 1.2, 0)), c.global_position.y - 1.0)
	car = null
	for q in get_children():
		if q is CollisionShape3D:
			q.disabled = false
	global_position = best + Vector3(0, 0.05, 0)
	velocity = c.linear_velocity * 0.4
	yaw = y
	body.rotation.y = y
	reset_physics_interpolation()
	body.play("idle")
	g.snd.engine(null)
	equip(weapon)
	left_car.emit(c)

func _crash(p: float, at: Vector3, o: Object) -> void:
	shake = maxf(shake, minf(0.6, p * 0.045))
	g.snd.at("crash_heavy_%d" % randi_range(1, 2) if p > 7 else "crash_light_1", at, clampf(-10 + p * 1.6, -12, 5))
	if p > 3.0:
		Fx.sparks(g, at + Vector3(0, 0.5, 0), int(minf(30, p * 3)))
	if p > 9.0:
		damage((p - 9.0) * (3.2 if not car or not car.bike else 6.0), at, "crash")
	if car and car.bike and p > 8.0 and mode == "car":
		# thrown off the saddle
		var v := car.linear_velocity
		_eject(car)
		mode = "foot"
		velocity = v + Vector3(0, 3, 0)
		_acttime = body.once("knock", 1.0)
	if o is Car and (o as Car).ai:
		g.traffic.bumped(o, p)

# ---- per frame ---------------------------------------------------------------
func _physics_process(dt: float) -> void:
	_acttime = maxf(0.0, _acttime - dt)
	if g.frozen() or mode in ["scene", "dead"]:
		if car:
			car.thr = 0.0
			car.brk = 0.6
			car.steer_in = 0.0
		if mode == "foot":
			velocity = Vector3(0, velocity.y - 14 * dt, 0)
			move_and_slide()
			if not body.busy():
				body.play("idle")
		return
	if car:
		_drive(dt)
	elif mode == "foot":
		_walk(dt)

func _drive(dt: float) -> void:
	var c := car
	c.thr = ax("nothing", "forward") if bot.size() == 0 else bot.get("forward", 0.0)
	c.brk = ax("nothing", "back") if bot.size() == 0 else bot.get("back", 0.0)
	c.steer_in = -ax("left", "right")
	c.hb = act("jump")
	c.set_surface(g.surface_kind(c.global_position))
	global_position = c.global_position
	if c.kerb > 0.12:
		g.snd.at("kerb_1", c.global_position, -14 + c.kerb * 14)
		shake = maxf(shake, c.kerb * 0.12)
		c.kerb = 0.0
	if c.wreck:
		leave(true)
		damage(70, c.global_position, "burned")
	if g.world.core.water_at(c.global_position.x, c.global_position.z) > 0.5 and c.global_position.y < World.SEA - 0.4:
		c.engine_on = false
		leave(true)
	if c.upside() and c.speed < 1.0:
		fall += dt
		if fall > 3.0:
			fall = 0.0
			c.place(c.global_position + Vector3(0, 0.6, 0), atan2(c.fwd().x, c.fwd().z))
	else:
		fall = 0.0

func _walk(dt: float) -> void:
	var w := _wish()
	aiming = is_gun() and act("aim") and _acttime <= 0.0
	var sprint := act("sprint") and stam > 0.03 and w.length() > 0.3 and not aiming and not carried
	stam = clampf(stam + dt * (-0.11 if sprint else 0.16), 0, 1)
	swimming = g.world.core.water_at(global_position.x, global_position.z) > 0.5 and global_position.y < World.SEA - 0.9
	if swimming:
		velocity = velocity.lerp(w * (2.3 if not sprint else 3.4), minf(1.0, dt * 4.0))
		velocity.y = (World.SEA - 1.42 - global_position.y) * 4.0
		if w.length() > 0.1:
			yaw = lerp_angle(yaw, atan2(w.x, w.z), 1.0 - exp(-dt * 6.0))
		body.play("swim" if w.length() > 0.1 else "float", 0.3)
		body.rotation.y = yaw
		move_and_slide()
		return
	var sp := (1.65 if carried or aiming or act("slow") else 3.6) if not sprint else 6.4
	if hp < 25:
		sp *= 0.8
	if _swing.has("roll") and _acttime > 0.0:
		var d := Vector3(sin(yaw), 0, cos(yaw))
		velocity = Vector3(d.x * 5.6, velocity.y, d.z * 5.6)
	else:
		if _swing.has("roll"):
			_swing = {}
		if _acttime > 0.0:
			sp *= 0.25
		var t := w * sp
		var k := 1.0 - exp(-dt * (11.0 if is_on_floor() else 1.5))
		velocity.x = lerpf(velocity.x, t.x, k)
		velocity.z = lerpf(velocity.z, t.z, k)
	if is_on_floor():
		if _vy < -11.0:
			damage((-_vy - 11.0) * 9.0, Vector3.INF, "fall")
			_acttime = body.once("land", 1.0) * 0.5 if hp > 0 else 0.0
		if act("jump") and _acttime <= 0.0 and not carried and stam > 0.1:
			velocity.y = 4.9
			stam -= 0.08
	else:
		velocity.y -= 13.0 * dt
	_vy = velocity.y
	move_and_slide()
	# push light cars a little, get hurt by fast ones
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c is Car:
			var rv: Vector3 = (c as Car).linear_velocity
			if rv.length() > 4.0:
				run_over(c)
	if _swing.has("t") and _acttime > 0.0:
		_swing.t -= dt
		if _swing.t <= 0.0:
			g.punch(self, global_position + Vector3(0, 1, 0), Vector3(sin(yaw), 0, cos(yaw)), _swing.r, _swing.dmg)
			_swing = {}
	var h := Vector2(velocity.x, velocity.z).length()
	if aiming or (is_gun() and act("attack")):
		yaw = lerp_angle(yaw, cyaw + PI, 1.0 - exp(-dt * 20.0))
		if act("attack"):
			shoot()
	elif w.length() > 0.12 and _acttime <= 0.0:
		yaw = lerp_angle(yaw, atan2(w.x, w.z), 1.0 - exp(-dt * 11.0))
	_gap = maxf(-0.1, _gap - dt)
	_calm += dt
	if _calm > 5.0 and hp < 50.0:
		hp = minf(50.0, hp + dt * 5.0)
	body.rotation.y = yaw
	if _acttime <= 0.0 or not body.busy():
		var long := wdef().has("long")
		if not is_on_floor() and _vy < -2.5:
			body.play("jump", 0.15)
		elif aiming or g.now - last_shot < 0.5:
			if long:
				body.play("riflewalk" if h > 0.4 else "rifle", 0.15, maxf(0.7, h / 1.5) if h > 0.4 else 1.0)
			else:
				body.play("aimwalk" if h > 0.4 else "aim", 0.15, maxf(0.7, h / 1.5) if h > 0.4 else 1.0)
		elif carried:
			body.play("carry" if h > 0.3 else "idle", 0.2, maxf(0.7, h / 1.5) if h > 0.3 else 1.0)
		elif h > 5.0:
			body.play("sprint", 0.2, h / 6.2)
		elif h > 2.2:
			body.play("run", 0.2, h / 3.7)
		elif h > 0.25:
			body.play("walk", 0.2, h / 1.45)
		else:
			body.play("idle" if hp > 30 else "nervous", 0.25)
	_step += h * dt
	if _step > (1.5 if h > 3 else 0.8) and is_on_floor():
		_step = 0.0
		g.snd.at("step_%d" % randi_range(1, 4), global_position, -16 + h)
	if global_position.y < -60:
		teleport(g.safe_spot(global_position), yaw)

func run_over(c: Car) -> void:
	if _acttime > 0.3 or mode != "foot":
		return
	var v := c.linear_velocity
	damage(v.length() * 5.0, c.global_position, "hit by a car")
	if mode == "foot":
		velocity = v * 0.8 + Vector3(0, 2.5, 0)
		_acttime = body.once("knock", 1.0)

func _process(dt: float) -> void:
	if cam == null or mode == "scene":
		return
	kick = lerpf(kick, 0.0, 1.0 - exp(-dt * 9.0))
	shake = maxf(0.0, shake - dt * 1.4)
	free_mouse -= dt
	if Input.get_connected_joypads().size() and not g.frozen():
		var jx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
		var jy := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if absf(jx) + absf(jy) > 0.2:
			cyaw -= jx * dt * 2.6
			cpitch = clampf(cpitch - jy * dt * 1.8, -1.15, 0.85)
			free_mouse = 1.6
	var tgt: Vector3
	var d := cdist
	var fov := 62.0
	var off := Vector3.ZERO
	if car:
		var x := car.get_global_transform_interpolated()
		var sp := car.linear_velocity.length()
		tgt = x.origin + Vector3(0, car.half.y * 0.85 + 0.35, 0)
		d = car.half.z * 2.0 + 1.7 + cdist * 0.45 + sp * 0.02
		fov = 62.0 + clampf(sp - 12.0, 0, 50) * 0.32
		if free_mouse < 0.0 and sp > 2.5:
			var h := atan2(car.linear_velocity.x, car.linear_velocity.z) if car.speed > 0 else atan2(car.fwd().x, car.fwd().z)
			cyaw = lerp_angle(cyaw, h + PI, 1.0 - exp(-dt * 3.2))
			cpitch = lerpf(cpitch, -0.13 + clampf(x.basis.z.y, -0.3, 0.3) * 0.8, 1.0 - exp(-dt * 2.5))
	elif mode == "dead":
		tgt = body.rag_pos() + Vector3(0, 0.6, 0)
		d = 4.5
	else:
		tgt = get_global_transform_interpolated().origin + Vector3(0, EYE, 0)
		if aiming:
			d = 1.7
			fov = 48.0
		off = Vector3(0.42 if not aiming else 0.5, 0.08, 0)
	var b := Basis.from_euler(Vector3(cpitch + kick, cyaw, 0))
	var from := tgt + b * off
	var to := from + b.z * d
	_q.from = tgt
	_q.to = to
	_q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(_q)
	var want := d if hit.is_empty() else maxf(0.5, tgt.distance_to(hit.position) - 0.25)
	_cd = minf(want, lerpf(_cd, want, 1.0 - exp(-dt * 7.0)))
	cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-dt * 6.0))
	var sh := Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.25
	cam.global_transform = Transform3D(b, from + b.z * _cd + b * sh)
	if body and not car:
		body.visible = _cd > 0.7
