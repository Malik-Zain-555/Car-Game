class_name Fx
## Smoke, fire, sparks, blood and blasts.

static func _mat(c: Color, add := false, soft := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if add else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	if soft:
		m.albedo_texture = puff()
	return m

static var _puff: GradientTexture2D
static func puff() -> GradientTexture2D:
	if _puff == null:
		_puff = GradientTexture2D.new()
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		_puff.gradient = g
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(0.5, 0.0)
		_puff.width = 64
		_puff.height = 64
	return _puff

static func emitter(n: int, life: float, size: float, c: Color, v: Vector2, grav: Vector3, spread := 30.0, add := false, grow := 1.0, dir := Vector3.UP) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.direction = dir
	m.spread = spread
	m.initial_velocity_min = v.x
	m.initial_velocity_max = v.y
	m.gravity = grav
	m.scale_min = 0.7
	m.scale_max = 1.3
	var cv := Curve.new()
	cv.max_value = maxf(1.0, grow)
	cv.add_point(Vector2(0, 1.0 if grow <= 1.0 else 0.6))
	cv.add_point(Vector2(1, grow))
	var ct := CurveTexture.new()
	ct.curve = cv
	m.scale_curve = ct
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE)
	gr.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _mat(c, add)
	p.draw_pass_1 = q
	return p

static func smoke(n: Node3D, at: Vector3) -> GPUParticles3D:
	var p := emitter(26, 2.4, 0.9, Color(0.09, 0.09, 0.09, 0.4), Vector2(0.8, 1.6), Vector3(0, 0.7, 0), 18.0, false, 3.0)
	p.position = at
	n.add_child(p)
	return p

static func fire(n: Node3D, at: Vector3) -> GPUParticles3D:
	var p := emitter(34, 0.7, 0.9, Color(1.6, 0.6, 0.12, 0.8), Vector2(1.0, 2.4), Vector3(0, 2, 0), 20.0, true, 0.4)
	p.position = at
	n.add_child(p)
	return p

static func once(n: Node, p: GPUParticles3D, at: Vector3) -> void:
	p.one_shot = true
	p.explosiveness = 0.95
	n.add_child(p)
	p.global_position = at
	p.emitting = true
	n.get_tree().create_timer(p.lifetime + 0.4).timeout.connect(p.queue_free)

static func sparks(n: Node, at: Vector3, k := 14) -> void:
	once(n, emitter(k, 0.5, 0.035, Color(3, 1.8, 0.7), Vector2(2, 7), Vector3(0, -9, 0), 80.0, true, 0.3), at)

static func blood(n: Node, at: Vector3) -> void:
	once(n, emitter(12, 0.45, 0.07, Color(0.3, 0.01, 0.01, 0.9), Vector2(1, 3), Vector3(0, -9, 0), 60.0), at)

static func dust(n: Node, at: Vector3) -> void:
	once(n, emitter(10, 0.8, 0.35, Color(0.55, 0.48, 0.38, 0.4), Vector2(0.6, 2), Vector3(0, -0.6, 0), 50.0, false, 2.2), at)

static func blast(n: Node, at: Vector3) -> void:
	once(n, emitter(46, 0.75, 2.6, Color(2.4, 1.0, 0.25, 0.9), Vector2(3, 10), Vector3(0, 2, 0), 90.0, true, 1.6), at + Vector3(0, 1, 0))
	once(n, emitter(40, 3.6, 3.0, Color(0.06, 0.055, 0.05, 0.75), Vector2(1, 6), Vector3(0, 1.6, 0), 70.0, false, 2.6), at + Vector3(0, 1.5, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.6, 0.25)
	l.light_energy = 14.0
	l.omni_range = 34.0
	n.add_child(l)
	l.global_position = at + Vector3(0, 2.5, 0)
	var t := l.create_tween()
	t.tween_property(l, "light_energy", 0.0, 0.7)
	t.tween_callback(l.queue_free)
	if Game.i:
		Game.i.blast(at)
