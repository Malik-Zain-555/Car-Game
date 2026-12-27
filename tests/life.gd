extends "res://tests/missions.gd"
## Taking cars, searching bodies, saving and loading, side jobs.
func run() -> void:
	await begin(false, 99)
	var p := g.player
	g.god = true
	g.sky.hour = 12.0
	await g.go(g.world.origin.lahore, 0.0)
	# a car from its driver
	var c: Car = null
	for k in 60:
		await wait(0.5)
		for q in g.traffic.all:
			if q.driver is Npc and not q.wreck and not q.bike:
				c = q
		if k % 10 == 9 or c:
			print("  ", g.traffic.all.filter(func(q: Car) -> bool: return q.driver is Npc).map(func(q: Car) -> String: return "%s %.0f/%.0f m/s %.0f m" % [q.id, q.linear_velocity.length(), q.speed, q.global_position.distance_to(p.global_position)]))
		if c:
			break
	ok(c != null, "found a car with a driver")
	if c:
		# step out in front of it, as a player would
		var w := 0.0
		while w < 10.0 and is_instance_valid(c) and (w < 0.2 or absf(c.speed) > 0.3):
			if w < 0.1:
				p.teleport(c.global_position + c.fwd() * 16.0, 0.0)
			await wait(0.1)
			w += 0.1
		print("   it stopped after %.1f s, %.1f m from me, hp %.0f" % [w, c.global_position.distance_to(p.global_position), p.hp])
		p.teleport(c.global_position + c.global_basis.x * (c.half.x + 1.0), 0.0)
		await get_tree().physics_frame
		g.use_vehicle()
		await wait(2.0)
		ok(p.car != null and p.mode == "car", "took a car from its driver, police level %d" % g.law.level)
		p.bot = {"forward": 1.0}
		await wait(3.0)
		ok(p.car != null and absf(p.car.speed) > 3.0, "and drove it off")
		p.bot = {"nothing": 0.0}
		p.leave(true)
	g.law.clear()
	await wait(1.0)
	if "short" in OS.get_cmdline_user_args():
		bye()
		return
	# searching bodies
	await g.go(g.world.origin.chakwal, 0.0)
	var f := g.story.foe(p.global_position + Vector3(1.0, 0, 0), "pistol", 1)
	f.cash = 700
	var m0 := int(g.st.money)
	f.hurt(500.0, p, f.global_position + Vector3(0, 1, 0), Vector3(0, 1, 0))
	var t := 0.0
	while not f.looted and t < 8.0:
		p.teleport(f.global_position + Vector3(0.4, 0, 0), 0.0)
		await wait(0.25)
		t += 0.25
	ok(f.looted and int(g.st.money) == m0 + 700 and p.owned.has("pistol"), "searched a body: money and the gun after %.1f s" % t)
	# saving and loading
	var car := g.give_car("suzuki-swift", null, p.global_position + Vector3(6, 0, 0), 0.0)
	g.st.money = 123456
	g.st.mission = 7
	g.save()
	var at := p.global_position
	var n := g.garage.size()
	for x: Car in g.garage.duplicate():
		g.traffic.drop(x)
	g.garage.clear()
	g.st.money = 0
	g.playing = false
	await begin(true)
	ok(int(g.st.money) == 123456 and int(g.st.mission) == 7 and g.garage.size() == n and p.global_position.distance_to(at) < 5.0 and p.owned.has("pistol"), "loaded: Rs %d, mission %d, cars %d of %d, %.1f m away" % [g.st.money, g.st.mission, g.garage.size(), n, p.global_position.distance_to(at)])
	# side jobs
	var s := g.story
	g.st.mission = 99
	s.cleanup()
	s.cur = {}
	s._back()
	for k in ["courier", "taxi", "debt", "steal", "truck", "race"]:
		await g.go(g.world.origin.lahore + Vector3(100, 0, 0), 0.0)
		m0 = int(g.st.money)
		s.job(k)
		var last := -2
		var since := 0.0
		t = 0.0
		while s.cur.size() and t < 200.0 and since < 45.0 and not s.failed:
			await wait(0.2)
			t += 0.2
			since = 0.0 if s.si != last else since + 0.2
			last = s.si
			if s.busy or since < 0.5 or s.cur.is_empty():
				continue
			await act(s)
		ok(s.cur.is_empty() and int(g.st.money) > m0, "job %s in %.0f s paid %d%s" % [k, t, int(g.st.money) - m0, "" if s.cur.is_empty() else "  stopped at %d %s phase %d" % [s.si, s.step, s._phase]])
		if s.cur.size():
			s.quit_job()
		g.law.clear()
		if p.car:
			p.leave(true)
		await wait(4.5)
	bye()
