class_name Song extends Trial
## The stone head in the longest night. Its water stands still, and it hums. Whoever plays its notes back to it, fire by fire, hears more of the song.
## It cannot be lost: a wrong note only lets it begin again.

signal sounded(note: int, ours: bool)
signal wrong
signal over

var tune: Array[int] = []       # the notes of this verse, each of them one of the fires
var verse := 0
var heard := 0                  # notes the stone has hummed so far
var played := 0                 # notes we have played after it
var beat := 1.6                 # seconds until the next one


func _kept() -> Array:
	return ["state", "clock", "led", "fires", "tune", "verse", "heard", "played", "beat"]


func ground() -> Vector2:
	return village.land.hill


func begin() -> void:
	fires.resize(int(rules.fires))
	_compose()
	_set_sun()


func _compose() -> void:
	tune.clear()
	while tune.size() < int(rules.rounds[verse]):
		var note := village.battle.rng.randi() % fires.size()
		if tune.is_empty() or tune[-1] != note:
			tune.append(note)
	_again()


func _again() -> void:
	heard = 0
	played = 0
	beat = 1.6


func listening() -> bool:
	return state == "" and heard >= tune.size()


func tick(dt: float) -> void:
	clock += dt
	_set_sun()
	if state != "":
		return
	beat -= dt
	if beat > 0.0:
		return
	if heard < tune.size():
		sounded.emit(tune[heard], false)
		heard += 1
		beat = float(rules.beat)
	elif led:
		play(tune[played])
		beat = float(rules.beat)


## True if it was the right one.
func play(note: int) -> bool:
	if not listening():
		return false
	if note != tune[played]:
		_again()
		wrong.emit()
		return false
	played += 1
	sounded.emit(note, true)
	if played >= tune.size():
		verse += 1
		for i in fires.size():         # every verse leaves some of the fires burning
			if i < fires.size() * verse / (rules.rounds as Array).size():
				fires[i] = 1.0
		if verse >= (rules.rounds as Array).size():
			state = "won"
			village.realm.omens.wake("stone")
			over.emit()
		else:
			_compose()
	return true
