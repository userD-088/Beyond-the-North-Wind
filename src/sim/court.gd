class_name Court extends RefCounted
## The council of the prince: up to eight factions with their wishes, five offices, and whoever comes to ask for something.
## No graphics; the numbers are in data/court.json.

const FACTIONS := ["farm", "craft", "war", "trade", "priests", "boyars", "settled", "clergy"]
const SAVED := ["loyalty", "heart", "offices", "request", "favours", "anger", "recent", "settled", "asked_in", "paid_in"]

var realm: Realm:               # held weakly, the realm owns its council
	get: return _realm.get_ref()
var loyalty := {"priests": 58.0, "boyars": 54.0, "settled": 46.0, "clergy": 50.0}      # of those who are no estate; the others have theirs in the towns
var heart := {}                 # faction -> what kind and hard words still weigh
var offices := {}               # office -> {"name", "of", "skill"}
var request := {}               # who stands before the prince: {"id", "who", "until"}
var favours := []               # what was granted for a year: {"id", "until"}
var anger := {}                 # faction -> seconds for which it has been dangerous, below 0 = just forgiven
var recent := []                # what was asked for lately
var settled := 0                # families of beaten peoples who live among us
var asked_in := -1              # season of the last request
var paid_in := -1               # season in which the treasurer last settled the accounts

var _realm: WeakRef
var _wait := 0.0


func _init(of: Realm) -> void:
	_realm = weakref(of)


func tick(dt: float) -> void:
	_wait += dt
	if realm.age < 3 or _wait < 1.0:
		return
	var step := _wait
	_wait = 0.0
	for f: String in heart:
		heart[f] = move_toward(heart[f], 0.0, float(Data.court.heart_fades) * step / 60.0)
	for f: String in loyalty:
		loyalty[f] = move_toward(loyalty[f], target(f), step * 0.08)
	favours = favours.filter(func(g: Dictionary) -> bool: return realm.now() < g.until)
	_watch(step)
	var home := realm.home()
	if paid_in != realm.season_count():
		paid_in = realm.season_count()
		for post: String in offices:
			for good: String in Data.court.offices[post].get("brings", {}):
				home.gain(good, int(Data.court.offices[post].brings[good]) * offices[post].skill, "court")
	if not request.is_empty():
		if realm.now() >= request.until:
			answer(false)
	elif asked_in != realm.season_count() and not home.battle.raiding() and realm.demand.is_empty():
		var minute := (home.clock() - Village.season_start(home.season())) / 60.0
		if minute >= lerpf(Data.court.request_minutes[0], Data.court.request_minutes[1], realm.rng.randf()):
			_ask()


# --- what they feel and what they weigh ---------------------------------------

func seats(f: String) -> int:
	return offices.values().filter(func(o: Dictionary) -> bool: return o.of == f).size()


func stewards(f: String) -> int:
	return realm.towns.filter(func(t: Village) -> bool: return t.steward.get("of", "") == f).size()


## What offices and words add to how a faction feels.
func feeling(f: String) -> float:
	return heart.get(f, 0.0) + seats(f) * float(Data.court.feels.seat) + stewards(f) * float(Data.court.feels.steward)


func loyal(f: String) -> float:
	if loyalty.has(f):
		return loyalty[f]
	var sum := 0.0
	var heads := 0
	for t in realm.towns:
		var h: int = t.heads()[f]
		sum += t.moods[f] * h
		heads += h
	return sum / heads if heads > 0 else 60.0


## What a faction that is no estate thinks of the prince, reason by reason.
func parts(f: String) -> Dictionary:
	var list := {"base": float(Data.court.base[f]), "laws": realm.power("court." + f) + realm.power("court.all"), "court": feeling(f)}
	match f:
		"priests":
			var given := 0.0
			for god: String in realm.favour:
				given += realm.favour[god]
			list.gods = ((8.0 if realm.patron != "" else 0.0) + minf(given * 0.06, 12.0)) * minf(realm.crown.old_gods(), 1.0)
		"boyars": list.land = minf((realm.towns.size() - 1) * 3.0, 12.0)
		"settled": list.pasture = minf(realm.towns.reduce(func(n: int, t: Village) -> int: return n + t.count("stable") + t.count("farmyard"), 0) * 2.0, 10.0)
	return list


func target(f: String) -> float:
	var sum := 0.0
	for part: String in parts(f):
		sum += parts(f)[part]
	return clampf(sum, 0.0, 100.0)


## How much each faction weighs in the land, all together 1.
func might() -> Dictionary:
	var raw := {}
	for f: String in FACTIONS:
		raw[f] = 0.0
	for t in realm.towns:
		var heads := t.heads()
		for e: String in heads:
			raw[e] += heads[e] * float(Data.court.weight[e])
		for s in t.sites:
			var adds: Dictionary = Data.court.standing.get(s.type, {})
			for f: String in adds:
				raw[f] += float(adds[f]) * floorf(s.built)
	raw.boyars += (realm.towns.size() - 1) * float(Data.court.town)
	raw.settled += settled * float(Data.court.weight.settled)
	if realm.crown.converted():
		raw.clergy += float(Data.court.weight.clergy)      # teachers and priests come before the first house stands
	var all: float = raw.values().reduce(func(sum: float, x: float) -> float: return sum + x, 0.0)
	for f: String in FACTIONS:
		raw[f] += all * float(Data.court.seat) * (seats(f) + stewards(f) * 0.6)
	all = raw.values().reduce(func(sum: float, x: float) -> float: return sum + x, 0.0)
	for f: String in FACTIONS:
		raw[f] /= maxf(all, 1.0)
	return raw


func touch(f: String, amount: float) -> void:
	heart[f] = clampf(heart.get(f, 0.0) + amount, -45.0, 45.0)


## Strong and discontented for long enough, and they act.
func _watch(dt: float) -> void:
	var limits: Dictionary = Data.court.angry
	var weighs := might()
	for f: String in FACTIONS:
		var was: float = anger.get(f, 0.0)
		if weighs[f] * 100.0 >= float(limits.might) and loyal(f) < float(limits.loyalty):
			anger[f] = was + dt
			if was <= 0.0 and anger[f] > 0.0:
				_say("court_grumbles", {"of": "faction." + f})
			if anger[f] >= float(limits.seconds) and not realm.place().battle.raiding():
				_rise(f)
		else:
			anger[f] = move_toward(was, 0.0, dt)


func dangerous(f: String) -> bool:
	return anger.get(f, 0.0) > 0.0


## Every faction has its own way of making itself felt.
func _rise(f: String) -> void:
	var home := realm.home()
	match f:
		"farm": home.send_away(clampi(home.families / 12, 1, 6))
		"craft":
			for t in realm.towns:
				t.strike = 120.0
		"war":
			for good: String in home.stock:
				if Data.goods[good].group == "arms":
					home.use(good, home.stock[good] / 3, "lost")
			realm.fame = maxf(realm.fame - 10.0, 0.0)
		"trade":
			for t in realm.towns:
				t.use("silver", ceili(t.stock.silver / 2.0), "lost")
				t.visits.clear()
		"priests":
			touch("farm", -14.0)
			for god: String in realm.favour:
				realm.favour[god] *= 0.5
		"boyars":
			if not realm.abroad.fall_away():
				for good: String in ["planks", "fur", "silver", "cloth"]:
					if home.stock.has(good):
						home.use(good, home.stock[good] / 3, "lost")
		"clergy":
			realm.crown.piety *= 0.5
			for t in realm.towns:
				t.please(-7.0)
		"settled":
			settled = settled / 2
			home.use("horse", ceili(home.stock.horse / 2.0), "lost")
			if not home.raid.is_empty() and not home.done.has("raid"):
				for c: Vector2i in home.land.gates:
					home.land.set_fence(c, 1, -1, true)
				home.ways_changed.emit()
	_say("rise." + f)
	anger[f] = -300.0
	heart[f] = 0.0
	if loyalty.has(f):
		loyalty[f] = 48.0
	else:
		for t in realm.towns:
			t.moods[f] = maxf(t.moods[f], 48.0)


func _say(key: String, args := {}) -> void:
	realm.said.emit(key, args, Vector2.INF)


# --- offices -----------------------------------------------------------------

## Three people who would take this office, or a town with "steward:<town>". They stay the same for a year.
func candidates(post: String) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([realm.home().land.rng_seed, post, realm.year()])
	var from: Array = Data.court.offices[post].from if Data.court.offices.has(post) else ["boyars", "war", "farm", "trade", "craft"]
	var taken: Array = offices.values().map(func(o: Dictionary) -> String: return o.name) + realm.towns.map(func(t: Village) -> String: return t.steward.get("name", ""))
	var free: Array = Data.court.names.filter(func(n: String) -> bool: return n not in taken)
	var first := dice.randi() % from.size()
	var list := []
	for i in 3:
		var of: String = from[(first + i) % from.size()]
		if of == "priests" and realm.crown.converted():
			of = "clergy"
		list.append({"name": free.pop_at(dice.randi() % free.size()), "of": of if of != "settled" or settled > 0 else "war", "skill": [1, 1, 2, 2, 3][dice.randi() % 5]})
	return list


func appoint(post: String, who: Dictionary) -> bool:
	if not realm.known.has("court_offices"):
		return false
	dismiss(post)
	offices[post] = who.duplicate()
	touch(who.of, 8.0)
	_say("appointed", {"who": who.name, "post": "office." + post})
	return true


## Whoever loses an office takes it badly, and so do their friends.
func dismiss(post: String) -> void:
	if offices.has(post):
		touch(offices[post].of, -12.0)
		offices.erase(post)


## Sends somebody to build a town in the prince's name.
func send_steward(v: Village, who: Dictionary) -> bool:
	if not realm.known.has("stewards") or v == realm.home():
		return false
	recall_steward(v)
	v.steward = {"name": who.name, "of": who.of, "skill": who.skill, "goal": "food", "built": 0}
	touch(who.of, 6.0)
	_say("steward_sent", {"who": who.name, "town": v.town_name()})
	return true


func recall_steward(v: Village) -> void:
	if not v.steward.is_empty():
		touch(v.steward.of, -8.0)
		v.steward = {}


## [what it adds, how often] of everything the council does for the land.
func gives() -> Array:
	var list := []
	for post: String in offices:
		var o: Dictionary = offices[post]
		list.append([Data.court.offices[post].gives, float(o.skill)])
		list.append([Data.court.leaning[o.of], 1.0])
	for g: Dictionary in favours:
		list.append([Data.court.requests[g.id]["else" if g.has("denied") else "gives"], 1.0])
	return list


# --- who comes to ask ----------------------------------------------------------

## The heavier a faction and the worse its mood, the likelier its speaker stands in the hall.
func _ask() -> void:
	asked_in = realm.season_count()
	var weighs := might()
	var season := realm.home().season()
	var sum := 0.0
	var list := []
	for id: String in Data.court.requests:
		var def: Dictionary = Data.court.requests[id]
		if season not in def.seasons.map(func(x: float) -> int: return int(x)) or id in recent or def.of == "settled" and settled == 0 and not def.has("always"):
			continue
		if int(def.get("age", 3)) > realm.age or int(def.get("until", 99)) < realm.age or def.has("after") and not realm.known.has(def.after) \
				or (def.of == "clergy" or def.has("faith")) and not realm.crown.converted():
			continue
		sum += 0.05 + weighs[def.of] * (1.5 - loyal(def.of) / 100.0)
		list.append([sum, id])
	if list.is_empty():
		return
	var pick := realm.rng.randf() * sum
	var id: String = list[list.find_custom(func(x: Array) -> bool: return x[0] >= pick)][1]
	var names: Array = Data.court.names
	request = {"id": id, "who": names[hash([realm.home().land.rng_seed, Data.court.requests[id].of]) % names.size()], "until": realm.now() + float(Data.court.answer_seconds)}
	recent.append(id)
	if recent.size() > 6:
		recent.pop_front()
	_say("request", {"who": request.who, "of": "faction." + Data.court.requests[id].of})
	realm.asked.emit()


## What a yes costs today: the larger the town, the more.
func cost() -> Dictionary:
	var price := {}
	var asks: Dictionary = Data.court.requests[request.id].get("cost", {})
	for good: String in asks:
		price[good] = ceili(int(asks[good]) * realm.home().families / 10.0)
	return price


func answer(yes: bool) -> bool:
	if request.is_empty() or yes and not realm.home().can_pay(cost()):
		return false
	var def: Dictionary = Data.court.requests[request.id]
	if yes:
		realm.home().pay(cost(), 1.0, "court")
		for people: String in def.get("relations", {}):
			realm._warm(people, float(def.relations[people]))
		if def.has("sends"):
			realm.abroad.send_guards(def.sends)
		if def.has("gives"):
			favours.append({"id": request.id, "until": realm.now() + Village.season_start(4)})
		if def.has("risk") and realm.rng.randf() < float(def.risk):
			realm.home().send_away(1)
			_say("ride_lost")
		else:
			for good: String in def.get("gain", {}):
				realm.home().gain(good, int(def.gain[good]), "court")
	elif def.has("else"):
		favours.append({"id": request.id, "until": realm.now() + Village.season_start(4), "denied": true})
	var hearts: Dictionary = def.yes if yes else def.no
	for f: String in hearts:
		touch(f, float(hearts[f]))
	realm.omens.heard(request.id, yes)
	_say("granted" if yes else "denied", {"who": request.who})
	request = {}
	realm._sum()
	return true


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
	loyalty.get_or_add("clergy", 50.0)      # whoever joined the council later
