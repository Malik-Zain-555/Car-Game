class_name Film extends Node3D
## Film scenes: actors take their places, the camera cuts to whoever speaks, and lips move with the voice.

var g: Game
var on := false
var skip := false
var actors := {}
var _shake := 0.0
var _t := 0.0
var _a := Transform3D.IDENTITY
var _b := Transform3D.IDENTITY
var _len := 3.0
var _fov := 40.0
var attr := CameraAttributesPractical.new()
var _props: Array[Node] = []
var cast := {}
var _who := ""

func _ready() -> void:
	cast = World.jload("res://assets/story.json").cast
	process_priority = 50

func _unhandled_input(e: InputEvent) -> void:
	if on and (e.is_action_pressed("skip") or e.is_action_pressed("jump")):
		skip = true

## An open piece of ground beside the road at a named place.
func stage(p: Vector3) -> Array:
	var s := g.world.core.spot(p.x, p.z, 5, 5.0)
	if not s.has("pos"):
		return [p, 0.0]
	var e := g.edge(s.e)
	var best: Array = []
	var bs := -1e9
	for k in range(-6, 7):
		for sd in [1.0, -1.0]:
			for off in [3.6, 6.0, 9.0]:
				var a := g.world.core.edge_at(s.e, clampf(s.s + k * 7.0, 0.0, e.len))
				var o: float = sd * (e.w * 0.5 + off)
				var c := Vector3(a[0] + a[4] * o, 0, a[2] - a[3] * o)
				if g.world.core.water_at(c.x, c.z) > 0.3:
					continue
				var room := 0.0
				for r in [1.2, 2.2, 3.4, 4.6]:
					var free := true
					for q in 8:
						var an: float = q * TAU / 8.0
						if g.world.core.blocked(c.x + cos(an) * r, c.z + sin(an) * r, 0.3):
							free = false
					if not free:
						break
					room = r
				if g.world.core.blocked(c.x, c.z, 0.5):
					room = -5.0
				var sc: float = room - absf(k) * 0.12 - off * 0.05
				if sc > bs:
					bs = sc
					c.y = g.world.core.height(c.x, c.z)
					best = [c, atan2(-a[4] * sd, a[3] * sd)]
	return best if best.size() else [s.pos, 0.0]

func actor(id: String) -> Npc:
	var c: Dictionary = cast[id]
	var n := g.crowd.spawn(c.body, c.look, Vector3.ZERO)
	n.keep = true
	n.role = "friend"
	n.state = "stand"
	n.name_ = c.name
	n.talk_id = id
	return n

func near_talk() -> bool:
	var n := g.crowd.nearest(g.player.global_position, 2.2)
	if n and n.role == "civ" and n.state in ["walk", "stand"] and not n.talking():
		n.yaw = atan2(g.player.global_position.x - n.position.x, g.player.global_position.z - n.position.z)
		n.rotation.y = n.yaw
		n.look = g.player.body.head_pos()
		g.voices.bark(n, "greet")
		if n.state == "walk":
			n.state = "stand"
			n.idle_clip = "talk"
			var ref: Npc = n
			get_tree().create_timer(2.6).timeout.connect(func() -> void:
				if is_instance_valid(ref) and ref.state == "stand" and not ref.dead:
					ref.idle_clip = "idle"
					ref.look = Vector3.INF
					ref.state = "walk")
		return true
	return false

func play(step: Dictionary, at: Vector3) -> void:
	on = true
	skip = false
	g.hud.fade(1.0, 0.35)
	await _wait(0.4, true)
	var pl := g.player
	if pl.car:
		pl.leave(true)
	pl.mode = "scene"
	pl.body.hold("")
	g.law.off = true
	var st := stage(at)
	var c: Vector3 = st[0]
	var face: float = st[1]
	# clear passers-by and cars from the set
	for n: Npc in g.crowd.all.duplicate():
		if not n.keep and n.global_position.distance_to(c) < 9.0:
			g.crowd.drop(n) if n.car == null else null
	for car: Car in g.traffic.all.duplicate():
		if car.global_position.distance_to(c) < 7.0 and not car.owned and not car.has_meta("keep"):
			g.traffic.drop(car)
	g.world.focus = c
	var t := 0.0
	while not g.world.settled() and t < 8.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	var ids: Array = []
	for q: Array in step.cast:
		ids.append(q[0])
	actors = {"me": pl.body}
	var n := ids.size()
	var fd := Vector3(sin(face), 0, cos(face))
	var rt := Vector3(cos(face), 0, -sin(face))
	var mp := c + fd * 0.85
	mp.y = g.world.core.height(mp.x, mp.z)
	pl.teleport(mp, face + PI)
	pl.body.play("listen", 0.0)
	for k in n:
		var a: Npc = null
		for x in g.crowd.all:
			if x.talk_id == ids[k] and not x.dead:
				a = x
		if a == null:
			a = actor(ids[k])
		if a.car:
			a.car.riders.erase(a)
			a.leave_car()
		var w := (k - (n - 1) * 0.5) * 1.25
		var p := c - fd * (0.62 - absf(w) * 0.25) + rt * w
		p.y = g.world.core.height(p.x, p.z)
		var d := mp - p
		a.state = "stand"
		a.vel = Vector3.ZERO
		a.put(p, atan2(d.x, d.z))
		a.idle_clip = step.cast[k][1] if step.cast[k].size() > 1 else "idle"
		a.set_far(false)
		a.play(a.idle_clip, 0.0, 1.0, randf() * 0.5)
		a.visible = true
		if a.idle_clip.begins_with("sit"):
			var m := MeshInstance3D.new()
			m.mesh = g.world._kit["i_charpai"][0]
			add_child(m)
			m.global_position = p - Vector3(sin(a.yaw), 0, cos(a.yaw)) * 0.12
			m.rotation.y = a.yaw + PI / 2
			_props.append(m)
		a.look = pl.body.head_pos() if absf(w) < 5 else Vector3.INF
		actors[ids[k]] = a
	_dress(c, fd, rt, at)
	pl.body.look = actors[ids[0]].head_pos() if n else Vector3.INF
	attr.dof_blur_far_enabled = true
	attr.dof_blur_far_distance = 7.0
	attr.dof_blur_far_transition = 9.0
	attr.dof_blur_amount = 0.06
	g.cam.attributes = attr if g.q in ["high", "ultra"] else null
	g.hud.bars(true)
	# opening: a slow move over the place
	var away := (fd * 0.75 + rt * (0.75 if randf() < 0.5 else -0.75)).normalized()
	_cut(c + away * 7.5 + Vector3(0, 3.0, 0), c + away * 5.6 + Vector3(0, 1.75, 0), c + Vector3(0, 1.25, 0), 3.4, 46.0)
	g.hud.fade(0.0, 0.5)
	await _wait(2.3)
	var k := 0
	for l: Array in step.lines:
		if skip:
			break
		_who = l[1]
		var p: Person = actors.get(l[1])
		if p == null:
			continue
		var d := g.voices.say(p, int(l[0]), 4.0)
		_frame(p, c, k, d)
		k += 1
		if p == pl.body:
			p.play(["talk", "talk2", "talk3", "talksad"].pick_random(), 0.3)
		else:
			var ic: String = (p as Npc).idle_clip
			p.play(ic if ic in ["angry", "cower", "kneel", "sitc", "talksad", "talknerv", "fold"] else ["talk", "talk2", "talkrelax", "talk3"].pick_random(), 0.3)
		for o: String in actors:
			var q: Person = actors[o]
			if q != p:
				q.look = p.head_pos()
				if q == pl.body or (q as Npc).idle_clip.begins_with("talk"):
					q.play("listen", 0.35)
		p.look = (actors[ids[0]] if p == pl.body else pl.body).head_pos()
		g.hud.sub(cast[l[1]].name, l[2] if g.opt.lang != "en" else l[3], l[3] if l[2] != l[3] else "", d + 0.5)
		await _wait(d + randf_range(0.18, 0.6))
		if p.voice:
			p.voice.stop()
	g.hud.sub("", "", "", 0.0)
	g.hud.fade(1.0, 0.35)
	await _wait(0.4, true)
	for m in _props:
		m.queue_free()
	_props.clear()
	g.cam.attributes = null
	g.hud.bars(false)
	for o: String in actors:
		if is_instance_valid(actors[o]):
			(actors[o] as Person).look = Vector3.INF
	pl.mode = "foot"
	pl.body.play("idle", 0.0)
	pl.equip(pl.weapon)
	pl.cyaw = pl.yaw + PI
	g.law.off = false
	on = false
	g.hud.fade(0.0, 0.5)

## A few things standing about, so a scene is somewhere and not nowhere. The same place always looks the same.
func _dress(c: Vector3, fd: Vector3, rt: Vector3, at: Vector3) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(at.x * 7.0) + int(at.z * 13.0)
	var city := g.world.city_name(c)
	var pk: bool = city == "" or g.world.defs[city].get("pk", 0) == 1
	var l: Array = ["i_charpai", "i_drum", "i_stall", "i_crate", "i_moto", "i_drum", "i_crate"] if pk else ["i_bench", "i_bin", "i_sign", "i_crate", "i_cone"]
	for k in 8:
		var a := r.randf_range(0.35, PI - 0.35) + (PI if k % 2 else 0.0)
		var d := r.randf_range(2.9, 5.2)
		var p := c + rt * cos(a) * d + fd * sin(a) * d
		if g.world.core.blocked(p.x, p.z, 0.8) or g.world.core.surface(p.x, p.z).get("k", 1) == 0:
			continue
		p.y = g.world.ground_y(p)
		var near := false
		for o in _props:
			near = near or (o as Node3D).global_position.distance_to(p) < 1.9
		if near or l.is_empty():
			continue
		var id: String = l.pop_at(r.randi() % l.size())
		if not g.world._kit.has(id):
			continue
		var m := MeshInstance3D.new()
		m.mesh = g.world._kit[id][0]
		add_child(m)
		m.global_position = p
		m.rotation.y = r.randf() * TAU
		_props.append(m)

func leave(ids: Array) -> void:
	for n: Npc in g.crowd.all:
		if n.talk_id in ids or ids.is_empty() and n.talk_id != "":
			n.talk_id = ""
			n.keep = false
			n.role = "civ"
			n.state = "walk"
			n.hold("")

func _wait(s: float, always := false) -> void:
	var t := 0.0
	while t < s and (always or not skip):
		await get_tree().process_frame
		t += get_process_delta_time()

func _cut(a: Vector3, b: Vector3, look: Vector3, l: float, fov: float, look2 := Vector3.INF) -> void:
	_a = Transform3D(Basis.IDENTITY, _free(look, a)).looking_at(look, Vector3.UP)
	_b = Transform3D(Basis.IDENTITY, _free(look, b)).looking_at(look2 if look2 != Vector3.INF else look, Vector3.UP)
	_len = l
	_t = 0.0
	_fov = fov

func _free(from: Vector3, to: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return to
	return from.lerp(h.position, 0.85)

## over the shoulder, close, or from the side
func _frame(p: Person, c: Vector3, k: int, d: float) -> void:
	var h := p.head_pos()
	var o: Person = g.player.body
	if p == o:
		for q: String in actors:
			if q != "me":
				o = actors[q]
				break
	var oh := o.head_pos()
	var f := oh - h
	f.y = 0
	f = f.normalized() if f.length() > 0.05 else p.global_basis.z
	var r := Vector3(f.z, 0, -f.x)
	var s := 1.0 if (h - c).dot(Vector3(1, 0, 0.3)) > 0 else -1.0
	if oh.y - h.y > 0.4 and k % 4 != 2:
		# someone on the ground: go down there with them, beside the one standing
		_cut(h + f * 0.75 + r * 1.15 * s + Vector3(0, -0.22, 0), h + f * 0.62 + r * 0.95 * s + Vector3(0, -0.2, 0), h + Vector3(0, -0.08, 0), d + 0.6, 40.0)
		return
	match k % 4:
		0:
			_cut(oh + f * 0.85 + r * 0.42 * s + Vector3(0, 0.1, 0), oh + f * 0.7 + r * 0.46 * s + Vector3(0, 0.08, 0), h + Vector3(0, -0.06, 0), d + 0.6, 34.0)
		1:
			_cut(h + f * 1.15 + r * 0.35 * s + Vector3(0, -0.04, 0), h + f * 0.95 + r * 0.31 * s + Vector3(0, -0.03, 0), h + Vector3(0, -0.03, 0), d + 0.6, 30.0)
		2:
			_cut((h + oh) * 0.5 + r * 2.9 * s + Vector3(0, -0.15, 0), (h + oh) * 0.5 + r * 2.6 * s + f * 0.4 + Vector3(0, -0.15, 0), (h + oh) * 0.5 + Vector3(0, -0.2, 0), d + 0.6, 36.0)
		3:
			_cut(h + f * 0.95 - r * 0.55 * s + Vector3(0, -0.28, 0), h + f * 0.85 - r * 0.42 * s + Vector3(0, -0.22, 0), h, d + 0.6, 34.0)

func _process(dt: float) -> void:
	if not on:
		return
	_t += dt
	var k := smoothstep(0.0, 1.0, clampf(_t / _len, 0, 1))
	var x := _a.interpolate_with(_b, k)
	# hand-held
	var n := Vector3(sin(_t * 1.3) + sin(_t * 2.9) * 0.4, cos(_t * 1.1) + sin(_t * 3.7) * 0.3, 0) * 0.0035
	x.basis = x.basis * Basis.from_euler(Vector3(n.y, n.x, 0))
	g.cam.global_transform = x
	g.cam.fov = _fov
