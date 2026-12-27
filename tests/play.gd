extends "res://tests/base.gd"
func at(city: String, dx: float, dz: float, h: float, w: String) -> void:
	var o := g.world.origin[city] as Vector3
	g.sky.hour = h
	g.sky.place = city
	g.sky.set_weather(w, true)
	var s := g.world.core.spot(o.x + dx, o.z + dz, 3, 7.0)
	await g.go(s.pos, atan2(s.dir.x, s.dir.z))
	get_viewport().disable_3d = false
	for i in 14:
		await get_tree().process_frame
	get_viewport().disable_3d = true
	await wait(1.0)
	ok(g.player.is_on_floor(), "stands on the ground in " + city)
	print("%s: people %d cars %d clip %s floor %s y %.2f weather %s" % [city, g.crowd.all.size(), g.traffic.all.size(), g.player.body.clip, g.player.is_on_floor(), g.player.global_position.y - g.world.ground_y(g.player.global_position), g.sky.now])
func ride(id: String, secs := 3.0) -> void:
	var p := g.player
	var s := g.world.core.spot(p.global_position.x, p.global_position.z, 3, 7.0)
	var c := g.give_car(id, null, s.pos + Vector3(s.dir.z, 0, -s.dir.x) * 1.8, atan2(s.dir.x, s.dir.z))
	p.enter_car(c)
	await wait(2.0)
	p.bot = {"forward": 1.0}
	await wait(secs)
func off() -> void:
	g.player.bot = {"nothing": 0.0}
	var c := g.player.car
	g.player.leave(true)
	await wait(0.2)
	g.garage.erase(c)
	g.traffic.drop(c)
func run() -> void:
	await begin(false, 99)
	g.god = true
	var set_ := OS.get_cmdline_user_args()[1]
	var p := g.player
	if set_ == "1":
		await at("lahore", 0, 0, 16.0, "clear")
		await ride("honda-cd70")
		p.cyaw += 0.9
		await shot("y0")
		await off()
		await ride("toyota-corolla", 2.0)
		p.cyaw += 1.2
		await shot("y1")
		await off()
		await ride("rickshaw", 1.0)
		p.cyaw += 2.4
		await shot("y2")
		await off()
		g.shops.give("rifle", 90)
		p.equip("rifle")
		var f := g.story.foe(p.global_position + p._flat_fwd() * 7.0, "pistol", 1)
		f.attack(p)
		p.bot = {"aim": 1.0}
		await wait(1.0)
		p.bot = {"aim": 1.0, "attack": 1.0}
		await wait(0.1)
		await shot("y3")
		f.kill(Vector3(0, 1, 3))
		await wait(1.2)
		await shot("y4")
		p.bot = {"nothing": 0.0}
		var k := g.crowd.spawn("male_adult_08", {"kameez": true, "top": "#7a3f36"}, p.global_position + p._flat_fwd() * 1.1, p.cyaw)
		p.equip("fist")
		k.attack(p)
		p.cyaw += 0.7
		p.melee()
		await wait(0.25)
		await shot("y5")
	else:
		await at("karachi", 100, 0, 21.0, "rain")
		g.law.add(120.0, p.global_position)
		await ride("honda-civic", 3.0)
		var t := 0.0
		while t < 40.0:
			p.bot = {"back": 1.0}
			await wait(0.5)
			t += 0.5
			var near := 1e9
			for u in g.law.units:
				if is_instance_valid(u):
					near = minf(near, u.global_position.distance_to(p.global_position))
			if near < 24.0:
				break
		await wait(1.5)
		p.cyaw += PI * 0.8
		await shot("y0")
		g.law.clear()
		await off()
		await at("newyork", 0, 0, 13.0, "clear")
		await shot("y1")
		await at("london", 0, 0, 15.0, "cloudy")
		await shot("y2")
		await at("tokyo", 0, 0, 20.5, "clear")
		await shot("y3")
		await at("dubai", 0, 0, 9.0, "clear")
		await shot("y4")
		await at("paris", 0, 0, 18.3, "clear")
		await shot("y5")
	bye()
