extends "res://tests/base.gd"
func run() -> void:
	await begin()
	var p := g.player
	print("at ", p.global_position, " floor ", g.world.ground_y(p.global_position), " city ", g.world.city_name(p.global_position))
	g.story.busy = true
	p.bot = {"forward": 1.0, "sprint": 1.0}
	var a := p.global_position
	await wait(3.0)
	ok(p.global_position.distance_to(a) > 8.0, "runs %.1f m, y %.2f, clip %s" % [p.global_position.distance_to(a), p.global_position.y, p.body.clip])
	p.bot = {"nothing": 0.0}
	await wait(4.0)
	print("people ", g.crowd.all.size(), " cars ", g.traffic.all.size(), " fps ", Engine.get_frames_per_second())
	var ids: Array = []
	for l in ["cars", "bikes", "extra"]:
		for c: Dictionary in g.data[l]:
			ids.append(c.id)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ids="):
			ids = Array(arg.substr(4).split(","))
	for id: String in ids:
		var s := g.world.core.spot(p.global_position.x, p.global_position.z, 3, 7.0)
		var c := g.give_car(id, null, s.pos, atan2(s.dir.x, s.dir.z))
		await wait(0.3)
		p.teleport(c.global_position + c.global_basis.x * 2.0)
		p.enter_car(c)
		await wait(1.5)
		ok(p.car == c, "in " + id)
		print("  rest y ", c.global_position.y - g.world.ground_y(c.global_position), " grounded ", c.grounded, " up ", c.global_basis.y.y)
		p.bot = {"forward": 1.0}
		var y0 := c.global_position
		var top := 0.0
		var t100 := 0.0
		for i in 40:
			await wait(0.2)
			top = maxf(top, c.speed)
			if t100 == 0.0 and c.speed > 13.9:
				t100 = i * 0.2
			var r := g.world.core.spot(c.global_position.x, c.global_position.z, 3, 7.0)
			var d: Vector3 = r.dir if r.dir.dot(c.fwd()) > 0 else -r.dir
			var to: Vector3 = c.global_transform.affine_inverse() * (r.pos + d * 14.0)
			p.bot = {"forward": 1.0 if c.speed < 18 else 0.0, "left": clampf(atan2(to.x, to.z) * 2.0, 0, 1), "right": clampf(-atan2(to.x, to.z) * 2.0, 0, 1)}
		print("  went ", y0.distance_to(c.global_position), " top km/h ", top * 3.6, " 0-50 in ", t100, " upright ", c.global_basis.y.y, " hp ", c.health, " rpm ", int(c.rpm), " gear ", c.gear)
		p.bot = {"back": 1.0}
		await wait(0.4)
		var t := 0.4
		while c.speed > 0.5 and t < 8.0:
			await wait(0.1)
			t += 0.1
		p.bot = {"nothing": 0.0}
		print("  stopped in ", t)
		await wait(0.2)
		p.leave(true)
		await wait(0.4)
		ok(p.car == null and p.mode == "foot", "out of " + id + " y %.2f" % (p.global_position.y - g.world.ground_y(p.global_position)))
		g.garage.erase(c)
		g.traffic.drop(c)
	bye()
