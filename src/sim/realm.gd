class_name Realm extends RefCounted
## The whole people: its towns, what it has learned, its gods, laws and neighbours, and whoever is on the road.
## No graphics; the numbers are in data/*.json.

signal said(key: String, args: Dictionary, at: Vector2)   # news that belongs to no place on the screen
signal asked                                               # a neighbour waits for an answer
signal place_changed                                       # another town or a battlefield is to be seen now
signal age_began(index: int)
signal ended                                               # the last fire of the last town is out
signal finished                                            # everything this version has to offer is done

const VERSION := 4
const SAVED := ["here", "cozy", "age", "age_year", "known", "masters", "studied", "patron", "favour", "laws", "voted", "relations", "pacts", "fame",
	"found", "parties", "demand", "campaign", "deeds", "told_finish"]

var towns: Array[Village] = []
var here := 0                          # the town on the screen
var field: Village                     # a battlefield or a mystic place while somebody of us is there, else null
var cozy := false
var age := 1
var age_year := 0                      # the year in which this age began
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
var demand := {}                       # {"by", "town", "takes", "until", "bargained"}
var campaign := {}                     # what the men in the field are fighting for: {"by", "army", "town"}
var deeds := {}                        # goals reached
var told_finish := false
var rng := RandomNumberGenerator.new()

var _powers := {}
var _elsewhere := 0.0
var _share_wait := 0.0
var _pair := 0


static func begin(from_seed: int, easy := false) -> Realm:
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
		_elsewhere = 0.0
	if towns.is_empty():
		return
	_learn(dt / 60.0)
	_travel(dt)
	_share(dt)
	for god: String in favour:
		var least := 50.0 if god == patron else 0.0
		favour[god] = maxf(favour[god] - dt / 60.0 * float(Data.rules.offering.fades), least)
	for law: String in laws.keys():
		if now() >= laws[law]:
			laws.erase(law)
			said.emit("law_ends", {"law": "law." + law}, Vector2.INF)
	if not demand.is_empty() and now() >= demand.until:
		answer("refuse")
	_sum()


## A town nobody looks at follows the same rules in larger steps; in a fight it needs the small ones, and its captain leads.
func _run(t: Village, dt: float) -> void:
	var steps := 10 if t.battle.raiding() or t.under_arms() else 1
	for i in steps:
		t.tick(dt / steps)
	if t.battle.raiding() and t.under_arms() and t._once("led"):
		t.battle.let_captain_lead()


func _hear(key: String, args: Dictionary, _at: Vector2, plot: String) -> void:
	if (field or towns[mini(here, towns.size() - 1)].plot != plot) and key in ["riders", "raid_won", "raid_left", "hearth_out", "want_food", "want_warmth", "family_lost_food", "family_lost_warmth", "family_lost_peace", "great_stage"]:
		said.emit("elsewhere", {"town": "town." + plot, "news": key, "args": args}, Vector2.INF)


func _town_fell(_won: bool, plot: String) -> void:
	var v := town(plot)
	if towns.size() <= 1:
		ended.emit()
		return
	var shown := place() == v
	towns.erase(v)
	here = clampi(here, 0, towns.size() - 1)
	said.emit("town_lost", {"town": "town." + plot}, Vector2.INF)
	if shown:
		here = 0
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
		_give(Data.gods[god].gives, favour[god] / 100.0 * (1.5 if god == patron else 1.0))
	for law: String in laws:
		_give(Data.laws[law].gives, 1.0)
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
func why_not_learn(id: String) -> String:
	var def: Dictionary = Data.inventions[id]
	if known.has(id):
		return "learn.known"
	if int(def.age) > age:
		return "learn.age"
	if def.has("place") and not found.has(def.place):
		return "learn.place." + def.place
	if def.get("after", []).any(func(a: String) -> bool: return not known.has(a)):
		return "learn.after"
	if def.has("from") and not friendly(def.from):
		return "learn.from"
	return ""


## Nobody teaches an enemy.
func friendly(people: String) -> bool:
	return relations[people] >= 10.0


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
	return 1.0 + power("learning") + float(Data.rules.masters.work_bonus) * mini(hands, 3)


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


## How each estate thinks about a law today: estate -> [families, share that says yes].
func opinion(law: String, treat := false) -> Dictionary:
	var list := {}
	for e: String in Village.ESTATES:
		var heads := 0
		var mood := 0.0
		for t in towns:
			var h: int = t.heads()[e]
			heads += h
			mood += t.moods[e] * h
		if heads > 0:
			list[e] = [heads, clampf(0.5 + 0.17 * float(Data.laws[law].votes[e]) + (mood / heads - 55.0) * 0.006 + (float(Data.rules.speech) if treat else 0.0), 0.0, 1.0)]
	return list


func yes_share(law: String, treat := false) -> float:
	var yes := 0.0
	var all := 0
	var list := opinion(law, treat)
	for e: String in list:
		yes += list[e][0] * list[e][1]
		all += list[e][0]
	return yes / maxf(all, 1.0)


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
		home().pay(treat_cost())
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
	if not (v.has("idol") or v.has("temple")) or v.stock[good] < offering_cost(good):
		return false
	v.stock[good] -= offering_cost(good)
	favour[god] = minf(favour[god] + float(Data.rules.offering.favour) * (1.5 if v.has("temple") else 1.0), 100.0)
	v.please(2.0)
	_sum()
	said.emit("offered", {"god": "god." + god}, Vector2.INF)
	return true


func choose_patron(god: String) -> bool:
	if not known.has("holy_grove") or god == patron:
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


func give(people: String, good: String) -> bool:
	var v := home()
	if why_no_gift(people) != "" or v.stock[good] < gift_cost(good):
		return false
	v.stock[good] -= gift_cost(good)
	pacts.get_or_add(people, {}).gift = season_count()
	_warm(people, float(Data.rules.gift.relation) * (1.5 if good in Data.peoples[people].likes else 1.0))
	said.emit("gift_sent", {"by": "people." + people}, Vector2.INF)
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
	v.stock.feast -= ceili(v.families / 4.0)
	pacts.get_or_add(people, {}).married = true
	pacts[people].calm = year() + 5
	_warm(people, 25.0)
	v.celebrate(10.0)
	said.emit("wedding", {"by": "people." + people}, Vector2.INF)
	return true


## The weakest town draws every enemy: fewest hands for the most goods.
func _weakest() -> Village:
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
	for people: String in neighbours():
		if not Data.peoples[people].has("band") or calm(people) or relations[people] >= 40.0:
			continue
		var years := year() - age_year
		if people == "avars" or people == "khazars" and years >= 1 or people == "varangians" and years >= 2 and relations[people] < 10.0 and years % 2 == 0:
			_weakest().done["ask." + people] = false


func _merchants(t: Village) -> Array:
	var list := []
	var who := neighbours().filter(func(p: String) -> bool: return relations[p] > -15.0)
	if t.gifts.has("trade"):
		who.append_array(who)
	for minute: float in Data.rules.trader.later_minutes:
		if who.is_empty():
			break
		var people: String = who.pop_at(rng.randi() % who.size())
		var sells := {}
		for good: String in Data.peoples[people].sells:
			sells[good] = ceili(int(Data.peoples[people].sells[good]) * rng.randf_range(0.7, 1.2) * (1.0 + t.gifts.get("trade", 0.0)))
		list.append({"by": people, "minute": minute, "sells": sells})
	return list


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
		if v.done.get("ask." + people, true) == false and v.clock() / 60.0 >= {"avars": 11.3, "khazars": 10.9, "varangians": 6.8}[people]:
			v.done["ask." + people] = true
			demand = {"by": people, "town": v.plot, "takes": _wants(people, v), "until": now() + 110.0, "bargained": false}
			said.emit("demand", {"by": "people." + people}, Vector2.INF)
			asked.emit()
			return


func _wants(people: String, v: Village) -> Dictionary:
	match Data.peoples[people].asks:
		"furs": return {"fur": v.hearths_burning()}
		"silver": return {"silver": 4 + v.families / 4}
	var takes := {"fur": ceili(v.families / 2.0)}
	takes[v._plenty(Village.edible()) if v.food() > 0 else "bread"] = v.families * 2
	return takes


## pay, bargain, refuse, or meet them in the field.
func answer(how: String) -> bool:
	var v := town(demand.town)
	var by: String = demand.by
	if v == null:
		demand = {}
		return false
	var facts := {"by": "people." + by}
	match how:
		"pay":
			if not v.can_pay(demand.takes):
				return false
			v.pay(demand.takes)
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
	var count := int(Data.rules.raid.riders) + int(Data.rules.raid.more_each_year) * years
	if people == "varangians":
		count = 10 * (1 + years / 2)
	count = mini(count, int(Data.rules.raid.most))
	var band := {}
	for kind: String in Data.peoples[people].band:
		band[kind] = roundi(count * float(Data.peoples[people].band[kind]))
	return band


func _plan_raid(v: Village, by: String) -> void:
	var way: String = Data.peoples[by].way
	var at := {"ice": rng.randf_range(16.8, 17.3), "land": rng.randf_range(12.9, 13.6), "ship": rng.randf_range(8.4, 9.2)}[way] as float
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
	if won:
		pacts.get_or_add(by, {}).calm = maxi(pacts[by].get("calm", -1), year() + (1 if age > 1 else 0))
		_warm(by, 5.0)
		deeds["repelled." + by] = true
	v.please(6.0 if won else -6.0, "war")


# --- battles in the open field -----------------------------------------------

func can_march(v: Village) -> bool:
	return v.levy().values().reduce(func(sum: int, n: int) -> int: return sum + n, 0) - v.levy().get("archer", 0) >= 8 and not v.battle.raiding() and field == null


## Everybody who can carry a weapon goes to meet them, far from the houses.
func march(v: Village, against: String) -> void:
	var army := v.levy()
	army.erase("archer")
	for kind: String in army:
		for good: String in Data.units[kind].get("takes", {}):
			v.stock[good] -= army[kind] * int(Data.units[kind].takes[good])
	campaign = {"by": against, "army": army, "town": v.plot}
	field = Village.new(rng.randi() % 1000000, self, "stream" if against in ["khazars", "avars"] else "river")
	field.camp = true
	field.time = v.time
	field.families = v.families
	field.drill = v.drill
	field.land.freeze(v.land.frozen)
	field.stock = v.stock.duplicate()
	for good: String in field.stock:
		field.stock[good] = 0
	var side := 1 if rng.randf() < 0.5 else -1
	field.raid = {"at": field.clock() + 45.0, "side": side, "by": against, "band": _band(against), "way": "land"}
	field.land.expect(false)
	field.done = {"scouts": true, "frozen": true, "alarm": true}
	var men: Array[Battle.Fighter] = []
	for kind: String in army:
		for i in army[kind]:
			men.append(field.battle.enlist(kind, Village.FIRE + Vector2.from_angle(men.size() * 2.4) * (2.5 + 0.7 * sqrt(men.size()))))
	_listen(field)
	place_changed.emit()


func _field_over(won: bool) -> void:
	var by: String = campaign.by
	campaign.won = won
	fame = maxf(fame + (15.0 * (1.0 + power("fame")) if won else -8.0), 0.0)
	if won:
		pacts.get_or_add(by, {}).calm = year() + 3
		_warm(by, 10.0)
		deeds["repelled." + by] = true


## Those who are left walk home with their weapons and with what they have won.
func leave_field() -> void:
	if field == null:
		return
	var v := town(campaign.town) if campaign.has("town") else home()
	if campaign.has("army"):
		for f in field.battle.ours():
			for good: String in Data.units[f.kind].get("takes", {}):
				v.gain(good, int(Data.units[f.kind].takes[good]))
		for good: String in field.stock:
			v.gain(good, field.stock[good])
		v.drill = minf(v.drill + 0.25, 1.0)
		if campaign.get("won", false):
			v.please(8.0, "war")
			v.please(4.0)
		else:
			v.please(-8.0)
			_plan_raid(v, campaign.by)      # nobody is left to stop them
	if campaign.has("place") and not found.has(campaign.place):      # those who stay finish it without the player
		parties.append({"kind": "explorers", "from": home().plot, "to": campaign.place, "left": 0.0, "whole": 1.0, "load": Data.places[campaign.place].takes.duplicate(), "families": 0, "there": true})
	campaign = {}
	field = null
	place_changed.emit()


# --- on the road -------------------------------------------------------------

func days_to(from: String, to: String) -> float:
	var a := _spot(from)
	var b := _spot(to)
	return maxf(a.distance_to(b) * 9.0, 0.6)


static func _spot(id: String) -> Vector2:
	var at: Array = (Data.plots[id] if Data.plots.has(id) else Data.places[id]).map
	return Vector2(at[0], at[1])


func _send(kind: String, from: String, to: String, load := {}, count := 0) -> void:
	var whole := days_to(from, to) * float(Data.rules.day_seconds)
	parties.append({"kind": kind, "from": from, "to": to, "left": whole, "whole": whole, "load": load, "families": count})


func why_not_found(plot: String) -> String:
	if age < 2:
		return "found.age"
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
	home().pay(Data.rules.found.stock)
	home().send_away(int(Data.rules.found.families))
	_send("settlers", home().plot, plot, Data.rules.found.stock.duplicate(), int(Data.rules.found.families))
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
	return "" if home().can_pay(def.takes) else "explore.stock"


func explore(place_id: String) -> bool:
	if why_not_explore(place_id) != "":
		return false
	home().pay(Data.places[place_id].takes)
	_send("explorers", home().plot, place_id, Data.places[place_id].takes.duplicate())
	said.emit("explorers_leave", {"place": "place." + place_id}, Vector2.INF)
	return true


func _travel(dt: float) -> void:
	for p in parties.duplicate():
		p.left -= dt * (1.0 + power("march"))
		if p.left > 0.0:
			continue
		if p.kind == "explorers" and Data.places[p.to].get("overgrown", false) and p.left > -float(Data.rules.explorers_wait):
			if not p.get("there", false):        # they wait for the player to come along, then they manage alone
				p.there = true
				said.emit("reached." + p.to, {}, Vector2.INF)
			continue
		parties.erase(p)
		match p.kind:
			"settlers": _arrive(p)
			"explorers": reveal(p.to)
			"caravan":
				var t := town(p.to)
				for good: String in p.load:
					if t:
						t.gain(good, mini(p.load[good], maxi(t.room(good) - t.stock[good], 0)))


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
	field = Village.new(rng.randi() % 1000000, self, "river")
	field.time = now()
	field.families = 5
	field.land.freeze(home().land.frozen)
	field.overgrow(to)
	_listen(field)
	place_changed.emit()


func _arrive(p: Dictionary) -> void:
	var v := Village.new(rng.randi() % 1000000, self, p.to)
	v.time = now()
	v.families = p.families
	for good: String in v.stock:
		v.stock[good] = 0
	for good: String in p.load:
		v.gain(good, int(p.load[good]))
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
	said.emit("town_founded", {"town": "town." + p.to}, Vector2.INF)


## Waggons, boats and sleds carry from where there is plenty to where there is little, food to the hungry and wood to the cold
## first of all. No town gives away what it needs for itself.
func _share(dt: float) -> void:
	_share_wait -= dt
	if _share_wait > 0.0 or towns.size() < 2:
		return
	_share_wait = float(Data.rules.share.every_seconds) / towns.size()
	var carts: int = towns.reduce(func(sum: int, t: Village) -> int: return sum + t.stock.cart, 0)
	if parties.filter(func(p: Dictionary) -> bool: return p.kind == "caravan").size() >= 1 + carts:
		return
	_pair += 1
	var a := towns[_pair % towns.size()]
	var b := towns[(_pair / towns.size() + _pair + 1) % towns.size()]
	if a == b or a.battle.raiding() or b.battle.raiding():
		return
	var best := 0.3
	var what := ""
	var plenty := float(Data.rules.share.food_per_family)
	for good: String in a.stock:
		var eaten: bool = Data.goods[good].has("eat")
		if a.stock[good] < 10 or good in ["cart", "feast"] or a.put_by.has(good) or eaten and a.food() < a.families * plenty or good == "wood" and a.stock.wood < a.firewood():
			continue
		var gap: float = a.stock[good] / float(a.room(good)) - b.stock[good] / float(b.room(good))
		if eaten and b.food() < b.families * plenty or good == "wood" and b.stock.wood < b.firewood():
			gap += 1.0
		if gap > best:
			best = gap
			what = good
	if what != "":
		var pieces := mini(int(Data.rules.share.load), (a.stock[what] - b.stock[what]) / 2)
		if pieces >= 3:
			a.stock[what] -= pieces
			_send("caravan", a.plot, b.plot, {what: pieces})


# --- growing -----------------------------------------------------------------

func newcomers(v: Village) -> int:
	if v.loyalty < 35.0:
		return 0
	return int(2.0 + v.loyalty / 25.0 + v.families * 0.1 + fame / 25.0 + power("growth"))


func great_work_done(v: Village, type: String) -> void:
	deeds[type] = true
	fame += 25.0
	v.celebrate(20.0)
	_sum()


func inventions_made() -> int:
	return known.keys().filter(func(id: String) -> bool: return int(Data.inventions[id].age) == 1).size()


## What still stands between a village and its first chief: [what, how much there is, how much it takes].
func steps_to_age2() -> Array:
	var rules: Dictionary = Data.rules.age2
	return [["thing", home().count("thing"), 1], ["families", families(), int(rules.families)], ["inventions", inventions_made(), int(rules.inventions)], ["loyalty", int(home().loyalty), int(rules.loyalty)]]


func can_elect() -> bool:
	return age == 1 and field == null and not home().battle.raiding() and steps_to_age2().all(func(s: Array) -> bool: return s[1] >= s[2])


## The assembly chooses a chief: the village becomes a hillfort.
func elect() -> bool:
	if not can_elect():
		return false
	age = 2
	age_year = year()
	masters.append("")
	if demand.get("by", "") == "avars":
		demand = {}
	for t in towns:
		if t.raid.get("by", "") == "avars" and not t.battle.raiding():
			t.raid = {}
		t.celebrate(14.0)
	age_began.emit(2)
	return true


## The goals of the second age and how far they have come.
func goals() -> Array:
	return [["rampart", home().land.ramparts.size() >= 20], ["town", towns.size() > 1 or deeds.has("town")], ["shore", found.has("shore")],
		["khazars", deeds.has("repelled.khazars") or pacts.get("khazars", {}).get("married", false) or relations.khazars >= 40.0], ["greathall", deeds.has("greathall")]]


func all_done() -> bool:
	return age >= 2 and goals().all(func(g: Array) -> bool: return g[1])


# --- saving ------------------------------------------------------------------

func save() -> Dictionary:
	var d := {"version": VERSION, "towns": towns.map(func(t: Village) -> Dictionary: return t.save()), "field": field.save() if field else {}, "rng": rng.state}
	for key: String in SAVED:
		d[key] = get(key)
	return d


static func restore(d: Dictionary) -> Realm:
	var r := Realm.new()
	for key: String in SAVED:
		var value: Variant = d[key]
		if value is Array:
			(r.get(key) as Array).assign(value)
		else:
			r.set(key, value)
	r.rng.state = d.rng
	r._sum()
	for t: Dictionary in d.towns:
		r._add(Village.restore(t, r))
	if not d.field.is_empty():
		r.field = Village.restore(d.field, r)
		r._listen(r.field)
	return r
