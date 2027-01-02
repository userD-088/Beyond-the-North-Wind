class_name Abroad extends RefCounted
## What lies beyond the prince's own towns: the small tribes in the forests, the winter journey to all who pay dues,
## and the ships to the Greeks. No graphics; the numbers are in data/tribes.json and data/rules.json.

const SAVED := ["tribes", "joined", "fate"]
const LOST := {"families": 12, "men": 26, "likes": ["mead", "silver", "finecloth"], "pays": {"silver": 5}}     # a town that fell away
const SETTLERS := ["pier", "woodcutter", "pier", "hunter", "store", "field", "tower", "woodcutter", "idol", "garden", "well"]

var realm: Realm:               # held weakly
	get: return _realm.get_ref()
var tribes := {}                # plot -> {"trust", "bond": "" | "treaty" | "forced", "gift": season, "town": the saved town if it was one of ours}
var joined := 0                 # tribes that have become towns of ours
var fate := ""                  # the tribe that was beaten and now waits to hear what happens to it

var _realm: WeakRef


func _init(of: Realm) -> void:
	_realm = weakref(of)


func begin() -> void:
	for plot: String in Data.tribes:
		tribes[plot] = {"trust": 14.0 + realm.rng.randf() * 16.0, "bond": "", "gift": -1}


static func folk(plot: String) -> Dictionary:
	return Data.tribes.get(plot, LOST)


# --- the small tribes ----------------------------------------------------------

func trust(plot: String, by: float) -> void:
	tribes[plot].trust = clampf(tribes[plot].trust + by, 0.0, 100.0)


func bound() -> int:
	return joined + tribes.values().filter(func(t: Dictionary) -> bool: return t.bond != "").size()


func give(plot: String, good: String) -> bool:
	var home := realm.home()
	if tribes[plot].gift == realm.season_count() or home.stock[good] < realm.gift_cost(good):
		return false
	home.use(good, realm.gift_cost(good), "gift")
	tribes[plot].gift = realm.season_count()
	trust(plot, float(Data.rules.tribe.gift) * (1.5 if good in folk(plot).likes else 1.0) * (1.0 + 0.2 * realm.power("envoy")))
	_say("gift_sent", {"by": Realm.called(plot)})
	return true


## What they would like best of what can be spared, "" if nothing or if this season's gift is already on its way.
func gift_for(plot: String) -> String:
	if tribes[plot].gift == realm.season_count():
		return ""
	var can: Array = folk(plot).likes.filter(func(good: String) -> bool: return realm.home().stock[good] >= realm.gift_cost(good) + 4)
	return can[0] if not can.is_empty() else ""


func why_no_treaty(plot: String) -> String:
	if not realm.known.has("envoys"):
		return "why.tribe.envoys"
	if tribes[plot].trust < float(Data.rules.tribe.treaty):
		return "why.tribe.trust"
	return "" if realm.home().stock.seal >= 1 else "why.tribe.seal"


## Their own chief, their own gods, and dues every winter.
func treaty(plot: String) -> bool:
	if tribes[plot].bond != "" or why_no_treaty(plot) != "":
		return false
	realm.home().use("seal", 1, "gift")
	tribes[plot].bond = "treaty"
	_say("treaty", {"by": Realm.called(plot)})
	return true


func why_no_wedding(plot: String) -> String:
	if not realm.known.has("marriages"):
		return "why.tribe.marriages"
	if tribes[plot].bond == "" or tribes[plot].trust < float(Data.rules.tribe.wedding):
		return "why.tribe.trust_more"
	if realm.towns.size() >= int(Data.rules.tribe.most_towns):
		return "why.tribe.enough"
	return "" if realm.home().stock.feast * 6 >= realm.home().families else "talk.feast"


## Two houses become one, and their town a town of the prince.
func wed(plot: String) -> bool:
	if why_no_wedding(plot) != "":
		return false
	var home := realm.home()
	home.use("feast", ceili(home.families / 6.0), "feast")
	home.celebrate(8.0)
	join(plot, 78.0)
	_say("joined", {"by": Realm.called(plot), "town": realm.known_as(plot)})
	return true


## A tribe becomes a town of ours, as it stands.
func join(plot: String, mood: float) -> void:
	var t: Dictionary = tribes[plot]
	var v: Village
	if t.has("town"):
		v = Village.restore(t.town, realm)
		var years := v.year()
		v.time = realm.now()
		if v.year() != years:
			v._new_year()
	else:
		v = build(plot)
		for good: String in v.stock:
			v.stock[good] = 0
		for good: String in {"wood": 80, "bread": 40, "fish": 30, "spear": 8} :
			v.gain(good, {"wood": 80, "bread": 40, "fish": 30, "spear": 8}[good])
		for good: String in folk(plot).pays:
			v.gain(good, int(folk(plot).pays[good]), "gift")
	for e: String in Village.ESTATES:
		v.moods[e] = mood
	v.loyalty = mood
	if v.season() == Village.WINTER:
		v._freeze()
	tribes.erase(plot)
	joined += 1
	realm._add(v)


## The town of a tribe as its people have built it.
func build(plot: String) -> Village:
	var v := Village.new(hash([realm.home().land.rng_seed, plot]) % 1000000, realm, plot)
	v.time = realm.now()
	v.raid = {}
	v.visit = {}
	v.done.due = 0
	Steward.raise(v, int(folk(plot).families), SETTLERS)
	return v


## A town turns its back on the prince and lives on by itself. True if there was one to lose.
func fall_away() -> bool:
	var list := realm.towns.slice(1).filter(func(t: Village) -> bool: return not t.battle.raiding())
	if list.is_empty():
		return false
	list.sort_custom(func(a: Village, b: Village) -> bool: return a.loyalty < b.loyalty)
	var v: Village = list[0]
	v.steward = {}
	tribes[v.plot] = {"trust": 24.0, "bond": "", "gift": -1, "town": v.save()}
	realm.lose(v)
	return true


## What becomes of the beaten: "tribute", "settle", "grow" or "drive_out".
func decide(how: String) -> bool:
	if fate == "" or how == "grow" and realm.towns.size() >= int(Data.rules.tribe.most_towns):
		return false
	var plot := fate
	var people := int(folk(plot).families)
	var home := realm.home()
	fate = ""
	match how:
		"tribute":
			tribes[plot].bond = "forced"
			tribes[plot].trust = 8.0
			_others(plot, -4.0)
		"settle":
			tribes.erase(plot)
			realm.court.settled += people / 2
			home.families += mini(people / 2, maxi(home.homes() - home.families, 2))
			home.gain("horse", 5, "loot")
			realm.court.touch("farm", -9.0)
			_others(plot, -7.0)
		"grow":
			join(plot, 40.0)
			realm.court.settled += people / 3
			_others(plot, -3.0)
		"drive_out":
			tribes.erase(plot)
			realm.court.touch("farm", 6.0)
			realm.court.touch("priests", -8.0)
			_others(plot, -16.0)
			for people_of: String in realm.neighbours():
				realm._warm(people_of, -4.0)
	_say("fate." + how, {"by": Realm.called(plot), "town": realm.known_as(plot)})
	return true


## The other tribes hear of everything.
func _others(plot: String, by: float) -> void:
	for t: String in tribes:
		if t != plot:
			trust(t, by)


## In spring everybody thinks it over: whoever was forced waits for a weak moment, whoever signed grows used to it.
func new_year() -> void:
	for plot: String in tribes:
		var t: Dictionary = tribes[plot]
		match t.bond:
			"treaty": trust(plot, 4.0)
			"forced":
				trust(plot, 3.0)
				if t.trust < 30.0 and realm.rng.randf() < (0.12 if realm.fame >= 25.0 else 0.4):
					t.bond = ""
					_say("tribe_free", {"by": Realm.called(plot)})


# --- the winter journey ----------------------------------------------------------

func party(kind: String) -> Dictionary:
	for p in realm.parties:
		if p.kind == kind:
			return p
	return {}


## Everybody who owes something and every town of ours, in the order of a sensible way.
func stops() -> Array:
	var left: Array = tribes.keys().filter(func(t: String) -> bool: return tribes[t].bond != "") + realm.towns.slice(1).map(func(t: Village) -> String: return t.plot)
	var way := []
	var at := realm.home().plot
	while not left.is_empty():
		left.sort_custom(func(a: String, b: String) -> bool: return Realm._spot(a).distance_to(Realm._spot(at)) < Realm._spot(b).distance_to(Realm._spot(at)))
		at = left.pop_front()
		way.append(at)
	return way


func why_no_journey() -> String:
	var home := realm.home()
	if not realm.known.has("tribute_round"):
		return "why.journey.unknown"
	if not party("journey").is_empty():
		return "why.journey.out"
	if realm.crown.level != "none":
		return "why.journey.taxes"
	if home.season() != Village.WINTER or home.clock() > float(Data.rules.journey.latest_minute) * 60.0:
		return "why.journey.winter"
	if home.battle.raiding() or home.under_arms():
		return "why.raid"
	if stops().is_empty():
		return "why.journey.nobody"
	return "" if riders().size() > 0 else "why.journey.men"


## The best warriors of the home town, but never more than half of all who can fight.
func riders(most := int(Data.rules.journey.most)) -> Dictionary:
	var all := realm.home().levy()
	all.erase("archer")
	var left := mini(all.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0) / 2, most)
	var men := {}
	for kind: String in all:
		var n := mini(all[kind], left)
		if n > 0:
			men[kind] = n
			left -= n
	return men


## They take their weapons along; as long as they are away the town has to do without them.
func _leave(men: Dictionary) -> void:
	var home := realm.home()
	for kind: String in men:
		home.away += men[kind]
		for good: String in Data.units[kind].get("takes", {}):
			home.use(good, men[kind] * int(Data.units[kind].takes[good]), "army")


func _return(men: Dictionary) -> void:
	var home := realm.home()
	for kind: String in men:
		home.away = maxi(home.away - men[kind], 0)
		for good: String in Data.units[kind].get("takes", {}):
			home.gain(good, men[kind] * int(Data.units[kind].takes[good]), "army")


func set_out() -> bool:
	if why_no_journey() != "":
		return false
	var men := riders()
	var way := stops()
	_leave(men)
	realm._send("journey", realm.home().plot, way.pop_front())
	realm.parties[-1].merge({"men": men, "stops": way})
	_hurry(realm.parties[-1])
	_say("journey_leaves")
	return true


## Over snow and ice the sleds are fast.
func _hurry(p: Dictionary) -> void:
	p.whole /= float(Data.rules.journey.pace)
	p.left = p.whole


func _next_stop(p: Dictionary) -> void:
	var at: String = p.to
	var home := realm.home()
	if at == home.plot:
		_return(p.men)
		for good: String in p.load:
			home.gain(good, p.load[good], "trade")
		realm.deeds.journey = true
		realm.court.touch("war", 6.0)
		_say("journey_home", {"load": p.load})
		return
	if tribes.has(at) and tribes[at].bond != "":
		var pays: Dictionary = folk(at).pays
		for good: String in pays:
			p.load[good] = p.load.get(good, 0) + ceili(int(pays[good]) * (1.0 + realm.power("dues")) * (1.2 if tribes[at].bond == "forced" else 1.0))
		trust(at, 4.0 if tribes[at].bond == "treaty" else 0.0)
	elif realm.town(at):
		var v := realm.town(at)
		v.please(float(Data.rules.journey.mood))
		p.load.silver = p.load.get("silver", 0) + ceili(v.families / 6.0 * (1.0 + realm.power("dues")))
	var next: String = p.stops.pop_front() if not p.stops.is_empty() else home.plot
	realm._send("journey", at, next, p.load)
	realm.parties[-1].merge({"men": p.men, "stops": p.stops})
	_hurry(realm.parties[-1])


# --- ships to the Greeks -----------------------------------------------------------

## How many pieces the ships can carry, 0 without ships.
func hold() -> int:
	var home := realm.home()
	var rules: Dictionary = Data.rules.voyage
	var quay := home.has("harbour") or home.has("stoneharbour")
	if not realm.known.has("ships") or not (home.has("shipyard") or quay):
		return 0
	return int(rules.load) * (2 if realm.known.has("sea_ships") else 1) + (int(rules.harbour) if quay else 0) + (int(rules.birdship) if realm.deeds.has("birdship") else 0)


## What the Greeks pay for a piece this year.
func price(good: String) -> float:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([realm.home().land.rng_seed, realm.year(), good])
	return float(Data.goods[good].worth) * float(Data.rules.voyage.margin) * dice.randf_range(Data.rules.voyage.prices[0], Data.rules.voyage.prices[1]) * (1.0 + realm.power("trade"))


## What can be spared at home and brings the most down there.
func good_cargo() -> Dictionary:
	var stock := realm.home().stock
	var cargo := {}
	var left := hold()
	var list: Array = Data.rules.voyage.wants.filter(func(good: String) -> bool: return stock[good] > 10)
	list.sort_custom(func(a: String, b: String) -> bool: return price(a) > price(b))
	for good: String in list:
		var n := mini(stock[good] - 10, left)
		if n > 0:
			cargo[good] = n
			left -= n
	return cargo


func why_no_voyage() -> String:
	var home := realm.home()
	if hold() == 0:
		return "why.voyage.ships"
	if not party("voyage").is_empty():
		return "why.voyage.out"
	if home.season() > Village.SUMMER or home.clock() > float(Data.rules.voyage.latest_minute) * 60.0:
		return "why.voyage.late"
	return "why.raid" if home.battle.raiding() or home.under_arms() else ""


## Down the river, past the rapids, over the sea.
func sail(cargo: Dictionary, guards: int) -> bool:
	var home := realm.home()
	var pieces: int = cargo.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if why_no_voyage() != "" or pieces == 0 or pieces > hold() or not home.can_pay(cargo):
		return false
	home.pay(cargo, 1.0, "trade")
	var men := riders(mini(guards, int(Data.rules.voyage.most_men)))
	_leave(men)
	realm._send("voyage", home.plot, "greeks", cargo.duplicate())
	realm.parties[-1].men = men
	_say("voyage_leaves")
	return true


## Who lies in wait at the rapids: of the riders in the south those who like us least.
func _robbers() -> String:
	var who: Array = realm.neighbours().filter(Realm.steppe_band)
	who.sort_custom(func(a: String, b: String) -> bool: return realm.relations[a] < realm.relations[b])
	return who[0] if not who.is_empty() else "khazars"


## How likely somebody waits for the ships, and how likely the crew beats them.
func danger() -> float:
	var rules: Dictionary = Data.rules.voyage
	return clampf(float(rules.danger) + (float(rules.hostile) if realm.relations[_robbers()] < 0.0 and not realm.calm(_robbers()) else 0.0) - realm.power("voyage") * 0.08, 0.03, 0.9)


func odds(p: Dictionary) -> float:
	var men: int = p.men.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	return clampf(0.25 + men * 0.045 + realm.power("voyage") * 0.12, 0.1, 0.95)


## Called for a ship on its way out: at the rapids the boats have to be carried round the rocks.
func on_the_way(p: Dictionary) -> void:
	if p.has("back") or p.has("rapids") or p.left > p.whole * 0.4 or not realm.demand.is_empty():
		return
	p.rapids = true
	if realm.rng.randf() >= danger():
		return
	var toll := {}
	for good: String in p.load:
		toll[good] = ceili(p.load[good] / 3.0)
	realm.demand = {"by": _robbers(), "town": realm.home().plot, "takes": toll, "until": realm.now() + 110.0, "bargained": true, "voyage": true}
	_say("rapids", {"by": Realm.called(_robbers())})
	realm.asked.emit()


## "pay" the toll, "fight", or anything else: turn back.
func pass_rapids(how: String) -> void:
	var p := party("voyage")
	var facts := {"by": Realm.called(realm.demand.by)}
	var toll: Dictionary = realm.demand.takes
	realm.demand = {}
	if p.is_empty():
		return
	match how:
		"pay":
			for good: String in toll:
				p.load[good] -= toll[good]
			_say("rapids_paid", facts)
		"fight":
			if realm.rng.randf() < odds(p):
				realm.fame += 6.0
				realm.court.touch("war", 6.0)
				_say("rapids_won", facts)
			else:
				realm.parties.erase(p)
				var alive := {}
				for kind: String in p.men:
					alive[kind] = p.men[kind] / 2
				_return(alive)
				realm.home().away = 0
				realm.court.touch("trade", -12.0)
				realm.home().please(-4.0)
				_say("rapids_lost", facts)
		_:
			p.back = true
			p.left = p.whole - p.left
			var from: String = p.from
			p.from = p.to
			p.to = from
			_say("voyage_turns", facts)


func _reach_port(p: Dictionary) -> void:
	var home := realm.home()
	if p.has("back"):
		for good: String in p.load:
			home.gain(good, p.load[good], "trade")
		_return(p.men)
		if p.has("sold"):
			realm.deeds.voyage = true
			realm.fame += 5.0
			realm.court.touch("trade", 10.0)
			_say("voyage_home", {"load": p.load})
		return
	var value: float = p.load.keys().reduce(func(sum: float, good: String) -> float: return sum + price(good) * p.load[good], 0.0)
	var goods := {"silver": int(value * float(Data.rules.voyage.share) / float(Data.goods.silver.worth))}
	value *= 1.0 - float(Data.rules.voyage.share)
	# of each thing so much that the stores at home are filled evenly
	while true:
		var best := ""
		var least := INF
		for good: String in Data.rules.voyage.brings + (Data.rules.voyage.crown_brings if realm.age >= 4 else []):
			var full: float = (home.stock[good] + goods.get(good, 0)) * float(Data.goods[good].worth)
			if full < least and float(Data.goods[good].worth) <= value:
				least = full
				best = good
		if best == "":
			break
		goods[best] = goods.get(best, 0) + 1
		value -= float(Data.goods[best].worth)
	realm._send("voyage", "greeks", home.plot, goods)
	realm.parties[-1].merge({"men": p.men, "back": true, "sold": true})
	realm._warm("greeks", 6.0)
	_say("voyage_there", {})


## Somebody has come to the end of a way.
func arrive(p: Dictionary) -> void:
	match p.kind:
		"journey": _next_stop(p)
		"guards": _guards_home(p)
		_: _reach_port(p)


## Some of our best go south for years, to stand guard in another man's palace.
func send_guards(def: Dictionary) -> void:
	var men := riders(int(def.men))
	_leave(men)
	realm._send("guards", realm.home().plot, "greeks", def.brings.duplicate())
	realm.parties[-1].merge({"men": men, "share": float(def.share)})
	realm.parties[-1].whole = float(def.years) * Village.season_start(4)
	realm.parties[-1].left = realm.parties[-1].whole


func _guards_home(p: Dictionary) -> void:
	var alive := {}
	for kind: String in p.men:
		alive[kind] = roundi(p.men[kind] * p.share)
		realm.home().away = maxi(realm.home().away - p.men[kind] + alive[kind], 0)
	_return(alive)
	for good: String in p.load:
		realm.home().gain(good, int(p.load[good]), "court")
	realm.court.touch("war", 8.0)
	_say("guards_home", {"load": p.load})


# --- storming a fort -----------------------------------------------------------------

func why_no_storm(plot: String) -> String:
	if realm.home().season() == Village.SPRING:
		return "why.storm.mud"
	if not realm.can_march(realm.home()):
		return "why.journey.men"
	return "" if fate == "" else "why.storm.fate"


func storm_over(plot: String, won: bool) -> void:
	if won:
		fate = plot
		realm.court.touch("war", 8.0)
	else:
		trust(plot, -10.0)
	tribes[plot].bond = ""


func _say(key: String, args := {}) -> void:
	realm.said.emit(key, args, Vector2.INF)


# --- saving ----------------------------------------------------------------------------

func save() -> Dictionary:
	var d := {}
	for key: String in SAVED:
		d[key] = get(key)
	return d


func restore(d: Dictionary) -> void:
	if d.is_empty():
		begin()       # a save from before anybody knew of them
	for key: String in d:
		set(key, d[key])
