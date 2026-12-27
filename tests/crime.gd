extends "res://tests/base.gd"
func run() -> void:
	await begin(false, 99)
	await wait(4.5)
	g.story.cur = {}
	g.story.busy = true
	var p := g.player
	var L := g.law
	await g.go(g.world.origin.lahore, 0)
	await wait(6.0)
	print("people ", g.crowd.all.size(), " cars ", g.traffic.all.size())
	# fists
	var n := g.crowd.nearest(p.global_position, 200.0)
	ok(n != null, "someone nearby")
	n = g.crowd.spawn("male_adult_08", {}, p.global_position + Vector3(0, 0, -1.0), 0.0)
	p.yaw = PI
	p.cyaw = PI
	var hp0 := n.hp
	n.global_position = p.global_position + Vector3(0, 0, -1.0)
	for i in 3:
		p.melee()
		await wait(0.7)
	ok(n.hp < hp0, "punch hurts: %.0f -> %.0f, they %s, calls %d" % [hp0, n.hp, n.state, L.calls.size()])
	# guns
	g.shops.give("pistol", 60)
	p.equip("pistol")
	var t := g.crowd.spawn("male_adult_01", {}, p.global_position + Vector3(0, 0, -8), 0.0)
	t.state = "stand"
	var shots := 0
	for i in 8:
		for k in 24:
			var to: Vector3 = (t.global_position + Vector3(0, 1.1, 0) - g.cam.global_position).normalized()
			p.cyaw = atan2(-to.x, -to.z)
			p.cpitch = asin(to.y)
			p.bot = {"aim": 1.0, "attack": 1.0 if k > 18 and k < 22 else 0.0}
			await get_tree().physics_frame
		shots += 1
		if t.dead:
			break
	ok(t.dead, "shot a man at 8 m in %d shots, hp %.0f, ammo %s" % [shots, t.hp, p.ammo])
	p.bot = {"nothing": 0.0}
	print("calls ", L.calls.size(), " level ", L.level)
	var s := 0.0
	var near := 1e9
	var first := 1e9
	while s < 90.0:
		await wait(0.5)
		s += 0.5
		for u in L.units:
			if is_instance_valid(u):
				if first > 1e8:
					first = u.global_position.distance_to(p.global_position)
					print("  first police car at %.0f m after %.0f s, level %d" % [first, s, L.level])
				near = minf(near, u.global_position.distance_to(p.global_position))
		if near < 25.0:
			break
	ok(first > 180.0 and first < 1e8, "police start far away")
	ok(near < 25.0, "police reach me: nearest %.0f m after %.0f s" % [near, s])
	var h := p.hp
	s = 0.0
	while s < 40.0 and p.hp > 0.0 and p.mode == "foot":
		await wait(0.5)
		s += 0.5
	print("  after %.0f s: mode %s hp %.0f -> %.0f level %d officers %d money %d" % [s, p.mode, h, p.hp, L.level, L.officers.size(), g.st.money])
	await wait(9.0)
	ok(p.mode == "foot" and p.hp > 50.0 and L.level == 0, "back on my feet: %s hp %.0f level %d city %s" % [p.mode, p.hp, L.level, g.world.city_name(p.global_position)])
	# losing them
	L.add(50.0, p.global_position)
	await wait(1.0)
	var home := p.global_position
	await g.go(home + Vector3(900, 0, 300), 0.0)
	s = 0.0
	while L.level > 0 and s < 120.0:
		await wait(1.0)
		s += 1.0
	ok(L.level == 0, "lost the police in %.0f s" % s)
	# stealing a car with a driver
	var c: Car = null
	for k in 40:
		await wait(0.5)
		for q in g.traffic.all:
			if q.driver is Npc and not q.wreck and not q.bike:
				c = q
		if c:
			break
	if c:
		await g.go(c.global_position + c.global_basis.x * 2.2, 0.0)
		g.use_vehicle()
		s = 0.0
		while p.car == null and s < 12.0:
			await wait(0.25)
			s += 0.25
			if p._acttime <= 0.0 and p.mode == "foot":
				g.use_vehicle()
		ok(p.car != null, "took a car from its driver in %.1f s" % s)
		p.leave(true)
	await wait(1.0)
	# hurt, eat, clinic, shops
	L.clear()
	g.st.money = 5000000
	p.hp = 30.0
	g.st.food = {"biryani": 1}
	g.shops.eat_best()
	await wait(4.0)
	ok(p.hp > 30.0, "food heals: 30 -> %.0f" % p.hp)
	for kind in Shops.KINDS:
		var at := g.shops.nearest(kind, p.pos())
		await g.go(at, 0.0)
		await wait(1.5)
		var used := g.shops.use()
		await wait(0.2)
		var rows := g.hud.panel.find_children("*", "Button", true, false).size() if g.hud.panel else 0
		ok(used and rows > 1, "shop %s: %d things, %.0f m" % [kind, rows - 1, at.distance_to(p.global_position)])
		if rows > 1:
			var m0 := int(g.st.money)
			(g.hud.panel.find_children("*", "Button", true, false)[0] as Button).pressed.emit()
			await wait(3.0)
			print("     spent ", m0 - int(g.st.money), " garage ", g.garage.size(), " mode ", p.mode)
			g.hud.close()
	# save and load
	g.save()
	var money := int(g.st.money)
	var pp := p.global_position
	print("  saved ", FileAccess.file_exists(Game.SAVE), " ", g.garage.size(), " cars")
	bye()
