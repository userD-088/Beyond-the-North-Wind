class_name Trek extends Trial
## Nine marches in twelve nights, over river, lake and tundra to a gate in the ice. Each night begins with a look at what is left and ends where the sleds stand.

signal happened(what: String)   # for the picture: lost, fought, given
signal turned                   # another evening, or something in the way

## Every land on the way: on which kind of ground and how many marches long.
const STAGES: Array[Dictionary] = [{"plot": "home", "marches": 3, "name": "river"}, {"plot": "amber", "marches": 3, "name": "lake"}, {"plot": "stream", "marches": 2, "name": "tundra"}, {"plot": "amber", "marches": 1, "name": "road"}]
const MEETS := {1: "wolves", 4: "ice", 6: "stranger"}      # who or what waits in the middle of which march, counted from 0

var sleds := 0
var loads := 0.0
var night := 0
var march := 0                  # how many lie behind us
var storm := false
var phase := "camp"             # camp, march, rest, wolves, ice, stranger, gate, shut, sunrise, home
var way := 0.0                  # how much of this march is done, 0..1
var blind := false              # on the way through the storm, and it will not go well
var gave := {}                  # what waited on the way -> whether we gave something for it
var news := ""                  # what the last night has brought, for the panel

var _blind_from := 0.0
var _path: Curve2D


func _kept() -> Array:
	return ["state", "clock", "led", "sleds", "loads", "night", "march", "storm", "phase", "way", "blind", "gave", "news"]


func begin() -> void:
	settle()


## Beyond the river no tree grows any more.
func settle() -> void:
	if stage() > 0:
		village.land.clearing = INF
		village.land.trees.fill(Land.Plant.NONE)
	_set_sun()


func stage() -> int:
	var left := march
	for i in STAGES.size():
		left -= int(STAGES[i].marches)
		if left < 0:
			return i
	return STAGES.size() - 1


## How far along the way through this land, 0..1. In the last one the gate waits at the end.
func along() -> float:
	var first := 0
	for i in stage():
		first += int(STAGES[i].marches)
	return minf((march - first + way) / float(STAGES[stage()].marches), 1.0)


## The way of the sleds through this land, from where they come in to where they leave it.
func path() -> Curve2D:
	if _path:
		return _path
	_path = Curve2D.new()
	var land := village.land
	var long := float(rules.metres) * int(STAGES[stage()].marches)
	match STAGES[stage()].name:
		"river":
			for i in 61:
				var x := long * (0.5 - i / 60.0)
				_path.add_point(Vector2(x, land.river_z(x) + 3.0 * sin(x * 0.05)))
		"tundra":
			_path.add_point(Vector2(-land.side * 60.0, 250.0), Vector2.ZERO, Vector2(land.side * 8.0, -90.0))
			_path.add_point(Vector2(0.0, 250.0 - long), Vector2(-land.side * 12.0, 90.0), Vector2.ZERO)
		_:
			_path.add_point(Vector2(0, -62))
			_path.add_point(Vector2(0, -62 - long))
	return _path


## The place so many metres along the way. Before the beginning and after the end the tracks run on straight.
func spot(metres: float) -> Vector2:
	var on := clampf(metres, 0.0, path().get_baked_length())
	return path().sample_baked(on) + (metres - on) * heading(on)


func heading(metres: float) -> Vector2:
	var from := clampf(metres, 0.0, path().get_baked_length() - 1.0)
	return (path().sample_baked(from + 1.0) - path().sample_baked(from)).normalized()


func metres() -> float:
	return along() * path().get_baked_length()


func ground() -> Vector2:
	return spot(metres())


func load_up(count: int) -> void:
	sleds = count
	loads = float(rules.loads) * count
	_evening()


## The light of one long night. Only at the very end it changes.
func _set_sun() -> void:
	var minute: float = rules.minutes[0]
	if phase in ["sunrise", "home"]:
		minute = lerpf(rules.minutes[1], rules.minutes[2], clampf(clock / float(rules.sunrise_seconds), 0.0, 1.0))
	village.time = village.year() * Village.season_start(4) + minute * 60.0


func tick(dt: float) -> void:
	_set_sun()
	if phase in ["sunrise", "home"]:
		clock += dt
		return
	if state != "":
		return
	match phase:
		"march":
			way += dt / float(rules.march_seconds)
			if blind and way >= _blind_from + 0.25:
				_lose_sled()
				news = "trek.news.lost_storm"
				way = _blind_from
				blind = false
				if state == "":
					_evening()
			elif MEETS.has(march) and not gave.has(MEETS[march]) and way >= 0.55:
				phase = MEETS[march]
				turned.emit()
			elif way >= 1.0:
				_arrive()
		"rest":
			clock -= dt
			if clock <= 0.0:
				_evening()
	if led and state == "" and phase not in ["march", "rest"]:
		_lead()


## The night falls: count what is left, look at the sky.
func _evening() -> void:
	night += 1
	if night > int(rules.nights):
		_end("late")
		return
	storm = village.battle.rng.randf() < float(rules.storm)
	loads -= float(rules.eats) * sleds + float(rules.burns_storm if storm else rules.burns)
	phase = "camp"
	if loads < 0.0:
		_end("hungry")
	turned.emit()


func _arrive() -> void:
	var land := stage()
	march += 1
	way = 0.0
	news = ""
	if march >= int(rules.marches):
		march = int(rules.marches) - 1       # still on the road, but at the end of it
		way = 1.0
		phase = "gate" if gave.get("stranger", false) else "shut"
		turned.emit()
	elif stage() != land:
		village.realm.omens.cross_over(self)
		(village.realm.field.trial as Trek)._evening()
	else:
		_evening()


## go: on into the night, storm or not. stay: wait until it has blown over, which costs this night.
func order(how: String) -> void:
	if phase != "camp" or state != "":
		return
	news = ""
	if how == "stay":
		phase = "rest"
		clock = float(rules.rest_seconds)
	else:
		phase = "march"
		_blind_from = way
		blind = storm and village.battle.rng.randf() >= float(rules.blind)
	turned.emit()


## What waits on the way: give something for it, or stay hard.
func answer(give: bool) -> void:
	if phase not in MEETS.values():
		return
	var what := phase
	gave[what] = give
	phase = "march"
	news = "trek.news.%s.%s" % [what, "give" if give else "keep"]
	if give:
		loads -= float(rules.gives[what])
		happened.emit("given")
	elif what == "wolves":
		night += 1
		happened.emit("fought")
	elif what == "ice" and village.battle.rng.randf() < float(rules.thin_ice):
		_lose_sled()
		news = "trek.news.lost_ice"
	if loads < 0.0:
		_end("hungry")
	turned.emit()


## The sled goes down with everything on it. The people are pulled out.
func _lose_sled() -> void:
	loads -= loads / sleds
	sleds -= 1
	happened.emit("lost")
	if sleds <= 0:
		_end("lost")


## At the gate: the embers stay there, or they come home with us.
func decide(give: bool) -> void:
	if phase != "gate":
		return
	if give:
		phase = "sunrise"
		clock = 0.0
		happened.emit("fire")
		state = "given"
	else:
		_end("kept")
	turned.emit()


func _end(how: String) -> void:
	state = how
	turned.emit()


## The sun is up, and those who know the way are waiting.
func go_on() -> void:
	phase = "home"
	turned.emit()


## Somebody careful: waits for the storm to pass as long as there are nights to spare, and always gives.
func _lead() -> void:
	match phase:
		"camp": order("stay" if storm and int(rules.nights) - night >= int(rules.marches) - march else "go")
		"gate": decide(true)
		"shut": _end("shut")
		_: answer(true)
