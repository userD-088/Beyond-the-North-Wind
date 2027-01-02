class_name Omens extends RefCounted
## What shows itself in the land now and then. Nothing in the game ever explains it: every choice only says what is to be had and what it costs.
## The numbers are in data/rules.json.

signal came                     # something waits for an answer

const SIGNS := ["embers", "white", "tusk", "singer", "birds", "stone", "iron"]
const LOADS := ["empty_barns", "ransom", "old_priest", "brother", "rearguard"]
const SAVED := ["awake", "shown", "now", "due", "planned", "elk", "told", "back", "gone", "borne"]

var realm: Realm:               # held weakly, the realm owns them
	get: return _realm.get_ref()
var awake := {}                 # sign -> year in which something was given up for it
var shown := {}                 # sign -> year in which it last came by
var now := {}                   # what stands before us: {"id", "town", "at", "until"}
var due := []                   # what this year still brings: [[minute, id], ...]
var planned := -1               # the year these were drawn for
var elk := ""                   # "given" or "kept" once it has been decided at the gate
var told := 0                   # lines heard at the fire
var back := []                  # who comes home in spring: {"year", "town", "families", "elk", "news"}
var gone := -1                  # the year in which all of it left the sky
var borne := {}                 # what has been carried since: request -> year

var _realm: WeakRef
var _wait := 0.0


func _init(of: Realm) -> void:
	_realm = weakref(of)


func tick(dt: float) -> void:
	_wait += dt
	if _wait < 0.5:
		return
	_wait = 0.0
	if planned != realm.year():
		_plan()
	_welcome_back()
	if not now.is_empty():
		if realm.now() >= now.until:
			pass_by()
		return
	var v := realm.towns[realm.here]
	if v.battle.raiding() or v.battle.phase == "camp" or not realm.demand.is_empty():
		return
	var minute := realm.home().clock() / 60.0
	while not due.is_empty() and minute >= due[0][0]:
		var next: Array = due.pop_front()
		if next[1] == "line":
			_sing()
		elif next[1] == "wipes":
			_wipe()
		elif minute < float(next[0]) + float(Data.rules.signs.grace):
			_show(next[1], v)
			return


## Draws what the year will bring. It takes its luck from the land and the year, so nothing else in the realm changes because of it.
func _plan() -> void:
	planned = realm.year()
	due = []
	var rules: Dictionary = Data.rules.signs
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([realm.home().land.rng_seed, planned, "signs"])
	var at := func(id: String) -> void: due.append([dice.randf_range(rules.minutes[id][0], rules.minutes[id][1]), id])
	if gone >= 0:
		if not oldest().is_empty() and not borne.values().has(planned - 1):
			due.append([float(rules.line_minute), "wipes"])
		return
	if elk == "given":
		at.call("caravan")
	elif elk == "":
		var open := waiting()
		for id: String in open:
			var luck := dice.randf()
			# after the longest night only one of them can be had, and nobody finds the way to the stone who has never been there
			if id == "stone" and ("embers" in open or not realm.known.has("stone_song")):
				continue
			if luck < float(rules.chance) or planned - int(shown.get(id, planned)) >= int(rules.surely_after):
				at.call(id)
			else:
				shown.get_or_add(id, planned - 1)
		if awake.size() == SIGNS.size() and realm.age >= 3:
			at.call("rise")
		elif not open.is_empty():
			due.append([float(rules.line_minute), "line"])
	due.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## Signs that have not been answered yet and may come in this age.
func waiting() -> Array:
	return [] if gone >= 0 else SIGNS.filter(func(id: String) -> bool: return not awake.has(id) and int(Data.rules.signs.age[id]) <= realm.age)


func _show(id: String, v: Village) -> void:
	shown[id] = planned
	now = {"id": id, "town": v.plot, "at": _place_for(id, v), "until": realm.now() + float(Data.rules.signs.answer_seconds)}
	came.emit()


## Where in the valley it happens.
func _place_for(id: String, v: Village) -> Vector2:
	var land := v.land
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([land.rng_seed, planned, id])
	var open := func(p: Vector2, metres: float) -> bool:
		return v.sites.all(func(s: Dictionary) -> bool: return Village.middle(s).distance_to(p) > metres + Village.size_of(s.type, 0).length())
	match id:
		"tusk":
			for i in 80:
				var x := Village.FIRE.x + dice.randf_range(18.0, 50.0 + i * 2.0) * (1.0 if dice.randf() < 0.5 else -1.0)
				var p := Vector2(x, land.river_z(x) + land.river_half(x) + 1.6)
				if open.call(p, 4.0):
					return p
		"white", "iron":
			for i in 800:      # further and further out, as the town grows
				var way := Vector2.from_angle(dice.randf() * TAU)
				var p := Village.FIRE + way * dice.randf_range(36.0, 90.0 + i * 0.15)
				if not Land.inside(Land.cell(p), 8) or land.shore(p.x, p.y) < 5.0 or p.y < land.river_z(p.x) or not open.call(p, 11.0):
					continue
				var wood := land.trees_near(Land.cell(p + way * 9.0), 9.0).size()
				if wood >= 7 and land.trees_near(Land.cell(p), 4.0).is_empty():
					return p
		"singer":
			var best := Village.FIRE
			var most := 0.0
			for i in 12:       # by the fire, where there is most room
				var p := Village.FIRE + Vector2.from_angle(i * TAU / 12.0) * 4.8
				var room := INF
				for s in v.sites:
					var a := Village.area(s)
					room = minf(room, p.distance_to(p.clamp(Vector2(a.position) * Land.CELL + Land.CORNER, Vector2(a.end) * Land.CELL + Land.CORNER)))
				if room > most:
					most = room
					best = p
			return best
		"caravan":
			return v.on_ice() - Vector2(0, 8.0)
	return Village.FIRE


# --- answering -----------------------------------------------------------------

## Everything that can be done: [answer, what it costs, what it brings].
func choices() -> Array:
	var rules: Dictionary = Data.rules.signs
	if now.is_empty():
		return []
	if now.id == "caravan":
		return [["honey", {"honey": int(rules.caravan.honey)}, rules.caravan.brings], ["wood", {"wood": int(rules.caravan.wood)}, rules.caravan.brings], ["keep", {}, {}]]
	var price := {}
	for good: String in rules.gives.get(now.id, {}):
		price[good] = ceili(float(rules.gives[now.id][good]) * _town().families)
	return [["give", price, {}], ["keep", {}, rules.brings.get(now.id, {})]]


func can_answer(how: String) -> bool:
	for c: Array in choices():
		if c[0] == how:
			var food: int = c[1].get("food", 0)
			return _town().food() >= food and _town().can_pay(_without_food(c[1]))
	return false


## give: something of worth is let go, and a star wakes. keep: everybody has what they have, and perhaps something more.
func answer(how: String) -> bool:
	if not can_answer(how):
		return false
	var v := _town()
	var id: String = now.id
	var choice: Array = choices().filter(func(c: Array) -> bool: return c[0] == how)[0]
	if id == "rise":
		if how == "keep":
			now = {}
		return true              # whoever goes still has to choose the sleds: set_out()
	now = {}
	take_food(v, choice[1].get("food", 0))
	v.pay(_without_food(choice[1]), 1.0, "gift")
	for good: String in choice[2]:
		v.gain(good, int(choice[2][good]))
	if id == "caravan":
		if how != "keep":
			_say("omen.caravan.done", v)
		return true
	_say("omen.%s.%s.done" % [id, how], v)
	if how == "keep":
		return true
	match id:
		"embers": v.celebrate(4.0, 3)
		"birds":
			back.append({"year": realm.year(), "town": v.plot, "families": 1, "who": v.send_away(1), "elk": 0, "news": "omen.birds.back"})
		"stone":
			v.done["feast3"] = true      # nobody dances tonight
			_go_to_the_stone()
			return true                  # the star wakes when the song is over
	wake(id)
	return true


func wake(id: String) -> void:
	awake[id] = realm.year()


## Nobody has answered. It comes again in another year.
func pass_by() -> void:
	now = {}


func _town() -> Village:
	var v := realm.town(now.get("town", ""))
	return v if v else realm.home()


static func _without_food(cost: Dictionary) -> Dictionary:
	var rest := cost.duplicate()
	rest.erase("food")
	return rest


## So many pieces of whatever there is most of.
static func take_food(v: Village, pieces: int) -> void:
	for i in pieces:
		v.use(v._plenty(Village.edible()), 1, "journey")


func _say(key: String, v: Village) -> void:
	v.said.emit(key, {}, Vector2.INF)


## At the fire, late in every winter that has brought nothing new.
func _sing() -> void:
	var open := waiting()
	if awake.values().has(realm.year()) or open.is_empty():
		return
	var line := "riddle" if told == 0 else str(open[(told - 1) % open.size()])
	told += 1
	realm.said.emit("omen.sings" if awake.has("singer") else "omen.tells", {"line": "omen.line." + line}, Vector2.INF)


## The first church of wood at home, {} if there is none or nobody there has an icon.
func oldest() -> Dictionary:
	if realm.crown.faith == "greek":
		for s in realm.home().sites:
			if s.type == "church" and s.built >= 1.0:
				return s
	return {}


func _wipe() -> void:
	var left := LOADS.filter(func(id: String) -> bool: return not borne.has(id))
	if not left.is_empty() and not oldest().is_empty():
		realm.said.emit("omen.wipes", {"line": "omen.line." + str(left[planned % left.size()])}, Village.middle(oldest()))


## The scouts are on the way north, and nobody tells of enemies before they stand in the valley.
func scouts_gone() -> bool:
	return back.any(func(b: Dictionary) -> bool: return b.news == "omen.birds.back")


func _welcome_back() -> void:
	for b: Dictionary in back.duplicate():
		if realm.year() <= b.year or realm.home().clock() < 40.0:
			continue
		back.erase(b)
		var v := realm.town(b.town)
		if v == null:
			v = realm.home()
		v.welcome(b.families, b.get("who", []))
		v.gain("elk", b.elk, "journey")
		_say(b.news, v)


# --- the stone in winter ---------------------------------------------------------

func _go_to_the_stone() -> void:
	realm.campaign = {"place": "stone_head"}
	realm.field = Village.new(realm.rng.randi() % 1000000, realm, Data.places.stone_head.plot)
	realm.field.land.freeze(true)
	realm.field.time = realm.now()
	realm.field.stand_before("stone_head", "song")
	realm._listen(realm.field)
	realm.place_changed.emit()


# --- twelve nights -----------------------------------------------------------------

## What so many sleds take along.
static func gear(sleds: int) -> Dictionary:
	var load := {}
	for good: String in Data.rules.trek.takes:
		load[good] = int(Data.rules.trek.takes[good]) * sleds
	return load


func most_sleds() -> int:
	var v := _town()
	var most := mini(int(Data.rules.trek.most_sleds), v.families - 4)
	for good: String in Data.rules.trek.takes:
		most = mini(most, (v.food() if good == "food" else v.stock[good]) / int(Data.rules.trek.takes[good]))
	return maxi(most, 0)


func set_out(sleds: int) -> bool:
	if now.get("id", "") != "rise" or sleds < 1 or sleds > most_sleds():
		return false
	var v := _town()
	take_food(v, gear(sleds).food)
	v.pay(_without_food(gear(sleds)), 1.0, "journey")
	realm.campaign = {"trek": true, "town": v.plot, "families": sleds, "who": v.send_away(sleds)}
	now = {}
	var trek: Trek = _next_land(0).trial
	trek.load_up(sleds)
	return true


## Every stretch of the way lies in a land of its own. The sleds take what they have from one into the next.
func _next_land(stage: int, so_far := {}) -> Village:
	var v := Village.new(realm.rng.randi() % 1000000, realm, Trek.STAGES[stage].plot)
	v.land.freeze(true)
	v.time = realm.now()
	v.quest = "trek"
	v.camp = true
	v.families = 0
	v.hearth = 0.0
	v.visit = {}
	v.raid = {}
	v.trial = Trial.restore(v, so_far) if so_far else Trial.make(v, "trek")
	v.trial.begin()
	realm.field = v
	realm._listen(v)
	realm.place_changed.emit()
	return v


func cross_over(trek: Trek) -> void:
	_next_land(trek.stage(), trek.save())


## However it went: who is left comes home with the thaw. Here hardly an evening has gone by.
func come_home(trek: Trek) -> void:
	var v := realm.town(realm.campaign.get("town", ""))
	if v == null:
		v = realm.home()
	back.append({"year": realm.year(), "town": v.plot, "families": int(realm.campaign.get("families", trek.sleds)), "who": realm.campaign.get("who", []), "elk": trek.sleds * int(Data.rules.trek.takes.elk), "news": "omen.trek.back"})
	if trek.state in ["given", "kept"]:
		elk = trek.state
	if elk == "given":
		realm.known["ice_building"] = true
		realm._sum()
	realm.leave_field()


## How many of its stars burn, one bit for each sign.
func stars() -> int:
	var bits := 0
	if elk != "kept" and gone < 0:
		for i in SIGNS.size():
			bits |= int(awake.has(SIGNS[i])) << i
	return bits


## Somebody else is asked for help from now on. What was learned stays.
func go_out() -> void:
	if gone < 0 and (not awake.is_empty() or elk != ""):
		realm.said.emit("omen.gone", {}, Vector2.INF)
	gone = realm.year()
	now = {}
	due = []


## What was decided in the hall, and whether it was the heavier way.
func heard(id: String, yes: bool) -> void:
	if realm.crown.faith == "greek" and Data.court.requests[id].get("bears", "") == ("yes" if yes else "no") and not borne.has(id):
		borne[id] = realm.year()


# --- saving --------------------------------------------------------------------

func save() -> Dictionary:
	var d := {}
	for key: String in SAVED:
		d[key] = get(key)
	return d


func restore(d: Dictionary) -> void:
	for key: String in SAVED:
		if d.has(key):
			set(key, d[key])
