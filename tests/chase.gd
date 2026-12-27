extends "res://tests/base.gd"
## How well do police cars drive? Ten starts in different cities.
func run() -> void:
	await begin(false, 99)
	g.story.busy = true
	g.god = true
	var tm: Array = []
	var cs: Array = ["chakwal", "lahore", "karachi", "islamabad", "london", "paris", "newyork", "tokyo", "dubai", "hunza"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("c="):
			cs = Array(a.substr(2).split(","))
	for city: String in cs:
		var o := g.world.origin[city] as Vector3
		var s := g.world.core.spot(o.x + 120, o.z - 80, 3, 7.0)
		await g.go(s.pos, 0.0)
		g.law.clear()
		await wait(3.0)
		g.law.add(20.0, g.player.pos())
		var t := 0.0
		var c: Car = null
		var log := ""
		while t < 70.0:
			await wait(0.5)
			t += 0.5
			if g.law.units.size() and is_instance_valid(g.law.units[0]):
				c = g.law.units[0]
				var d := c.global_position.distance_to(g.player.pos())
				if int(t * 2) % 8 == 0:
					log += " %d@%d" % [int(d), int(c.speed * 3.6)]
				if d < 26.0:
					break
		ok(t < 45.0, "%s: police here after %.0f s |%s" % [city, t, log])
		if t >= 70.0 and c and c.ai:
			var a: Traffic.Ai = c.ai
			print("    kind ", a.kind, " stuck ", a.stuck, " back ", a.back, " path ", a.path.size(), " pi ", a.pi, " health ", c.health, " up ", c.global_basis.y.y, " thr ", c.thr, " brk ", c.brk)
	bye()
