extends "res://tests/base.gd"
## Rows of people and close looks at them.
func run() -> void:
	await begin()
	g.story.set_process(false)
	g.story.set_physics_process(false)
	g.story.busy = true
	g.hud.shotmode = true
	g.sky.hour = 10.0
	g.sky.set_weather("clear", true)
	g.sky.speed = 0.0
	var pp := g.player.global_position
	var s := g.world.core.spot(pp.x, pp.z, 3, 7.0)
	await g.go(s.pos, 0)
	g.player.visible = false
	g.crowd.process_mode = Node.PROCESS_MODE_DISABLED
	g.traffic.process_mode = Node.PROCESS_MODE_DISABLED
	g.player.process_mode = Node.PROCESS_MODE_DISABLED
	var d: Vector3 = s.dir
	var r := Vector3(d.z, 0, -d.x)
	var who := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	var cam := Camera3D.new()
	cam.fov = 32
	add_child(cam)
	cam.make_current()
	var k := 0
	if OS.get_cmdline_user_args().has("heads"):
		var ids: Array = []
		for f in ResourceLoader.list_directory("res://assets/people"):
			if f.ends_with(".glb"):
				ids.append(f.get_basename())
		ids.sort()
		for q in range(0, ids.size(), 9):
			var l: Array = []
			var t := ""
			for i in 9:
				if q + i < ids.size():
					var b := Person.make(ids[q + i], {"kameez": true, "top": Crowd.KAM[(q + i) % 12], "low": Crowd.KAM[(q + i) % 12]})
					add_child(b)
					b.global_position = s.pos + r * (i - 4) * 0.6
					b.rotation.y = atan2(-d.x, -d.z)
					b.play("idle")
					l.append(b)
					t += ids[q + i].replace("female", "F").replace("male", "M").replace("_adult_", "") + " "
			print(q, " ", t)
			cam.global_position = s.pos - d * 6.0 + Vector3(0, 1.3, 0)
			cam.look_at(s.pos + Vector3(0, 1.0, 0))
			await wait(0.5)
			await shot("h_%d" % (q / 9))
			for b in l:
				b.queue_free()
		bye()
		return
	if OS.get_cmdline_user_args().has("cast"):
		var ks: Array = g.film.cast.keys()
		for q in range(0, ks.size(), 6):
			if OS.get_cmdline_user_args().has("one") and q != 0:
				continue
			var l: Array = []
			var t := ""
			for i in 6:
				if q + i < ks.size():
					var c: Dictionary = g.film.cast[ks[q + i]]
					var b := Person.make(c.body, c.look)
					add_child(b)
					b.global_position = s.pos - r * (i - 2.5) * 0.62
					b.rotation.y = atan2(-d.x, -d.z)
					b.play("idle")
					l.append(b)
					t += ks[q + i] + " "
			print(t)
			cam.global_position = s.pos - d * 3.9 + Vector3(0, 1.5, 0)
			cam.look_at(s.pos + Vector3(0, 1.25, 0))
			await wait(0.5)
			await shot("c_%d" % (q / 6))
			for b in l:
				b.queue_free()
		bye()
		return
	for city in ["chakwal", "lahore", "hunza", "karachi", "dubai", "london", "newyork", "tokyo"]:
		var l: Array = []
		for i in 7:
			var o: Array = g.crowd.local(city)
			var b := Person.make(o[0], o[1])
			add_child(b)
			b.global_position = s.pos + r * (i - 3) * 0.85
			b.rotation.y = atan2(-d.x, -d.z) + 0.25 * (i % 3 - 1)
			b.play(["idle", "talk", "walk"][i % 3])
			l.append(b)
		cam.global_position = s.pos - d * 9.0 + Vector3(0, 1.45, 0)
		cam.look_at(s.pos + Vector3(0, 0.95, 0))
		await wait(0.6)
		await shot("p_" + city)
		if k == 0:
			cam.global_position = s.pos - d * 2.0 + Vector3(0, 1.6, 0) - r * 0.85
			cam.look_at(s.pos + Vector3(0, 1.45, 0) - r * 0.85)
			await shot("p_face")
		k += 1
		for b in l:
			b.queue_free()
	bye()
