extends "res://tests/base.gd"
func fr(t: String, n := 10) -> void:
	var a := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
	say("%s: %.1f ms a frame  rl %s" % [t, (Time.get_ticks_usec() - a) / 1000.0 / n, RenderingServer.render_loop_enabled])
func run() -> void:
	var t0 := Time.get_ticks_msec()
	for i in 400:
		var a := Time.get_ticks_usec()
		var c0 := g.world.chunks.size()
		var f0 := g.world.full.size()
		var s0 := g.world.solid.size()
		var v0 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE)
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - a) / 1000.0
		if ms > 60:
			say("%d ms chunks+%d full+%d solid+%d pipelines+%d" % [ms, g.world.chunks.size() - c0, g.world.full.size() - f0, g.world.solid.size() - s0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) - v0])
	print(g.world.chunks.size(), " in ", Time.get_ticks_msec() - t0)
	await begin()
	g.story.busy = true
	t0 = Time.get_ticks_msec()
	for i in 90:
		var a := Time.get_ticks_usec()
		var n := [g.crowd.all.size(), g.traffic.all.size(), g.world.chunks.size()]
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - a) / 1000.0
		if ms > 60:
			say("%d ms %s %s" % [ms, n, [g.crowd.all.size(), g.traffic.all.size(), g.world.chunks.size()]])
	bye()
