extends "res://tests/base.gd"
var fair := false
var lows := 100.0
## Plays missions by itself. args: m=from-to  full=1 watches whole scenes
func run() -> void:
	var a := 0
	var b := 99
	var full := false
	for q in OS.get_cmdline_user_args():
		if q.begins_with("m="):
			var z := q.substr(2).split("-")
			a = int(z[0])
			b = int(z[1])
		if q == "fair=1":
			fair = true
		if q == "full=1":
			full = true
	Engine.time_scale = 1.0
	await begin(false, 99)
	var s := g.story
	b = mini(b, s.missions.size() - 1)
	for m in range(a, b + 1):
		s.cleanup()
		s.cur = {}
		s.busy = false
		g.law.clear()
		g.st.mission = m
		g.player.hp = 100.0
		if g.player.mode != "foot" and g.player.mode != "car":
			print("mode ", g.player.mode)
		var money := int(g.st.money)
		await g.go(s.place(s.missions[m].city) if false else g.world.origin[s.missions[m].get("city", "chakwal")], 0.0)
		s._back()
		var t := 0.0
		var last := -2
		var since := 0.0
		var good := false
		var tries := 0
		while t < 420.0:
			await wait(0.2)
			t += 0.2
			if not fair:
				g.player.hp = maxf(g.player.hp, 60.0)
			if s.cur.is_empty():
				good = int(g.st.mission) == m + 1
				break
			if s.si != last:
				last = s.si
				since = 0.0
			since += 0.2
			if s.failed and g.player.mode != "foot" and g.player.mode != "car":
				continue
			if s.failed:
				print("   failed: ", g.hud.goall.text)
				tries += 1
				if tries > 3:
					break
				s.use()
				continue
			if g.film.on:
				if not full and since > 2.0:
					g.film.skip = true
				if since > 150.0:
					print("   scene stuck")
					break
				continue
			if g.hud.panel:
				g.hud.chosen.emit(m % 2)
				continue
			if since > 60.0:
				print("   stuck at step ", s.si, " ", s.step, " phase ", s._phase, " busy ", s.busy, " mode ", g.player.mode, " car ", g.player.car, " goal ", g.hud.goall.text)
				break
			if s.busy or since < 0.5:
				continue
			await act(s)
		ok(good, "mission %d %s  %.0f s  Rs %d -> %d" % [m + 1, s.missions[m].name, t, money, int(g.st.money)])
	bye()

func near(p: Vector3) -> void:
	if g.player.car:
		var r := g.world.core.spot(p.x, p.z, 5, 5.0)
		await g.go(r.pos if r.pos.distance_to(p) < 7.0 else g.safe_spot(p), 0.0)
	else:
		await g.go(p + Vector3(1.0, 0, 0.5), 0.0)

func act(s: Story) -> void:
	var p := g.player
	match s.step.k:
		"go", "scene":
			if s.target != Vector3.INF:
				if g.law.level:
					g.law.clear()
				await near(s.target)
		"carry":
			await near(s.target)
			await wait(0.4)
			if s._phase:
				s.use()
			await wait(1.0)
		"drive", "race":
			if p.car != s.car:
				if p.car:
					p.leave(true)
					await wait(0.4)
				await g.go(s.car.global_position + s.car.global_basis.x * 2.0, 0.0)
				p.enter_car(s.car)
				await wait(1.6)
			else:
				await near(s.target)
		"fight":
			if s._phase == 0:
				if p.car:
					p.leave(true)
					await wait(0.5)
				await near(s.target)
			else:
				if fair:
					await duel(s)
					return
				await wait(1.5)
				for n in s.foes.duplicate():
					if is_instance_valid(n) and not n.dead:
						n.hurt(500.0, p, n.global_position + Vector3(0, 1, 0), Vector3(0, 1, 2))
						break
		"lose":
			await wait(1.0)
			g.law.clear()
		"chase":
			if p.car == null:
				var c := g.give_car("honda-civic", null, p.global_position + Vector3(3, 0, 0), 0.0)
				p.enter_car(c)
				await wait(1.6)
			elif s._phase == 0:
				await near(s.target)
			elif s.car:
				await wait(4.0)
				if s.car:
					s.car.hurt(60.0)

## Fights like a person who is fairly good at it: aims at the nearest, walks sideways, heals once.
func duel(s: Story) -> void:
	var p := g.player
	var t := 0.0
	var k := 0
	var kits := 1
	var bd := 1e9
	if p.car:
		p.leave(true)
		await wait(0.6)
	if p.mode != "foot":
		await wait(0.5)
		return
	if int(g.st.mission) >= 5 and not p.owned.has("pistol"):
		g.shops.give("pistol", 90)
	for w in ["rifle", "smg", "pistol", "bat"]:
		if p.owned.has(w) and (w == "bat" or int(p.ammo[w].bag) + int(p.ammo[w].mag) > 0):
			if p.weapon != w:
				p.equip(w)
			break
	while t < 150.0 and p.mode == "foot" and s.foes.size():
		var n: Npc = null
		bd = 1e9
		for q in s.foes:
			if is_instance_valid(q) and not q.dead and q.global_position.distance_to(p.global_position) < bd:
				bd = q.global_position.distance_to(p.global_position)
				n = q
		if n == null:
			break
		var gun := p.is_gun()
		var to: Vector3 = (n.global_position + Vector3(0, 1.1, 0) - g.cam.global_position).normalized()
		var e := 0.013 * sin(t * 3.0)
		p.cyaw = atan2(-to.x, -to.z) + (e if gun else 0.0)
		p.cpitch = asin(to.y)
		k += 1
		var side := 1.0 if int(t / 1.7) % 2 else -1.0
		if gun:
			p.bot = {"aim": 1.0, "attack": 1.0 if k % 22 < 3 and k > 20 else 0.0, "right": side * 0.7}
		else:
			p.bot = {"forward": 1.0 if bd > 1.3 else 0.0}
			if bd < 1.5 and k % 30 == 0:
				p.melee()
			elif bd < 1.5 and k % 100 == 50:
				p.dodge()
		if p.hp < 40.0 and kits:
			kits -= 1
			p.hp = 100.0
		await get_tree().physics_frame
		t += 1.0 / 60.0
	print("      foes left %d  hp %s  ammo %s  last d %.0f  clear %s" % [s.foes.size(), s.foes.map(func(q: Variant) -> int: return int(q.hp) if is_instance_valid(q) else -1), p.ammo.get(p.weapon), bd, 0])
	print("   duel: %.0f s, hp %.0f, mode %s, weapon %s, kit used %d" % [t, p.hp, p.mode, p.weapon, 1 - kits])
	p.bot = {"nothing": 0.0}
