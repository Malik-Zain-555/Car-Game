class_name Voices extends Node
## Recorded lines, their loudness curves for the lips, and what people shout in the street.

var g: Game
var env := {}
var barks := {}        ## kind/lang/sex -> [[line id, text, english], ...]
var _cd := 0.0
var phone := AudioStreamPlayer.new()

func _ready() -> void:
	phone.bus = "Voice"
	add_child(phone)
	env = World.jload("res://assets/voice/env.json")
	for b: Array in World.jload("res://assets/story.json").barks:
		var k := "%s/%s/%s" % [b[0], b[5], b[1]]
		if not barks.has(k):
			barks[k] = []
		barks[k].append([int(b[2]), b[3], b[4]])

func stream(i: int) -> AudioStream:
	var p := "res://assets/voice/%d.mp3" % i
	return load(p) if ResourceLoader.exists(p) else null

func length(i: int) -> float:
	var s := stream(i)
	return s.get_length() if s else 1.6

func curve(i: int) -> PackedFloat32Array:
	return PackedFloat32Array(env.get(str(i), []))

func say(p: Person, i: int, vol := 3.0) -> float:
	var s := stream(i)
	if s == null:
		return 1.5
	p.say(s, curve(i), vol)
	return s.get_length()

func bark(n: Npc, kind: String) -> void:
	if n == null or not is_instance_valid(n) or n.dead or n.talking():
		return
	var f := "f" if n.female else "m"
	var l: Array = barks.get("%s/%s/%s" % [kind, n.lang, f], [])
	if l.is_empty() and n.female:
		g.snd.at({"fear": "scream_female", "robbed": "scream_female", "angry": "annoy_female"}.get(kind, "talk_female"), n.global_position, -4)
		return
	if l.is_empty():
		l = barks.get("%s/%s/m" % [kind, n.lang], [])
	if l.is_empty():
		return
	var b: Array = l.pick_random()
	n.say(stream(b[0]), curve(b[0]), 2.0)
	if n.global_position.distance_to(g.player.pos()) < 14.0:
		g.hud.sub("", b[1] if g.opt.lang != "en" else b[2], b[2] if b[1] != b[2] else "", length(b[0]) + 0.4)

func _process(dt: float) -> void:
	_cd -= dt
	if _cd > 0.0 or g.frozen():
		return
	_cd = 0.6
	for n in g.crowd.all:
		if n.dead or n.car:
			continue
		var d := n.global_position.distance_to(g.player.pos())
		if n.state in ["flee", "hands"] and d < 25.0 and randf() < 0.12:
			bark(n, "fear")
			_cd = 2.0
			return
		if n.role == "foe" and n.state == "fight" and d < 30.0 and randf() < 0.1:
			bark(n, "foe")
			_cd = 3.0
			return
