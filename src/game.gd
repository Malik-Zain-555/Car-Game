class_name Game extends Node3D
## Ties the world, the people, the story and the screen together.

static var i: Game
const SAVE := "user://save.json"
var data := {}
var opt := {"sens": 1.0, "invert": false, "quality": "", "lang": "local", "subs": true, "vol": 1.0, "music": 0.7, "voice": 1.0, "full": true, "fps": 60}
var world := World.new()
var sky := SkyTime.new()
var player := Player.new()
var traffic := Traffic.new()
var crowd := Crowd.new()
var law := Law.new()
var snd := Snd.new()
var voices: Voices
var hud: Hud
var story: Story
var film: Film
var shops: Shops
var cam := Camera3D.new()
var now := 0.0
var god := false
var paused := false
var playing := false
var st := {}                ## what is saved
var _edge := {}
var _q := PhysicsRayQueryParameters3D.new()
var _slow := 0.0
var lampl: Array[OmniLight3D] = []
var _lt := 0.0
var garage: Array[Car] = []
var fpsv := 60.0
var _bad := 0.0

func fresh() -> Dictionary:
	return {"money": 0, "hp": 100, "pos": [], "yaw": 0.0, "hour": 5.6, "day": 1, "weapons": {"fist": true}, "ammo": {}, "food": {}, "body": "male_adult_17", "dress": {"top": "#6d6a60", "low": "#5d594d", "kameez": true}, "wardrobe": [], "cars": [], "mission": 0, "side": {}, "job": {}, "stats": {"km": 0.0, "kills": 0, "busted": 0, "wasted": 0, "earned": 0}, "home": "", "homes": [], "med": 0, "rep": 0, "seen": []}

func _enter_tree() -> void:
	i = self

func _ready() -> void:
	_inputs()
	load_opt()
	data = World.jload("res://assets/data.json")
	st = fresh()
	for n: Node in [sky, world, traffic, crowd, law, snd, player, cam]:
		if "g" in n:
			n.set("g", self)
		add_child(n)
	voices = Voices.new()
	voices.g = self
	add_child(voices)
	shops = Shops.new()
	shops.g = self
	add_child(shops)
	story = Story.new()
	story.g = self
	add_child(story)
	film = Film.new()
	film.g = self
	add_child(film)
	hud = Hud.new()
	hud.g = self
	add_child(hud)
	player.cam = cam
	cam.far = 26000.0
	cam.near = 0.12
	cam.fov = 62
	cam.make_current()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sky.thunder.connect(func(p: float) -> void: get_tree().create_timer(0.6 + p * 2.5).timeout.connect(func() -> void: snd.ui("boom_%d" % randi_range(1, 2), -9)))
	for k in 6:
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.72, 0.42)
		l.omni_range = 21.0
		l.omni_attenuation = 1.2
		l.light_energy = 0.0
		l.light_specular = 0.5
		add_child(l)
		lampl.append(l)
	quality(opt.quality if opt.quality != "" else guess())
	hud.loading("Building the map of Pakistan")
	get_viewport().disable_3d = true
	set_physics_process(false)
	var sleepers: Array[Node] = [traffic, crowd, law, snd, player, story, film, voices]
	for n in sleepers:
		n.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	await get_tree().process_frame
	var id := WorkerThreadPool.add_task(world.prepare)
	while not WorkerThreadPool.is_task_completed(id):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	hud.loading("Painting the cities")
	await get_tree().process_frame
	world.setup()
	await _preload()
	shops.build()
	story.build()
	for n in sleepers:
		n.process_mode = Node.PROCESS_MODE_INHERIT
	set_physics_process(true)
	menu_view()
	var tt := 0.0
	while tt < 12.0 and world.chunks.size() < 30:
		world.stream(true)
		await get_tree().process_frame
		tt += get_process_delta_time()
	get_viewport().disable_3d = false
	hud.menu()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("test="):
			var t: Node = (load(a.substr(5)) as GDScript).new()
			t.set("g", self)
			add_child(t)

## Everything that would make the game stutter the first time it is needed is loaded here.
func _preload() -> void:
	var t0 := Time.get_ticks_msec()
	var shown := 0
	var jobs: Array[Callable] = []
	for id in world.order:
		jobs.append(world.load_land.bind(id))
	for l in ["cars", "bikes", "extra"]:
		for c: Dictionary in data[l]:
			jobs.append(Car.packed.bind(c.id, true))
	jobs.append(Car.packed.bind("dodge-charger-police", true))
	for f in ResourceLoader.list_directory("res://assets/people"):
		if f.ends_with(".glb"):
			jobs.append(Person.packed.bind(f.get_basename()))
	for i in jobs.size():
		jobs[i].call()
		if Time.get_ticks_msec() - shown > 120:
			shown = Time.get_ticks_msec()
			hud.loading("Waking the cities  %d%%" % (i * 100 / jobs.size()))
			await get_tree().process_frame
	print("loaded in ", Time.get_ticks_msec() - t0, " ms")

func menu_view() -> void:
	sky.place = "chakwal"
	sky.hour = 17.6
	sky.set_weather("clear", true)
	var p := world.core.spot(world.origin.chakwal.x, world.origin.chakwal.z, 3, 7.0)
	world.focus = p.pos
	cam.position = p.pos + Vector3(0, 9, 0)
	cam.rotation = Vector3(-0.05, atan2(p.dir.x, p.dir.z) + PI, 0)
	player.global_position = p.pos
	player.set_body(st.body, look())
	player.mode = "scene"
	player.visible = false

func look() -> Dictionary:
	return (st.dress as Dictionary).duplicate()

# ---- options -----------------------------------------------------------------
const Q := {
	"low": {"scale": 0.67, "shadow": 1024, "sdist": 70.0, "r": 2, "far": 4, "peds": 18, "cars": 14, "aa": 0, "ssao": false, "glow": false, "ssr": false, "lamps": 2, "vol": false, "shadows": true, "split": 1},
	"medium": {"scale": 0.77, "shadow": 2048, "sdist": 120.0, "r": 2, "far": 5, "peds": 30, "cars": 20, "aa": 1, "ssao": false, "glow": true, "ssr": false, "lamps": 4, "vol": false, "shadows": true, "split": 2},
	"high": {"scale": 1.0, "shadow": 2048, "sdist": 180.0, "r": 3, "far": 6, "peds": 42, "cars": 26, "aa": 2, "ssao": true, "glow": true, "ssr": false, "lamps": 6, "vol": false, "shadows": true, "split": 4},
	"ultra": {"scale": 1.0, "shadow": 4096, "sdist": 260.0, "r": 4, "far": 8, "peds": 56, "cars": 34, "aa": 3, "ssao": true, "glow": true, "ssr": true, "lamps": 6, "vol": true, "shadows": true, "split": 4}}
var q := "medium"
var going := false
var nlamps := 4

func guess() -> String:
	var n := RenderingServer.get_video_adapter_name().to_lower()
	var t := RenderingServer.get_video_adapter_type()
	if t == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		for k in ["rtx", "rx 6", "rx 7", "rx 9", "arc"]:
			if k in n:
				return "high"
		return "medium"
	return "low"

func quality(n: String) -> void:
	q = n
	var d: Dictionary = Q[n]
	var v := get_viewport()
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if d.scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = d.scale
	v.fsr_sharpness = 0.4
	v.msaa_3d = Viewport.MSAA_2X if d.aa >= 2 else Viewport.MSAA_DISABLED
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if d.aa == 1 or d.aa == 3 else (Viewport.SCREEN_SPACE_AA_FXAA if d.aa == 0 else Viewport.SCREEN_SPACE_AA_DISABLED)
	v.mesh_lod_threshold = {"low": 4.0, "medium": 2.0, "high": 1.0, "ultra": 1.0}[n]
	RenderingServer.directional_shadow_atlas_set_size(d.shadow, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if n in ["low", "medium"] else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	sky.sun.directional_shadow_max_distance = d.sdist
	sky.sun.directional_shadow_mode = {1: DirectionalLight3D.SHADOW_ORTHOGONAL, 2: DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, 4: DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS}[d.split]
	sky.sun.shadow_enabled = d.shadows
	sky.env.ssao_enabled = d.ssao
	sky.env.ssao_radius = 1.6
	sky.env.ssao_intensity = 1.8
	sky.env.ssr_enabled = d.ssr
	sky.env.ssr_max_steps = 40
	sky.env.glow_enabled = d.glow
	sky.env.volumetric_fog_enabled = false
	world.set_far(d.r, d.far)
	crowd.cap = d.peds
	traffic.cap = d.cars
	nlamps = d.lamps

func load_opt() -> void:
	if FileAccess.file_exists("user://options.json"):
		var o: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://options.json"))
		if o is Dictionary:
			opt.merge(o, true)
	apply_opt()

func save_opt() -> void:
	var f := FileAccess.open("user://options.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(opt))
	apply_opt()

func apply_opt() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.001, opt.vol)))
	for b: Array in [["Music", "music"], ["Voice", "voice"]]:
		var n := AudioServer.get_bus_index(b[0])
		if n >= 0:
			AudioServer.set_bus_volume_db(n, linear_to_db(maxf(0.001, opt[b[1]])))
	Engine.max_fps = int(opt.fps)
	if DisplayServer.get_name() != "headless" and not OS.has_feature("editor"):
		var m := DisplayServer.WINDOW_MODE_FULLSCREEN if opt.full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != m and "--windowed" not in OS.get_cmdline_args() and not OS.get_cmdline_user_args().size():
			DisplayServer.window_set_mode(m)

func _inputs() -> void:
	var k := {"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "slow": [KEY_ALT], "enter": [KEY_F], "use": [KEY_E], "reload": [KEY_R], "roll": [KEY_CTRL], "eat": [KEY_Q], "phone": [KEY_TAB], "map": [KEY_M], "camera": [KEY_V], "horn": [KEY_H], "radio": [KEY_X], "pause": [KEY_ESCAPE, KEY_P], "yes": [KEY_ENTER], "skip": [KEY_ENTER], "nothing": []}
	for n: String in k:
		if not InputMap.has_action(n):
			InputMap.add_action(n, 0.2)
		for c: int in k[n]:
			var e := InputEventKey.new()
			e.physical_keycode = c
			InputMap.action_add_event(n, e)
	for m: Array in [["attack", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT], ["next_weapon", MOUSE_BUTTON_WHEEL_DOWN], ["prev_weapon", MOUSE_BUTTON_WHEEL_UP]]:
		InputMap.add_action(m[0], 0.2)
		var e := InputEventMouseButton.new()
		e.button_index = m[1]
		InputMap.action_add_event(m[0], e)
	for j: Array in [["jump", JOY_BUTTON_A], ["enter", JOY_BUTTON_Y], ["use", JOY_BUTTON_DPAD_RIGHT], ["reload", JOY_BUTTON_X], ["roll", JOY_BUTTON_B], ["sprint", JOY_BUTTON_LEFT_STICK], ["phone", JOY_BUTTON_DPAD_UP], ["map", JOY_BUTTON_BACK], ["pause", JOY_BUTTON_START], ["next_weapon", JOY_BUTTON_RIGHT_SHOULDER], ["prev_weapon", JOY_BUTTON_LEFT_SHOULDER], ["eat", JOY_BUTTON_DPAD_DOWN], ["horn", JOY_BUTTON_LEFT_STICK], ["radio", JOY_BUTTON_DPAD_LEFT], ["yes", JOY_BUTTON_A], ["skip", JOY_BUTTON_A]]:
		var e := InputEventJoypadButton.new()
		e.button_index = j[1]
		InputMap.action_add_event(j[0], e)
	for a: Array in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["forward", JOY_AXIS_LEFT_Y, -1.0], ["back", JOY_AXIS_LEFT_Y, 1.0], ["attack", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["aim", JOY_AXIS_TRIGGER_LEFT, 1.0]]:
		var e := InputEventJoypadMotion.new()
		e.axis = a[1]
		e.axis_value = a[2]
		InputMap.action_add_event(a[0], e)

# ---- playing -----------------------------------------------------------------
func frozen() -> bool:
	return paused or not playing or hud.modal() or film.on

func start(cont: bool) -> void:
	st = fresh()
	if cont and FileAccess.file_exists(SAVE):
		var s: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if s is Dictionary:
			st.merge(s, true)
	hud.fade(1.0, 0.3)
	await get_tree().create_timer(0.35).timeout
	player.visible = true
	player.mode = "foot"
	player.set_body(st.body, look())
	player.owned = {}
	for w: String in st.weapons:
		player.owned[w] = true
	player.owned["fist"] = true
	player.ammo = st.ammo
	player.hp = maxf(40.0, st.hp)
	sky.hour = st.hour
	sky.day = int(st.day)
	var p: Vector3
	if (st.pos as Array).size() == 3:
		p = Vector3(st.pos[0], st.pos[1], st.pos[2])
	else:
		p = story.home()
	sky.place = world.city_name(p)
	sky.set_weather(sky.pick() if cont else "fog", true)
	await go(p, st.yaw)
	playing = true
	hud.play()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for c: Dictionary in st.cars:
		_own_car(c)
	hud.fade(0.0, 0.8)
	story.resume(cont)

## Moves the player anywhere on the map and waits until the ground there exists.
## The world loads around `p` meanwhile, not around the player, who is still in the old place.
func go(p: Vector3, y := 0.0) -> void:
	going = true
	world.focus = p
	player.set_physics_process(false)
	crowd.clear()
	for c: Car in traffic.all.duplicate():
		if not c.owned and not c.has_meta("keep") and c != player.car:
			traffic.drop(c)
	var t := 0.0
	while not world.settled() and t < 20.0:
		world.stream(true)
		await get_tree().process_frame
		t += get_process_delta_time()
	world.landmarks()
	p.y = world.ground_y(p)
	if player.car:
		player.car.place(p, y)
		player.global_position = p
	else:
		player.teleport(p, y)
	going = false
	player.set_physics_process(true)
	_edge.clear()
	# the street is already alive when you get there
	for f: Object in [crowd, traffic]:
		f.fresh = true
		for i in 60:
			f._fill(p)
		f.fresh = false

func save() -> void:
	if not playing or story.no_save():
		return
	var p := player.pos()
	st.pos = [p.x, p.y, p.z]
	st.yaw = player.yaw
	st.hp = player.hp
	st.hour = sky.hour
	st.day = sky.day
	st.weapons = player.owned.duplicate()
	st.ammo = player.ammo
	st.cars = []
	for c in garage:
		if is_instance_valid(c) and not c.wreck:
			var a := c.global_position
			st.cars.append({"id": c.id, "col": c.color.to_html(false) if c.color is Color else c.color, "p": [a.x, a.y, a.z], "y": atan2(c.fwd().x, c.fwd().z), "hp": c.health, "up": c.up})
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(st))

func _own_car(d: Dictionary) -> Car:
	var c := Car.make(d.id, d.get("col"))
	c.owned = true
	c.parked = true
	c.health = d.get("hp", 100.0)
	c.up = int(d.get("up", 0))
	c.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	c.freeze = true
	var p := Vector3(d.p[0], d.p[1], d.p[2])
	p.y = world.ground_y(p)
	traffic.clear_at(p, 7.0)
	c.place(p, d.y)
	traffic.add(c)
	garage.append(c)
	return c

func give_car(id: String, col: Variant, p: Vector3, y: float) -> Car:
	return _own_car({"id": id, "col": col, "p": [p.x, p.y, p.z], "y": y})

func pay(n: int, why := "") -> void:
	st.money = int(st.money) + n
	if n > 0:
		st.stats.earned = int(st.stats.earned) + n
	hud.money(n, why)
	snd.ui("cash_pick_1", -10)

func afford(n: int) -> bool:
	if int(st.money) < n:
		hud.note("You need Rs %s" % commas(n))
		snd.ui("switch_1")
		return false
	return true

static func commas(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	while s.length() > 3:
		o = "," + s.right(3) + o
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + o

func edge(e: int) -> Dictionary:
	if not _edge.has(e):
		if _edge.size() > 4000:
			_edge.clear()
		_edge[e] = world.core.edge_info(e)
	return _edge[e]

## 0 road or pavement, 1 dirt and grass, 2 water
func surface_kind(p: Vector3) -> int:
	return 1 if int(world.core.surface(p.x, p.z).get("k", 0)) == 2 else 0

func floor_y(p: Vector3) -> float:
	_q.from = p
	_q.to = p - Vector3(0, 30, 0)
	_q.collision_mask = 1
	var h := get_world_3d().direct_space_state.intersect_ray(_q)
	return world.ground_y(p) if h.is_empty() else h.position.y

func on_screen(p: Vector3) -> bool:
	if not cam.is_position_in_frustum(p + Vector3(0, 1, 0)):
		return false
	var c := cam.global_position
	return world.core.clear_line(c.x, c.z, p.x, p.z)

func safe_spot(p: Vector3) -> Vector3:
	var s := world.core.spot(p.x, p.z, 5, 5.0)
	return (s.pos as Vector3) if s.has("pos") else p

func seat(n: Person, c: Car, k: int) -> void:
	var pose := "drive" if k == 0 else "sit"
	var p := c.seat()
	if c.bike:
		pose = c.spec.bike[2] if k == 0 else "sit"
		if k > 0:
			p.z -= 0.42
			p.y += 0.06
	n.transform = Transform3D.IDENTITY
	n.play(pose, 0.0)
	n.ap.advance(0.0)
	n.skel.force_update_all_bone_transforms()
	var hip := n.skel.get_bone_global_pose(0).origin
	if c.bike:
		n.position = p - Vector3(hip.x, hip.y - 0.07, hip.z)
	else:
		if k in [1, 3]:
			p.x = -p.x
		if k > 1:
			p.z -= 0.85
		p.y = {"truck": 1.35, "bus": 0.95, "rickshaw": 0.62, "suzuki-carry": 0.78, "toyota-hilux": 0.82, "toyota-land-cruiser": 0.88, "mercedes-gclass": 0.95}.get(c.id, 0.42 + (c.half.y - 1.3) * 0.5) as float
		if c.id == "rickshaw" and k == 0:
			p.x = 0.0
			p.z = 0.25
		n.position = p - hip + Vector3(0, 0.04, 0)
		# tall drivers sink into low cars instead of looking out through the roof
		var top := n.position.y + n.skel.get_bone_global_pose(n.skel.find_bone("Head")).origin.y + 0.2
		if c.id != "rickshaw":
			n.position.y -= clampf(top - (c.half.y - 0.05), 0.0, 0.3)
	if n is Npc:
		n.set_far(true)
		n.set_process(false)
		n.reset_physics_interpolation()

func board(n: Npc, c: Car) -> void:
	n.get_parent().remove_child(n)
	n.car = c
	c.riders.append(n)
	c.root.add_child(n)
	var k := c.riders.size() if c == player.car else c.riders.size() - 1
	seat(n, c, k)

func use_vehicle() -> void:
	var best: Car = null
	var bd := 4.6
	for c in traffic.all:
		if c.wreck:
			continue
		var d := c.global_position.distance_to(player.global_position) - c.half.z * 0.5
		if d < bd and c.linear_velocity.length() < 7.0:
			bd = d
			best = c
	if best == null:
		return
	if story.block_car(best):
		return
	take(best)

func take(c: Car) -> void:
	var was := c.driver
	if was is Npc and not (was as Npc).dead:
		var n: Npc = was
		c.riders.erase(n)
		if not n.keep:
			traffic.rigid(c)
			n.leave_car()
			voices.bark(n, "robbed")
			if randf() < n.brave * 0.6:
				n.attack(player)
			else:
				n.flee(player.global_position)
			law.crime("theft", player.global_position)
	for r in c.riders.duplicate():
		if is_instance_valid(r) and r is Npc and not (r as Npc).keep:
			c.riders.erase(r)
			(r as Npc).leave_car()
			(r as Npc).flee(player.global_position)
	c.ai = null
	# street cars use a light model until someone gets in
	if ResourceLoader.exists(Car.path_of(c.id, false)) and Car.path_of(c.id, false) != Car.path_of(c.id, true) and not c.owned and not c.has_meta("full"):
		var f := Car.make(c.id, c.color)
		f.set_meta("full", true)
		f.health = c.health
		var t := c.global_transform
		var v := c.linear_velocity
		traffic.drop(c)
		traffic.add(f)
		f.global_transform = t
		f.reset_physics_interpolation()
		f.linear_velocity = v
		c = f
	traffic.rigid(c)
	player.enter_car(c)

func use() -> void:
	if player.car == null and film.near_talk():
		return
	if story.use():
		return
	if shops.use():
		return

func eat_best() -> void:
	shops.eat_best()

# ---- harm --------------------------------------------------------------------
func bullet(o: Vector3, d: Vector3, r: float, dmg: float, by: Object, muzzle: Vector3) -> void:
	_q.from = o
	_q.to = o + d * r
	_q.collision_mask = 1 | 2 | (4 if by != player else 0)
	var ex: Array[RID] = []
	if by == player and player.car:
		ex.append(player.car.get_rid())
	_q.exclude = ex
	var h := get_world_3d().direct_space_state.intersect_ray(_q)
	_q.exclude = []
	var far := r if h.is_empty() else o.distance_to(h.position)
	var end := o + d * far
	var n := crowd.ray(o, d, far, by)
	if n.size():
		var v: Npc = n[0]
		end = n[2]
		var hd := end.y - v.global_position.y > 1.5
		v.hurt(dmg * (2.6 if hd else 1.0), by if by is Player else null, end, d * 2.2)
		snd.at("imp_body", end, -4)
		if by == player:
			hud.hit(v.dead)
			law.crime("kill" if v.dead else "assault", v.global_position)
			if v.dead:
				st.stats.kills = int(st.stats.kills) + 1
	elif not h.is_empty():
		var c: Object = h.collider
		if c == player:
			player.damage(dmg, o, "shot")
		elif c is Car:
			var k: Car = c
			traffic.rigid(k)
			k.hurt(dmg * 0.32)
			k.apply_impulse(d * dmg * 3.0, end - k.global_position)
			snd.at("imp_met", end, -5)
			Fx.sparks(self, end, 6)
			if k == player.car and by != player:
				player.damage(dmg * 0.4, o, "shot")
			elif k.driver is Npc and randf() < 0.35:
				(k.driver as Npc).hurt(dmg, by if by is Player else null, k.global_position + Vector3(0, 1.2, 0))
		else:
			Fx.dust(self, end)
			snd.at("imp_con" if randf() < 0.7 else "ric", end, -9)
	tracer(muzzle, end)

func tracer(a: Vector3, b: Vector3) -> void:
	var m := MeshInstance3D.new()
	var bx := BoxMesh.new()
	var l := minf(a.distance_to(b), 14.0)
	bx.size = Vector3(0.02, 0.02, l)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(4, 3, 1.4)
	bx.material = mt
	m.mesh = bx
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	if a.distance_to(b) > 0.2:
		m.look_at_from_position(a.lerp(b, 0.5 if l < 14.0 else 0.3), b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
	var f := OmniLight3D.new()
	f.light_color = Color(1, 0.75, 0.4)
	f.light_energy = 4.0
	f.omni_range = 7.0
	add_child(f)
	f.global_position = a
	get_tree().create_timer(0.045).timeout.connect(func() -> void:
		m.queue_free()
		f.queue_free())

func punch(by: Object, o: Vector3, f: Vector3, r: float, dmg: float) -> void:
	if by == player:
		var n := crowd.nearest(o - Vector3(0, 1, 0), r, f)
		if n:
			snd.at("bathit" if player.weapon == "bat" else ("knife" if player.weapon == "knife" else "punch"), n.global_position, 0)
			n.hurt(dmg, player, n.global_position + Vector3(0, 1.45, 0), f * 2.0 + Vector3(0, 0.4, 0))
			hud.hit(n.dead)
			law.crime("kill" if n.dead else "assault", n.global_position)
			player.shake = 0.12
		else:
			for c in traffic.all:
				if c.global_position.distance_to(o) < c.half.z + 0.6 and c != player.car:
					traffic.rigid(c)
					c.hurt(dmg * 0.12)
					c.apply_impulse(f * dmg * 9.0, o - c.global_position)
					snd.at("crash_light", o, -8)
					break
	else:
		var t: Object = (by as Npc).foe
		if t is Player and player.global_position.distance_to(o - Vector3(0, 1, 0)) < r + 0.2 and not player._swing.has("roll"):
			snd.at("punch", o, -2)
			player.damage(dmg, o, "beaten")
		elif t is Npc and is_instance_valid(t) and (t as Npc).global_position.distance_to(o) < r + 1.3:
			(t as Npc).hurt(dmg, null, (t as Npc).global_position + Vector3(0, 1.4, 0), f)
			snd.at("punch", o, -4)

func blast(p: Vector3) -> void:
	snd.at("boom", p, 8, 1.0, 500.0)
	law.crime("blast", p)
	var d := player.pos().distance_to(p)
	if d < 9.0:
		player.damage(130.0 * (1.0 - d / 9.0), p, "blown up")
	player.shake = maxf(player.shake, clampf(1.0 - d / 60.0, 0, 1) * 0.7)
	for n: Npc in crowd.all.duplicate():
		var e := n.global_position.distance_to(p)
		if e < 9.0 and not n.car:
			n.hurt(160.0 * (1.0 - e / 9.0), null, n.global_position + Vector3(0, 1, 0), (n.global_position - p).normalized() * 6.0 + Vector3(0, 4, 0))
	for c in traffic.all:
		var e := c.global_position.distance_to(p)
		if e > 0.5 and e < 8.0:
			traffic.rigid(c)
			c.apply_impulse(((c.global_position - p).normalized() + Vector3(0, 0.7, 0)) * c.mass * 5.0 * (1.0 - e / 8.0), Vector3(randf() - 0.5, 0, randf() - 0.5))
			if not c.wreck:
				c.hurt(90.0 * (1.0 - e / 8.0))

func hospital(p: Vector3) -> Vector3:
	return shops.nearest("clinic", p)

func wasted(why: String) -> void:
	st.stats.wasted = int(st.stats.wasted) + 1
	Engine.time_scale = 0.35
	hud.banner("DEAD", why)
	await get_tree().create_timer(3.2, true, false, true).timeout
	Engine.time_scale = 1.0
	hud.fade(1.0, 0.6)
	await get_tree().create_timer(0.8).timeout
	law.clear()
	var bill := mini(int(st.money) / 10, 8000)
	st.money = int(st.money) - bill
	story.fail("You died")
	sky.skip(5.0)
	var h := hospital(player.global_position)
	await go(h)
	player.revive(h)
	hud.banner("", "")
	hud.fade(0.0, 0.8)
	hud.note("The clinic kept Rs %s" % commas(bill) if bill > 0 else "The doctor asked for nothing. You had nothing.")
	save()

func busted() -> void:
	if player.mode in ["dead", "scene"]:
		return
	st.stats.busted = int(st.stats.busted) + 1
	if player.car:
		player.leave(true)
	player.mode = "scene"
	player.body.play("cower")
	hud.banner("ARRESTED", "")
	await get_tree().create_timer(2.6).timeout
	hud.fade(1.0, 0.6)
	await get_tree().create_timer(0.8).timeout
	law.clear()
	var bribe := mini(int(st.money) / 6, 15000)
	st.money = int(st.money) - bribe
	for w: String in player.owned.keys():
		if w != "fist":
			player.owned.erase(w)
	player.weapon = "fist"
	player.body.hold("")
	story.fail("You were arrested")
	sky.skip(9.0)
	var h := shops.nearest("police", player.global_position)
	await go(h)
	player.mode = "foot"
	player.body.play("idle")
	hud.banner("", "")
	hud.fade(0.0, 0.8)
	hud.note("They took your weapons and Rs %s" % commas(bribe))
	save()

# ---- per frame ---------------------------------------------------------------
func _unhandled_input(e: InputEvent) -> void:
	if not playing:
		return
	if e.is_action_pressed("pause"):
		hud.pause()
	elif frozen():
		return
	elif e.is_action_pressed("phone"):
		hud.phone()
	elif e.is_action_pressed("map"):
		hud.bigmap()
	elif e.is_action_pressed("radio") and player.car:
		snd.tune(snd.station + 1)
	elif e.is_action_pressed("horn") and player.car:
		snd.at("horn_bike" if player.car.bike else "horn_car", player.pos(), -2)
		for c in traffic.all:
			if c.ai and (c.ai as Traffic.Ai).kind == "lane" and c.global_position.distance_to(player.pos()) < 20.0:
				(c.ai as Traffic.Ai).want = minf(1.3, (c.ai as Traffic.Ai).want + 0.1)

func _physics_process(dt: float) -> void:
	if frozen():
		return
	now += dt
	st.stats.km = float(st.stats.km) + player.vel().length() * dt / 1000.0
	player.hp = minf(player.hp, 100.0)

func _process(dt: float) -> void:
	if world.core == null or not world.ready_:
		return
	var eye := cam.global_position
	if playing:
		if not film.on and not going:
			world.focus = player.pos() + player.vel() * 1.6
		var c := world.city_name(player.pos())
		sky.enter(c)
	if not paused:
		sky.tick(dt if playing else 0.0, eye)
	_lt -= dt
	if _lt <= 0.0:
		_lt = 0.3
		world.landmarks()
		_lamps(eye)
		var dark := sky.night > 0.35
		for c in traffic.all:
			if c.lights != (dark and (c.engine_on or c == player.car)):
				c.headlights(dark and c.engine_on, c == player.car)

func _lamps(eye: Vector3) -> void:
	var l: Array = []
	if sky.night > 0.2:
		var k := world.key_at(eye)
		for x in range(-1, 2):
			for z in range(-1, 2):
				var a: PackedFloat32Array = world.lamps.get(k + Vector2i(x, z), PackedFloat32Array())
				for n in range(0, a.size(), 3):
					var p := Vector3(a[n], a[n + 1], a[n + 2])
					var f := (p - eye).dot(-cam.global_basis.z)
					l.append([p.distance_squared_to(eye) * (1.0 if f > -4.0 else 4.0), p])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for n in lampl.size():
		var on := n < l.size() and n < nlamps
		lampl[n].visible = on
		if on:
			lampl[n].position = l[n][1] - Vector3(0, 0.35, 0)
			lampl[n].light_energy = 3.4 * smoothstep(0.2, 0.7, sky.night)

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST:
		save()
	elif w == NOTIFICATION_APPLICATION_FOCUS_OUT and playing and not film.on and hud and not hud.modal() and not paused and OS.get_cmdline_user_args().is_empty():
		hud.pause()
