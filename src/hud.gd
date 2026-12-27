class_name Hud extends CanvasLayer
## Everything drawn on the glass: map, money, health, words, phone, shops and menus.

const GREEN := Color("#0c2f27")
const GOLD := Color("#f6ac26")
const RED := Color("#dc3a34")
const CREAM := Color("#fbf3e1")
static var _f := {}
var g: Game
var root := Control.new()
var game := Control.new()
var radar: Radar
var moneyl: Label
var delta: Label
var clockl: Label
var goall: Label
var promptl: Label
var notel: Label
var subl: RichTextLabel
var speedl: Label
var gearl: Label
var bigl: Label
var small: Label
var weapl: Label
var starl: Label
var timerl: Label
var fader := ColorRect.new()
var hurtr := TextureRect.new()
var bar_t := ColorRect.new()
var bar_b := ColorRect.new()
var cross: Control
var panel: Control
var _prompts := {}
var _note_t := 0.0
var _sub_t := 0.0
var _title_t := 0.0
var _money := 0.0
var _delta_t := 0.0
var _hurt := 0.0
var _hit := 0.0
var _ban := false
var _barv := 0.0
var _bart := 0.0
var _wsearch := 0.0
var shotmode := false
signal chosen(i: int)

static func font(k := "") -> Font:
	if not _f.has(k):
		var b := {"b": "saira-latin-700-normal", "c": "saira-condensed-latin-700-normal", "cm": "saira-condensed-latin-500-normal"}.get(k, "saira-latin-500-normal") as String
		var n := "res://assets/fonts/%s.woff2" % b
		var f := FontVariation.new()
		var ar: Font = load("res://assets/fonts/NotoKufiArabic.ttf")
		var ur: Font = load("res://assets/fonts/NotoNastaliqUrdu.ttf")
		var jp: Font = load("res://assets/fonts/MochiyPopOne.ttf")
		f.base_font = ur if k == "ur" else (ar if k == "ar" else (jp if k == "ja" else load(n)))
		var fb: Array[Font] = [load("res://assets/fonts/saira-latin-700-normal.woff2"), ar, jp]
		f.fallbacks = fb
		_f[k] = f
	return _f[k]

func lab(p: Control, sz: int, f := "", col := CREAM, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font(f))
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 5)
	l.horizontal_alignment = al
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return l

func _pin(c: Control, ax: float, ay: float, x: float, y: float, w: float, h: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = x
	c.offset_top = y
	c.offset_right = x + w
	c.offset_bottom = y + h

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurtr.texture = _vignette()
	hurtr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hurtr.stretch_mode = TextureRect.STRETCH_SCALE
	hurtr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hurtr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurtr.modulate = Color(1, 1, 1, 0)
	root.add_child(hurtr)
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.visible = false
	radar = Radar.new()
	radar.h = self
	game.add_child(radar)
	_pin(radar, 0, 1, 28, -258, 230, 230)
	moneyl = lab(game, 34, "c", Color("#a8e6a0"), HORIZONTAL_ALIGNMENT_RIGHT)
	_pin(moneyl, 1, 0, -430, 22, 400, 42)
	delta = lab(game, 24, "c", GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_pin(delta, 1, 0, -430, 62, 400, 30)
	clockl = lab(game, 22, "cm", CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	_pin(clockl, 1, 0, -430, 92, 400, 30)
	starl = lab(game, 30, "b", GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_pin(starl, 1, 0, -430, 122, 400, 40)
	weapl = lab(game, 24, "c", CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	_pin(weapl, 1, 0, -430, 164, 400, 34)
	goall = lab(game, 25, "cm", CREAM)
	_pin(goall, 0, 0, 30, 24, 720, 70)
	goall.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	timerl = lab(game, 40, "c", GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_pin(timerl, 0.5, 0, -150, 24, 300, 50)
	promptl = lab(game, 26, "c", CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_pin(promptl, 0.5, 1, -400, -190, 800, 40)
	notel = lab(game, 25, "cm", GOLD)
	_pin(notel, 0, 0, 30, 100, 640, 60)
	speedl = lab(game, 62, "c", CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	_pin(speedl, 1, 1, -330, -116, 220, 76)
	gearl = lab(game, 22, "cm", CREAM)
	_pin(gearl, 1, 1, -102, -92, 90, 60)
	cross = Cross.new()
	(cross as Cross).h = self
	game.add_child(cross)
	_pin(cross, 0.5, 0.5, 0, 0, 0, 0)
	for b: ColorRect in [bar_t, bar_b]:
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(b)
	bar_t.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar_b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fader.color = Color(0, 0, 0, 0)
	fader.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fader)
	subl = RichTextLabel.new()
	subl.bbcode_enabled = true
	subl.fit_content = true
	subl.scroll_active = false
	subl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subl.add_theme_font_override("normal_font", font(""))
	subl.add_theme_font_override("bold_font", font("b"))
	subl.add_theme_font_size_override("normal_font_size", 27)
	subl.add_theme_font_size_override("bold_font_size", 27)
	subl.add_theme_constant_override("outline_size", 8)
	subl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	root.add_child(subl)
	_pin(subl, 0.5, 1, -520, -150, 1040, 130)
	bigl = lab(root, 74, "b", CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_pin(bigl, 0.5, 0.5, -700, -90, 1400, 90)
	small = lab(root, 28, "cm", GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_pin(small, 0.5, 0.5, -700, 4, 1400, 40)

func _vignette() -> Texture2D:
	var t := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.6, 0, 0, 0))
	gr.set_color(1, Color(0.65, 0.02, 0.02, 0.85))
	gr.set_offset(0, 0.55)
	t.gradient = gr
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.98)
	return t

# ---- small things ------------------------------------------------------------
func goal(t: String) -> void:
	if goall.text != t:
		goall.text = t

func note(t: String) -> void:
	notel.text = t
	_note_t = 4.5

func card(t: String) -> void:
	small.text = t
	bigl.text = ""
	_title_t = 6.5

func title(a: String, b: String) -> void:
	bigl.text = a
	small.text = b
	_title_t = 4.2

func banner(a: String, b: String) -> void:
	bigl.text = a
	small.text = b
	_ban = a != ""
	_title_t = 99.0 if _ban else 0.0

func prompt(k: String, t: String) -> void:
	if t == "":
		_prompts.erase(k)
	else:
		_prompts[k] = t

func sub(who: String, a: String, b: String, d: float) -> void:
	_sub_t = d
	if a == "" or not g.opt.subs:
		subl.text = ""
		return
	var t := "[center]"
	if who != "":
		t += "[color=#f6ac26][b]%s[/b][/color]   " % who
	t += a
	if b != "":
		t += "\n[font_size=22][color=#d8cfb8]%s[/color][/font_size]" % b
	subl.text = t + "[/center]"

func money(n: int, why: String) -> void:
	delta.text = ("+" if n > 0 else "-") + "Rs " + Game.commas(absi(n)) + ("  " + why if why != "" else "")
	delta.add_theme_color_override("font_color", GOLD if n > 0 else RED)
	_delta_t = 3.5

func wanted(n: int) -> void:
	starl.text = "★".repeat(n)

func search(t: float) -> void:
	_wsearch = t

func hurt(a: float) -> void:
	_hurt = minf(1.0, _hurt + a * 0.03 + 0.2)

func hit(dead: bool) -> void:
	_hit = 0.3 if dead else 0.14
	(cross as Cross).dead = dead

func timer(t: float) -> void:
	timerl.text = "" if t < 0.0 else "%d:%02d" % [int(t) / 60, int(t) % 60]
	timerl.add_theme_color_override("font_color", RED if t < 10.0 else GOLD)

func flash_weapon() -> void:
	weapl.modulate.a = 1.0

func fade(to: float, d: float) -> void:
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(fader, "color:a", to, d)

func bars(on: bool) -> void:
	_bart = 1.0 if on else 0.0

func modal() -> bool:
	return panel != null

func loading(t: String) -> void:
	fader.color = Color(GREEN, 1.0)
	bigl.text = "CHAKKAR"
	small.text = t
	_title_t = 999.0

func play() -> void:
	close()
	game.visible = true
	bigl.text = ""
	small.text = ""
	_title_t = 0.0
	_ban = false

# ---- panels ------------------------------------------------------------------
func close() -> void:
	if panel:
		panel.queue_free()
		panel = null
	get_tree().paused = false
	g.paused = false
	if g.playing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _box(c: Color, r := 6, pad := 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	return s

func open(w: float, h: float, pause := true, dim := 0.55) -> VBoxContainer:
	if panel:
		panel.queue_free()
	panel = Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(panel)
	var d := ColorRect.new()
	d.color = Color(0.02, 0.05, 0.04, dim)
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(d)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(Color(GREEN, 0.94), 10, 26))
	panel.add_child(p)
	_pin(p, 0.5, 0.5, -w / 2, -h / 2, w, h)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if pause and g.playing:
		get_tree().paused = true
	root.move_child(fader, -1)
	return v

func btn(p: Node, t: String, f: Callable, sub_ := "", right := "", on := true) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", font("c"))
	b.add_theme_font_size_override("font_size", 25)
	b.add_theme_color_override("font_color", CREAM if on else Color(CREAM, 0.4))
	b.add_theme_color_override("font_hover_color", GREEN)
	b.add_theme_color_override("font_focus_color", GREEN)
	b.add_theme_color_override("font_pressed_color", GREEN)
	b.add_theme_stylebox_override("normal", _box(Color(1, 1, 1, 0.05), 5, 10))
	b.add_theme_stylebox_override("hover", _box(GOLD, 5, 10))
	b.add_theme_stylebox_override("focus", _box(GOLD, 5, 10))
	b.add_theme_stylebox_override("pressed", _box(CREAM, 5, 10))
	b.custom_minimum_size = Vector2(0, 52 if sub_ == "" else 60)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(b)
	if sub_ != "" or right != "":
		var l := lab(b, 19, "cm", Color(CREAM, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)
		l.text = right if sub_ == "" else (sub_ + ("     " + right if right != "" else ""))
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.offset_right = -16
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.focus_entered.connect(func() -> void: l.add_theme_color_override("font_color", GREEN))
		b.focus_exited.connect(func() -> void: l.add_theme_color_override("font_color", Color(CREAM, 0.75)))
		b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(func() -> void:
		g.snd.ui("switch_1", -14)
		f.call())
	return b

func _scroll(v: Node) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	v.add_child(s)
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("separation", 5)
	s.add_child(l)
	return l

func _focus(v: Node) -> void:
	for b in v.find_children("*", "Button", true, false):
		(b as Button).grab_focus()
		return

func shop(name_: String, rows: Array, again: Callable) -> void:
	var v := open(860, 640)
	var h := HBoxContainer.new()
	v.add_child(h)
	var a := lab(h, 40, "b", GOLD)
	a.text = name_
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab(h, 32, "c", Color("#a8e6a0")).text = "Rs " + Game.commas(int(g.st.money))
	var l := _scroll(v)
	for r: Array in rows:
		var ok := int(g.st.money) >= int(r[1])
		btn(l, r[0], func() -> void:
			if g.afford(r[1]):
				var was := panel
				(r[3] as Callable).call()
				if panel == was and panel != null:
					again.call(), r[2], "Rs " + Game.commas(r[1]) if int(r[1]) > 0 else "", ok)
	btn(v, "Leave", close)
	_focus(v)

func choice(q: String, a: Array) -> int:
	var v := open(760, 150 + 66 * a.size(), true, 0.35)
	lab(v, 30, "b", GOLD).text = q
	for i in a.size():
		btn(v, a[i], func() -> void: chosen.emit(i))
	_focus(v)
	var k: int = await chosen
	close()
	return k

func epilogue(t: String) -> void:
	bigl.text = ""
	small.text = ""
	var v := open(900, 420, false, 0.0)
	var l := lab(v, 32, "", CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.move_child(panel, -1)
	lab(v, 22, "cm", GOLD, HORIZONTAL_ALIGNMENT_CENTER).text = "CHAKKAR.  The city is still yours to drive."
	await get_tree().create_timer(13.0).timeout
	close()

func menu() -> void:
	fader.color = Color(0, 0, 0, 0)
	bigl.text = ""
	small.text = ""
	_title_t = 0.0
	var v := open(460, 600, false, 0.25)
	var p := v.get_parent() as Control
	_pin(p, 0, 0.5, 90, -300, 460, 600)
	lab(v, 78, "b", GOLD).text = "CHAKKAR"
	var s := lab(v, 23, "cm", CREAM)
	s.text = "Everything has a price."
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 26)
	v.add_child(sp)
	if FileAccess.file_exists(Game.SAVE):
		btn(v, "Continue", func() -> void: _go(true))
		btn(v, "New game", func() -> void: _sure())
	else:
		btn(v, "New game", func() -> void: _go(false))
	btn(v, "Settings", func() -> void: settings(menu))
	btn(v, "Controls", func() -> void: controls(menu))
	btn(v, "Credits", func() -> void: credits(menu))
	btn(v, "Quit", func() -> void: get_tree().quit())
	_focus(v)

func _sure() -> void:
	var v := open(560, 260, false)
	lab(v, 28, "b", GOLD).text = "Start again from nothing?"
	btn(v, "Yes, a new life", func() -> void: _go(false))
	btn(v, "Back", menu)
	_focus(v)

func _go(c: bool) -> void:
	if panel:
		panel.queue_free()
		panel = null
	g.start(c)

func pause() -> void:
	if panel:
		if g.paused:
			close()
		return
	var v := open(520, 560)
	g.paused = true
	lab(v, 44, "b", GOLD).text = "Paused"
	btn(v, "Back to the game", close)
	btn(v, "Map", bigmap)
	btn(v, "Settings", func() -> void: settings(func() -> void:
		close()
		pause()))
	btn(v, "Controls", func() -> void: controls(func() -> void:
		close()
		pause()))
	btn(v, "Save and quit", func() -> void:
		close()
		g.save()
		get_tree().quit())
	_focus(v)

func settings(back: Callable) -> void:
	var v := open(760, 690, true)
	g.paused = g.playing
	lab(v, 40, "b", GOLD).text = "Settings"
	var l := _scroll(v)
	var again := func() -> void: settings(back)
	var cyc := func(t: String, k: String, vals: Array, names: Array, after := Callable()) -> void:
		var i := maxi(0, vals.find(g.opt[k]))
		btn(l, t, func() -> void:
			g.opt[k] = vals[(i + 1) % vals.size()]
			g.save_opt()
			if after.is_valid():
				after.call()
			again.call(), "", names[i])
	if g.opt.quality == "":
		g.opt.quality = g.q
	cyc.call("Picture quality", "quality", ["low", "medium", "high", "ultra"], ["Low, for older laptops", "Medium", "High", "Ultra"], func() -> void: g.quality(g.opt.quality))
	cyc.call("Frame limit", "fps", [30, 60, 120, 0], ["30", "60", "120", "None"])
	cyc.call("Full screen", "full", [true, false], ["On", "Off"])
	cyc.call("Subtitles", "subs", [true, false], ["On", "Off"])
	cyc.call("Subtitle language", "lang", ["local", "en"], ["Spoken language and English", "English only"])
	cyc.call("Master volume", "vol", [1.0, 0.8, 0.6, 0.4, 0.2, 0.0], ["100%", "80%", "60%", "40%", "20%", "Off"])
	cyc.call("Voices", "voice", [1.0, 1.3, 0.7, 0.4], ["100%", "130%", "70%", "40%"])
	cyc.call("Radio", "music", [0.7, 1.0, 0.4, 0.0], ["70%", "100%", "40%", "Off"])
	cyc.call("Mouse speed", "sens", [1.0, 1.4, 1.8, 0.5, 0.75], ["100%", "140%", "180%", "50%", "75%"])
	cyc.call("Invert up and down", "invert", [false, true], ["Off", "On"])
	btn(v, "Back", back)
	_focus(l)

func controls(back: Callable) -> void:
	var v := open(760, 690, true)
	g.paused = g.playing
	lab(v, 40, "b", GOLD).text = "Controls"
	var gr := GridContainer.new()
	gr.columns = 2
	gr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gr.add_theme_constant_override("h_separation", 40)
	gr.add_theme_constant_override("v_separation", 5)
	v.add_child(gr)
	for q: Array in [["W A S D", "Walk, drive"], ["Mouse", "Look around"], ["Shift", "Run"], ["Space", "Jump, handbrake"], ["F", "Get in or out of a vehicle"], ["E", "Talk, use, buy, pick up"], ["Left mouse", "Punch, shoot"], ["Right mouse", "Aim"], ["R", "Reload"], ["Mouse wheel", "Change weapon"], ["Ctrl", "Roll out of the way"], ["Q", "Eat, drink or use first aid"], ["Tab", "Phone: jobs, bag, calls"], ["M", "Map"], ["X, H", "Radio, horn"], ["V", "Camera distance"], ["Enter", "Skip a scene"], ["Esc", "Pause"]]:
		lab(gr, 23, "c", GOLD).text = q[0]
		lab(gr, 23, "cm", CREAM).text = q[1]
	btn(v, "Back", back)
	_focus(v)

func credits(back: Callable) -> void:
	var v := open(900, 690, true)
	lab(v, 40, "b", GOLD).text = "Credits"
	var l := _scroll(v)
	var t := lab(l, 18, "", CREAM)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.text = FileAccess.get_file_as_string("res://assets/credits.txt")
	btn(v, "Back", back)

func phone() -> void:
	var v := open(430, 720)
	var p := v.get_parent() as Control
	_pin(p, 1, 1, -480, -760, 430, 730)
	(p as PanelContainer).add_theme_stylebox_override("panel", _box(Color("#0b1513"), 30, 24))
	var h := HBoxContainer.new()
	v.add_child(h)
	var a := lab(h, 24, "c")
	a.text = g.sky.clock()
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab(h, 20, "cm", GOLD).text = "Day %d  %s" % [g.sky.day, _wname()]
	var l := _scroll(v)
	lab(l, 20, "cm", GOLD).text = "Work"
	if g.story.cur.size() and not g.story.cur.has("id"):
		btn(l, "Stop this job", func() -> void:
			close()
			g.story.quit_job())
	else:
		for j: Array in Story.JOBS:
			btn(l, j[1], func() -> void: g.story.job(j[0]), "")
	lab(l, 20, "cm", GOLD).text = "Bag"
	btn(l, "Eat or heal", func() -> void:
		close()
		g.eat_best(), "", _bag())
	lab(l, 20, "cm", GOLD).text = "Your vehicles"
	for c in g.garage:
		if is_instance_valid(c):
			btn(l, c.spec.name, func() -> void: _fetch(c), "", "Bring it, Rs 500")
	btn(l, "Save the game", func() -> void:
		close()
		g.save()
		note("Saved"))
	btn(v, "Put it away", close)
	_focus(l)

func _bag() -> String:
	var n := 0
	for k: String in g.st.food:
		n += int(g.st.food[k])
	return "%d food, %d first aid" % [n, int(g.st.med)]

func _fetch(c: Car) -> void:
	close()
	if g.player.car or not g.afford(500):
		return
	g.pay(-500)
	var p := g.player.pos()
	var l := g.world.core.spot(p.x, p.z, 5, 5.0)
	c.freeze = true
	c.repair() if c.wreck else null
	c.place(l.pos + Vector3(l.dir.z, 0, -l.dir.x) * 1.8, atan2(l.dir.x, l.dir.z))
	note("Your %s is here" % c.spec.name)

func _wname() -> String:
	return {"clear": "Clear", "cloudy": "Cloudy", "rain": "Rain", "storm": "Storm", "fog": "Fog", "snow": "Snow", "dust": "Dust"}[g.sky.now]

func bigmap() -> void:
	var v := open(1240, 820)
	g.paused = true
	var m := BigMap.new()
	m.h = self
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(m)
	btn(v, "Close", close)

func _input(e: InputEvent) -> void:
	if panel and g.playing and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE, KEY_TAB, KEY_M] and not g.story.busy:
		get_viewport().set_input_as_handled()
		close()

# ---- every frame -------------------------------------------------------------
func _process(dt: float) -> void:
	_note_t -= dt
	notel.modulate.a = clampf(_note_t, 0, 1)
	_sub_t -= dt
	if _sub_t < 0.0 and subl.text != "":
		subl.text = ""
	_title_t -= dt
	var ta := clampf(_title_t, 0, 1)
	bigl.modulate.a = ta
	small.modulate.a = ta
	_barv = move_toward(_barv, _bart, dt * 2.2)
	var vh := root.size.y * 0.115 * smoothstep(0, 1, _barv)
	bar_t.offset_bottom = vh
	bar_b.offset_top = -vh
	subl.offset_top = -150 - vh * 0.75
	subl.offset_bottom = -20 - vh * 0.75
	if g == null or not g.playing:
		return
	game.visible = not g.film.on and not shotmode
	var p := g.player
	_money = lerpf(_money, float(g.st.money), 1.0 - exp(-dt * 8.0))
	moneyl.text = "Rs " + Game.commas(int(round(_money)))
	_delta_t -= dt
	delta.modulate.a = clampf(_delta_t, 0, 1)
	var c := g.world.city_name(p.pos())
	clockl.text = "%s   %s" % [g.world.defs[c].name if c != "" else "On the road", g.sky.clock()]
	starl.modulate.a = 1.0 if _wsearch < 2.0 else 0.45 + 0.45 * sin(Time.get_ticks_msec() * 0.008)
	var w := p.wdef()
	if w.has("gun"):
		var a: Dictionary = p.ammo.get(p.weapon, {"mag": 0, "bag": 0})
		weapl.text = "%s   %d / %d" % [w.n, a.mag, a.bag]
	else:
		weapl.text = w.n if p.weapon != "fist" else ""
	_hurt = maxf(0.0, _hurt - dt * 0.8)
	hurtr.modulate.a = clampf(_hurt + (0.35 + 0.12 * sin(Time.get_ticks_msec() * 0.006) if p.hp < 28.0 else 0.0), 0, 1)
	_hit = maxf(0.0, _hit - dt)
	if p.car:
		speedl.text = str(int(p.car.linear_velocity.length() * 3.6))
		gearl.text = "km/h\n%s" % ("R" if p.car.gear == 0 else str(p.car.gear))
	else:
		speedl.text = ""
		gearl.text = ""
	var t := ""
	for k: String in _prompts:
		t = _prompts[k]
	if t == "" and not p.car and p.mode == "foot":
		for q in g.traffic.all:
			if q.global_position.distance_to(p.global_position) < 3.6 and not q.wreck and q.linear_velocity.length() < 6.0:
				t = "F   %s" % q.spec.name
				break
	promptl.text = t
	cross.queue_redraw()
	radar.queue_redraw()

class Cross extends Control:
	var h: Hud
	var dead := false
	func _draw() -> void:
		var p := h.g.player
		if p.car or not p.is_gun() or not (p.aiming or h.g.now - p.last_shot < 1.0):
			if h._hit > 0.0:
				_x()
			return
		var c := Hud.CREAM
		draw_circle(Vector2.ZERO, 2.0, c)
		var s := 9.0 + p.kick * 260.0 + p.velocity.length() * 1.5
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(d * s, d * (s + 8.0), Color(0, 0, 0, 0.6), 4.0)
			draw_line(d * s, d * (s + 8.0), c, 2.0)
		if h._hit > 0.0:
			_x()
	func _x() -> void:
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(d * 7.0, d * 14.0, Hud.RED if dead else Color.WHITE, 2.5)

class Radar extends Control:
	var h: Hud
	var seg := PackedFloat32Array()
	var at := Vector3.INF
	func _init() -> void:
		clip_contents = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var g := h.g
		var p := g.player.pos()
		var R := size.x * 0.5
		var c := Vector2(R, R)
		var rng := 150.0 + minf(170.0, g.player.vel().length() * 5.0)
		if at == Vector3.INF or at.distance_to(p) > 60.0:
			at = p
			seg = g.world.core.minimap(p.x, p.z, 420.0)
		draw_circle(c, R, Color(0.05, 0.12, 0.1, 0.82))
		var k := (R - 4.0) / rng
		var a := g.player.cyaw
		var ca := cos(a)
		var sa := sin(a)
		var lim := (R - 5.0) * (R - 5.0)
		var tf := func(x: float, z: float) -> Vector2:
			var dx := (x - p.x) * k
			var dz := (z - p.z) * k
			return Vector2(dx * ca - dz * sa, dx * sa + dz * ca)
		var cl := func(u: Vector2, v: Vector2) -> Array:
			# keep the part of the line inside the circle
			var d := v - u
			var A := d.length_squared()
			if A < 0.001:
				return []
			var B := u.dot(d)
			var D := B * B - A * (u.length_squared() - lim)
			if D <= 0.0:
				return []
			var q := sqrt(D)
			var t0 := maxf(0.0, (-B - q) / A)
			var t1 := minf(1.0, (-B + q) / A)
			return [u + d * t0, u + d * t1] if t0 < t1 else []
		for i in range(0, seg.size(), 6):
			if absf(seg[i] - p.x) > rng + 120 and absf(seg[i + 2] - p.x) > rng + 120:
				continue
			var l: Array = cl.call(tf.call(seg[i], seg[i + 1]), tf.call(seg[i + 2], seg[i + 3]))
			if l.size():
				draw_line(c + l[0], c + l[1], Color(0.78, 0.8, 0.76, 0.9 if seg[i + 5] < 4 else 0.5), maxf(1.5, seg[i + 4] * k))
		var rt := g.story.route
		for i in mini(rt.size() - 1, 160):
			var l: Array = cl.call(tf.call(rt[i].x, rt[i].z), tf.call(rt[i + 1].x, rt[i + 1].z))
			if l.size():
				draw_line(c + l[0], c + l[1], Hud.GOLD, 5.0)
		var blip := func(q: Vector3, col: Color, r: float, edge: bool) -> void:
			var v: Vector2 = tf.call(q.x, q.z)
			if v.length() > R - 8.0:
				if not edge:
					return
				v = v.normalized() * (R - 8.0)
			draw_circle(c + v, r + 1.5, Color(0, 0, 0, 0.7))
			draw_circle(c + v, r, col)
		for s: Dictionary in g.shops.list:
			if absf(s.pos.x - p.x) < rng and absf(s.pos.z - p.z) < rng:
				blip.call(s.pos, Shops.KINDS[s.kind][2], 4.0, false)
		for n in g.crowd.all:
			if n.role in ["foe", "cop"] and not n.dead and n.state != "stand":
				blip.call(n.global_position, Hud.RED if n.role == "foe" else Color("#4a78ff"), 3.5, false)
		for u in g.law.units:
			if is_instance_valid(u):
				blip.call(u.global_position, Color("#4a78ff"), 4.5, true)
		for u in g.garage:
			if is_instance_valid(u) and u != g.player.car:
				blip.call(u.global_position, Color("#a8e6a0"), 4.0, false)
		if g.story.target != Vector3.INF:
			blip.call(g.story.target, Hud.GOLD, 6.5, true)
		var y := g.player.yaw if not g.player.car else atan2(g.player.car.fwd().x, g.player.car.fwd().z)
		var d := Vector2(sin(y) * ca - cos(y) * sa, sin(y) * sa + cos(y) * ca)
		var s2 := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([c + d * 11.0, c - d * 7.0 + s2 * 7.0, c - d * 3.0, c - d * 7.0 - s2 * 7.0]), Hud.CREAM)
		# health and breath run around the map
		draw_arc(c, R + 5.0, PI * 0.55, PI * 0.55 + PI * 0.9, 40, Color(0, 0, 0, 0.5), 8.0)
		draw_arc(c, R + 5.0, PI * 0.55, PI * 0.55 + PI * 0.9 * clampf(g.player.hp / 100.0, 0.001, 1), 40, Color("#6fcf6a") if g.player.hp > 30 else Hud.RED, 6.0)
		var v2: float = g.player.stam if not g.player.car else clampf(g.player.car.health / 100.0, 0, 1)
		draw_arc(c, R + 5.0, PI * 0.45, PI * 0.45 - PI * 0.9, 40, Color(0, 0, 0, 0.5), 8.0)
		draw_arc(c, R + 5.0, PI * 0.45, PI * 0.45 - PI * 0.9 * maxf(0.001, v2), 40, Color("#e8c46a") if not g.player.car else Color("#7fb7e8"), 6.0)

class BigMap extends Control:
	var h: Hud
	var zoom := 0.0155
	var mid := Vector2.INF
	var seg := {}
	var drag := false
	func _init() -> void:
		clip_contents = true
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom * (1.2 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.83), 0.014, 0.7)
			queue_redraw()
		elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			mid -= e.relative / zoom
			queue_redraw()
	func _draw() -> void:
		var g := h.g
		var p := g.player.pos()
		if mid == Vector2.INF:
			mid = Vector2(p.x, p.z) if zoom > 0.05 else Vector2(-2500, -1200)
			seg = {}
		draw_rect(Rect2(Vector2.ZERO, size), Color("#143b46"))
		var c := size * 0.5
		var tf := func(x: float, z: float) -> Vector2: return c + (Vector2(x, z) - mid) * zoom
		if h.has_meta("land") == false:
			# a small picture of land and sea, made once
			var n := 256
			var im := Image.create(n, n, false, Image.FORMAT_RGB8)
			for j in n:
				for i in n:
					var y := g.world.core.height((i + 0.5) / n * 52000.0 - 26000.0, (j + 0.5) / n * 52000.0 - 26000.0)
					im.set_pixel(i, j, Color("#143b46") if y < -0.8 else Color("#3f5b3c").lerp(Color("#8d7b5c"), smoothstep(5.0, 200.0, y)).lerp(Color("#e8e8ea"), smoothstep(450.0, 800.0, y)))
			h.set_meta("land", ImageTexture.create_from_image(im))
		var a: Vector2 = tf.call(-26000.0, -26000.0)
		draw_texture_rect(h.get_meta("land"), Rect2(a, Vector2(52000, 52000) * zoom), false)
		for k: String in g.world.lines:
			var l: PackedVector3Array = g.world.lines[k]
			var pts := PackedVector2Array()
			for i in range(0, l.size(), 4):
				pts.append(tf.call(l[i].x, l[i].z))
			if pts.size() > 1:
				draw_polyline(pts, Color("#f3e9cf"), 3.0)
		for id in g.world.order:
			var o: Vector3 = g.world.origin[id]
			var q: Vector2 = tf.call(o.x, o.z)
			if zoom > 0.06 and Rect2(Vector2.ZERO, size).grow(1900 * zoom).has_point(q):
				if not seg.has(id):
					seg[id] = g.world.core.minimap(o.x, o.z, 1900.0)
				var s: PackedFloat32Array = seg[id]
				for i in range(0, s.size(), 6):
					if s[i + 5] > 4.0 and zoom < 0.2:
						continue
					draw_line(tf.call(s[i], s[i + 1]), tf.call(s[i + 2], s[i + 3]), Color(0.9, 0.88, 0.8, 0.9 if s[i + 5] < 4 else 0.45), maxf(1.0, s[i + 4] * zoom))
			draw_circle(q, 7.0, Hud.GREEN)
			draw_circle(q, 4.5, Hud.GOLD)
			draw_string_outline(Hud.font("c"), q + Vector2(12, 8), g.world.defs[id].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0, 0, 0, 0.7))
			draw_string(Hud.font("c"), q + Vector2(12, 8), g.world.defs[id].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Hud.CREAM)
		if zoom > 0.1:
			for s: Dictionary in g.shops.list:
				var q: Vector2 = tf.call(s.pos.x, s.pos.z)
				if Rect2(Vector2.ZERO, size).has_point(q):
					draw_circle(q, 6.0, Shops.KINDS[s.kind][2])
					draw_string(Hud.font("cm"), q + Vector2(9, 6), Shops.KINDS[s.kind][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Hud.CREAM)
		if g.story.target != Vector3.INF:
			var r := g.story.route
			var pts := PackedVector2Array()
			for i in r.size():
				pts.append(tf.call(r[i].x, r[i].z))
			if pts.size() > 1:
				draw_polyline(pts, Hud.GOLD, 4.0)
			draw_circle(tf.call(g.story.target.x, g.story.target.z), 9.0, Hud.GOLD)
		var m: Vector2 = tf.call(p.x, p.z)
		draw_circle(m, 9.0, Color.BLACK)
		draw_circle(m, 7.0, Hud.RED)
