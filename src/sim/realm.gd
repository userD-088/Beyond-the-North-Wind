class_name Realm extends RefCounted
## The whole people: its towns, what it has learned, its gods, laws and neighbours, and whoever is on the road.
## No graphics; the numbers are in data/*.json.

signal said(key: String, args: Dictionary, at: Vector2)   # news that belongs to no place on the screen
signal asked                                               # a neighbour waits for an answer
signal place_changed                                       # another town or a battlefield is to be seen now
signal age_began(index: int)
signal ended                                               # the last fire of the last town is out
signal finished                                            # everything this version has to offer is done

const VERSION := 6
const OLDEST := 4                      # whose saves still open
const LAST_AGE := 4
const SAVED := ["here", "cozy", "age", "age_year", "ages", "known", "masters", "studied", "patron", "favour", "laws", "voted", "relations", "pacts", "fame",
	"found", "parties", "routes", "sharing", "demand", "campaign", "deeds", "told_finish"]

var towns: Array[Village] = []
var here := 0                          # the town on the screen
var field: Village                     # a battlefield or a mystic place while somebody of us is there, else null
var cozy := false
var age := 1
var age_year := 0                      # the year in which this age began
var ages := {1: 0}                     # the same for all ages so far
var known := {}                        # invention -> true
var masters: Array[String] = []        # what each of them works on, "" = nothing
var studied := {}                      # invention -> minutes of work so far
var patron := ""
var favour := {}                       # god -> 0..100
var laws := {}                         # law -> second at which it ends
var voted := -1                        # season of the last vote, counted from the beginning
var relations := {}                    # people -> -100..100
var pacts := {}                        # people -> {"married": true, "calm": year up to which they keep the peace, "gift": season of the last gift}
var fame := 0.0
var found := {}                        # mystic places that have given their gift
var parties: Array[Dictionary] = []    # {"kind", "from", "to", "left", "whole", "load", "families"}
var routes: Array[Dictionary] = []     # between two towns of ours, see open_route
var sharing := true                    # caravans also even out the stores on their own account
var demand := {}                       # {"by", "town", "takes", "until", "bargained"}
var campaign := {}                     # what the men in the field are fighting for: {"by", "army", "town"}
var deeds := {}                        # goals reached
var told_finish := false
var court := Court.new(self)
var abroad := Abroad.new(self)
var crown := Crown.new(self)
var omens := Omens.new(self)
var rng := RandomNumberGenerator.new()

var _powers := {}
var _elsewhere := 0.0
var _share_wait := 0.0
var _pair := 0


## settled = some people live here already, with houses, a field and a store.
static func begin(from_seed: int, easy := false, settled := false) -> Realm:
	var r := Realm.new()
	r.cozy = easy
	r.rng.seed = from_seed + 23
	for id: String in Data.inventions:
		if int(Data.inventions[id].age) == 0:
			r.known[id] = true
	r.masters = ["barter", "palisade", ""]
	for god: String in Data.gods:
		r.favour[god] = 0.0
	for people: String in Data.peoples:
		r.relations[people] = float(Data.peoples[people].start)
	r._add(Village.new(from_seed, r))
	if settled:
		var there: Dictionary = Data.rules.start.village
		Steward.raise(r.home(), there.families, there.sites, false)
		for good: String in there.stock:
			r.home().stock[good] = int(there.stock[good])
			r.home().seen[good] = true
	r.abroad.begin()
	r._sum()
	return r


func _add(v: Village) -> void:
	towns.append(v)
	_listen(v)


func _listen(v: Village) -> void:
	v.said.connect(_hear.bind(v.plot))
	v.ended.connect(_town_fell.bind(v.plot))


## What the player sees right now.
func place() -> Village:
	return field if field else towns[here]


func home() -> Village:
	return towns[0]


## What the place the player sees is called, "" for a field without a name.
func place_name() -> String:
	if field == null:
		return place().town_name()
	return "place." + field.quest if Data.places.has(field.quest) else ""


func town(plot: String) -> Village:
	for t in towns:
		if t.plot == plot:
			return t
	return null


func families() -> int:
	return towns.reduce(func(sum: int, t: Village) -> int: return sum + t.families, 0)


func now() -> float:
	return home().time


func year() -> int:
	return home().year()


func season_count() -> int:
	return year() * 4 + home().season()


# --- time --------------------------------------------------------------------

func tick(dt: float) -> void:
	if field:
		field.tick(dt)       # the rest of the world holds its breath
		return
	towns[here].tick(dt)
	if towns.is_empty():
		return
	_elsewhere += dt
	if _elsewhere >= 1.0:
		for t in towns.duplicate():
			if t != towns[mini(here, towns.size() - 1)]:
				_run(t, _elsewhere)
		_learn(_elsewhere / 60.0)
		_sum()
		_drive()
		_elsewhere = 0.0
	if towns.is_empty():
		return
	_travel(dt)
	_share(dt)
	court.tick(dt)
	crown.tick(dt)
	omens.tick(dt)
	for t in towns:
		if not t.steward.is_empty():
			Steward.tick(t, dt)
	for god: String in favour:
		var least := 50.0 if god == patron else 0.0
		favour[god] = maxf(favour[god] - dt / 60.0 * float(Data.rules.offering.fades), least)
	for law: String in laws.keys():
		if now() >= laws[law]:
			laws.erase(law)
			said.emit("law_ends", {"law": "law." + law}, Vector2.INF)
	if not demand.is_empty() and now() >= demand.until:
		answer("refuse")


## A town nobody looks at follows the same rules in larger steps; in a fight it needs the small ones, and its captain leads.
func _run(t: Village, dt: float) -> void:
	var steps := 10 if t.battle.raiding() or t.under_arms() else 1
	for i in steps:
		t.tick(dt / steps)
	if t.battle.raiding() and t.under_arms() and t._once("led"):
		t.battle.let_captain_lead()


func _hear(key: String, args: Dictionary, _at: Vector2, plot: String) -> void:
	if (field or towns[mini(here, towns.size() - 1)].plot != plot) and key in ["riders", "raid_won", "raid_left", "hearth_out", "want_food", "want_warmth", "family_lost_food", "family_lost_warmth", "family_lost_peace", "great_stage"]:
		said.emit("elsewhere", {"town": known_as(plot), "news": key, "args": args}, Vector2.INF)


func _town_fell(_won: bool, plot: String) -> void:
	var v := town(plot)
	if towns.size() <= 1:
		ended.emit()
		return
	said.emit("town_lost", {"town": v.town_name()}, Vector2.INF)
	lose(v)


## A town is no longer ours. If it was on the screen, the first town takes its place.
func lose(v: Village) -> void:
	var shown := place() == v
	var seen := towns[here]
	towns.erase(v)
	routes.assign(routes.filter(func(r: Dictionary) -> bool: return v.plot not in r.ends))
	here = maxi(towns.find(seen), 0)
	if shown:
		place_changed.emit()


func visit_town(plot: String) -> void:
	for i in towns.size():
		if towns[i].plot == plot and i != here and field == null:
			here = i
			place_changed.emit()
			return


# --- what everything together adds -------------------------------------------

func power(key: String) -> float:
	return _powers.get(key, 0.0)


func _sum() -> void:
	_powers = {}
	for id: String in known:
		_give(Data.inventions[id].get("gives", {}), 1.0)
	for god: String in favour:
		_give(Data.gods[god].gives, favour[god] / 100.0 * (1.5 if god == patron else 1.0) * crown.old_gods())
	for law: String in laws:
		_give(Data.laws[law].gives, 1.0)
	for g: Array in court.gives() + crown.gives():
		_give(g[0], g[1])
	for t in towns:
		for s in t.sites:
			var def: Dictionary = Data.buildings[s.type]
			if def.has("gives"):
				_give(def.gives, s.stage / float(def.stages.size()) if def.has("stages") else floorf(s.built))
		for id: String in Data.annexes:
			if Data.annexes[id].has("gives"):
				_give(Data.annexes[id].gives, mini(t.annexes(id), int(Data.annexes[id].most)))


func _give(gives: Dictionary, share: float) -> void:
	for key: String in gives:
		_powers[key] = _powers.get(key, 0.0) + float(gives[key]) * share


# --- inventions --------------------------------------------------------------

## Why nobody can work on this now: "" if somebody could.
## Everything this people can ever learn: what other faiths teach is out of reach once ours is chosen, and some things only show when they are known.
func learnable() -> Array:
	return Data.inventions.keys().filter(func(id: String) -> bool:
		var def: Dictionary = Data.inventions[id]
		return known.has(id) or int(def.age) <= LAST_AGE and (crown.faith == "" or def.get("faith", crown.faith) == crown.faith))


func why_not_learn(id: String) -> String:
	var def: Dictionary = Data.inventions[id]
	if known.has(id):
		return "learn.known"
	if int(def.age) > age:
		return "learn.age"
	if def.has("faith") and crown.faith != def.faith:
		return "learn.faith"
	if def.has("place") and not found.has(def.place):
		return "learn.place." + def.place
	if def.get("after", []).any(func(a: String) -> bool: return not known.has(a)):
		return "learn.after"
	if def.has("from") and not friendly(def.from):
		return "learn.from"
	return ""


## Nobody teaches an enemy. Of a people that is gone some have stayed with us, and they teach whoever asks.
func friendly(people: String) -> bool:
	return relations[people] >= 10.0 or int(Data.peoples[people].get("until", 99)) < age


func master_on(id: String) -> int:
	return masters.find(id)


func assign(master: int, id: String) -> bool:
	if id != "" and (why_not_learn(id) != "" or master_on(id) >= 0):
		return false
	masters[master] = id
	return true


## Gives the work to a master who has none.
func learn(id: String) -> bool:
	return "" in masters and assign(masters.find(""), id)


func minutes_left(id: String) -> float:
	return maxf(float(Data.inventions[id].minutes) - studied.get(id, 0.0), 0.0) / pace_of(id)


## People who work in matching workshops all day find things out sooner.
func pace_of(id: String) -> float:
	var hands := 0
	for t in towns:
		for s in t.sites:
			if s.built >= 1.0 and (s.staffed or not Data.buildings[s.type].get("work", false)) and s.type in Data.rules.schools[Data.inventions[id].branch]:
				hands += 1
	return 1.0 + power("learning") + power("learning." + Data.inventions[id].branch) + (power("learning.from") if Data.inventions[id].has("from") else 0.0) + float(Data.rules.masters.work_bonus) * mini(hands, 3)


func _learn(minutes: float) -> void:
	for i in masters.size():
		var id := masters[i]
		if id == "":
			continue
		studied[id] = studied.get(id, 0.0) + minutes * pace_of(id)
		if studied[id] >= float(Data.inventions[id].minutes):
			known[id] = true
			studied.erase(id)
			masters[i] = ""
			said.emit("learned", {"what": "inv." + id}, Vector2.INF)


# --- the assembly ------------------------------------------------------------

func why_no_vote() -> String:
	if not towns.any(func(t: Village) -> bool: return t.has("thing")):
		return "vote.no_thing"
	if voted == season_count():
		return "vote.season"
	if home().battle.raiding():
		return "vote.raid"
	return ""


## Who lives in the realm: estate -> [families, all their moods added up].
func census() -> Dictionary:
	var list := {}
	for t in towns:
		var heads := t.heads()
		for e: String in Village.ESTATES:
			var of: Array = list.get_or_add(e, [0, 0.0])
			of[0] += heads[e]
			of[1] += t.moods[e] * heads[e]
	return list


## How each estate thinks about a law today: estate -> [families, share that says yes].
func opinion(law: String, treat := false, who := census()) -> Dictionary:
	var list := {}
	for e: String in Village.ESTATES:
		var heads: int = who[e][0]
		if heads > 0:
			list[e] = [heads, clampf(0.5 + 0.17 * float(Data.laws[law].votes[e]) + (who[e][1] / heads - 55.0) * 0.006 + (float(Data.rules.speech) if treat else 0.0), 0.0, 1.0)]
	return list


func yes_share(law: String, treat := false, who := census()) -> float:
	var yes := 0.0
	var all := 0
	var list := opinion(law, treat, who)
	for e: String in list:
		yes += list[e][0] * list[e][1]
		all += list[e][0]
	return yes / maxf(all, 1.0) + power("vote")


func law_slots() -> int:
	return age + int(power("laws"))


## Mead for everybody makes them listen: that is what the treat costs.
func treat_cost() -> Dictionary:
	return {"mead": ceili(home().families / 4.0)}


## Puts a plan before the assembly. Nobody knows for sure how it ends.
func propose(law: String, treat := false) -> bool:
	if why_no_vote() != "" or treat and not home().can_pay(treat_cost()):
		return false
	if treat:
		home().pay(treat_cost(), 1.0, "gift")
	voted = season_count()
	var spread := float(Data.rules.vote_spread)
	var fine := yes_share(law, treat) + rng.randf_range(-spread, spread) > 0.5
	if fine:
		laws[law] = now() + Village.season_start(4)
		while laws.size() > law_slots():
			var first := ""
			for other: String in laws:
				if other != law and (first == "" or laws[other] < laws[first]):
					first = other
			laws.erase(first)
	_sum()
	said.emit("law_passed" if fine else "law_failed", {"law": "law." + law}, Vector2.INF)
	return fine


# --- gods --------------------------------------------------------------------

func offering_cost(good: String) -> int:
	return ceili(float(Data.rules.offering.worth) / float(Data.goods[good].worth))


func offer(v: Village, god: String, good: String) -> bool:
	if crown.strict or not (v.has("idol") or v.has("temple")) or v.stock[good] < offering_cost(good):
		return false
	v.use(good, offering_cost(good), "gift")
	favour[god] = minf(favour[god] + float(Data.rules.offering.favour) * (1.5 if v.has("temple") else 1.0) * (1.0 + power("piety")), 100.0)
	v.please(2.0)
	_sum()
	said.emit("offered", {"god": "god." + god}, Vector2.INF)
	return true


func choose_patron(god: String) -> bool:
	if crown.strict or not known.has("holy_grove") or god == patron:
		return false
	if patron != "":
		for t in towns:
			t.please(-8.0)     # nobody likes to see the god of their parents go
	patron = god
	_sum()
	said.emit("patron", {"god": "god." + god}, Vector2.INF)
	return true


# --- neighbours --------------------------------------------------------------

func neighbours() -> Array:
	return Data.peoples.keys().filter(func(p: String) -> bool: return int(Data.peoples[p].age) <= age and int(Data.peoples[p].get("until", 99)) >= age)


func _warm(people: String, by: float) -> void:
	var least := 20.0 if pacts.get(people, {}).get("married", false) else -100.0
	relations[people] = clampf(relations[people] + by, least, 100.0)


func calm(people: String) -> bool:
	return pacts.get(people, {}).get("calm", -1) >= year()


func gift_cost(good: String) -> int:
	return ceili(float(Data.rules.gift.worth) / float(Data.goods[good].worth))


func why_no_gift(people: String) -> String:
	return "talk.season" if pacts.get(people, {}).get("gift", -1) == season_count() else ""


## What we have to give them: what they like first, then other fine things.
func gifts(who: String) -> Array:
	var v := home()
	var goods: Array = (Data.peoples[who] if Data.peoples.has(who) else Abroad.folk(who)).likes.filter(func(g: String) -> bool: return v.stock[g] >= gift_cost(g))
	for g: String in ["honey", "fur", "mead", "linen", "silver", "comb", "jewel", "amber", "coat"]:
		if g not in goods and v.stock[g] >= gift_cost(g) and goods.size() < 4:
			goods.append(g)
	return goods


func give(people: String, good: String) -> bool:
	var v := home()
	if why_no_gift(people) != "" or v.stock[good] < gift_cost(good):
		return false
	v.use(good, gift_cost(good), "gift")
	pacts.get_or_add(people, {}).gift = season_count()
	_warm(people, float(Data.rules.gift.relation) * (1.5 if good in Data.peoples[people].likes else 1.0) * (1.0 + 0.2 * power("envoy")))
	said.emit("gift_sent", {"by": called(people)}, Vector2.INF)
	return true


func why_no_wedding(people: String) -> String:
	if pacts.get(people, {}).get("married", false):
		return "talk.married"
	if relations[people] < 25.0:
		return "talk.cold"
	return "" if home().stock.feast * 4 >= home().families else "talk.feast"


func marry(people: String) -> bool:
	if why_no_wedding(people) != "":
		return false
	var v := home()
	v.use("feast", ceili(v.families / 4.0), "feast")
	pacts.get_or_add(people, {}).married = true
	pacts[people].calm = year() + 5
	_warm(people, 25.0)
	v.celebrate(10.0)
	said.emit("wedding", {"by": called(people)}, Vector2.INF)
	return true


## The weakest town draws every enemy: fewest hands for the most goods. Riders of the steppe come upon our towns there first.
func _target(people: String) -> Village:
	if steppe_band(people):
		for t in towns:
			if t.land.ground_kind == "steppe" and t.families >= 5:
				return t
	var best := home()
	for t in towns:
		if t.families >= 5 and t.families + t.stock.spear * 0.5 + t.land.fences.size() * 0.05 < best.families + best.stock.spear * 0.5 + best.land.fences.size() * 0.05 - 4.0:
			best = t
	return best


## Every spring it is decided who wants something from us this year.
func plan_year(v: Village) -> void:
	if v != home():
		return
	for t in towns:
		t.raid = {}
		t.visits = _merchants(t)
		next_visit(t)
	abroad.new_year()
	crown.new_year()
	for people: String in neighbours():
		if not Data.peoples[people].has("band") or calm(people) or relations[people] >= float(Data.peoples[people].get("peace", 40.0)) or _turn(people)[0] > 90:
			continue
		var turn := _turn(people)
		var years := year() - age_year - int(turn[0])
		if years >= 0 and years % int(turn[1]) == 0:
			_target(people).done["ask." + people] = false


## [first year of the age, every so many years] in which this people comes.
func _turn(people: String) -> Array:
	var turns: Dictionary = Data.peoples[people].comes.by_age
	for a in range(age, 0, -1):
		if turns.has(str(a)):
			return turns[str(a)]
	return [99, 1]


## Riders who live from their herds: they come over open ground, and a wall of earth or a dragon keeps them away.
static func steppe_band(people: String) -> bool:
	var band: Dictionary = Data.peoples[people].get("band", {})
	return band.has("rider") and not Data.peoples[people].has("peace") or band.has("cuman")


func _merchants(t: Village) -> Array:
	var list := []
	var who := neighbours().filter(func(p: String) -> bool: return relations[p] > -15.0)
	if t.gifts.has("trade"):
		who.append_array(who)
	for minute: float in Data.rules.trader.later_minutes + (Data.rules.trader.house_minutes if t.has("tradehouse") else []):
		if who.is_empty():
			break
		var people: String = who.pop_at(rng.randi() % who.size())
		list.append({"by": people, "minute": minute, "sells": _wares(t, people)})
	if power("north_trade") > 0.0 and t == home():      # reindeer sleds need no open river
		list.append({"by": "finns", "minute": 16.2, "sells": _wares(t, "finns")})
	return list


## What the merchants of a people deal in, and how much of it a ship holds.
func sells(people: String) -> Dictionary:
	var has: Dictionary = Data.peoples[people].sells.duplicate()
	if age >= 3:
		has.merge(Data.peoples[people].get("later", {}))
	if age >= 4:
		has.merge(Data.peoples[people].get("crown", {}))
	return has


## What they have on board this time.
func _wares(t: Village, people: String) -> Dictionary:
	var has := sells(people)
	for good: String in has:
		has[good] = ceili(int(has[good]) * rng.randf_range(0.7, 1.2) * (1.0 + t.gifts.get("trade", 0.0)))
	return has


## Sends the next ship of this year on its way.
func next_visit(t: Village) -> void:
	for key: String in ["trader", "trader_here", "docked", "trader_left"]:
		t.done.erase(key)
	t.visit = t.visits.pop_front() if not t.visits.is_empty() else {}
	if not t.visit.is_empty():
		t.visit.minute = maxf(t.visit.minute, t.clock() / 60.0 + 0.3)


## Asked by every town once in a while: is it time for somebody to come and demand something?
func calendar(v: Village) -> void:
	if not demand.is_empty():
		return
	for people: String in Data.peoples:
		if v.done.get("ask." + people, true) == false and v.clock() / 60.0 >= float(Data.peoples[people].comes.minute):
			v.done["ask." + people] = true
			demand = {"by": people, "town": v.plot, "takes": _wants(people, v), "until": now() + 110.0, "bargained": false}
			said.emit("demand", {"by": called(people)}, Vector2.INF)
			asked.emit()
			return


func _wants(people: String, v: Village) -> Dictionary:
	match Data.peoples[people].asks:
		"furs": return {"fur": v.hearths_burning()}
		"silver": return {"silver": 4 + v.families / 4}
		"tithe": return {"silver": 6 + v.families / 6, "honey": ceili(v.families / 3.0)}
	var takes := {"fur": ceili(v.families / 2.0)}
	takes[v._plenty(Village.edible()) if v.food() > 0 else "bread"] = v.families * 2
	return takes


## pay, bargain, refuse, or meet them in the field.
func answer(how: String) -> bool:
	if demand.has("voyage"):
		if how == "bargain":
			return false
		abroad.pass_rapids(how)
		return true
	var v := town(demand.town)
	var by: String = demand.by
	if v == null:
		demand = {}
		return false
	var facts := {"by": called(by)}
	match how:
		"pay":
			if not v.can_pay(demand.takes):
				return false
			v.pay(demand.takes, 1.0, "gift")
			_warm(by, 6.0)
			v.please(-6.0, "war")
			pacts.get_or_add(by, {}).calm = year()
			demand = {}
			said.emit("paid", facts, Vector2.INF)
		"bargain":
			if demand.bargained:
				return false
			demand.bargained = true
			if rng.randf() < clampf(0.45 + relations[by] * 0.005 + fame * 0.004, 0.1, 0.9):
				for good: String in demand.takes:
					demand.takes[good] = ceili(demand.takes[good] * 0.5)
				said.emit("bargain_won", facts, Vector2.INF)
			else:
				said.emit("bargain_lost", facts, Vector2.INF)
			asked.emit()
		"refuse":
			_warm(by, -10.0)
			v.please(4.0, "war")
			_plan_raid(v, by)
			demand = {}
			said.emit("refused", facts, Vector2.INF)
		"field":
			if not can_march(v):
				return false
			_warm(by, -10.0)
			demand = {}
			march(v, by)
	return true


func _band(people: String) -> Dictionary:
	var years := year() - (age_year if age > 1 else 0)
	var rules: Dictionary = Data.rules.raid
	var count := int(rules.by_age[age - 1]) + int(rules.more_by_age[age - 1]) * years
	if people == "varangians":
		count = 10 * (1 + (years + 3 * (mini(age, 3) - 2)) / 2)
	count = mini(count, int(rules.most_by_age[age - 1]))
	if steppe_band(people):
		count = roundi(count * (1.0 - minf(0.55 * power("steppe_wall"), 0.7)))
	var band := {}
	var of: Dictionary = Data.peoples[people].get("bands", {}).get(str(age), Data.peoples[people].band)
	for kind: String in of:
		band[kind] = roundi(count * float(of[kind]))
	if Data.peoples[people].has("siege"):
		band.foeram = 1 + count / 40
		if age >= 4:
			band.foeengine = 1 + count / 60
	return band


func _plan_raid(v: Village, by: String) -> void:
	var way: String = Data.peoples[by].way
	var at := {"ice": rng.randf_range(16.8, 17.3), "land": rng.randf_range(12.9, 13.6), "ship": rng.randf_range(8.4, 9.2)}[way] as float
	if Data.peoples[by].has("siege"):
		at = rng.randf_range(8.0, 8.8)       # knights come on dry roads and want to be home for the harvest
	v.raid = {"at": at * 60.0, "side": 1 if rng.randf() < 0.5 else -1, "by": by, "band": _band(by), "way": way}
	v.land.expect(way == "ice")
	for key: String in ["scouts", "alarm", "raid", "seen", "raid_result", "led"]:
		v.done.erase(key)


func raid_over(v: Village, won: bool) -> void:
	if v == field:
		_field_over(won)
		return
	var by: String = v.raid.get("by", "avars")
	fame = maxf(fame + (8.0 * (1.0 + power("fame")) if won else -4.0), 0.0)
	if won and v.land.ground_kind == "steppe":
		deeds.steppe = true
	if won:
		pacts.get_or_add(by, {}).calm = maxi(pacts[by].get("calm", -1), year() + (1 if age > 1 else 0))
		_warm(by, 5.0)
		deeds["repelled." + by] = true
	v.please(6.0 if won else -6.0, "war")


# --- battles in the open field -----------------------------------------------

func can_march(v: Village) -> bool:
	return v.levy().values().reduce(func(sum: int, n: int) -> int: return sum + n, 0) - v.levy().get("archer", 0) >= 8 and not v.battle.raiding() and field == null


## Everybody who can carry a weapon goes to meet them, far from the houses, or to a tribe and its fort.
func march(v: Village, against: String) -> void:
	var fort := abroad.tribes.has(against)
	var army := v.levy(fort)
	army.erase("archer")
	for kind: String in army:
		for good: String in Data.units[kind].get("takes", {}):
			v.use(good, army[kind] * int(Data.units[kind].takes[good]), "army")
	campaign = {"by": against, "army": army, "town": v.plot}
	field = abroad.build(against) if fort else Village.new(rng.randi() % 1000000, self, "stream" if steppe_band(against) else "river")
	field.camp = true
	field.time = v.time
	field.families = v.families
	field.drill = v.drill
	field.land.freeze(v.land.frozen)
	field.stock = v.stock.duplicate()
	for good: String in field.stock:
		field.stock[good] = 0
	var side := 1 if rng.randf() < 0.5 else -1
	field.land.expect(false)
	field.done = {"scouts": true, "frozen": true, "alarm": true}
	if fort:
		field.raid = {"by": against, "way": "fort", "side": side, "band": {}}
		field.battle.defend(int(Abroad.folk(against).men), side)
	else:
		field.raid = {"at": field.clock() + 45.0, "side": side, "by": against, "band": _band(against), "way": "land"}
	var camp := field.battle.camp_of(side) if fort else Village.FIRE
	var men: Array[Battle.Fighter] = []
	for kind: String in army:
		for i in army[kind]:
			men.append(field.battle.enlist(kind, camp + Vector2.from_angle(men.size() * 2.4) * (2.5 + 0.7 * sqrt(men.size()))))
	_listen(field)
	place_changed.emit()


func _field_over(won: bool) -> void:
	var by: String = campaign.by
	campaign.won = won
	fame = maxf(fame + (15.0 * (1.0 + power("fame")) if won else -8.0), 0.0)
	if abroad.tribes.has(by):
		abroad.storm_over(by, won)
	elif won:
		pacts.get_or_add(by, {}).calm = year() + 3
		_warm(by, 10.0)
		deeds["repelled." + by] = true
		if by == "bulgars" and crown.volga == "":
			crown.volga_beaten()


## Those who are left walk home with their weapons and with what they have won.
func leave_field() -> void:
	if field == null:
		return
	var v := town(campaign.town) if campaign.has("town") else home()
	if campaign.has("army"):
		for f in field.battle.ours():
			for good: String in Data.units[f.kind].get("takes", {}):
				v.gain(good, int(Data.units[f.kind].takes[good]), "army")
		for good: String in field.stock:
			v.gain(good, field.stock[good], "loot")
		v.drill = minf(v.drill + 0.25, 1.0)
		v.people.mourn(field.tally.get("fallen", 0))
		if campaign.get("won", false):
			v.please(8.0, "war")
			v.please(4.0)
		else:
			v.please(-8.0)
			if Data.peoples.has(campaign.by):
				_plan_raid(v, campaign.by)      # nobody is left to stop them
	if campaign.has("place") and not found.has(campaign.place) and (field.trial == null or field.trial.state == ""):      # those who stay finish it without the player
		parties.append({"kind": "explorers", "from": home().plot, "to": campaign.place, "left": 0.0, "whole": 1.0, "load": Data.places[campaign.place].takes.duplicate(), "families": 0, "there": true})
	campaign = {}
	field = null
	place_changed.emit()


# --- on the road -------------------------------------------------------------

## The text with the name of a people, of a tribe or of a town that has turned its back on us.
static func called(who: String) -> String:
	return ("people." if Data.peoples.has(who) else "tribe." if Data.tribes.has(who) else "town.") + who


## The same for any spot on the map. A town of ours may have a name of its own.
func known_as(id: String) -> String:
	if town(id):
		return town(id).town_name()
	return "place." + id if Data.places.has(id) else ("plot." + id if Data.plots.has(id) and not Data.tribes.has(id) else called(id))


func days_to(from: String, to: String) -> float:
	var a := _spot(from)
	var b := _spot(to)
	return maxf(a.distance_to(b) * 9.0, 0.6)


static func _spot(id: String) -> Vector2:
	var at: Array = (Data.plots.get(id, Data.places.get(id, Data.peoples.get(id)))).map
	return Vector2(at[0], at[1])


func _send(kind: String, from: String, to: String, load := {}, count := 0, who := []) -> void:
	var whole := days_to(from, to) * float(Data.rules.day_seconds)
	parties.append({"kind": kind, "from": from, "to": to, "left": whole, "whole": whole, "load": load, "families": count, "who": who})


func why_not_found(plot: String) -> String:
	if age < int(Data.plots[plot].get("age", 2)):
		return "found.age"
	if abroad.tribes.has(plot):
		return "found.tribe"
	if town(plot) or parties.any(func(p: Dictionary) -> bool: return p.kind == "settlers" and p.to == plot):
		return "found.taken"
	if parties.any(func(p: Dictionary) -> bool: return p.kind == "settlers"):
		return "found.busy"
	if home().season() >= Village.AUTUMN:
		return "found.winter"      # nobody could get a roof up in time
	if home().families < int(Data.rules.found.families) + 8:
		return "found.families"
	return "" if home().can_pay(Data.rules.found.stock) else "found.stock"


## Five families take embers from their hearths and leave.
func settle(plot: String) -> bool:
	if why_not_found(plot) != "":
		return false
	home().pay(Data.rules.found.stock, 1.0, "town")
	var who := home().send_away(int(Data.rules.found.families))
	_send("settlers", home().plot, plot, Data.rules.found.stock.duplicate(), int(Data.rules.found.families), who)
	said.emit("settlers_leave", {"town": "plot." + plot}, Vector2.INF)
	return true


func why_not_explore(place_id: String) -> String:
	var def: Dictionary = Data.places[place_id]
	if found.has(place_id):
		return "explore.done"
	if int(def.age) > age:
		return "found.age"
	if parties.any(func(p: Dictionary) -> bool: return p.kind == "explorers"):
		return "explore.busy"
	if home().clock() > float(def.get("latest_minute", 99.0)) * 60.0:
		return "explore.late"
	return "" if home().can_pay(def.takes) else "explore.stock"


func explore(place_id: String) -> bool:
	if why_not_explore(place_id) != "":
		return false
	home().pay(Data.places[place_id].takes, 1.0, "journey")
	_send("explorers", home().plot, place_id, Data.places[place_id].takes.duplicate())
	said.emit("explorers_leave", {"place": "place." + place_id}, Vector2.INF)
	return true


func _travel(dt: float) -> void:
	for p in parties.duplicate():
		p.left -= dt * (1.0 + power("march"))
		if p.kind == "voyage":
			abroad.on_the_way(p)
		if p.left > 0.0:
			continue
		if p.kind == "explorers" and (Data.places[p.to].has("overgrown") or Data.places[p.to].has("trial")) and p.left > -float(Data.rules.explorers_wait):
			if not p.get("there", false):        # they wait for the player to come along, then they manage alone
				p.there = true
				said.emit("reached." + p.to, {}, Vector2.INF)
			continue
		parties.erase(p)
		match p.kind:
			"journey", "voyage", "guards": abroad.arrive(p)
			"settlers": _arrive(p)
			"explorers": reveal(p.to)
			"caravan", "route":
				var t := town(p.to)
				var rest := {}
				for good: String in p.load:
					if t:
						var pieces := mini(p.load[good], maxi(t.room(good) - t.stock[good], 0))
						t.gain(good, pieces, "town")
						if pieces < p.load[good]:
							rest[good] = p.load[good] - pieces
				var r := route(p.from, p.to)
				if p.kind == "route" and not r.is_empty():
					if not rest.is_empty() and p.to != r.ends[0]:
						_send("route", p.to, p.from, rest)       # what found no room comes home again
					elif r.teams.size() + on_route(r) < r.size:
						r.teams.append(p.to)


## A mystic place gives its gift.
func reveal(place_id: String) -> void:
	found[place_id] = true
	said.emit("found." + place_id, {}, Vector2.INF)


## The mystic place where some of us stand and wait, "" if there is none.
func reached() -> String:
	for p in parties:
		if p.get("there", false):
			return p.to
	return ""


## The player goes with them.
func go_along() -> void:
	var to := reached()
	if to == "" or field or place().battle.raiding():
		return
	parties = parties.filter(func(p: Dictionary) -> bool: return not p.get("there", false))
	campaign = {"place": to}
	field = Village.new(rng.randi() % 1000000, self, Data.places[to].get("plot", "river"))
	field.time = now()
	field.families = 5
	field.land.freeze(home().land.frozen)
	if Data.places[to].has("trial"):
		field.stand_before(to)
	else:
		field.overgrow(to)
	_listen(field)
	place_changed.emit()


func _arrive(p: Dictionary) -> void:
	var v := Village.new(rng.randi() % 1000000, self, p.to)
	v.time = now()
	v.families = p.families
	v.people.unpack(p.get("who", []))
	for good: String in v.stock:
		v.stock[good] = 0
	for good: String in p.load:
		v.gain(good, int(p.load[good]), "town")
	v.loyalty = home().loyalty
	for e: String in Village.ESTATES:
		v.moods[e] = 75.0
	v.raid = {}
	v.visit = {}
	v.sells = home().sells.duplicate()
	v.buys = home().buys.duplicate()
	if v.season() == Village.WINTER:
		v._freeze()
	v.done.due = 0
	_add(v)
	deeds["town"] = true
	said.emit("town_founded", {"town": known_as(p.to)}, Vector2.INF)


## Waggons, boats and sleds carry from where there is plenty to where there is little, food to the hungry and wood to the cold
## first of all. No town gives away what it needs for itself.
func _share(dt: float) -> void:
	_share_wait -= dt
	if _share_wait > 0.0 or towns.size() < 2:
		return
	_share_wait = float(Data.rules.share.every_seconds) / towns.size()
	if not sharing or parties.filter(func(p: Dictionary) -> bool: return p.kind == "caravan").size() >= 1 + spare_carts():
		return
	_pair += 1
	var a := towns[_pair % towns.size()]
	var b := towns[(_pair / towns.size() + _pair + 1) % towns.size()]
	if a == b or a.battle.raiding() or b.battle.raiding():
		return
	var best := 0.3
	var what := ""
	var plenty := float(Data.rules.share.food_per_family)
	var short := [a, b].map(func(t: Village) -> bool: return t.food() < t.families * plenty)
	for t: Village in [a, b]:
		t.count_up()
	var fixed: Dictionary = route(a.plot, b.plot).get("goods", {})        # nobody brings back what a route has just carried there
	for good: String in a.stock:
		var eaten: bool = Data.goods[good].has("eat")
		if a.stock[good] < 10 or good in ["cart", "feast"] or fixed.values().any(func(list: Dictionary) -> bool: return list.has(good)) or a.put_by.has(good) or eaten and short[0] or good == "wood" and a.stock.wood < a.firewood():
			continue
		var gap: float = a.stock[good] / float(a.room(good)) - b.stock[good] / float(b.room(good))
		if eaten and short[1] or good == "wood" and b.stock.wood < b.firewood():
			gap += 1.0
		if gap > best:
			best = gap
			what = good
	for t: Village in [a, b]:
		t._sums = {}
	if what != "":
		var pieces := mini(int(Data.rules.share.load), (a.stock[what] - b.stock[what]) / 2)
		if pieces >= 3:
			a.use(what, pieces, "town")
			_send("caravan", a.plot, b.plot, {what: pieces})


# --- routes between our own towns --------------------------------------------

## The route between two towns, whichever of them it began in; empty if there is none.
func route(a: String, b: String) -> Dictionary:
	for r: Dictionary in routes:
		if a in r.ends and b in r.ends:
			return r
	return {}


## Teams go to and fro between two towns for ever and carry at each end what is on the list there.
func open_route(a: String, b: String) -> Dictionary:
	var r := route(a, b)
	if r.is_empty():
		r = {"ends": [a, b], "goods": {a: {}, b: {}}, "keep": {a: 20, b: 20}, "size": 1, "teams": [a], "rest": false}       # teams: where those stand that are not on the road
		routes.append(r)
	return r


func on_route(r: Dictionary) -> int:
	return parties.filter(func(p: Dictionary) -> bool: return p.kind == "route" and p.from in r.ends and p.to in r.ends).size()


## The first team of a route comes from the town itself, every other one needs a waggon or a sled.
func spare_carts() -> int:
	return maxi(towns.reduce(func(sum: int, t: Village) -> int: return sum + t.stock.cart, 0) - routes.reduce(func(sum: int, r: Dictionary) -> int: return sum + r.size - 1, 0), 0)


func more_teams(r: Dictionary, by: int) -> void:
	if by < 0 and r.size <= 1 or by > 0 and spare_carts() < 1:
		return
	r.size += by
	if by > 0:
		r.teams.append(r.ends[0])
	elif not r.teams.is_empty():      # otherwise the next one to arrive goes home
		r.teams.pop_back()


func team_load() -> int:
	return roundi(float(Data.rules.route.load) * (1.0 + power("load")))


## Minutes there and back.
func round_trip(r: Dictionary) -> float:
	return days_to(r.ends[0], r.ends[1]) * float(Data.rules.day_seconds) / (1.0 + power("march")) / 30.0


## How many pieces of a good a team takes along with each journey. All goods together fill one team.
func set_load(r: Dictionary, from: String, good: String, pieces: int) -> void:
	var list: Dictionary = r.goods[from]
	var others: int = list.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0) - list.get(good, 0)
	list[good] = clampi(pieces, 0, team_load() - others)
	if list[good] == 0:
		list.erase(good)


## What a team would find to load now: nothing that the town wants to keep, and nothing there is no room for over there.
func cargo(r: Dictionary, from: String) -> Dictionary:
	var a := town(from)
	var b := town(r.ends[0] if from == r.ends[1] else r.ends[1])
	var load := {}
	for good: String in r.goods[from]:
		var coming: int = parties.reduce(func(sum: int, p: Dictionary) -> int: return sum + (p.load.get(good, 0) if p.to == b.plot and p.kind in ["route", "caravan"] else 0), 0)
		var pieces := mini(mini(r.goods[from][good], a.stock[good] - maxi(r.keep[from], a.put_by.get(good, 0))), b.room(good) - b.stock[good] - coming)
		if pieces > 0:
			load[good] = pieces
	return load


func _drive() -> void:
	for r: Dictionary in routes:
		for from: String in r.teams.duplicate():
			var to: String = r.ends[0] if from == r.ends[1] else r.ends[1]
			if town(from).battle.raiding() or town(to).battle.raiding() or r.rest and from == r.ends[0]:
				continue
			var load := cargo(r, from)
			var few := func(what: Dictionary, at: String) -> bool:         # not worth the way
				var pieces: int = what.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
				return pieces < mini(5, r.goods[at].values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)) or pieces == 0
			if not r.rest and few.call(load, from) and few.call(cargo(r, to), to):
				continue
			for good: String in load:
				town(from).use(good, load[good], "town")
			r.teams.erase(from)
			_send("route", from, to, load)


# --- growing -----------------------------------------------------------------

func newcomers(v: Village) -> int:
	if v.loyalty < 35.0:
		return 0
	return int(2.0 + v.loyalty / 25.0 + fame / 25.0 + power("growth"))


func great_work_done(v: Village, type: String) -> void:
	deeds[type] = true
	fame += 25.0
	for i in int(Data.buildings[type].gives.get("masters", 0)):
		masters.append("")
	v.celebrate(20.0)
	_sum()


func inventions_made(of_age := 1) -> int:
	return known.keys().filter(func(id: String) -> bool: return int(Data.inventions[id].age) == of_age).size()


## What still stands between the people and the next age: [what, how much there is, how much it takes].
func steps() -> Array:
	if age >= LAST_AGE:
		return []
	var rules: Dictionary = Data.rules["age%d" % (age + 1)]
	var first := ["thing", home().count("thing"), 1] if age == 1 else ["deeds", goals().filter(func(g: Array) -> bool: return g[1]).size(), goals().size()]
	return [first, ["families", families(), int(rules.families)], ["inventions", inventions_made(age), int(rules.inventions)], ["loyalty", int(home().loyalty), int(rules.loyalty)]]


func can_elect() -> bool:
	return age < LAST_AGE and field == null and not home().battle.raiding() and steps().all(func(s: Array) -> bool: return s[1] >= s[2])


## The assembly chooses a chief and the village becomes a hillfort; the chiefs choose a prince and it becomes a principality.
func elect() -> bool:
	if not can_elect():
		return false
	age += 1
	age_year = year()
	ages[age] = age_year
	masters.append("")
	told_finish = false
	for people: String in Data.peoples:
		if int(Data.peoples[people].get("until", 99)) < age:       # they are gone from now on
			if demand.get("by", "") == people:
				demand = {}
			for t in towns:
				if t.raid.get("by", "") == people and not t.battle.raiding():
					t.raid = {}
	for t in towns:
		t.celebrate(14.0)
	_sum()
	age_began.emit(age)
	return true


## The goals of this age and how far they have come.
func goals() -> Array:
	if age >= 4:
		return [["coronation", crown.crowned >= 0], ["faith", crown.faith != ""], ["house", crown.faith != "" and deeds.has(Data.crown.faiths[crown.faith].great)],
			["goldpalace", deeds.has("goldpalace")], ["citadel", deeds.has("citadel")], ["volga", crown.volga != ""]]
	if age == 3:
		return [["offices", court.offices.size() >= Data.court.offices.size()], ["tribes", abroad.bound() >= 3], ["steppe", deeds.has("steppe")],
			["voyage", deeds.has("voyage")], ["highfort", deeds.has("highfort")], ["dragonyard", deeds.has("dragonyard")]]
	return [["rampart", home().land.ramparts.size() >= 20], ["town", towns.size() > 1 or deeds.has("town")], ["shore", found.has("shore")],
		["khazars", deeds.has("repelled.khazars") or pacts.get("khazars", {}).get("married", false) or relations.khazars >= 40.0], ["greathall", deeds.has("greathall")]]


func all_done() -> bool:
	return age >= LAST_AGE and goals().all(func(g: Array) -> bool: return g[1])


# --- saving ------------------------------------------------------------------

func save() -> Dictionary:
	var d := {"version": VERSION, "towns": towns.map(func(t: Village) -> Dictionary: return t.save()), "field": field.save() if field else {}, "rng": rng.state,
		"court": court.save(), "abroad": abroad.save(), "crown": crown.save(), "omens": omens.save()}
	for key: String in SAVED:
		d[key] = get(key)
	return d


## True if a save or the note about it is of a kind that this version reads.
static func opens(d: Dictionary) -> bool:
	return d.get("version", 0) >= OLDEST and d.get("version", 0) <= VERSION


static func restore(d: Dictionary) -> Realm:
	var r := Realm.new()
	for key: String in SAVED:
		if not d.has(key):           # a save from before there was such a thing
			continue
		var value: Variant = d[key]
		if key == "relations":        # and the neighbours that came later
			for people: String in Data.peoples:
				value.get_or_add(people, float(Data.peoples[people].start))
		if value is Array:
			(r.get(key) as Array).assign(value)
		else:
			r.set(key, value)
	r.ages[r.age] = r.age_year
	r.rng.state = d.rng
	r.crown.restore(d.get("crown", {}))
	r._sum()
	for t: Dictionary in d.towns:
		r._add(Village.restore(t, r))
	if not d.field.is_empty():
		r.field = Village.restore(d.field, r)
		r._listen(r.field)
	r.court.restore(d.get("court", {}))
	r.abroad.restore(d.get("abroad", {}))
	r.omens.restore(d.get("omens", {}))
	return r
