class_name Wind extends Trial
## A bird of stone at the edge of the steppe, on a round slab that eight people can turn with ropes. When the wind blows into its breast it sings,
## and whoever hears it long enough understands why a wing carries. The wind does not wait: it goes round, and it dies down with the sun.

signal changed(sings: bool)

var turn := 0.0                 # where the bird looks
var goal := 0.0                 # where it is being turned to
var wind := 0.0                 # where the wind comes from
var veer := 0.0                 # and where it will come from soon
var next := 0.0                 # seconds until it thinks again
var force := 0.6                # how hard it blows, 0..1
var song := 0.0                 # seconds of singing so far


func _kept() -> Array:
	return ["state", "clock", "led", "turn", "goal", "wind", "veer", "next", "force", "song"]


func ground() -> Vector2:
	return Village.FIRE + Vector2(-4, 36)


func begin() -> void:
	wind = village.battle.rng.randf_range(-PI, PI)
	veer = wind
	turn = wrapf(wind + PI * 0.8, -PI, PI)
	goal = turn
	next = float(rules.holds[1])
	_set_sun()


## From now on it is turned until it looks there.
func face_to(at: Vector2) -> void:
	if state == "" and at.distance_to(ground()) > 2.0:
		goal = (at - ground()).angle()


func let_captain_lead() -> void:
	goal = wind


func sings() -> bool:
	return absf(angle_difference(turn, wind)) < float(rules.width) and force > 0.3


func tick(dt: float) -> void:
	if state != "":
		return
	clock += dt
	_set_sun()
	var dice := village.battle.rng
	next -= dt
	if next <= 0.0:
		next = dice.randf_range(rules.holds[0], rules.holds[1])
		veer = wrapf(wind + dice.randf_range(0.5, 1.6) * (1.0 if dice.randf() < 0.5 else -1.0), -PI, PI)
	if led:
		let_captain_lead()
	var sang := sings()
	wind = wrapf(rotate_toward(wind, veer, float(rules.veers) * dt), -PI, PI)
	turn = wrapf(rotate_toward(turn, goal, float(rules.turns) * dt), -PI, PI)
	force = 0.60 + 0.40 * sin(clock * 0.31) * cos(clock * 0.13 + 1.0)
	song = song + dt if sings() else maxf(song - dt * 0.15, 0.0)
	if sings() != sang:
		changed.emit(sings())
	if song >= float(rules.song):
		_end("won")
	elif clock >= float(rules.seconds):
		_end("lost")
