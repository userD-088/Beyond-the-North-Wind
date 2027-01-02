class_name Advice extends RefCounted
## What the elders say: always the one thing that matters most right now. New players learn the game from this.

## {"key": text key without "advice.", "type": building to place, "site": workshop to staff or to leave, "page": page to open, "town": town to visit}
static func of(v: Village) -> Dictionary:
	var counted := v.count_up()
	var word := _word(v)
	if counted:
		v._sums = {}
	return word


static func _word(v: Village) -> Dictionary:
	if v.quest != "":
		return {"key": "none"}       # its own panel says what to do
	var minute := v.clock() / 60.0
	var season := v.season()
	if v.battle.raiding():
		return _in_battle(v)
	if v.under_arms():
		return _on_guard(v)
	var hands := _wants_hands(v)
	for s in v.sites:
		if (s.note == "no_trees" or s.note == "little_game" and s.game < 0.2) and (v.power("regrow") <= 0.0 or s.get("spent", 0.0) > 60.0):       # foresters move on by themselves
			return {"key": "no_trees", "site": s.id}
		if hands and s.staffed and s.get("idle", 0.0) > 20.0:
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


## A neighbour who could teach us what we are ready for, if only they trusted us and we had a gift for them. "" if there is none.
static func _teacher(r: Realm) -> String:
	for id: String in Data.inventions:
		var by: String = Data.inventions[id].get("from", "")
		if by != "" and r.why_not_learn(id) == "learn.from" and by in r.neighbours() and r.why_no_gift(by) == "" and not r.gifts(by).is_empty():
			return by
	return ""


## The law most likely to pass, "" if none would.
static func best_law(r: Realm) -> String:
	var best := ""
	var most := 0.55
	var who := r.census()
	for law: String in Data.laws:
		if int(Data.laws[law].age) <= r.age and not r.laws.has(law) and r.yes_share(law, false, who) > most:
			most = r.yes_share(law, false, who)
			best = law
	return best


## What the town will harvest and catch in a year from what stands there or is being built, in portions.
static func larder(v: Village) -> float:
	var sum := 0.0
	for s in v.sites:
		match s.type:
			"pier": sum += 48.0 * v.skill("pier")
			"field": sum += v.bears(s, "rye") * float(s.crop != "flax")
			"garden": sum += v.bears(s, "cabbage")
			"gatherer": sum += 28.0
			"hunter": sum += 14.0
			"fishpond": sum += 48.0
			"farmyard": sum += 36.0 * v.skill("farmyard") * Village.breadth(s)
			"orchard": sum += 60.0 * Village.breadth(s)
	return sum


## What would fill the bowls of a year: ovens while the grain lies idle, a field in its season, a pier while the bank has room.
## "" if there is enough, or nothing to be done now.
static func feeds(v: Village) -> String:
	var mouths := v.people.mouths()
	if _planned_count(v, "bakery") <= int(mouths / 60.0) and v.stock.rye + v.stock.flour > mouths * 2.0:
		return "bakery"
	if larder(v) >= mouths * 28.0 * (1.0 - v.power("less_food")):
		return ""
	var bank := _planned_count(v, "pier") < 14
	if v.season() <= Village.SUMMER and v.clock() < 480.0 and (not bank or _planned_count(v, "field") <= _planned_count(v, "pier")):
		return "field"
	return "pier" if bank else ""


## The workshops in the order in which each one finds what it needs.
const CHAIN := ["sawpit", "store", "beekeeper", "idol", "weaver", "tailor", "gatherer", "claypit", "potter", "garden", "brewery", "farmyard", "smokehouse", "herbalist", "feasthall", "well", "carpenter", "tanner",
	"bowyer", "mill", "collier", "bogpit", "bloomery", "orchard", "bath", "carver", "chandler", "market", "boatyard", "furrier", "cooper", "cartwright", "tarkiln", "ropewalk", "barracks", "stable", "armourer", "goldsmith", "temple", "clanhouse",
	"watermill", "ashburner", "locksmith", "soapmaker", "dyer", "harbour", "boyarcourt", "falconer", "elkyard", "sturgeon", "ramyard", "school", "fishpond", "bellfounder", "lodge", "mint", "fountain", "hospital", "picklecellar", "windmill", "mine", "hammermill", "fullingmill", "iconpainter", "monastery", "enameller", "tradehouse",
	"caravanserai", "firehouse", "wingmaker", "windtower"]
## A principality wants to sign and to sail before anything else, a kingdom to write and to build in stone, and it needs a mantle to be crowned in.
const FIRST := ["chancery", "shipyard", "scribe", "quarry", "sandpit", "limekiln", "brickyard", "glassworks", "courttailor"]

## Once the first plan is fulfilled: more people, more kinds of goods, and the steps to the next age.
static func _beyond(v: Village) -> Dictionary:
	var r := v.realm
	var season := v.season()
	if r.can_elect():
		return {"key": ["elect", "prince", "king"][r.age - 1], "page": "goals"}
	if r.age >= 3 and v == r.home():
		var word := _at_court(r)
		if not word.is_empty():
			return word
	if r.reached() != "":
		return {"key": "reached", "page": "realm", "of": r.reached()}
	if _idle_master(v):
		return {"key": "learn", "page": "learn"}
	var teacher := _teacher(r) if teachable(r).is_empty() else ""
	if teacher != "":
		return {"key": "befriend", "page": "talk", "of": teacher}
	# whoever always pays is left alone, but never has peace
	if r.age == 2 and r.goals().all(func(g: Array) -> bool: return g[1] or g[0] == "khazars") and r.why_no_gift("khazars") == "" and not r.gifts("khazars").is_empty():
		return {"key": "peace", "page": "talk", "of": "khazars"}
	var couples := mini(v.people.waiting, 6)
	if v.homes() <= v.families + 2 + couples and v.clock() < Village.season_start(Village.AUTUMN):
		var why := "couples" if couples > 0 else "house_more"
		for t: String in ["stonehouse", "tallhouse", "clanhouse"]:
			if v.unlocked(t) and v.can_pay(Village.price(t)) and v.put_by.is_empty():
				return _wish(v, t, why)
		return _wish(v, "house", why)
	if v.families > 6 and v.food() + v.stock.rye + v.stock.flour < v.people.mouths() * 14.0 and feeds(v) != "":
		return _wish(v, feeds(v), "more_food")
	if _planned_count(v, "store") < 1 + v.families / 35:
		return _wish(v, "store", "more_room")
	if _planned_count(v, "woodcutter") < 3 + v.families / 7:
		return _wish(v, "woodcutter", "more_wood")
	if r.age >= 4 and v == r.home():        # in a big town something is always short: the first stone is laid all the same once the money is there
		var stone := _princely_work(v)
		if stone.get("key", "") == "great_hands" or stone.get("key", "") == "great" and v.can_pay(Data.buildings[stone.type].stages[0]):
			return stone
	var short := _short(v)
	if not short.is_empty():
		return short
	if _planned_count(v, "thing") == 0:
		return _wish(v, "thing", "thing")
	if v.loyalty < 60.0:
		var word := _missed(v)
		if not word.is_empty():
			return word
	var house: String = r.crown.house()
	var prays := r.crown.faith == "" or r.crown.seats(v) >= v.families or not v.unlocked(house) or _planned_count(v, house) > v.count(house)      # there is room for everyone, or soon
	if not prays and v.can_pay(Village.price(house)) and not v.too_cold(house):
		return {"key": "pray", "type": house}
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
		if r.age >= 3:
			var far := _out_there(r)
			if not far.is_empty():
				return far
		if not r.deeds.has("greathall"):       # the way to the next age; the works of that age have more time, see below
			var next := _great_work(v, "greathall") if v.unlocked("greathall") else {}
			if not next.is_empty():
				return next
	if v._extra.is_empty() and v.stock.wood >= 40 and season < Village.WINTER:
		for s in v.sites:
			if s.type == "house" and v.why_not_add(s, "wing", v.spot_for(s, "wing")) == "":
				return {"key": "annex", "site": s.id}
	var first := "" if prays else house
	if v.free_families() > 0:
		for t: String in FIRST + CHAIN if r.age >= 3 else CHAIN:
			if v.unlocked(t) and _planned_count(v, t) == 0 and not (Data.buildings[t].has("crops") and season >= Village.AUTUMN) and not v.too_cold(t):
				if (_spare(v, Village.price(t)) or t in FIRST and v.can_pay(Village.price(t))) and v.stock.wood - int(Village.price(t).get("wood", 0)) >= mini(v.firewood(), v.families * 5):
					return {"key": "chain", "type": t}
				first = t if first == "" else first
	if v == r.home():
		var next := _princely_work(v)
		if not next.is_empty():
			return next
	if first == "":
		return {}
	for good: String in Village.price(first):
		var word := _more_of(v, good, int(Village.price(first)[good]))
		if v.stock[good] < int(Village.price(first)[good]) and word.get("key", "wait_goods") != "wait_goods":
			return word
	return {"key": "wait_goods", "type": first} if season < Village.WINTER and not v.can_pay(Village.price(first)) else {}


## What a workshop has been waiting for: a crop that is sown nowhere, something only merchants have, or more hands who make it.
## And what there is too much of.
static func _short(v: Village) -> Dictionary:
	var asked := {}
	for s in v.sites:
		if not s.note.begins_with("lack:") or asked.has(s.note) or s.get("idle", 0.0) < 20.0 and not s.waiting:
			continue
		asked[s.note] = true
		var word := _more_of(v, s.note.trim_prefix("lack:"))
		if word.get("key", "wait_goods") != "wait_goods" and (not word.has("type") or _spare(v, Village.price(word.type))):
			return word
	if v.dock() and v.stock.silver < 20:
		for good: String in v.stock:
			if not v.sells.has(good) and not Data.goods[good].has("eat") and Data.goods[good].group not in ["timber", "arms"] and v.stock[good] > v.room(good) * 0.9:
				return {"key": "sell", "page": "stores", "good": good}
	return {}


## What people long for most, and who could make more of it.
static func _missed(v: Village) -> Dictionary:
	var needs: Dictionary = Data.rules.needs
	var list := v.needs_of("craft").filter(func(n: String) -> bool: return needs[n].has("goods") and v.comfort[n] < 0.5)
	list.sort_custom(func(a: String, b: String) -> bool: return needs[a].joy > needs[b].joy)
	for n: String in list:
		for good: String in needs[n].goods:
			var word := _more_of(v, good)
			if word.get("key", "") == "chain" and _spare(v, Village.price(word.type)):
				return {"key": "missed", "type": word.type, "good": good}
	return {}


## Something merchants bring, nobody here can make, and nobody has asked for so many yet.
static func _only_bought(v: Village, good: String, pieces := 0) -> bool:
	return v.buys.get(good, 0) < maxi(pieces, 10) and v.dock() and v.realm.neighbours().any(func(p: String) -> bool: return v.realm.sells(p).has(good)) \
			and not makers(good).any(func(t: String) -> bool: return _has_ground(v, t) and v.recipes_of(t).any(func(r: Dictionary) -> bool: return r.makes.has(good)))


## Known here, and not in want of a spring of salt that is nowhere near.
static func _has_ground(v: Village, type: String) -> bool:
	return v.unlocked(type) and (v.plot == "salt" or not Data.buildings[type].has("spring"))


## Can it be paid without what the great work is saving for?
static func _spare(v: Village, price: Dictionary) -> bool:
	return price.keys().all(func(good: String) -> bool: return v.stock[good] >= int(price[good]) + int(v.put_by.get(good, 0)))


## What only the prince can decide.
static func _at_court(r: Realm) -> Dictionary:
	if r.abroad.fate != "":
		return {"key": "fate", "page": "fate"}
	if not r.court.request.is_empty():
		return {"key": "request", "page": "court"}
	if r.age >= 4:
		if r.crown.crowned < 0 and r.crown.why_not_crown() == "":
			return {"key": "crown", "page": "crown"}
		if r.crown.why_not_believe() == "":
			return {"key": "faith", "page": "faith"}
		if r.crown.crowned >= 0 and r.crown.level == "none" and r.known.has("taxes"):
			return {"key": "taxes", "page": "crown"}
		if r.crown.why_not_volga("trade") == "":
			return {"key": "volga", "page": "crown"}
	if r.known.has("court_offices") and r.court.offices.size() < Data.court.offices.size():
		return {"key": "office", "page": "court"}
	if r.known.has("stewards"):
		for t in r.towns.slice(1):
			if t.steward.is_empty():
				return {"key": "steward", "page": "realm", "of": t.plot}
	if r.abroad.why_no_journey() == "":
		return {"key": "journey", "page": "court"}
	return {}


## Tribes, ships, the steppe and the old places.
static func _out_there(r: Realm) -> Dictionary:
	var a := r.abroad
	if a.why_no_voyage() == "" and a.good_cargo().values().reduce(func(sum: int, n: int) -> int: return sum + n, 0) >= 25:
		return {"key": "voyage", "page": "realm", "of": "greeks"}
	if a.bound() < 3:
		var free := a.tribes.keys().filter(func(t: String) -> bool: return a.tribes[t].bond == "" and Data.tribes.has(t))
		free.sort_custom(func(x: String, y: String) -> bool: return a.tribes[x].trust > a.tribes[y].trust)
		for t: String in free:
			if a.why_no_treaty(t) == "":
				return {"key": "treaty", "page": "realm", "of": t}
			if a.gift_for(t) != "" and a.tribes[t].trust < float(Data.rules.tribe.treaty):
				return {"key": "tribe_gift", "page": "realm", "of": t}
	if not r.towns.any(func(t: Village) -> bool: return Data.plots[t.plot].ground == "steppe") and r.why_not_found("black_earth") == "":
		return {"key": "steppe", "page": "realm", "of": "black_earth"}
	for place: String in Data.places:
		if int(Data.places[place].get("age", 1)) >= 3 and r.why_not_explore(place) == "":
			return {"key": "place", "page": "realm", "of": place}
	return {}


## Of the works of princes and kings those that are begun, because the others have to wait for them, or else the next one.
static func _princely_work(v: Village) -> Dictionary:
	var r := v.realm
	var begun: int = r.towns.reduce(func(sum: int, t: Village) -> int: return sum + t.sites.filter(func(s: Dictionary) -> bool: return s.has("stage") and s.built < 1.0).size(), 0)
	var most := 2 if r.towns.any(func(t: Village) -> bool: return t.has("lodge")) else 1
	for great: String in ["highfort", "dragonyard", "cathedral", "greattemple", "minster", "grandmosque", "academy", "goldpalace", "citadel", "stoneharbour", "suntower", "birdship", "observatory"]:
		if v.unlocked(great) and not r.deeds.has(great) and (_planned(v, great) or begun < most and not v.too_cold(great)):
			var word := _great_work(v, great)
			if not word.is_empty():
				return word
	return {}


## The great work wants its goods first, then hands. While something is lacking the town saves up, and builds who can make it.
static func _great_work(v: Village, type: String) -> Dictionary:
	var all := v.sites.filter(func(s: Dictionary) -> bool: return s.type == type)
	if all.is_empty():
		return {"key": type if type in ["greathall", "highfort", "dragonyard"] else "great", "type": type}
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
	for good: String in lack:
		var word := _more_of(v, good, int(v.put_by[good]))
		if not word.is_empty():
			return word
	return {"key": "great_goods", "site": s.id}


## What the great work still waits for.
static func _lacking(v: Village) -> Array:
	return v.put_by.keys().filter(func(good: String) -> bool: return v.stock[good] < int(v.put_by[good]))


## How to have so many pieces of a good one day: sow it, buy it, or build who makes it, another one if all the others are
## busy and would still need long, or who brings what is short there. A big town needs more than two of a kind.
## {} if nothing can be done for it now.
static func _more_of(v: Village, good: String, pieces := 1 << 20, deep := 0) -> Dictionary:
	var fields := v.sites.filter(func(f: Dictionary) -> bool: return Data.buildings[f.type].get("crops", {}).has(good) and f.built >= 1.0)
	if not fields.is_empty():
		if v.season() < Village.AUTUMN and fields.filter(func(f: Dictionary) -> bool: return f.crop == good).size() < 1 + v.families / 40:
			for f: Dictionary in fields:
				if f.sown < 0.0 and f.crop != good and good in v.crops_of(f.type):
					return {"key": "sow", "site": f.id, "good": good}
			if v.free_families() > 0 and fields.size() < 4 + v.families / 12:
				return _wish(v, fields[0].type, "chain")
		return {}
	if _only_bought(v, good, pieces if pieces < 1 << 20 else 0):
		return {"key": "buy", "page": "stores", "good": good, "n": maxi(ceili(pieces / 10.0) * 10, 20) if pieces < 1 << 20 else 20}
	if v.free_families() <= 0:
		return {}
	var dear := {}            # could make it, but nobody can pay for it yet
	for t in makers(good):
		if not _has_ground(v, t):
			continue
		for r: Dictionary in v.recipes_of(t):
			if not r.makes.has(good):
				continue
			var n := _planned_count(v, t)
			if n == 0:
				if v.can_pay(Village.price(t)) and not v.too_cold(t):
					return {"key": "chain", "type": t}
				dear = {"key": "wait_goods", "type": t}
				continue
			var here := v.sites.filter(func(s: Dictionary) -> bool: return s.type == t)
			var short: Array = r.get("takes", {}).keys().filter(func(g: String) -> bool:
				return v.stock[g] < int(r.takes[g]) or here.any(func(s: Dictionary) -> bool: return s.note == "lack:" + g))
			if short.is_empty():
				if here.any(func(s: Dictionary) -> bool: return s.built < 1.0 or not s.staffed or s.note != ""):
					return dear       # those who are there could do more
				var others: float = v.flows(3).get(good, {"out": 0}).out / 3.0
				if n < 2 + v.families / 50 and pieces - v.stock[good] > 4.0 * (n * float(r.per_minute) * int(r.makes[good]) - others):
					return _wish(v, t, "chain")
				return dear
			var before := _more_of(v, short[0], 1 << 20, deep + 1) if deep < 3 else {}
			if not before.is_empty():
				return before
	return dear


static var _makers := {}

## The kinds of buildings that make a good.
static func makers(good: String) -> Array:
	if _makers.is_empty():
		for t: String in Data.buildings:
			for r: Dictionary in Data.buildings[t].get("recipes", []):
				for g: String in r.makes:
					if t not in _makers.get_or_add(g, []):
						_makers[g].append(t)
	return _makers.get(good, [])


static func _wish(v: Village, type: String, key: String) -> Dictionary:
	return {"key": key, "type": type} if v.can_pay(Village.price(type)) else {"key": "wait_goods", "type": type}


static func _in_battle(v: Village) -> Dictionary:
	if v.battle.phase == "hold":
		return {"key": "storming"}
	if v.battle.phase == "camp":
		return {"key": "camp"}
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
	if not v._sums.is_empty():
		return v._sums.planned.get(type, 0)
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
