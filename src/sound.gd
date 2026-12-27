class_name Snd extends Node3D
## Every noise in the game. Engines are real recordings cross-faded by revs.

const ALIAS := {"kerb_1": "tyre_a", "cloth_1": "switch", "dry": "dry", "horn_bike": "horn_bike"}
const EV := {"step": "step_asp_w"}
var g: Game
var _c := {}
var _pool: Array[AudioStreamPlayer3D] = []
var _pi := 0
var _ui: Array[AudioStreamPlayer] = []
var _ui_i := 0
var _names := {}
var _eng: Array = []          ## [player, rpm, level]
var _car: Car
var _loops := {}
var radio := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var station := 0
const STATIONS := ["Radio off", "Chakkar FM", "Raat 98", "Lofi Adda", "Piano Hip Hop"]
const TRACKS := ["", "mystery_go_brrrr", "funky_lofi_jam", "chill_lofi", "piano_hip_hop"]

func _init() -> void:
	for b in ["Voice", "Sfx", "Engine", "Music", "World"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, lim)
	for i in 28:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Sfx"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_pool.append(p)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_ui.append(p)
	radio.bus = "Music"
	music.bus = "Music"
	add_child(radio)
	add_child(music)

func stream(n: String) -> AudioStream:
	if not _c.has(n):
		var s: AudioStream = null
		for d in ["fx", "eng", "radio"]:
			var p := "res://assets/audio/%s/%s.mp3" % [d, n]
			if ResourceLoader.exists(p):
				s = load(p)
				break
		if s == null and ResourceLoader.exists("res://assets/audio/%s.mp3" % n):
			s = load("res://assets/audio/%s.mp3" % n)
		_c[n] = s
	return _c[n]

## "pistol" plays one of pistol_1, pistol_2, pistol_3.
func pick(n: String) -> AudioStream:
	n = ALIAS.get(n, n)
	if n.begins_with("step_") and n.length() < 7:
		n = "step_asp_w_" + n.substr(5) if g.surface_kind(g.player.global_position) == 0 else "step_grass_w_%d" % randi_range(1, 3)
	var s := stream(n)
	if s:
		return s
	if not _names.has(n):
		var l: Array = []
		for i in range(1, 7):
			var q := stream("%s_%d" % [n, i])
			if q:
				l.append(q)
		_names[n] = l
	return (_names[n] as Array).pick_random() if (_names[n] as Array).size() else null

func at(n: String, p: Vector3, db := 0.0, pitch := 1.0, far := 90.0) -> void:
	var s := pick(n)
	if s == null:
		return
	var a := _pool[_pi]
	_pi = (_pi + 1) % _pool.size()
	a.stream = s
	a.global_position = p
	a.volume_db = db
	a.pitch_scale = pitch * randf_range(0.96, 1.04)
	a.max_distance = far
	a.unit_size = 9.0 if far > 100 else 6.0
	a.play()

func ui(n: String, db := -6.0) -> void:
	var s := pick(n)
	if s == null:
		return
	var a := _ui[_ui_i]
	_ui_i = (_ui_i + 1) % _ui.size()
	a.stream = s
	a.volume_db = db
	a.play()

func _loop(n: String, bus := "World") -> AudioStreamPlayer:
	if not _loops.has(n):
		var p := AudioStreamPlayer.new()
		var s := stream(n)
		if s:
			s = s.duplicate()
			(s as AudioStreamMP3).loop = true
		p.stream = s
		p.bus = bus
		p.volume_db = -60
		add_child(p)
		p.play()
		_loops[n] = p
	return _loops[n]

func level(n: String, v: float, dt: float, pitch := 1.0, bus := "World") -> void:
	var p := _loop(n, bus)
	var k := lerpf(db_to_linear(p.volume_db), v, 1.0 - exp(-dt * 7.0))
	p.volume_db = linear_to_db(maxf(0.0005, k))
	p.pitch_scale = pitch
	if k < 0.002 and v <= 0.0:
		p.stream_paused = true
	else:
		p.stream_paused = false

func engine(c: Car) -> void:
	for e: Array in _eng:
		e[0].queue_free()
	_eng.clear()
	_car = c
	var b := AudioServer.get_bus_index("Engine")
	while AudioServer.get_bus_effect_count(b):
		AudioServer.remove_bus_effect(b, 0)
	if c == null:
		radio.stop()
		return
	var v: Dictionary = g.data.voice.get(c.id, g.data.voice["toyota-corolla"])
	if c.id == "rickshaw":
		v = {"L": [["g_moto_idle", 1340, 0.9], ["honda70", 2885, 0.9]], "eq": []}
	elif c.id in ["truck", "bus"]:
		v = {"L": [["g_bus_idle", 700, 1.0], ["g_bus_low", 1300, 1.0], ["g_bus_mid", 2100, 1.0]], "eq": []}
	for l: Array in v.L:
		var n: String = (l[0] as String).get_file()
		var s := stream(n)
		if s == null:
			continue
		s = s.duplicate()
		(s as AudioStreamMP3).loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = "Engine"
		p.volume_db = -60
		add_child(p)
		p.play(randf() * 0.4)
		_eng.append([p, float(l[1]), float(l[2])])
	for q: Array in v.get("eq", []):
		var f: AudioEffectFilter
		if q[0] == "lowshelf":
			f = AudioEffectLowShelfFilter.new()
			f.gain = db_to_linear(q[3])
		elif q[0] == "highshelf":
			f = AudioEffectHighShelfFilter.new()
			f.gain = db_to_linear(q[3])
		else:
			continue
		f.cutoff_hz = q[1]
		AudioServer.add_bus_effect(b, f)
	ui("eng_start_1", -9)
	tune(station, true)

func tune(i: int, quiet := false) -> void:
	station = posmod(i, STATIONS.size())
	radio.stop()
	if station > 0:
		radio.stream = stream(TRACKS[station])
		radio.volume_db = -15
		radio.play(randf() * 40.0)
	if not quiet:
		g.hud.note(STATIONS[station])

func _process(dt: float) -> void:
	if g == null or g.player == null:
		return
	var frozen := g.frozen()
	if _car and is_instance_valid(_car) and _eng.size():
		var r := _car.rpm
		var red: float = _car.spec.red
		var on := 1.0 if _car.engine_on and not frozen else 0.0
		var load_ := 0.42 + 0.58 * maxf(_car.thr if _car.gear > 0 else _car.brk, 0.0)
		for i in _eng.size():
			var c: float = _eng[i][1]
			var w := 1.0
			if i > 0 and r < c:
				w = clampf(inverse_lerp(log(_eng[i - 1][1]), log(c), log(maxf(r, 200.0))), 0, 1)
			elif i < _eng.size() - 1 and r > c:
				w = 1.0 - clampf(inverse_lerp(log(c), log(_eng[i + 1][1]), log(r)), 0, 1)
			var p: AudioStreamPlayer = _eng[i][0]
			p.volume_db = linear_to_db(maxf(0.0005, sin(w * PI * 0.5) * _eng[i][2] * load_ * on * (0.35 + 0.35 * r / red)))
			p.pitch_scale = clampf(r / c, 0.4, 2.2)
	var c := g.player.car
	var sp := c.linear_velocity.length() if c else 0.0
	level("tire_skid_loop", clampf(c.slip, 0, 1) * 0.5 if c and c.grounded and sp > 2.0 else 0.0, dt, 0.85 + sp * 0.006, "Sfx")
	level("gravel", minf(0.35, sp * 0.02) if c and c.grounded and g.surface_kind(c.global_position) == 1 else 0.0, dt, 1.0, "Sfx")
	level("amb_rain", g.sky.cur.rain * (0.32 if c else 0.5), dt)
	var city := g.world.city_name(g.player.pos())
	var day := 1.0 - g.sky.night
	level("amb_ct_market", 0.16 * day if city != "" and not c and g.world.defs[city].get("pk", 0) == 1 else 0.0, dt)
	level("amb_street_day", (0.12 + 0.1 * day) if city != "" else 0.02, dt)
	level("amb_night_insects", 0.16 * g.sky.night if (city == "" or g.world.defs[city].get("pk", 0) == 1) and g.sky.snow < 0.5 else 0.0, dt)
	var near := 1e9
	for u in g.law.units:
		if is_instance_valid(u) and u.siren:
			near = minf(near, u.global_position.distance_to(g.player.pos()))
	level("siren_wail", clampf(1.0 - near / 260.0, 0, 1) * 0.4, dt)
	if radio.playing:
		radio.stream_paused = frozen
