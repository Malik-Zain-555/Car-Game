extends Node
var g: Game
var out := "/tmp/w/"
func say(t: String) -> void:
	print("[%5.1f] %s" % [Time.get_ticks_msec() / 1000.0, t])
func _ready() -> void:
	get_viewport().disable_3d = true
	Engine.max_fps = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
	run()
func run() -> void:
	pass
func wait(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout
func ok(b: bool, t: String) -> void:
	print(("PASS " if b else "FAIL ") + t)
func shot(n: String) -> void:
	if g.hud.shotmode:
		g.hud.bigl.text = ""
		g.hud.small.text = ""
		g.hud.subl.text = ""
	get_viewport().disable_3d = false
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + n + ".jpg", 0.88)
	get_viewport().disable_3d = true
	Engine.max_fps = 0
	say(n)
func begin(cont := false, m := -1) -> void:
	get_viewport().disable_3d = true
	Engine.max_fps = 0
	g.start(cont)
	if m >= 0:
		g.st.mission = m
	var t := 0.0
	while not g.playing and t < 40.0:
		await wait(0.1)
		t += 0.1
	say("started")
	await wait(0.5)
func bye() -> void:
	print("DONE")
	get_tree().quit()
