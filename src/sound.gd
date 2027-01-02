class_name Sound extends RefCounted
## Plays single sounds and two short pieces of music. All of them are made by tools/sounds.py.

const LOUD := {"click": -14.0, "no": -10.0, "build": -8.0, "order": -10.0, "horn": -7.0, "gusli": -9.0, "drum": -7.0, "bells": -11.0, "tocsin": -9.0, "ice": -8.0, "thaw": -4.0, "owl": -24.0, "wolves": -11.0,
	"chop": 2.0, "hammer": -3.0, "anvil": -6.0, "creak": 0.0, "crash": 3.0, "hit": 0.0, "clash": -3.0, "arrow": -4.0, "blaze": 1.0, "roar": 3.0, "hum": -8.0, "star": -6.0, "swans": -12.0, "ancient": -3.0, "signs": -4.0}   # decibels


## A sign for the player, equally loud wherever the camera is.
static func ui(name: String, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/sound/%s.ogg" % name)
	p.volume_db = LOUD[name]
	p.pitch_scale = pitch
	p.finished.connect(p.queue_free)
	Game.add_child(p)
	p.play()
	return p


## Something heard from a place in the world.
static func at(world: Node3D, name: String, place: Vector3) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/sound/%s.ogg" % name)
	p.volume_db = LOUD[name]
	p.pitch_scale = randf_range(0.88, 1.13)
	p.unit_size = 14.0
	p.max_distance = 170.0
	p.position = place
	p.finished.connect(p.queue_free)
	world.add_child(p)
	p.play()


## A voice that never ends; whoever holds it sets how loud it is.
static func loop(on: Node, name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/sound/%s.ogg" % name)
	p.stream.loop = true
	p.volume_linear = 0.0
	on.add_child(p)
	p.play(randf() * p.stream.get_length())
	return p
