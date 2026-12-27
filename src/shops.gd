class_name Shops extends Node3D
## Places in every city where money turns into food, clothes, guns, cars, medicine and sleep.

const KINDS := {
	"food": ["Dhaba", {"ur": "ڈھابہ", "ar": "مطعم", "ja": "食堂", "fr": "CANTINE", "en": "CAFF", "us": "DINER"}, Color("#f6ac26")],
	"clothes": ["Clothes", {"ur": "کپڑے", "ar": "ملابس", "ja": "洋服", "fr": "VÊTEMENTS", "en": "CLOTHES", "us": "CLOTHING"}, Color("#4fa9dc")],
	"guns": ["Under the counter", {"ur": "ہارڈویئر", "ar": "أدوات", "ja": "金物", "fr": "QUINCAILLERIE", "en": "HARDWARE", "us": "HARDWARE"}, Color("#dc3a34")],
	"cars": ["Car dealer", {"ur": "گاڑیاں", "ar": "سيارات", "ja": "自動車", "fr": "AUTOS", "en": "MOTORS", "us": "AUTO SALES"}, Color("#8fd0b0")],
	"clinic": ["Clinic", {"ur": "کلینک", "ar": "عيادة", "ja": "病院", "fr": "CLINIQUE", "en": "CLINIC", "us": "CLINIC"}, Color("#ffffff")],
	"garage": ["Garage", {"ur": "ورکشاپ", "ar": "كراج", "ja": "修理", "fr": "GARAGE", "en": "GARAGE", "us": "GARAGE"}, Color("#c8b68e")],
	"police": ["Police station", {"ur": "تھانہ", "ar": "شرطة", "ja": "警察", "fr": "POLICE", "en": "POLICE", "us": "POLICE"}, Color("#4a78d0")],
	"travel": ["Bus and flights", {"ur": "اڈہ", "ar": "سفر", "ja": "旅行", "fr": "VOYAGES", "en": "TRAVEL", "us": "TRAVEL"}, Color("#d08adf")],
	"estate": ["Rooms", {"ur": "مکان", "ar": "عقارات", "ja": "不動産", "fr": "LOGEMENT", "en": "LETTINGS", "us": "REALTY"}, Color("#7fd070")]}
const MENU := {
	"pk": [["chai", "Doodh patti chai", 60, 12, "cup"], ["samosa", "Samosa", 50, 16, "samosa"], ["bun", "Bun kebab", 150, 38, "bun"], ["lassi", "Lassi", 120, 25, "bottle"], ["biryani", "Chicken biryani", 400, 100, "roll"]],
	"dubai": [["karak", "Karak tea", 80, 12, "cup"], ["shawarma", "Shawarma", 260, 55, "roll"], ["dates", "Dates", 150, 25, "samosa"]],
	"london": [["tea", "Builder's tea", 240, 12, "cup"], ["fish", "Fish and chips", 900, 80, "roll"], ["pasty", "Cornish pasty", 500, 50, "samosa"]],
	"paris": [["cafe", "Café crème", 350, 14, "cup"], ["baguette", "Jambon beurre", 700, 60, "roll"], ["croissant", "Croissant", 250, 25, "samosa"]],
	"newyork": [["coffee", "Deli coffee", 300, 14, "cup"], ["pizza", "Slice of pizza", 500, 45, "samosa"], ["burger", "Cheeseburger", 900, 80, "bun"]],
	"tokyo": [["ocha", "Green tea", 250, 14, "bottle"], ["onigiri", "Onigiri", 300, 35, "samosa"], ["ramen", "Ramen", 900, 100, "roll"]]}
const WEAR := [["Grey shalwar kameez", 1200, "male_adult_17", {"top": "#8f8a7c", "low": "#8f8a7c", "kameez": true}], ["White shalwar kameez", 2500, "male_adult_17", {"top": "#ece7da", "low": "#ece7da", "kameez": true}], ["Black shalwar kameez", 3000, "male_adult_17", {"top": "#17181b", "low": "#17181b", "kameez": true}], ["Bottle green kameez", 3000, "male_adult_17", {"top": "#0e4a36", "low": "#e4dcc8", "kameez": true}],
	["Hoodie and jeans", 3500, "male_adult_17", {}], ["Blue shirt", 2800, "male_adult_08", {}], ["Denim jacket", 5200, "male_adult_12", {}], ["Dark blazer", 9000, "male_adult_07", {}], ["Tweed jacket", 7000, "male_adult_03", {}], ["Travel vest", 5000, "male_adult_05", {}], ["Black suit, red tie", 45000, "business_male_01", {}], ["Navy suit", 48000, "business_male_02", {}], ["Waistcoat", 38000, "business_male_04", {}]]
const HATS := [["No hat", 0, ""], ["Topi", 500, "topi"], ["Pakol", 900, "pakol"], ["Pagri", 1500, "pagri"], ["Black cap", 700, "blackcap"], ["Beanie", 700, "beanie"], ["Dark glasses", 1500, "shades"]]
const ROOMS := {"chakwal": 60000, "lahore": 250000, "islamabad": 400000, "karachi": 220000, "faisalabad": 160000, "hunza": 180000, "dubai": 900000, "london": 1400000, "paris": 1200000, "newyork": 1500000, "tokyo": 1300000}

var g: Game
var list: Array = []      ## {kind, city, pos, yaw, node, keeper}
var _t := 0.0

func build() -> void:
	for id in g.world.order:
		var o: Vector3 = g.world.origin[id]
		var used: Array[Vector3] = []
		var i := 0
		for k: String in KINDS:
			i += 1
			var a := i * 2.4 + float(hash(id) % 100) * 0.06
			var best := Vector3.INF
			var by := 0.0
			for r in [120.0, 220.0, 320.0, 420.0, 90.0, 520.0]:
				for da in [0.0, 0.5, -0.5, 1.0, -1.0]:
					var p: Vector3 = o + Vector3(cos(a + da), 0, sin(a + da)) * r
					var s := g.world.core.spot(p.x, p.z, 4, 6.0)
					if not s.has("pos"):
						continue
					var e := g.edge(s.e)
					if e.hw or e.br or e.len < 24.0:
						continue
					for sd in [1.0, -1.0]:
						var ox: float = sd * (e.w * 0.5 + maxf(1.2, e.sw * 0.7) + 0.5)
						var c: Vector3 = s.pos + Vector3(s.dir.z, 0, -s.dir.x) * ox
						if g.world.core.blocked(c.x, c.z, 0.9) or g.world.core.water_at(c.x, c.z) > 0.2:
							continue
						if used.any(func(u: Vector3) -> bool: return u.distance_to(c) < 45.0):
							continue
						best = c
						by = atan2(-s.dir.z * sd, s.dir.x * sd)
						break
					if best != Vector3.INF:
						break
				if best != Vector3.INF:
					break
			if best == Vector3.INF:
				continue
			best.y = g.world.core.height(best.x, best.z)
			used.append(best)
			list.append({"kind": k, "city": id, "pos": best, "yaw": by, "node": null, "keeper": null})

func nearest(kind: String, p: Vector3) -> Vector3:
	var b := g.safe_spot(p)
	var bd := 1e12
	for s: Dictionary in list:
		if s.kind == kind and p.distance_to(s.pos) < bd:
			bd = p.distance_to(s.pos)
			b = s.pos + Vector3(sin(s.yaw), 0, cos(s.yaw)) * 1.8
	return b

func _raise(s: Dictionary) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = s.pos
	n.rotation.y = s.yaw
	var k: Array = KINDS[s.kind]
	if g.world._kit.has("i_stall"):
		var m := MeshInstance3D.new()
		m.mesh = g.world._kit["i_stall"][0]
		n.add_child(m)
	var lang := g.crowd.tongue(s.city)
	var l := Label3D.new()
	l.text = "%s\n%s" % [(k[1] as Dictionary)[lang], (k[0] as String).to_upper()]
	l.font = Hud.font(lang)
	l.font_size = 64
	l.pixel_size = 0.0045
	l.outline_size = 18
	l.modulate = k[2]
	l.position = Vector3(0, 2.9, 0.2)
	l.double_sided = true
	l.line_spacing = -8
	n.add_child(l)
	var lt := OmniLight3D.new()
	lt.light_color = (k[2] as Color).lerp(Color(1, 0.8, 0.5), 0.6)
	lt.omni_range = 6.0
	lt.light_energy = 1.6
	lt.position = Vector3(0, 2.2, 0.9)
	n.add_child(lt)
	s.light = lt
	s.node = n
	var id := {"clinic": "medical_male_03", "police": "police_male_01", "garage": "construction_male_04", "food": "chef_female_01" if s.city in ["paris", "newyork"] else ""}.get(s.kind, "") as String
	var lc := g.crowd.local(s.city, 0) if id == "" else [id, {}]
	var q: Vector3 = s.pos - Vector3(sin(s.yaw), 0, cos(s.yaw)) * 0.75
	var w := g.crowd.spawn(lc[0], lc[1], q, s.yaw)
	w.keep = true
	w.role = "keeper"
	w.state = "stand"
	w.idle_clip = "worktable" if s.kind in ["food", "garage"] else "wait"
	w.lang = lang
	w.hp = 90
	s.keeper = w

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or g.player == null or not g.playing:
		return
	_t = 0.4
	var p := g.player.pos()
	var near: Dictionary = {}
	for s: Dictionary in list:
		var d := p.distance_to(s.pos)
		if d < 130.0 and s.node == null and g.world.solid.has(g.world.key_at(s.pos)):
			_raise(s)
		elif d > 190.0 and s.node != null:
			s.node.queue_free()
			s.node = null
			if is_instance_valid(s.keeper):
				g.crowd.drop(s.keeper)
			s.keeper = null
		if s.node:
			s.light.visible = g.sky.night > 0.2
		if d < 3.0 and not g.player.car:
			near = s
		if s.kind == "garage" and g.player.car and d < 9.0:
			near = s
	if near.size() and not g.frozen():
		g.hud.prompt("shop", "E   %s" % KINDS[near.kind][0])
	else:
		g.hud.prompt("shop", "")

func use() -> bool:
	var p := g.player.pos()
	for s: Dictionary in list:
		var d := p.distance_to(s.pos)
		if s.node and (d < 3.0 and not g.player.car or s.kind == "garage" and g.player.car and d < 9.0):
			if not is_instance_valid(s.keeper) or s.keeper.dead or s.keeper.state in ["flee", "hands"]:
				if s.kind in ["food", "clothes", "guns", "cars"] and not s.get("robbed", false):
					s.robbed = true
					g.pay(randi_range(20, 90) * 100, "from the till")
					g.law.crime("robbery", p)
				return true
			open(s)
			return true
	return false

func open(s: Dictionary) -> void:
	g.voices.bark(s.keeper, "sell" if s.kind != "clinic" else "heal")
	var rows: Array = []
	match s.kind:
		"food":
			for f: Array in MENU.get(s.city, MENU.pk):
				rows.append([f[1], f[2], "Heals %d. In your bag: %d" % [f[3], int(g.st.food.get(f[0], 0))], func() -> void:
					g.pay(-f[2])
					g.st.food[f[0]] = int(g.st.food.get(f[0], 0)) + 1])
			rows.append(["Eat now", 0, "Q does the same in the street", func() -> void: eat_best()])
		"clothes":
			for w: Array in WEAR:
				var have := false
				for x: Array in g.st.wardrobe:
					have = have or x[0] == w[0]
				rows.append([w[0], 0 if have else w[1], "Owned" if have else "", func() -> void:
					if not have:
						g.pay(-w[1])
						g.st.wardrobe.append([w[0]])
					var hat: String = g.st.dress.get("hat", "")
					g.st.body = w[2]
					g.st.dress = (w[3] as Dictionary).duplicate()
					g.st.dress.hat = hat
					g.player.set_body(g.st.body, g.look())])
			for h: Array in HATS:
				rows.append([h[0], h[1], "", func() -> void:
					g.pay(-h[1]) if h[1] > 0 else null
					g.st.dress.hat = h[2]
					g.player.set_body(g.st.body, g.look())])
		"guns":
			for w: String in g.data.weapons:
				var d: Dictionary = g.data.weapons[w]
				if not d.has("price"):
					continue
				if g.player.owned.has(w):
					if d.has("gun"):
						rows.append(["%s rounds" % d.n, int(d.ap) * 4, "%d in the bag" % int(g.player.ammo.get(w, {"bag": 0}).bag), func() -> void:
							g.pay(-int(d.ap) * 4)
							give(w, int(d.mag) * 3)])
				else:
					rows.append([d.n, int(d.price) * 4, d.d, func() -> void:
						g.pay(-int(d.price) * 4)
						give(w, int(d.get("ammo", 0)))])
		"cars":
			for l: String in ["bikes", "cars"]:
				for c: Dictionary in g.data[l]:
					var pr := maxi(int(c.price) * 22, 45000 if l == "cars" else 18000)
					rows.append([c.name, pr, "%d kW, %d km/h, %d" % [c.kw, c.top, c.year], func() -> void:
						g.pay(-pr)
						var sp := g.world.core.spot(s.pos.x, s.pos.z, 5, 5.0)
						g.give_car(c.id, c.col, sp.pos + Vector3(sp.dir.z, 0, -sp.dir.x) * 2.0, atan2(sp.dir.x, sp.dir.z))
						g.hud.note("Your %s is on the street outside" % c.name)])
		"clinic":
			rows.append(["Stitches and rest", int((100.0 - g.player.hp) * 12.0) + 100, "Full health", func() -> void:
				g.pay(-int((100.0 - g.player.hp) * 12.0) - 100)
				g.player.hp = 100.0
				g.sky.skip(1.0)])
			rows.append(["First aid kit", 800, "Heals 70 in the field. You carry %d" % int(g.st.med), func() -> void:
				g.pay(-800)
				g.st.med = int(g.st.med) + 1])
		"garage":
			var c := g.player.car
			if c:
				rows.append(["Repair", int((100.0 - c.health) * 90.0) + 200, c.spec.name, func() -> void:
					g.pay(-int((100.0 - c.health) * 90.0) - 200)
					c.repair()])
				for q: Array in [["White", "#e8e8e4"], ["Black", "#101214"], ["Red", "#a3161a"], ["Bottle green", "#0c2f27"], ["Marigold", "#f6ac26"], ["Blue", "#143a7a"]]:
					rows.append(["Paint: " + q[0], 2500, "Police lose the description", func() -> void:
						g.pay(-2500)
						c.set_color(Color(q[1]))
						if g.law.level < 3:
							g.law.clear()])
				if c.up < 5:
					rows.append(["Engine and tyres, stage %d" % (c.up + 1), 18000 * (c.up + 1), "More power and grip", func() -> void:
						g.pay(-18000 * (c.up + 1))
						c.up += 1])
				if not c.owned:
					rows.append(["New papers for this vehicle", 9000, "It becomes yours", func() -> void:
						g.pay(-9000)
						c.owned = true
						g.garage.append(c)])
			else:
				rows.append(["Drive a vehicle up to the garage", 0, "", func() -> void: pass])
		"police":
			rows.append(["Settle it quietly", 6000 * maxi(1, g.law.level), "Clears your wanted level", func() -> void:
				g.pay(-6000 * maxi(1, g.law.level))
				g.law.clear()])
		"travel":
			for id in g.world.order:
				if id == s.city:
					continue
				var pk: bool = g.world.defs[id].get("pk", 0) == 1
				var pk2: bool = g.world.defs[s.city].get("pk", 0) == 1
				var pr := 700 if pk and pk2 else 28000
				rows.append([("Bus to " if pk and pk2 else "Flight to ") + g.world.defs[id].name, pr, "%d hours" % (5 if pr < 1000 else 9), func() -> void:
					g.pay(-pr)
					trip(id)])
		"estate":
			var pr: int = ROOMS[s.city]
			var have: bool = s.city in g.st.homes
			rows.append(["A room in %s" % g.world.defs[s.city].name, 0 if have else pr, "Yours. Sleep and save" if have else "Sleep, save and keep clothes here", func() -> void:
				if not have:
					g.pay(-pr)
					g.st.homes.append(s.city)
				sleep()])
	g.hud.shop(KINDS[s.kind][0], rows, func() -> void: open(s))

func sleep() -> void:
	g.hud.close()
	g.hud.fade(1.0, 0.6)
	await get_tree().create_timer(0.9).timeout
	g.sky.skip(8.0)
	g.player.hp = 100.0
	g.law.clear()
	g.save()
	g.hud.fade(0.0, 0.8)
	g.hud.note("Saved. %s" % g.sky.clock())

func trip(id: String) -> void:
	g.hud.close()
	g.hud.fade(1.0, 0.6)
	await get_tree().create_timer(0.8).timeout
	if g.player.car:
		g.player.leave(true)
	g.sky.skip(5.0 if g.world.defs[id].get("pk", 0) == 1 else 9.0)
	g.sky.place = id
	g.sky.set_weather(g.sky.pick(), true)
	var p := nearest("travel", g.world.origin[id])
	await g.go(p)
	g.hud.fade(0.0, 0.8)
	g.hud.title(g.world.defs[id].name, g.sky.clock())

func give(w: String, n: int) -> void:
	g.player.owned[w] = true
	var d: Dictionary = g.data.weapons[w]
	if d.has("gun"):
		var a: Dictionary = g.player.ammo.get(w, {"mag": 0, "bag": 0})
		if int(a.mag) == 0:
			a.mag = mini(int(d.mag), n)
			n -= int(a.mag)
		a.bag = int(a.bag) + n
		g.player.ammo[w] = a
	g.player.equip(w) if not g.player.car else null

func eat_best() -> void:
	if g.player.hp >= 100.0 and g.player.stam > 0.9:
		g.hud.note("You are not hurt")
		return
	if g.player.hp < 45.0 and int(g.st.med) > 0:
		g.st.med = int(g.st.med) - 1
		g.player.hp = minf(100.0, g.player.hp + 70.0)
		if not g.player.car:
			g.player._acttime = g.player.body.once("interact", 0.9)
		g.snd.ui("cloth_1")
		g.hud.note("First aid. %d left" % int(g.st.med))
		return
	for m: String in MENU:
		for f: Array in MENU[m]:
			if int(g.st.food.get(f[0], 0)) > 0:
				g.st.food[f[0]] = int(g.st.food[f[0]]) - 1
				g.player.hp = minf(100.0, g.player.hp + f[3])
				g.player.stam = 1.0
				g.snd.at("eat", g.player.pos())
				if not g.player.car:
					var b := g.player.body
					var w := b.held
					b.hold(f[4])
					g.player._acttime = b.once("drink" if f[4] in ["cup", "bottle"] else "eat", 1.1)
					get_tree().create_timer(g.player._acttime).timeout.connect(func() -> void:
						if is_instance_valid(b):
							b.hold(w))
				g.hud.note(f[1])
				return
	if int(g.st.med) > 0:
		g.st.med = int(g.st.med) - 1
		g.player.hp = minf(100.0, g.player.hp + 70.0)
		g.hud.note("First aid. %d left" % int(g.st.med))
		return
	g.hud.note("Nothing to eat. Find a dhaba")
