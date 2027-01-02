class_name Steward extends RefCounted
## Builds a town in the place of the player: what is missing first, then what the prince has asked for, and now and then
## what the steward's own friends would like. Also finds the ground for a building, for the towns of others and for the tests.

const RINGS := 70             # cells from the fire where a steward still builds
const LOOKS := 24             # places looked at in one step, so nobody notices the search
const NEVER := ["why.goods", "why.season", "why.raid", "why.unknown", "why.salt", "why.one", "why.great", "why.frost"]      # no other place would help
const ROOFS := ["stonehouse", "tallhouse", "clanhouse", "pilehouse", "house"]


static func tick(v: Village, dt: float) -> void:
	var s := v.steward
	if v.battle.raiding() or v.over != "":
		return
	if s.has("plan"):
		_look_further(v, s)
		return
	s.wait = s.get("wait", 0.0) - dt
	if s.wait > 0.0:
		return
	s.wait = float(Data.rules.steward.every_seconds) * (1.6 - 0.2 * s.skill)
	v.count_up()
	_keep_busy(v)
	var what := choose(v)
	v._sums = {}
	if what != "" and v.can_pay(Village.price(what)):
		s.plan = {"type": what, "n": 0}


## Empty hands go where there is work.
static func _keep_busy(v: Village) -> void:
	if Advice._wants_hands(v):
		for s in v.sites:
			if s.staffed and s.get("idle", 0.0) > 20.0:
				v.staff(s, false)
				return
	if v.free_families() > 0:
		var idle := Advice._unstaffed(v)
		if idle >= 0:
			v.staff(v.site(idle), true)


## What the town needs next, "" if nothing does.
static func choose(v: Village) -> String:
	if v.sites.filter(func(s: Dictionary) -> bool: return s.built < 1.0).size() >= 2 or not v.put_by.is_empty():
		return ""
	var late := v.season() >= Village.AUTUMN
	var count := func(type: String) -> int: return Advice._planned_count(v, type)
	if v.homes() <= v.families + 2 + mini(v.people.waiting, 6) and v.clock() < Village.season_start(Village.AUTUMN) + 60.0:
		for t: String in ROOFS:
			if v.unlocked(t) and v.can_pay(Village.price(t)) and not (Data.buildings[t].has("stone") and v.season() == Village.WINTER):
				return t
		return "house"
	if count.call("woodcutter") < 1 + v.families / 10:
		return "woodcutter"
	if v.families > 4 and Advice.feeds(v) != "":
		return Advice.feeds(v)
	if v.free_families() <= 0 or v.stock.wood < v.firewood() and late:
		return ""
	if count.call("store") == 0 and v.unlocked("store"):
		return "store"
	var s := v.steward
	var wants: Array = Data.court.goals[s.goal]
	if int(s.built) % 4 == 3:
		wants = Data.court.favourites[s.of] + wants
	# the first of them that there are fewest of, measured by the size of the town; no second mill while the first one waits for rye
	var waits := {}
	for o in v.sites:
		if not o.staffed or o.note != "":
			waits[o.type] = true
	var best := ""
	var least := 1 + v.families / 12
	for t: String in wants:
		var def: Dictionary = Data.buildings[t]
		if not v.unlocked(t) or def.has("crops") and late:
			continue
		var n: int = v.land.fences.size() / 25 if Village.is_wall(t) else count.call(t)
		if n < least and (n == 0 or Village.is_wall(t) or def.has("crops") or def.has("work") and not waits.has(t)) and (def.has("recipes") == false or v.recipes_of(t).any(v.can_use)):
			least = n
			best = t
	return best


static func _look_further(v: Village, s: Dictionary) -> void:
	var plan: Dictionary = s.plan
	if Village.is_wall(plan.type):
		_wall(v, plan.type)
		s.erase("plan")
		s.built += 1
		return
	if not plan.has("from"):
		plan.from = start(v, plan.type)      # the walk round the woods is long, once is enough
	var at := search(v, plan.type, plan.from, plan.n, LOOKS)
	plan.n += LOOKS
	if not at.is_empty():
		if v.build(plan.type, at[0], at[1]):
			s.built += 1
	if not at.is_empty() or plan.n > (2 * RINGS + 1) * (2 * RINGS + 1) or v.why_not(plan.type, Land.cell(Village.FIRE), 0) in NEVER:
		s.erase("plan")


## Where to begin looking: cutters and hunters go to the edge of the woods, everybody else stays near the fire.
static func start(v: Village, type: String) -> Vector2:
	return wooded(v, type) if Data.buildings[type].has("forest") else Village.FIRE


## Stakes round the town with a gate in the south, one run of them after the other.
static func _wall(v: Village, type: String, most := 8) -> void:
	var middle := Land.cell(Village.FIRE)
	if v.unlocked("gate"):
		v.build("gate", middle + Vector2i(-2, 14), 0)
	var set_up := 0
	for i in 110:
		var c := Vector2i(i - 13, -14) if i < 26 else (Vector2i(12, i - 26 - 14) if i < 55 else (Vector2i(-13, i - 55 - 14) if i < 84 else Vector2i(i - 84 - 13, 15)))
		if set_up < most and (absi(c.x) > 1 and c.x != -2 or c.y < 15 or not v.unlocked("gate")) and v.build(type, middle + c):
			set_up += 1


## Looks through some places on a spiral round a point, from the n-th on: [cell, rot], or nothing yet.
static func search(v: Village, type: String, from: Vector2, n := 0, looks := 1 << 20) -> Array:
	if Data.buildings[type].get("shore", false):
		for i in range(mini(n, 120), mini(n + looks, 120)):
			var x := from.x + (i + 1) / 2 * 3.0 * (1 if i % 2 else -1)
			var place := v.shore_place(type, Vector2(x, v.land.river_z(x) + v.land.river_half(x)))
			if v.why_not(type, place[0], place[1]) == "":
				return place
		return []
	var middle := Land.cell(from)
	for i in range(n, mini(n + looks, (2 * RINGS + 1) * (2 * RINGS + 1))):
		var c := middle + _spiral(i)
		var why := v.why_not(type, c, _facing(v, type, c))
		if why == "" and not v._cells(Rect2i(c, Village.size_of(type, _facing(v, type, c)))).any(func(t: Vector2i) -> bool: return v.land.roads.has(t)):      # the roads stay
			return [c, _facing(v, type, c)]
		if why in NEVER:
			return []
	return []


## The n-th cell of a square spiral, ring by ring.
static func _spiral(n: int) -> Vector2i:
	if n == 0:
		return Vector2i.ZERO
	var r := ceili((sqrt(n + 1.0) - 1.0) * 0.5)
	var i := n - (2 * r - 1) * (2 * r - 1)       # 0 .. 8r - 1 along this ring
	var side := i / (2 * r)
	var k := i % (2 * r)
	return [Vector2i(-r + k, -r), Vector2i(r, -r + k), Vector2i(r - k, r), Vector2i(-r, r - k)][side]


## Doors look towards the fire. 0 south, 1 west, 2 north, 3 east.
static func _facing(v: Village, type: String, c: Vector2i) -> int:
	if v.steward.is_empty() or Data.buildings[type].has("crops"):
		return 0
	var to := Village.FIRE - Land.centre(c)
	return (0 if to.y > 0.0 else 2) if absf(to.y) >= absf(to.x) else (3 if to.x > 0.0 else 1)


## Where the most trees stand around it, within a walk of the fire.
static func wooded(v: Village, type: String) -> Vector2:
	var most := 0
	var best := Village.FIRE + Vector2(0, 1)
	var far := mini(1 + ceili(v.year() / 4.0), 3)      # the forest draws back over the years
	for y in range(-8, 27 * far, 3 * far):
		for x in range(-33 * far, 34 * far, 3 * far):
			var c := Land.cell(Village.FIRE) + Vector2i(x, y)
			var trees := v.land.trees_near(c, Data.buildings[type].forest).size()
			if trees > most and v.why_not(type, c, 0) in ["", "why.goods"]:
				most = trees
				best = Land.centre(c)
	for ring in range(36, 240, 8) if most < 10 else []:       # nothing left within a walk
		var c := v.wood_at(type, Land.cell(Village.FIRE), ring)
		if c.x >= 0:
			return Land.centre(c)
	return best


## Puts up a whole small town at once, as the people who live there have it: roofs, work, food, a tower.
static func raise(v: Village, families: int, list: Array, walled := true) -> void:
	var kept := v.stock.duplicate()
	for good: String in v.stock:
		v.stock[good] = 999
	v.families = families
	v.steward = {"name": "", "of": "farm", "skill": 1, "goal": "food", "built": 0}      # so that doors look to the fire
	if walled:       # first, or a field would lie where it should stand
		_wall(v, "rampart" if v.unlocked("rampart") else "fence", 110)
	for i in ceili((families + 1) / 3.0):
		list = ["house"] + list
	for type: String in list:
		var outside: bool = not walled and Data.buildings[type].has("crops")      # a field beside the houses, so that a palisade still fits round them
		var at := search(v, type, Village.FIRE + Vector2(-46.0 * v.land.side, 14.0) if outside else start(v, type))
		if not at.is_empty() and v.build(type, at[0], at[1]):
			var s: Dictionary = v.sites[-1]
			s.built = 1.0
			if s.has("fire"):
				s.fire = 1.0
	for s in v.sites:
		v.staff(s, true)
	v.steward = {}
	v.books.clear()
	v.stock = kept
