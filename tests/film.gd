extends "res://tests/base.gd"
## Pictures from film scenes: s=mission.step,...
func run() -> void:
	await begin(false, 99)
	g.quality("high")
	var k := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("s="):
			for q in a.substr(2).split(","):
				var m := int(q.split(".")[0])
				var i := int(q.split(".")[1])
				var h := float(q.split(".")[2])
				var steps: Array = g.story.missions[m].steps
				var sc: Array = steps.filter(func(x: Dictionary) -> bool: return x.k == "scene")
				var st: Dictionary = sc[mini(i, sc.size() - 1)]
				g.sky.hour = h
				var p := g.story.place(st.at)
				await g.go(p, 0.0)
				g.sky.place = g.world.city_name(p)
				g.sky.set_weather("rain" if q.split(".").size() > 3 else "clear", true)
				g.film.play(st, p)
				await wait(2.2)
				await shot("s_%d_a" % k)
				if OS.get_cmdline_user_args().has("orb"):
					g.film.set_process(false)
					get_viewport().disable_3d = false
					var kinds := {}
					for c in g.world.chunks.values():
						for n in c.get_children():
							var kk := "wire/mesh%d" % n.get_index()
							if n is MultiMeshInstance3D:
								for z: String in g.world._kit:
									if g.world._kit[z][0] == n.multimesh.mesh:
										kk = z
							if not kinds.has(kk):
								kinds[kk] = []
							kinds[kk].append(n)
					kinds["traffic"] = g.traffic.all.duplicate()
					kinds["land"] = g.world._land.values()
					kinds["people"] = g.crowd.all.duplicate()
					kinds[""] = []
					for kk: String in [""]:
						for n: Node3D in kinds[kk]:
							n.visible = false
						for i3 in 3:
							await get_tree().process_frame
						await RenderingServer.frame_post_draw
						var im := get_viewport().get_texture().get_image()
						var br := 0
						for x in 90:
							for y in range(170, 260):
								if im.get_pixel(x, y).get_luminance() > 0.97:
									br += 1
						print(kk, " bright ", br)
						for n: Node3D in kinds[kk]:
							n.visible = true
					bye()
					return
				var t := 0.0
				var last := ""
				var c := 0
				while g.film.on and c < 2 and t < 40.0:
					await wait(0.25)
					t += 0.25
					if g.film._who != last and g.hud.subl.text != "":
						last = g.film._who
						c += 1
						await wait(0.8)
						await shot("s_%d_%s" % [k, "bc"[c - 1]])
				g.film.skip = true
				while g.film.on:
					await wait(0.2)
				g.film.leave([])
				await wait(0.3)
				k += 1
	bye()
