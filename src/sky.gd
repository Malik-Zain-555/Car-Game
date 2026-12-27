class_name SkyTime extends Node3D
## Clock, sun, moon, sky colours and weather. One game minute is two real seconds, so a day takes 48 minutes.

signal thunder(power: float)
const W := {
	"clear": {"cov": 0.24, "sun": 1.0, "haze": 1.0, "wet": 0.0, "rain": 0.0, "snow": 0.0, "wind": 0.3}, "cloudy": {"cov": 0.7, "sun": 0.45, "haze": 1.6, "wet": 0.0, "rain": 0.0, "snow": 0.0, "wind": 0.5},
	"rain": {"cov": 0.93, "sun": 0.14, "haze": 3.0, "wet": 1.0, "rain": 0.6, "snow": 0.0, "wind": 0.6}, "storm": {"cov": 1.0, "sun": 0.07, "haze": 4.0, "wet": 1.0, "rain": 1.0, "snow": 0.0, "wind": 1.0},
	"fog": {"cov": 0.65, "sun": 0.3, "haze": 13.0, "wet": 0.3, "rain": 0.0, "snow": 0.0, "wind": 0.05}, "snow": {"cov": 0.9, "sun": 0.25, "haze": 4.5, "wet": 0.15, "rain": 0.0, "snow": 1.0, "wind": 0.4},
	"dust": {"cov": 0.4, "sun": 0.5, "haze": 11.0, "wet": 0.0, "rain": 0.0, "snow": 0.0, "wind": 1.0}}
## Typical weather of each place, as weights, and haze in the air on a clear day.
const CLIMATE := {
	"chakwal": [{"clear": 6, "cloudy": 3, "rain": 1, "fog": 1}, 0.9], "islamabad": [{"clear": 4, "cloudy": 3, "rain": 3, "storm": 1}, 0.8], "lahore": [{"clear": 4, "cloudy": 2, "fog": 4, "rain": 1}, 2.4],
	"faisalabad": [{"clear": 4, "cloudy": 2, "fog": 3, "dust": 1}, 2.2], "karachi": [{"clear": 6, "cloudy": 3, "dust": 1, "rain": 1}, 1.5], "hunza": [{"clear": 4, "cloudy": 3, "snow": 4}, 0.4],
	"dubai": [{"clear": 9, "dust": 2, "cloudy": 1}, 1.6], "london": [{"cloudy": 5, "rain": 5, "clear": 2, "fog": 2}, 1.6], "paris": [{"cloudy": 4, "clear": 4, "rain": 3}, 1.1],
	"newyork": [{"clear": 4, "cloudy": 3, "snow": 3, "rain": 2}, 1.0], "tokyo": [{"clear": 4, "cloudy": 3, "rain": 4}, 1.1], "": [{"clear": 6, "cloudy": 3, "rain": 1}, 1.0]}
const SEASON := {"islamabad": Vector3(0, 0.55, 0), "hunza": Vector3(0, 0.95, 0), "london": Vector3(0, 0.7, 0), "paris": Vector3(0, 0.85, 0), "newyork": Vector3(0, 0.8, 0), "tokyo": Vector3(0, 0.75, 0), "chakwal": Vector3(0, 0.15, 0)}

var day := 1
var hour := 5.4
var speed := 1.0 / 120.0  ## game hours per real second
var place := "chakwal"
var now := "clear"
var next_change := 200.0
var locked := ""       ## a scene or mission can hold the weather
var cur: Dictionary = (W.clear as Dictionary).duplicate()
var night := 0.0
var wet := 0.0
var snow := 0.0
var haze := 1.0
var season := Vector3.ZERO
var env := Environment.new()
var sun := DirectionalLight3D.new()
var moon := DirectionalLight3D.new()
var sm := ShaderMaterial.new()
var rain := GPUParticles3D.new()
var flakes := GPUParticles3D.new()
var flash := 0.0
var _bolt := 9.0
var _ct := 0.0
var _rad := 0.0
var rng := RandomNumberGenerator.new()

func _init() -> void:
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sm.shader = load("res://shaders/sky.gdshader")
	sm.set_shader_parameter("nz", load("res://assets/tex/noise.png"))
	var sky := Sky.new()
	sky.sky_material = sm
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.55
	env.fog_sun_scatter = 0.15
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	for l: DirectionalLight3D in [sun, moon]:
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		l.directional_shadow_max_distance = 220.0
		l.directional_shadow_blend_splits = true
		l.shadow_bias = 0.06
		l.shadow_normal_bias = 3.2
		l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		add_child(l)
	sun.shadow_enabled = true
	moon.shadow_enabled = false
	moon.light_color = Color(0.62, 0.74, 1.0)
	_fall(rain, 2600, Vector2(0.012, 0.75), Color(0.75, 0.82, 0.9, 0.28), 17.0, 1.1)
	_fall(flakes, 2200, Vector2(0.045, 0.045), Color(0.95, 0.97, 1.0, 0.9), 1.7, 8.0)

func _fall(p: GPUParticles3D, n: int, sz: Vector2, c: Color, v: float, life: float) -> void:
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(22, 1, 22)
	m.direction = Vector3(0.05, -1, 0.03)
	m.spread = 3.0 if v > 5 else 25.0
	m.initial_velocity_min = v * 0.9
	m.initial_velocity_max = v * 1.15
	m.gravity = Vector3.ZERO
	p.process_material = m
	var q := QuadMesh.new()
	q.size = sz
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = c
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if v > 5 else BaseMaterial3D.BILLBOARD_ENABLED
	q.material = mt
	p.draw_pass_1 = q
	p.emitting = false
	p.visible = false
	add_child(p)

func set_weather(w: String, instant := false) -> void:
	now = w
	if instant:
		cur = (W[w] as Dictionary).duplicate()
		wet = cur.wet
		snow = 1.0 if cur.snow > 0.5 else (0.45 if place == "hunza" else 0.0)
		haze = CLIMATE.get(place, CLIMATE[""])[1]
		season = SEASON.get(place, Vector3.ZERO)

func pick() -> String:
	var t: Dictionary = CLIMATE.get(place, CLIMATE[""])[0]
	var s := 0
	for k: String in t:
		s += t[k]
	var r := rng.randi_range(0, s - 1)
	for k: String in t:
		r -= t[k]
		if r < 0:
			return k
	return "clear"

func enter(id: String) -> void:
	if id == place:
		return
	place = id
	next_change = minf(next_change, 12.0)

func clock() -> String:
	return "%02d:%02d" % [int(hour) % 24, int(fposmod(hour, 1.0) * 60.0)]

func skip(h: float) -> void:
	hour += h
	while hour >= 24.0:
		hour -= 24.0
		day += 1

func tick(dt: float, eye: Vector3) -> void:
	skip(dt * speed)
	next_change -= dt
	if next_change < 0.0:
		next_change = rng.randf_range(240.0, 600.0)
		now = locked if locked != "" else pick()
	elif locked != "":
		now = locked
	var t: Dictionary = W[now]
	for k: String in cur:
		cur[k] = lerpf(cur[k], t[k], 1.0 - exp(-dt * 0.09))
	wet = move_toward(wet, cur.wet, dt * (0.05 if cur.wet > wet else 0.012))
	snow = move_toward(snow, 1.0 if cur.snow > 0.4 else (0.4 if place == "hunza" else 0.0), dt * 0.012)
	haze = lerpf(haze, CLIMATE.get(place, CLIMATE[""])[1], 1.0 - exp(-dt * 0.1))
	season = season.lerp(SEASON.get(place, Vector3.ZERO), 1.0 - exp(-dt * 0.3))
	_ct += dt * (0.4 + cur.wind)
	if cur.rain > 0.8:
		_bolt -= dt
		if _bolt < 0.0:
			_bolt = rng.randf_range(5.0, 16.0)
			flash = 1.0
			thunder.emit(rng.randf())
	flash = maxf(0.0, flash - dt * 4.0)
	apply(eye)

func apply(eye: Vector3) -> void:
	var a := (hour - 6.0) / 12.0 * PI
	var sd := Vector3(cos(a) * 0.92, sin(a) * 0.86 - 0.02, 0.42).normalized()
	var h := sd.y
	var dayl := smoothstep(-0.1, 0.22, h)
	night = 1.0 - smoothstep(-0.06, 0.14, h)
	var gold := smoothstep(-0.16, 0.02, h) * (1.0 - smoothstep(0.08, 0.42, h))
	var gray := smoothstep(0.45, 0.95, cur.cov)
	var dust: float = smoothstep(4.0, 11.0, cur.haze) * (0.8 if cur.wind > 0.7 and cur.rain < 0.1 else 0.0)
	var zen := Color(0.004, 0.007, 0.02).lerp(Color(0.085, 0.22, 0.55), dayl).lerp(Color(0.12, 0.15, 0.34), gold * 0.7)
	var hor := Color(0.012, 0.017, 0.035).lerp(Color(0.5, 0.63, 0.78), dayl).lerp(Color(0.95, 0.45, 0.17), gold * 0.85)
	var g := (0.299 * hor.r + 0.587 * hor.g + 0.114 * hor.b)
	zen = zen.lerp(Color(g, g * 1.03, g * 1.08) * 0.62, gray * 0.92)
	hor = hor.lerp(Color(g, g * 1.02, g * 1.05) * 0.85, gray * 0.85)
	var smog := clampf((haze - 1.0) * 0.28 + dust, 0.0, 0.8)
	hor = hor.lerp(Color(0.72, 0.6, 0.42) * (0.04 + dayl * 0.95), smog)
	zen = zen.lerp(Color(0.55, 0.5, 0.42) * (0.02 + dayl * 0.7), smog * 0.6)
	# city glow against low cloud at night
	hor += Color(0.05, 0.032, 0.014) * night * (0.4 + gray)
	var sunc := Color(1.0, 0.95, 0.87).lerp(Color(1.0, 0.52, 0.2), smoothstep(0.4, 0.02, h))
	var power: float = cur.sun * smoothstep(-0.03, 0.16, h)
	sun.light_color = sunc
	sun.light_energy = 2.5 * power
	sun.visible = sun.light_energy > 0.01
	sun.basis = Basis.looking_at(-sd, Vector3.UP)
	var md := Vector3(-sd.x, absf(sd.y) + 0.35, -sd.z).normalized()
	moon.light_energy = 0.16 * night * (1.0 - gray * 0.7)
	moon.visible = moon.light_energy > 0.01
	moon.basis = Basis.looking_at(-md, Vector3.UP)
	sm.set_shader_parameter("sun", sd)
	sm.set_shader_parameter("zen", zen.linear_to_srgb())
	sm.set_shader_parameter("hor", hor.linear_to_srgb())
	sm.set_shader_parameter("gnd", (hor * 0.5).linear_to_srgb())
	sm.set_shader_parameter("glow", (sunc * (0.25 + gold) * cur.sun).linear_to_srgb())
	sm.set_shader_parameter("sunc", Vector3(sunc.r, sunc.g, sunc.b) * (0.2 + power))
	sm.set_shader_parameter("cover", cur.cov)
	sm.set_shader_parameter("night", night)
	sm.set_shader_parameter("ct", _ct)
	sm.set_shader_parameter("flash", flash)
	env.fog_light_color = hor.linear_to_srgb()
	env.fog_light_energy = 1.0
	env.fog_density = 0.00016 * cur.haze * haze
	env.ambient_light_energy = 1.0 + flash * 3.0 + night * 0.9
	env.ambient_light_sky_contribution = 1.0 - night * 0.45
	env.ambient_light_color = Color(0.2, 0.25, 0.42)
	env.tonemap_exposure = 1.15 + night * 0.35
	env.adjustment_saturation = 1.08 - gray * 0.18
	RenderingServer.global_shader_parameter_set("g_night", night)
	RenderingServer.global_shader_parameter_set("g_wet", wet)
	RenderingServer.global_shader_parameter_set("g_snow", snow)
	RenderingServer.global_shader_parameter_set("g_season", season)
	for q: Array in [[rain, cur.rain, 13.0], [flakes, cur.snow, 9.0]]:
		var p: GPUParticles3D = q[0]
		var on: bool = q[1] > 0.12
		p.visible = on
		p.emitting = on
		p.amount_ratio = clampf(q[1], 0.05, 1.0)
		p.global_position = eye + Vector3(0, q[2], 0)
