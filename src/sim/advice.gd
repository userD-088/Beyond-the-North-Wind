class_name Advice extends RefCounted
## What the elders say: always the one thing that matters most right now. New players learn the game from this.

## {"key": text key without "advice.", "type": building to place, "site": workshop to staff or to leave, "page": page to open, "town": town to visit}
static func of(v: Village) -> Dictionary:
	if v.quest != "":
		return {"key": "none"}       # its own panel says what to do
	var minute := v.clock() / 60.0
	var season := v.season()
	if v.battle.raiding():
		return _in_battle(v)
	if v.under_arms():
		return _on_guard(v)
	for s in v.sites:
		if s.type == "woodcutter" and s.note == "no_trees":
			return {"key": "no_trees", "site": s.id}
		if s.staffed and s.get("idle", 0.0) > 20.0 and _wants_hands(v):
			return {"key": "leave", "site": s.id}
	var idle := _unstaffed(v)
	if idle >= 0 and v.free_families() > 0:
		return {"key": "staff", "site": idle}
	if v.want.food > 0.0 and not _planned(v, "pier"):
		return {"key": "pier", "type": "pier"}
	# the plan of a careful village, in the order that has proved itself
	var plan := [["woodcutter", 1, "woodcutter"], ["woodcutter", 2, "woodcutter2"], ["pier", 1, "pier"], ["woodcutter", 3, "woodcutter2"], ["hunter", 1, "hunter"], ["house", 2, "house"], ["field", 1, "field"],
		["house", 3, "house"], ["landing", 1, "landing"], ["house", 4, "house2"], ["smithy", 1, "smithy"], ["bakery", 1, "bakery"], ["store", 1, "store"], ["tower", 1, "tower"]]
	for p: Array in plan:
		if _planned_count(v, p[0]) >= int(p[1]):
			continue
		if p[0] == "field" and minute > 8.5 or p[0] == "landing" and minute > 9.4 or p[0] == "bakery" and season == Village.WINTER and v.stock.rye == 0 \
				or p[0] == "hunter" and minute > 9.5 or p[0] == "smithy" and v.done.has("trader_left") and v.stock.iron == 0 or p[0] == "house" and v.homes() >= v.families and season >= Village.AUTUMN:
			continue
		if not v.unlocked(p[0]):
			continue
		if v.can_pay(Village.price(p[0])):
			return {"key": p[2], "type": p[0]}
		return {"key": "learn", "page": "learn"} if _idle_master(v) else {"key": "wait_wood", "type": p[0]}
	if not v.done.has("raid") and v.raid.has("way"):
		if v.raid.way == "ice" and v.land.frozen and v.land.holes.is_empty() and v.chop.is_empty():
			return {"key": "chop"}
		if v.land.fences.size() < 20 and v.unlocked("fence"):
			return {"key": "fence", "type": "fence"}
		if v.path_known() and v.battle.open_road():
			return {"key": "fence_gap", "type": "fence"}
		if v.clock() > v.raid_at - 50.0 and not v.has("tower"):
			return {"key": "muster"}
	if season >= Village.AUTUMN and v.stock.wood < v.firewood():
		return {"key": "firewood"}
	if v.realm:
		# the first winter needs all the wood there is, for the stakes and for the fires
		var more := _beyond(v) if v.year() > 0 or v.done.has("raid") else ({"key": "learn", "page": "learn"} if _idle_master(v) else {})
		if not more.is_empty():
			return more
	return {"key": "after_raid" if v.done.has("raid") else ("calm_winter" if season == Village.WINTER else "calm")}


static func _idle_master(v: Village) -> bool:
	return v.realm != null and "" in v.realm.masters and not teachable(v.realm).is_empty()


## Everything a master could work on right now.
static func teachable(r: Realm) -> Array:
	return Data.inventions.keys().filter(func(id: String) -> bool: return r.why_not_learn(id) == "" and r.master_on(id) < 0)


## The law most likely to pass, "" if none would.
static func best_law(r: Realm) -> String:
	var best := ""
	var most := 0.55
	for law: String in Data.laws:
		if int(Data.laws[law].age) <= r.age and not r.laws.has(law) and r.yes_share(law) > most:
			most = r.yes_share(law)
			best = law
	return best


## What the town will harvest and catch in a year from what stands there or is being built, in portions.
static func larder(v: Village) -> float:
	var sum := 0.0
	for s in v.sites:
		match s.type:
			"pier": sum += 48.0 * v.skill("pier")
			"field": sum += 80.0 * s.soil * v.skill("field") * float(s.crop != "flax")
			"garden": sum += 50.0 * v.skill("garden")
			"gatherer": sum += 28.0
			"hunter": sum += 14.0
			"farmyard": sum += 36.0 * v.skill("farmyard")
			"orchard": sum += 60.0
	return sum


## The workshops in the order in which each one finds what it needs.
const CHAIN := ["sawpit", "store", "beekeeper", "idol", "weaver", "tailor", "gatherer", "claypit", "potter", "garden", "brewery", "farmyard", "smokehouse", "herbalist", "feasthall", "well", "carpenter", "tanner",
	"bowyer", "mill", "collier", "bogpit", "bloomery", "orchard", "bath", "carver", "chandler", "market", "boatyard", "furrier", "cooper", "cartwright", "tarkiln", "ropewalk", "barracks", "stable", "armourer", "goldsmith", "temple", "clanhouse"]

## Once the first plan is fulfilled: more people, more kinds of goods, and the steps to the next age.
static func _beyond(v: Village) -> Dictionary:
	var r := v.realm
	var season := v.season()
	if r.can_elect():
		return {"key": "elect", "page": "goals"}
	if r.reached() != "":
		return {"key": "reached", "page": "realm"}
	if _idle_master(v):
		return {"key": "learn", "page": "learn"}
	if v.homes() <= v.families + 2 and v.clock() < Village.season_start(Village.AUTUMN):
		return _wish(v, "clanhouse" if v.unlocked("clanhouse") and v.can_pay(Village.price("clanhouse")) and v.put_by.is_empty() else "house", "house_more")
	if larder(v) < v.families * 28.0 * (1.0 - v.power("less_food")) and v.families > 6:
		if season <= Village.SUMMER and v.clock() < 480.0 and _planned_count(v, "field") <= _planned_count(v, "pier"):
			return _wish(v, "field", "more_food")
		return _wish(v, "pier", "more_food")
	if _planned_count(v, "woodcutter") < 3 + v.families / 8:
		return _wish(v, "woodcutter", "more_wood")
	if _planned_count(v, "thing") == 0:
		return _wish(v, "thing", "thing")
	if r.why_no_vote() == "" and r.laws.size() < r.law_slots() and best_law(r) != "":
		return {"key": "vote", "page": "thing"}
	if v == r.home() and season < Village.WINTER:
		for t in r.towns:
			var roofs: int = t.sites.reduce(func(sum: int, s: Dictionary) -> int: return sum + int(Data.buildings[s.type].get("homes", 0)), 0)
			if t != v and roofs < t.families and t.can_pay(Village.price("house")):
				return {"key": "town_roofs", "town": t.plot}
			if t != v and larder(t) < t.families * 14.0 and t.can_pay(Village.price("pier")):
				return {"key": "town_food", "town": t.plot}
	if r.age >= 2 and v == r.home():
		if r.known.has("rampart") and v.land.ramparts.size() < 20 and v.stock.wood > 60:
			return {"key": "rampart", "type": "rampart"}
		if r.why_not_explore("shore") == "":
			return {"key": "shore", "page": "realm"}
		if r.towns.size() == 1 and r.why_not_found("river") == "":
			return {"key": "settle", "page": "realm"}
		if v.unlocked("greathall"):
			var next := _great_work(v)
			if not next.is_empty():
				return next
	if v._extra.is_empty() and v.stock.wood >= 40 and season < Village.WINTER:
		for s in v.sites:
			if s.type == "house" and v.why_not_add(s, "wing", v.spot_for(s, "wing")) == "":
				return {"key": "annex", "site": s.id}
	if v.free_families() > 0:
		var first := ""
		for t: String in CHAIN:
			if v.unlocked(t) and _planned_count(v, t) == 0 and not (Data.buildings[t].has("crops") and season >= Village.AUTUMN):
				if v.can_pay(Village.price(t)) and v.stock.wood - int(Village.price(t).get("wood", 0)) >= (v.families * 5 if season >= Village.AUTUMN else 10):
					return {"key": "chain", "type": t}
				first = t if first == "" else first
		if first != "" and season < Village.WINTER:
			return {"key": "wait_goods", "type": first}
	return {}


## The great work wants its goods first, then hands. While something is lacking the town saves up, and builds who can make it.
static func _great_work(v: Village) -> Dictionary:
	var all := v.sites.filter(func(s: Dictionary) -> bool: return s.has("stage"))
	if all.is_empty():
		return {"key": "greathall", "type": "greathall"}
	var s: Dictionary = all[0]
	if s.built >= 1.0 or s.staffed:
		return {}
	if not s.waiting:
		return {"key": "great_hands", "site": s.id}
	var lack := _lacking(v)
	if lack.is_empty():
		return {}
	if "linen" in lack and v.season() < Village.AUTUMN:
		var fields := v.sites.filter(func(f: Dictionary) -> bool: return Data.buildings[f.type].get("crops", {}).has("flax"))
		var bare := fields.filter(func(f: Dictionary) -> bool: return f.sown < 0.0)
		if not bare.is_empty() and not fields.any(func(f: Dictionary) -> bool: return f.crop == "flax"):
			return {"key": "flax", "site": bare[0].id}
	if v.free_families() > 0:
		for good: String in lack:
			var t := _missing_for(v, good)
			if t != "":
				return _wish(v, t, "chain")
	return {"key": "great_goods", "site": s.id}


## What the great work still waits for.
static func _lacking(v: Village) -> Array:
	return v.put_by.keys().filter(func(good: String) -> bool: return v.stock[good] < int(v.put_by[good]))


## What has to be built so that more of this good comes in: who makes it, a second one if the first has all it needs,
## or who brings what is short there. "" if nobody can be built for it.
static func _missing_for(v: Village, good: String, deep := 0) -> String:
	for t: String in Data.buildings:
		if not v.unlocked(t):
			continue
		for r: Dictionary in v.recipes_of(t):
			if not r.makes.has(good):
				continue
			if _planned_count(v, t) == 0:
				return t
			var short: Array = r.get("takes", {}).keys().filter(func(g: String) -> bool: return v.stock[g] < int(r.takes[g]))
			if short.is_empty():
				return t if _planned_count(v, t) < 2 else ""
			var before := _missing_for(v, short[0], deep + 1) if deep < 3 else ""
			if before != "":
				return before
	return ""


static func _wish(v: Village, type: String, key: String) -> Dictionary:
	return {"key": key, "type": type} if v.can_pay(Village.price(type)) else {"key": "wait_goods", "type": type}


static func _in_battle(v: Village) -> Dictionary:
	if v.battle.men().is_empty():
		return {"key": "no_spears"} if v.battle.alive("archer").is_empty() else {"key": "archers_only"}
	if v.battle.rally > 0.0:
		return {"key": "fleeing"}
	if v.battle.phase in ["flee", "leave"]:
		return {"key": "driven_off"}
	if v.battle.men().any(func(f: Battle.Fighter) -> bool: return f.order == Battle.Order.HOLD):
		return {"key": "holding"}
	return {"key": "hold"}


static func _on_guard(v: Village) -> Dictionary:
	if v.battle.men().any(func(f: Battle.Fighter) -> bool: return f.brace or f.order == Battle.Order.HOLD):
		return {"key": "ready"}
	return {"key": "line"}


static func _planned_count(v: Village, type: String) -> int:
	return v.sites.reduce(func(sum: int, s: Dictionary) -> int: return sum + int(s.type == type), 0)


static func _planned(v: Village, type: String) -> bool:
	return _planned_count(v, type) > 0


static func _wants_hands(v: Village) -> bool:
	return v.free_families() == 0 and _unstaffed(v) >= 0


## The workshop that would gain most from a free family, -1 if none does.
static func _unstaffed(v: Village) -> int:
	var first := ["pier", "woodcutter", "field", "garden", "orchard", "smithy", "bakery", "hunter"]
	var idle := v.sites.filter(func(s: Dictionary) -> bool: return not s.staffed and not s.waiting and Data.buildings[s.type].get("work", false) and s.built >= 1.0 and not s.has("stage") and _useful(v, s))
	var lack := _lacking(v)
	var rank := func(s: Dictionary) -> float:
		if v.recipes_of(s.type).any(func(r: Dictionary) -> bool: return r.makes.keys().any(func(g: String) -> bool: return g in lack)):
			return 0.5
		return first.find(s.type) if s.type in first else 99
	idle.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return rank.call(a) < rank.call(b))
	return idle[0].id if not idle.is_empty() and Village.crew(idle[0]) <= maxi(v.free_families(), 1) else -1


## Would somebody here have something to do?
static func _useful(v: Village, s: Dictionary) -> bool:
	var def: Dictionary = Data.buildings[s.type]
	var season := v.season()
	if s.has("crop"):
		return season == Village.AUTUMN and s.sown >= 0.0 or season < Village.AUTUMN and s.sown < 0.0
	if def.has("seasons") and float(def.seasons[season]) <= 0.0 or s.type == "hunter" and v.year() == 0 and v.done.has("trader_here"):
		return false
	if not def.has("recipes") or def.recipes.is_empty():
		return true
	if def.has("spares") and v.stock.wood < v.firewood():
		return false
	return def.recipes.any(func(r: Dictionary) -> bool: return v.can_use(r) and v.can_pay(r.get("takes", {}), 2.0) and r.makes.keys().any(func(g: String) -> bool: return v.stock[g] < v.room(g)))
