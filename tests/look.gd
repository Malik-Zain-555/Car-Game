extends "res://tests/base.gd"
func run() -> void:
	await wait(0.3)
	await shot("g_menu")
	await begin()
	g.story.busy = true
	await wait(3.0)
	await shot("g_street")
	g.hud.phone()
	await wait(0.2)
	await shot("g_phone")
	g.hud.close()
	g.hud.bigmap()
	await wait(0.2)
	await shot("g_map")
	g.hud.close()
	g.hud.settings(g.hud.close)
	await wait(0.2)
	await shot("g_set")
	g.hud.close()
	var p := g.player
	var s := g.world.core.spot(p.global_position.x, p.global_position.z, 3, 7.0)
	var c := g.give_car("honda-civic", "#8d1420", s.pos, atan2(s.dir.x, s.dir.z))
	p.enter_car(c)
	await wait(2.0)
	p.bot = {"forward": 1.0}
	await wait(3.0)
	await shot("g_drive")
	bye()
