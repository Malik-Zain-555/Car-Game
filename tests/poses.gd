extends "res://tests/base.gd"
## Head height through each clip used in scenes: finds poses that stand up or loop badly.
func run() -> void:
	await begin(false, 99)
	var n := g.crowd.spawn("gardener_male_01", {}, g.player.global_position + Vector3(2, 0, 0))
	n.set_process(false)
	for c in ["kneel", "cower", "sitc", "sit", "nervous", "angry", "talksad", "listensad", "fold", "wait", "worktable", "clap", "talknerv", "listen", "hands"]:
		if not n.ap.has_animation(c):
			print(c, " missing")
			continue
		n.play(c, 0.0)
		var a := n.ap.get_animation(c)
		var o: Array = []
		for i in 13:
			n.ap.seek(a.length * i / 12.0, true)
			n.skel.force_update_all_bone_transforms()
			o.append(snappedf(n.head_pos().y - n.global_position.y, 0.01))
		print("%s %.1fs loop %d  %s" % [c, a.length, a.loop_mode, o])
	bye()
