extends "res://tests/base.gd"
## How long the processor works per frame in a busy street, without drawing. args: q=low|medium|high
func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("q="):
			g.opt.quality = a.substr(2)
			g.set_quality(a.substr(2)) if g.has_method("set_quality") else null
	await begin(false, 99)
	g.story.busy = true
	g.sky.hour = 12.0
	await g.go(g.world.origin.lahore + Vector3(0, 0, 0), 0.0)
	await wait(6.0)
	for part in ["all", "no people", "no traffic"]:
		if part == "no people":
			g.crowd.set_physics_process(false)
			g.crowd.process_mode = Node.PROCESS_MODE_DISABLED
		if part == "no traffic":
			g.traffic.process_mode = Node.PROCESS_MODE_DISABLED
		await wait(1.0)
		var t := Time.get_ticks_usec()
		var ph := 0.0
		var pr := 0.0
		for i in 240:
			await get_tree().process_frame
			ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			pr += Performance.get_monitor(Performance.TIME_PROCESS)
		say("%s: %.2f ms a frame, physics %.2f ms, process %.2f ms, people %d cars %d" % [part, (Time.get_ticks_usec() - t) / 240000.0, ph / 240 * 1000, pr / 240 * 1000, g.crowd.all.size(), g.traffic.all.size()])
	bye()
