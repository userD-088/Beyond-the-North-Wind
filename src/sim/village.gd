class_name Village extends RefCounted
## One town and its valley. All the rules and no graphics; the numbers are in data/*.json.
## What concerns the whole people (inventions, gods, neighbours) is in Realm.

signal said(key: String, args: Dictionary, at: Vector2)   # news for the player
signal site_changed(site: Dictionary)
signal site_gone(site: Dictionary)
signal tree_felled(c: Vector2i)
signal tree_grew(c: Vector2i)
signal ways_changed                                        # fence or ice is different now
signal season_began(index: int)
signal year_ended(record: Dictionary)
signal ended(won: bool)

enum { SPRING, SUMMER, AUTUMN, WINTER }

const VERSION := 4
const FIRE := Vector2(1, 7)     # the fire the first families brought with them
const SHORE_FAULTS := 3         # cells of a pier that may lie wrong
const STEEPEST := 2.6           # metres a plot may rise from one corner to the other
const THICKET := Vector2(13.0, 46.0)      # metres from the old stones: from here to there it has grown over
const SIDE := {"left": 0, "back": 1, "right": 2}      # of a building that looks south, counted as Rect2i.grow_side() does
const ESTATES := ["farm", "craft", "war", "trade"]
const DEPOTS := ["store", "market", "markethall", "landing", "harbour", "stoneharbour", "tradehouse", "caravanserai"]      # where goods go
const WALLS := ["earthwall", "rampart", "stonewall"]      # by what Land.ramparts says of them
const SAVED := ["time", "title", "plot", "gifts", "stock", "seen", "families", "loyalty", "moods", "comfort", "thirst", "cheer", "sites", "next_id", "hearth", "want", "appetite",
	"warmth", "done", "tally", "record", "called", "sells", "buys", "purse", "visit", "visits", "swap", "raid", "chop", "chopping", "over", "camp", "drill", "feasting", "feast_kind", "quest", "cleared",
	"steward", "away", "strike", "books", "flight"]

var land: Land
var battle: Battle
var realm: Realm:               # held weakly, the realm owns its towns; null in tests and showrooms: everything is known there
	get: return _realm.get_ref() if _realm else null
var cozy: bool:
	get: return realm.cozy if realm else _cozy
	set(on):
		_cozy = on
		if realm:
			realm.cozy = on
var time := 0.0                 # seconds since the first morning of the first spring
var title := ""                 # the name its people gave it; without one it has that of the place
var plot := "home"              # which kind of place it lies on
var gifts := {}                 # what this place gives more of: building -> share
var camp := false               # only a fire on a battlefield: nobody eats, nothing grows
var quest := ""                 # the mystic place a few of us have come to see, "" anywhere else
var trial: Trial                # and what it asks of them, null if that is only an offering
var cleared: Array[Vector2i] = []   # the way that has been cut up to it, from the foot of the hill
var stock := {}
var seen := {}                  # goods that ever lay in the stores
var books := {}                 # what came into the stores and what left them in the last year: minute -> good -> what for -> pieces
var people := People.new(self)
var families := 0:             # households, see People
	set(count):
		families = maxi(count, 0)
		people.fit(families)
var loyalty := 0.0              # of everybody together
var moods := {}                 # loyalty of each estate
var comfort := {}               # need -> 0..1, how well it was met lately
var thirst := {}                # need -> share of the next piece
var cheer := 0.0                # what is left of the last feast
var sites: Array[Dictionary] = []
var next_id := 0
var hearth := 1.0               # village fire, 0 = out
var want := {"food": 0.0, "warmth": 0.0, "peace": 0.0}   # seconds without
var appetite := 0.0
var warmth := 0.0
var done := {}                  # events of this year that have happened
var tally := {}                 # counts of this year, for the chronicle
var put_by := {}              # what the great work is waiting for; no workshop and no waggon touches it
var record := {}                # last year's page
var called: Array[int] = []     # sites whose families stand under arms
var sells := {"fur": 0}         # good -> stock that is kept back when a trader calls
var buys := {"iron": 12}        # good -> stock up to which it is bought
var purse := 0.0                # worth that has been sold and not yet spent
var visit := {}                 # the next trader of this year: by, minute, sells {good: pieces}
var visits := []                # those who come after
var swap := 0.0
var raid := {}                  # the raid that is coming: at (second of the year), side, by, band {kind: heads}, way
var chop: Array[Vector2i] = []
var chopping := 0.0
var growing := 0.0
var over := ""                  # "", lost
var drill := 0.0                # 0..1, what the men have learned in battles
var feasting := 0.0             # seconds the people will still dance
var feast_kind := 0             # which of the four feasts it is, -1 = any other reason
var steward := {}               # who builds here for the prince: name, of (faction), skill, goal
var away := 0                   # fighters who are out in the land with the prince
var strike := 0.0               # seconds for which the workshops still stand idle in protest
var flight := 0.0               # seconds for which somebody is still up there on wings

var raid_at: float:
	get: return raid.get("at", INF)
	set(t): raid.at = t
var raid_from: int:
	get: return raid.get("side", 1)
	set(side): raid.side = side

var _realm: WeakRef
var _cozy := false
var _used: Dictionary[Vector2i, int] = {}
var _extra := {}                # what everything that was built on adds up to: homes, joy, saves, and room by group
var _sums := {}                 # what all sites give together, kept only while it is asked for again and again, see count_up
var _hauls := {}                # site id -> the best kind of road from there to a store, until something changes
var _ways := {}                 # doors and their ways to the fire as far as somebody asked for them, until the ways change
var _open := {}


func _init(from_seed: int, of: Realm = null, ground := "home", narrow := false) -> void:
	if of:
		_realm = weakref(of)
	plot = ground
	gifts = Data.plots[plot].gifts
	land = Land.new(from_seed, Data.plots[plot].ground, narrow)
	var rules := Data.rules
	var rng := RandomNumberGenerator.new()
	rng.seed = from_seed + 7
	people.rng.seed = from_seed + 13
	families = rules.start.families
	loyalty = rules.start.loyalty
	for e: String in ESTATES:
		moods[e] = loyalty
	for good: String in Data.goods:
		stock[good] = int(rules.start.stock.get(good, 0))
		if stock[good] > 0:
			seen[good] = true
	for need: String in rules.needs:
		comfort[need] = 0.5
		thirst[need] = 0.0
	raid = {"at": rng.randf_range(rules.raid.earliest, rules.raid.latest) * 60.0, "side": 1 if rng.randf() < 0.5 else -1, "by": "avars", "band": {"rider": int(rules.raid.riders)}, "way": "ice"}
	visit = {"by": "greeks", "minute": float(rules.trader.minute), "sells": {"iron": int(rules.trader.iron)}}
	battle = Battle.new(self)
	battle.rng.seed = from_seed + 11
	battle.over.connect(_on_raid_over)
	battle.rallied.connect(_on_rallied)
	ways_changed.connect(_forget_ways)
	site_changed.connect(_forget_hauls)      # no lambda here: it would hold the village for ever
	var middle := Land.cell(FIRE)
	for c in _cells(Rect2i(middle - Vector2i.ONE, Vector2i(3, 3))):
		_used[c] = -1
		if land.tree(c) != Land.Plant.NONE:
			land.fell(c)
	land.set_solid(Rect2i(middle, Vector2i.ONE), true)


func knows(invention: String) -> bool:
	return realm == null or invention == "" or realm.known.has(invention)


## How much inventions, gods and laws add to something, 0 = nothing.
func power(key: String) -> float:
	return realm.power(key) if realm else 0.0


# --- calendar ----------------------------------------------------------------

## Seconds since this spring began.
func clock() -> float:
	return fmod(time, season_start(4))


func year() -> int:
	return int(time / season_start(4))


func season() -> int:
	return season_at(time)


static func season_at(t: float) -> int:
	t = fmod(t, season_start(4))
	for i in 4:
		t -= Data.rules.season_minutes[i] * 60.0
		if t < 0.0:
			return i
	return WINTER


## 0..1 within the season.
func season_part() -> float:
	var i := season()
	return clampf((clock() - season_start(i)) / (Data.rules.season_minutes[i] * 60.0), 0.0, 1.0)


static func season_start(index: int) -> float:
	var t := 0.0
	for i in index:
		t += Data.rules.season_minutes[i] * 60.0
	return t


func tick(dt: float) -> void:
	if over != "":
		return
	if trial:
		trial.tick(dt)
		return
	if quest != "":
		time += dt
		_chop(dt)
		if feasting > 0.0:
			feasting -= dt
			if feasting <= 0.0 and realm:
				realm.reveal(quest)
		return
	if camp:
		time += dt
		if clock() >= raid_at and _once("raid"):
			battle.raid(raid)
		if battle.raiding() and _once("seen"):
			said.emit("riders", {"by": Realm.called(raid.by)}, battle.gate)
		battle.tick(dt)
		return
	var before := season()
	var last := year()
	time += dt
	if year() != last:
		_new_year()
	if season() != before:
		if season() == AUTUMN:
			_glean()
		season_began.emit(season())
	strike = maxf(strike - dt, 0.0)
	_raise(dt)
	count_up()
	_work(dt)
	_live(dt)
	_calendar()
	_trade(dt)
	_sums = {}
	_chop(dt)
	battle.tick(dt)
	_tend_fires(dt)
	_regrow(dt)
	_land_wings(dt)
	if realm:
		realm.calendar(self)


func _new_year() -> void:
	battle.break_off()
	drill = maxf(drill - 0.1, 0.0)
	land.freeze(false)
	chop.clear()
	record = tally.duplicate()
	for s in sites:
		if s.has("crop") and s.ripe <= 0.0:      # nothing was sown: the ground had a year to itself
			s.soil = minf(s.soil + float(Data.rules.soil.rests), 1.0)
	record.merge(people.close_year(), true)
	record.merge({"year": year(), "families": families, "loyalty": int(loyalty), "raid": done.get("raid_result", ""), "by": raid.get("by", "")}, true)
	tally = {}
	done = {}
	if realm:
		realm.plan_year(self)
	ways_changed.emit()
	year_ended.emit(record)


## Without a single hearth the town is lost.
func _fall() -> void:
	if over == "":
		over = "lost"
		ended.emit(false)


# --- stores ------------------------------------------------------------------

func room(good: String) -> int:
	var group: String = Data.goods[good].group
	return int((float(Data.rules.room[group]) + _together().get(group, 0.0) + _extra.get(group, 0.0)) * (1.0 + power("room") + power("room." + group)))


## Every workshop asks in every step what all sites give together, and so do the elders and the panels. Whoever is about to ask
## that often counts once before and empties _sums afterwards. Tells whether it had not been counted yet.
func count_up() -> bool:
	if not _sums.is_empty():
		return false
	_sums = _together()
	return true


## Room for each group of goods, help for each kind of work, joy, and how many there are of each building.
func _together() -> Dictionary:
	if not _sums.is_empty():
		return _sums
	var sums := {"joy": 0.0, "planned": {}, "standing": {}}
	var hushed := realm != null and realm.crown.strict
	for s in sites:
		sums.planned[s.type] = sums.planned.get(s.type, 0) + 1
		if s.built < 1.0:
			continue
		sums.standing[s.type] = sums.standing.get(s.type, 0) + 1
		var def: Dictionary = Data.buildings[s.type]
		if not def.has("room") and not def.has("helps") and not def.has("joy"):
			continue
		var busy: bool = s.staffed and s.note == ""
		for group: String in def.get("room", {}):
			sums[group] = sums.get(group, 0.0) + float(def.room[group])
		if busy and def.has("helps"):
			for type: String in def.helps:
				sums["help." + type] = sums.get("help." + type, 0.0) + float(def.helps[type])
		if def.has("joy") and (busy or not def.get("work", false)) and not (hushed and s.type in ["idol", "temple"]):
			sums.joy += float(def.joy)
	return sums


## What can be eaten as it is.
func food() -> int:
	var sum := 0
	for good: String in _edible:
		sum += stock[good]
	return sum


## Of these goods the one there is most of, "" if all are gone.
func _plenty(goods: Array) -> String:
	var best := ""
	for good: String in goods:
		if stock[good] > (stock[best] if best else 0):
			best = good
	return best


func _store(good: String, amount: int, by: String) -> bool:
	if stock[good] + amount > room(good):
		return false
	gain(good, amount, by)
	tally[good] = tally.get(good, 0) + amount
	return true


## Puts something into the stores, however full they are.
func gain(good: String, amount: int, by := "found") -> void:
	stock[good] += amount
	if amount > 0:
		seen[good] = true
	_book(good, amount, by)


## Takes something out of the stores.
func use(good: String, pieces: int, what_for: String) -> void:
	stock[good] -= pieces
	_book(good, -pieces, what_for)


func _book(good: String, pieces: int, why: String) -> void:
	if pieces == 0:
		return
	var minute := int(time / 60.0)
	if not books.has(minute):
		books[minute] = {}
		for old: int in books.keys():
			if old <= minute - int(season_start(4) / 60.0):
				books.erase(old)
	var page: Dictionary = books[minute].get_or_add(good, {})
	page[why] = page.get(why, 0) + pieces


## What the books say about the last minutes. good -> {"in", "out", "by": {what for: pieces, less than none for what was used}}
func flows(minutes: int) -> Dictionary:
	var list := {}
	for minute: int in books:
		if minute <= int(time / 60.0) - minutes:
			continue
		for good: String in books[minute]:
			var f: Dictionary = list.get_or_add(good, {"in": 0, "out": 0, "by": {}})
			for why: String in books[minute][good]:
				f.by[why] = f.by.get(why, 0) + books[minute][good][why]
	for f: Dictionary in list.values():
		for why: String in f.by:
			f["in" if f.by[why] > 0 else "out"] += absi(f.by[why])
	return list


## What it takes, for a plot so many times as large as the usual one.
static func price(type: String, wide := 1.0) -> Dictionary:
	var cost: Dictionary = Data.buildings[type].cost
	if wide == 1.0:
		return cost
	var more := {}
	for good: String in cost:
		more[good] = ceili(cost[good] * wide)
	return more


func can_pay(cost: Dictionary, share := 1.0) -> bool:
	for good: String in cost:
		if stock[good] < ceili(cost[good] * share):
			return false
	return true


func pay(cost: Dictionary, share := 1.0, what_for := "build") -> void:
	for good: String in cost:
		use(good, ceili(cost[good] * share), what_for)


# --- building ----------------------------------------------------------------

## Its plot in cells. Fields and the like may have a size of their own, all others keep the one in the data.
static func size_of(type: String, rot: int, own := Vector2i.ZERO) -> Vector2i:
	var s := own if own != Vector2i.ZERO else Vector2i(int(Data.buildings[type].size[0]), int(Data.buildings[type].size[1]))
	return s if rot % 2 == 0 else Vector2i(s.y, s.x)


## The plot of a building as it was marked out.
static func core(site: Dictionary) -> Rect2i:
	return Rect2i(site.cell, size_of(site.type, site.rot, site.get("size", Vector2i.ZERO)))


## How many times as large as the usual one it is: so much more it bears, and so much more work it is.
static func breadth(site: Dictionary) -> float:
	return core(site).get_area() / float(Rect2i(Vector2i.ZERO, size_of(site.type, 0)).get_area()) if site.has("size") else 1.0


## The plot and all the ground that was added to it since.
static func area(site: Dictionary) -> Rect2i:
	return _grown(core(site), site.rot, site.get("add", []))


static func _grown(a: Rect2i, rot: int, add: Array) -> Rect2i:
	for x: Dictionary in add:
		if Data.annexes[x.id].has("grow"):
			a = a.grow_side((SIDE[x.at] + rot) % 4, int(Data.annexes[x.id].grow))
	return a


static func middle(site: Dictionary) -> Vector2:
	var a := core(site)
	return (Vector2(a.position) + Vector2(a.size) * 0.5) * Land.CELL + Land.CORNER


## The doorstep: rot 0 faces south, then turning clockwise.
static func doorstep(site: Dictionary) -> Vector2i:
	var a := core(site)
	var m := middle(site)
	match int(site.rot):
		0: m.y += a.size.y + 1.0
		1: m.x -= a.size.x + 1.0
		2: m.y -= a.size.y + 1.0
		3: m.x += a.size.x + 1.0
	return Land.cell(m)


func door(site: Dictionary) -> Vector2:
	return Land.centre(land.open_cell(land.walkers, doorstep(site)))


func _cells(a: Rect2i) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	for y in range(a.position.y, a.end.y):
		for x in range(a.position.x, a.end.x):
			list.append(Vector2i(x, y))
	return list


func site_at(c: Vector2i) -> Dictionary:
	return site(_used[c]) if _used.has(c) and _used[c] >= 0 else {}


func site(id: int) -> Dictionary:
	for s in sites:
		if s.id == id:
			return s
	return {}


func has(type: String) -> bool:
	return count(type) > 0


func count(type: String) -> int:
	if not _sums.is_empty():
		return _sums.standing.get(type, 0)
	return sites.reduce(func(sum: int, s: Dictionary) -> int: return sum + int(s.type == type and s.built >= 1.0), 0)


## Piers and landings stand with their front on the bank and the rest in deep water, whichever way the water lies.
## Counts what is wrong with one place: 0 is perfect.
func _shore_faults(place: Rect2i, rot: int) -> int:
	var faults := 0
	for t in _cells(place):
		if not Land.inside(t):
			return 99
		var front := t.y == place.end.y - 1 if rot == 0 else (t.x == place.position.x if rot == 1 else (t.y == place.position.y if rot == 2 else t.x == place.end.x - 1))
		var wet := land.is_river(t)
		faults += (3 if wet else int(land.is_brook(Land.centre(t)))) if front else int(not wet)
	return faults


## The best place on a bank near a point: [cell, rot]. The cell is out of the map if there is no bank.
func shore_place(type: String, at: Vector2) -> Array:
	var best := [Vector2i(-9, -9), 0]
	var least := INF
	var here := Land.cell(at)
	for rot in 4:
		var size := size_of(type, rot)
		for y in range(-7, 8):
			for x in range(-7, 8):
				var front := here + Vector2i(x, y)      # the middle of the doorstep row
				if Vector2(x, y).length() * 0.7 >= least or land.is_river(front) or not Land.inside(front):
					continue
				var c := front - (Vector2i(size.x / 2, size.y - 1) if rot == 0 else (Vector2i(0, size.y / 2) if rot == 1 else (Vector2i(size.x / 2, 0) if rot == 2 else Vector2i(size.x - 1, size.y / 2))))
				var faults := _shore_faults(Rect2i(c, size), rot)
				var score := Vector2(x, y).length() * 0.7 + faults * 1.5
				if faults <= SHORE_FAULTS and score < least:
					least = score
					best = [c, rot]
	return best


## Towers and gates go into a wall that stands near the point, turned along it and with the front outwards: [cell, rot]. [] without a wall.
func wall_place(type: String, at: Vector2) -> Array:
	var here := Land.cell(at)
	var wall := Vector2i(-99, -99)
	for y in range(-2, 3):
		for x in range(-2, 3):
			var c := here + Vector2i(x, y)
			if land.fences.has(c) and not _used.has(c) and (c - here).length_squared() < (wall - here).length_squared():
				wall = c
	if wall.x < 0:
		return []
	var lies := 0      # above zero: it runs from west to east
	for i: int in [-3, -2, -1, 1, 2, 3]:
		lies += int(land.fences.has(wall + Vector2i(i, 0))) - int(land.fences.has(wall + Vector2i(0, i)))
	var out := Land.centre(wall) - FIRE
	var rot := (0 if out.y > 0.0 else 2) if lies >= 0 else (3 if out.x > 0.0 else 1)
	var size := size_of(type, rot)
	return [(Vector2i(here.x, wall.y) if lies >= 0 else Vector2i(wall.x, here.y)) - (size - Vector2i.ONE) / 2, rot]


## Stakes, walls of earth, caltrops and roads are laid out cell by cell.
static func is_wall(type: String) -> bool:
	return Data.buildings[type].has("blows") or Data.buildings[type].has("trap") or is_road(type)


static func is_road(type: String) -> bool:
	return Data.buildings[type].has("road")


## What can be sown here with what the people know.
func crops_of(type: String) -> Array:
	var def: Dictionary = Data.buildings[type]
	return def.crops.keys().filter(func(crop: String) -> bool: return knows(def.get("crop_needs", {}).get(crop, "")))


## Where ships lie: the harbour if there is one, else the landing. {} if there is neither.
func dock() -> Dictionary:
	for type: String in ["stoneharbour", "harbour", "landing"]:
		for s in sites:
			if s.type == type and s.built >= 1.0:
				return s
	return {}


## Whether the people have learned to build it and what has to stand before it does.
func unlocked(type: String) -> bool:
	var def: Dictionary = Data.buildings[type]
	if realm and (def.has("faith") and realm.crown.faith != def.faith or realm.crown.strict and type in ["idol", "temple"]):
		return false
	return knows(def.get("needs", "")) and (not def.has("after") or realm == null or count(def.after) > 0 or count(type) > 0) and (realm == null or realm.age >= int(def.get("age", 1)))


## Empty if type can stand here with everything that was added to it, otherwise the key of the reason why not.
func why_not(type: String, c: Vector2i, rot: int, own := Vector2i.ZERO, add := []) -> String:
	var def: Dictionary = Data.buildings[type]
	if battle.raiding():
		return "why.raid"
	if not unlocked(type):
		return "why.unknown"
	if def.has("crops") and not def.has("trees") and season() >= AUTUMN:
		return "why.season"
	if too_cold(type):
		return "why.frost"
	if def.has("stages"):
		if sites.any(func(s: Dictionary) -> bool: return s.type == type):
			return "why.one"
		var all: Array = realm.towns if realm else [self]
		var begun: int = all.reduce(func(sum: int, t: Village) -> int: return sum + t.sites.filter(func(s: Dictionary) -> bool: return s.has("stage") and s.built < 1.0).size(), 0)
		if begun >= (2 if all.any(func(t: Village) -> bool: return t.has("lodge")) else 1):
			return "why.great"
	var wooded := 0
	var place := _grown(Rect2i(c, size_of(type, rot, own)), rot, add)
	if not is_wall(type):     # an alley stays free round every house, so nobody is ever walled in
		for t in _cells(place.grow(1)):
			if _used.has(t):
				return "why.taken"
	for t in _cells(place):
		if not Land.inside(t, 5):
			return "why.edge"
		if is_road(type) and land.gates.has(t) and land.roads.get(t, 0) != int(def.road):      # out through the gate
			continue
		if _used.has(t) or land.fences.has(t) and not def.has("joins") or is_wall(type) and land.traps.has(t) or is_road(type) and land.roads.get(t, 0) == int(def.road):
			return "why.taken"
		if Land.centre(t).y < land.river_z(Land.centre(t).x) and not land.is_river(t):
			return "why.far"
		if (land.is_river(t) or land.is_brook(Land.centre(t)) and not is_road(type)) and not def.get("shore", false):      # a way goes through the ford
			return "why.river"
		if is_road(type) and land.steep[t.y * Land.N + t.x] == 1:
			return "why.steep"
		if land.tree(t) != Land.Plant.NONE:
			wooded += 1
	var m := (Vector2(place.position) + Vector2(place.size) * 0.5) * Land.CELL + Land.CORNER
	if def.get("shore", false):
		if _shore_faults(place, rot) > SHORE_FAULTS:
			return "why.shore"
	elif land.rise(place) > STEEPEST * (maxf(maxi(place.size.x, place.size.y) / 6.0, 1.0) if def.has("crops") else 1.0):      # a wide field may follow the slope
		return "why.steep"
	if def.has("bog") and land.wet(m.x, m.y) < 0.25:
		return "why.bog"
	if def.has("near_water") and land.shore(m.x, m.y) > float(def.near_water):
		return "why.water"
	if def.has("spring") and plot != "salt":
		return "why.salt"
	if not is_wall(type) and wooded > 3 + place.get_area() / 9:
		return "why.forest"
	if not can_pay(price(type, breadth({"type": type, "cell": c, "rot": rot, "size": own}))):
		return "why.goods"
	return ""


func build(type: String, c: Vector2i, rot := 0, own := Vector2i.ZERO) -> bool:
	if why_not(type, c, rot, own) != "":
		return false
	var def: Dictionary = Data.buildings[type]
	if is_wall(type):
		pay(price(type))
		if is_road(type):
			_cut(Rect2i(c, Vector2i.ONE))
			land.roads[c] = int(def.road)
			ways_changed.emit()
			return true
		_clear(Rect2i(c, Vector2i.ONE))
		if def.has("trap"):
			land.traps[c] = int(Data.rules.trap.hooves)
			ways_changed.emit()
			return true
		land.set_fence(c, int(float(def.blows) * (1.0 + power("blows"))), WALLS.find(type))
		tally.fence = tally.get("fence", 0) + 1
		ways_changed.emit()
		return true
	var s := {"id": next_id, "type": type, "cell": c, "rot": rot, "built": 0.0, "staffed": false, "waiting": false, "work": 0.0, "load": -1, "pick": -1, "note": ""}
	if own != Vector2i.ZERO:
		s.size = own
	pay(price(type, breadth(s)))
	if def.has("homes"):
		s.fire = 0.0
	if def.has("crops"):
		s.merge({"sown": -1.0, "ripe": 0.0, "crop": crops_of(type)[0], "soil": 1.0})
	if def.has("stages"):
		s.merge({"stage": 0, "paid": false})
	next_id += 1
	sites.append(s)
	_settle(s)
	return true


func _clear(a: Rect2i) -> void:
	for t in _cells(a):
		if land.fences.has(t):      # a tower or a gate takes the place of these stakes
			pull_fence(t)
		land.traps.erase(t)
	_cut(a)


func _cut(a: Rect2i) -> void:
	for t in _cells(a):
		if land.tree(t) != Land.Plant.NONE:
			land.fell(t)
			tree_felled.emit(t)


## A new building takes its place on the ground.
func _settle(s: Dictionary) -> void:
	_clear(area(s))
	_build_over(s)
	if not Data.buildings[s.type].has("crops") and not Data.buildings[s.type].get("shore", false):
		land.level(area(s))
	_occupy(s, true)
	site_changed.emit(s)
	ways_changed.emit()


## Roads end at a house, but they run through a gate.
func _build_over(s: Dictionary) -> void:
	if not Data.buildings[s.type].has("passage"):
		for t in _cells(area(s)):
			land.roads.erase(t)


func _occupy(s: Dictionary, on: bool) -> void:
	for t in _cells(area(s)):
		if on:
			_used[t] = s.id
		else:
			_used.erase(t)
	var def: Dictionary = Data.buildings[s.type]
	if def.has("passage"):          # own people walk through, strangers have to break it down; what stands beside it is solid
		var a := area(s)
		for t in _cells(a):
			var across := t.x - a.position.x if s.rot % 2 == 0 else t.y - a.position.y
			if across >= int(def.passage[0]) and across <= int(def.passage[1]):
				land.set_fence(t, int(def.holds) if on else 0, -1, true)
			else:
				land.set_solid(Rect2i(t, Vector2i.ONE), on)
	elif not def.has("crops") or s.type == "orchard":
		land.set_solid(area(s), on)


## Gives back the full price for a site still being built, otherwise half.
func refund(s: Dictionary) -> Dictionary:
	var back := _half(price(s.type, breadth(s)), s.built)
	for a: Dictionary in s.get("add", []):
		var more := _half(Data.annexes[a.id].cost, a.built)
		for good: String in more:
			back[good] = back.get(good, 0) + more[good]
	return back


static func _half(cost: Dictionary, built: float) -> Dictionary:
	var back := {}
	for good: String in cost:
		var n := int(cost[good] * (0.5 if built >= 1.0 else 1.0))
		if n > 0:
			back[good] = n
	return back


func _give_back(back: Dictionary) -> void:
	for good: String in back:
		gain(good, clampi(room(good) - stock[good], 0, back[good]), "build")


func demolish(s: Dictionary) -> void:
	if battle.raiding():
		return
	_give_back(refund(s))
	if s.has("stage"):
		staff(s, false)      # whoever was called here goes back
		put_by = {}
	sites.erase(s)
	called.erase(s.id)
	_occupy(s, false)
	_count_annexes()
	site_gone.emit(s)
	ways_changed.emit()


## Whoever lives off the forest follows it: the hut is taken down and put up again somewhere else, for nothing.
func move(s: Dictionary, c: Vector2i, rot: int) -> bool:
	_occupy(s, false)
	if why_not(s.type, c, rot, Vector2i.ZERO, s.get("add", [])) not in ["", "why.goods"]:
		_occupy(s, true)
		return false
	site_gone.emit(s)
	s.merge({"cell": c, "rot": rot, "built": 0.0, "note": ""}, true)
	s.erase("tree")
	s.erase("game")
	for a: Dictionary in s.get("add", []):
		a.built = 0.0
	_count_annexes()
	_settle(s)
	return true


# --- annexes -----------------------------------------------------------------

## What could ever be built on to this kind of building.
static func annexes_of(type: String) -> Array:
	return Data.annexes.keys().filter(func(id: String) -> bool: return type in Data.annexes[id].on)


## What was built on at one place of a building, {} if nothing.
static func annex_at(s: Dictionary, at: String) -> Dictionary:
	for a: Dictionary in s.get("add", []):
		if a.at == at:
			return a
	return {}


## Empty if this can be built on at that place, otherwise the key of the reason why not.
func why_not_add(s: Dictionary, id: String, at: String) -> String:
	var def: Dictionary = Data.annexes[id]
	if battle.raiding():
		return "why.raid"
	if not knows(def.get("needs", "")) or realm and realm.age < int(def.get("age", 1)):
		return "why.unknown"
	if s.built < 1.0 or s.get("add", []).any(func(a: Dictionary) -> bool: return a.built < 1.0):
		return "why.busy"
	if not annex_at(s, at).is_empty():
		return "why.spot"
	if def.has("grow"):
		var now := area(s)
		var then := _grown(now, s.rot, [{"id": id, "at": at}])
		var strip: Array[Vector2i] = []
		for c in _cells(then):
			if not now.has_point(c):
				if not Land.inside(c, 5) or _used.has(c) or land.fences.has(c) or land.is_river(c) or land.is_brook(Land.centre(c)):
					return "why.narrow"
				strip.append(c)
		if land.rise(then) > STEEPEST:
			return "why.steep"
		if _walls_in(strip):
			return "why.walled"
	return "" if can_pay(def.cost) else "why.goods"


## The first place where it fits, or the first there is at all.
func spot_for(s: Dictionary, id: String) -> String:
	var at: Array = Data.annexes[id].at
	for where: String in at:
		if why_not_add(s, id, where) in ["", "why.goods"]:
			return where
	return at[0]


func _forget_hauls(_s: Dictionary) -> void:
	_hauls = {}


func _forget_ways() -> void:
	_ways = {}
	_hauls = {}


## How much faster a workshop is because a road leads from it to the stores. Trodden earth turns to mud in spring, split logs do not.
func haul(s: Dictionary) -> float:
	match road_of(s):
		1: return float(Data.rules.roads.path) if season() != SPRING else 0.0
		2: return float(Data.rules.roads.planks)
	return 0.0


## The best kind of road that leads from here to a store, or to the fire as long as there is none: 0 none, 1 trodden earth, 2 split logs.
func road_of(s: Dictionary) -> int:
	if land.roads.is_empty():
		return 0
	if _hauls.is_empty():
		var depots := sites.filter(func(o: Dictionary) -> bool: return o.type in DEPOTS and o.built >= 1.0)
		var from: Array[Rect2i] = [Rect2i(Land.cell(FIRE) - Vector2i(2, 2), Vector2i(5, 5))]
		if not depots.is_empty():
			from.assign(depots.map(func(o: Dictionary) -> Rect2i: return area(o).grow(1)))
		_hauls = {"cells": [_along_roads(from, 1), _along_roads(from, 2)]}
	if not _hauls.has(s.id):
		_hauls[s.id] = 0
		for c in _cells(area(s).grow(1)):
			for kind: int in [2, 1]:
				if _hauls.cells[kind - 1].has(c):
					_hauls[s.id] = maxi(_hauls[s.id], kind)
	return _hauls[s.id]


## Every cell one reaches from these places without leaving roads that are at least that good.
func _along_roads(from: Array[Rect2i], kind: int) -> Dictionary:
	var found := {}
	var open: Array[Vector2i] = []
	for a in from:
		open.append_array(_cells(a).filter(func(c: Vector2i) -> bool: return land.roads.get(c, 0) >= kind))
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		if found.has(c) or land.fences.has(c) and not land.gates.has(c):
			continue
		found[c] = true
		for y in range(-1, 2):
			for x in range(-1, 2):
				var next := c + Vector2i(x, y)
				if land.roads.get(next, 0) >= kind and not found.has(next):
					open.append(next)
	return found


## Would somebody lose the way to the fire, or the foes every way in, if these cells were built on?
func _walls_in(cells: Array[Vector2i]) -> bool:
	var fire := Land.cell(FIRE + Vector2(0, 3))
	if _ways.is_empty():
		_ways = {"doors": sites.map(doorstep), "outside": land.open_cell(land.riders, Land.cell(Vector2(Land.HALF - 6.0, 60.0)))}
	var bounds := Rect2i(cells[0], Vector2i.ONE).expand(cells[-1]).grow(4)
	var doors: Array = _ways.doors.filter(func(c: Vector2i) -> bool: return bounds.has_point(c))
	if doors.any(func(c: Vector2i) -> bool: return c in cells):
		return true
	var closed := func(grid: AStarGrid2D, from: Array) -> bool:
		for c: Vector2i in from:
			if not _ways.has(c):
				_ways[c] = grid.get_id_path(c, fire)
		# only who walks over these cells today can lose the way
		var over := from.filter(func(c: Vector2i) -> bool: return cells.any(func(t: Vector2i) -> bool: return t in _ways[c]))
		if over.is_empty():
			return false
		var open := cells.filter(func(c: Vector2i) -> bool: return not grid.is_point_solid(c))
		for c: Vector2i in open:
			grid.set_point_solid(c, true)
		var lost := over.any(func(c: Vector2i) -> bool: return grid.get_id_path(c, fire).is_empty())
		for c: Vector2i in open:
			grid.set_point_solid(c, false)
		return lost
	return closed.call(land.walkers, doors) or closed.call(land.riders, [_ways.outside])


## A building gets a wing, a loft, a shed: whoever builds on makes it their own.
func add(s: Dictionary, id: String, at: String) -> bool:
	if why_not_add(s, id, at) != "":
		return false
	pay(Data.annexes[id].cost)
	var ground := land.ground(middle(s)).y
	_occupy(s, false)
	s.get_or_add("add", []).append({"id": id, "at": at, "built": 0.0, "year": year()})
	if Data.annexes[id].has("grow"):
		_clear(area(s))
		_build_over(s)
		land.level(area(s), ground)
	_occupy(s, true)
	site_changed.emit(s)
	ways_changed.emit()
	return true


func take_off(s: Dictionary, a: Dictionary) -> void:
	if battle.raiding():
		return
	_give_back(_half(Data.annexes[a.id].cost, a.built))
	_occupy(s, false)
	s.add.erase(a)
	_occupy(s, true)
	_count_annexes()
	site_changed.emit(s)
	ways_changed.emit()


func _count_annexes() -> void:
	_extra = {}
	for s in sites:
		for a: Dictionary in s.get("add", []):
			if a.built < 1.0:
				continue
			var def: Dictionary = Data.annexes[a.id]
			for key: String in ["homes", "joy", "saves"]:
				_extra[key] = _extra.get(key, 0.0) + float(def.get(key, 0.0))
			_extra[a.id] = _extra.get(a.id, 0) + 1
			for group: String in def.get("room", {}):
				var kept: String = group if group != "own" else Data.goods[Data.buildings[s.type].recipes[0].makes.keys()[0]].group
				_extra[kept] = _extra.get(kept, 0.0) + float(def.room[group])


## How many of these stand finished.
func annexes(id: String) -> int:
	return _extra.get(id, 0)


## What grew beside the houses over the summer comes in with the autumn.
func _glean() -> void:
	var sheaf := {}
	for id: String in Data.annexes:
		var brings: Dictionary = Data.annexes[id].get("brings", {})
		for good: String in brings:
			sheaf[good] = sheaf.get(good, 0) + int(brings[good]) * annexes(id)
	for good: String in sheaf:
		_store(good, clampi(room(good) - stock[good], 0, sheaf[good]), "found")
	if sheaf.values().any(func(n: int) -> bool: return n > 0):
		said.emit("gleaned", {}, FIRE)


func pull_fence(c: Vector2i) -> void:
	if land.roads.has(c) and not land.fences.has(c) and not land.traps.has(c):
		land.roads.erase(c)
		ways_changed.emit()
	if land.traps.has(c) and not battle.raiding():
		land.traps.erase(c)
		gain("caltrop", 1, "build")
		ways_changed.emit()
	if land.fences.has(c) and not battle.raiding() and not _used.has(c):
		land.set_fence(c, 0)
		gain("wood", clampi(room("wood") - stock.wood, 0, 1), "build")
		ways_changed.emit()


func _raise(dt: float) -> void:
	put_by = {}
	for s in sites:
		if s.built >= 1.0:
			for a: Dictionary in s.get("add", []):
				if a.built < 1.0:
					a.built = minf(a.built + dt * (1.0 + power("build")) / float(Data.annexes[a.id].seconds), 1.0)
					if a.built >= 1.0:
						_count_annexes()
						site_changed.emit(s)
					break
			continue
		var def: Dictionary = Data.buildings[s.type]
		if def.has("stages"):
			_raise_great(s, def, dt)
		elif rests(s):
			s.note = "frost"
		else:
			s.built = minf(s.built + dt * (1.0 + power("build") + (power("stone") if def.has("stone") else 0.0)) / (float(def.seconds) * breadth(s)), 1.0)
		if s.built >= 1.0:
			if def.has("homes") and hearths_burning() > 0 and _lived_in(s):
				s.fire = 1.0
			if def.get("work", false) and not s.staffed and not s.has("stage"):
				staff(s, true)
			site_changed.emit(s)
			ways_changed.emit()   # a new tower shows the scouts' path


## Mortar does not set in the frost, so whoever builds in stone waits for spring. Wood goes on.
func rests(s: Dictionary) -> bool:
	return s.built < 1.0 and too_cold(s.type)


## Mortar does not set in the frost: nobody begins to build in stone then.
func too_cold(type: String) -> bool:
	return season() == WINTER and Data.buildings[type].has("stone")


## The great work: four stages, each wants its goods first and many hands all the time. Every stage already helps a little.
func _raise_great(s: Dictionary, def: Dictionary, dt: float) -> void:
	var cost: Dictionary = def.stages[s.stage]
	s.note = ""
	if s.waiting and not s.paid:
		for good: String in cost:
			put_by[good] = put_by.get(good, 0) + int(cost[good])
	if rests(s):
		s.note = "frost"
		if s.staffed:
			staff(s, false)
			s.waiting = true
		return
	if not s.paid and not can_pay(cost):
		s.note = "lack:" + cost.keys().filter(func(good: String) -> bool: return stock[good] < int(cost[good]))[0]
		if s.staffed:
			staff(s, false)      # until the goods are there everybody goes back to the old work
			s.waiting = true
		return
	if not s.staffed or s.id in called:
		s.note = "unstaffed" if not s.staffed else "armed"
		return
	if not s.paid:
		pay(cost)
		s.paid = true
	s.work += dt * pace("craft") * (1.0 + power("great") + (power("stone") if def.has("stone") else 0.0)) / float(def.stage_seconds)
	s.built = (s.stage + minf(s.work, 1.0)) / def.stages.size()
	if s.work >= 1.0:
		s.work = 0.0
		s.paid = false
		s.stage += 1
		said.emit("great_stage", {"n": s.stage}, middle(s))
		if s.stage >= def.stages.size():
			s.built = 1.0
			staff(s, false)
			if realm:
				realm.great_work_done(self, s.type)


# --- work --------------------------------------------------------------------

## Families it takes. A plot larger than the usual one takes as many more.
static func crew(s: Dictionary) -> int:
	return ceili(breadth(s) - 0.001) * int(Data.buildings[s.type].get("crew", 1))


func staffed() -> int:
	return sites.reduce(func(sum: int, s: Dictionary) -> int: return sum + (crew(s) if s.staffed else 0), 0)


func free_families() -> int:
	return families - staffed()


## Sends a family to work or calls it off. If none is free the site waits for the next one.
func staff(s: Dictionary, on: bool) -> bool:
	if not Data.buildings[s.type].get("work", false) or on and s.has("stage") and s.built >= 1.0:      # a finished great work needs nobody
		return false
	if on:
		var ready: bool = not rests(s) and (not s.has("stage") or s.paid or can_pay(Data.buildings[s.type].stages[s.stage]))
		if ready and s.has("stage"):
			_call_together(s)
		if free_families() < crew(s) or not ready:
			s.waiting = true
			return false
	s.staffed = on
	s.waiting = false
	if not on:
		called.erase(s.id)
		var lent: Array = s.get("lent", [])
		s.erase("lent")
		for id: int in lent:
			var old := site(id)
			if not old.is_empty() and not old.staffed:
				staff(old, true)
	site_changed.emit(s)
	return true


## The hands for a great work come from the workshops that can best spare them: first those that stand idle, then those
## whose goods are piled highest. Fields, forest and river keep theirs as long as there is something to do.
func _call_together(great: Dictionary) -> void:
	var need := crew(great) - free_families()
	var spare := {}
	for s in sites:
		var def: Dictionary = Data.buildings[s.type]
		if s.staffed and not s.has("stage") and s.id not in called and (s.note != "" or def.estate != "farm"):
			var piled := 0.5
			for r: Dictionary in recipes_of(s.type):
				var good: String = r.makes.keys()[0]
				piled = minf(piled, stock[good] / float(room(good)))
			spare[s.id] = 2.0 if s.note != "" else piled
	var ids := spare.keys()
	if need <= 0 or ids.reduce(func(sum: int, id: int) -> int: return sum + crew(site(id)), 0) < need:
		return
	ids.sort_custom(func(a: int, b: int) -> bool: return spare[a] > spare[b])
	great.lent = []
	for id: int in ids:
		if free_families() < crew(great):
			staff(site(id), false)
			great.lent.append(id)


## How many families of each estate live here. Whoever works neither at a craft nor in trade nor under arms is a farmer.
func heads() -> Dictionary:
	var h := {"farm": families, "craft": 0, "war": 0, "trade": 0}
	for s in sites:
		if s.staffed and Data.buildings[s.type].estate != "farm":
			h[Data.buildings[s.type].estate] += crew(s)
			h.farm -= crew(s)
	return h


## Discontent slows every hand.
func pace(estate := "farm") -> float:
	return clampf(0.5 + moods[estate] / 100.0, 0.5, 1.0)


func _work(dt: float) -> void:
	var free := free_families()
	for s in sites:
		if s.waiting and (free >= crew(s) or s.has("stage")) and staff(s, true):
			free = free_families()
		var def: Dictionary = Data.buildings[s.type]
		if s.built < 1.0 or not def.get("work", false):
			continue
		var busy: bool = s.staffed and s.id not in called
		s.note = "" if busy else ("armed" if s.staffed else "unstaffed")
		if busy and (battle.phase == "camp" and def.estate == "farm" or strike > 0.0 and def.estate == "craft"):
			busy = false       # nobody goes out to the fields under the eyes of a siege
			s.note = "siege" if battle.phase == "camp" and def.estate == "farm" else "strike"
		var labour := dt * pace(def.estate) if busy else 0.0
		if def.has("crops"):
			_till(s, def, labour)
		elif busy and def.has("recipes"):
			_produce(s, def, labour / 60.0)
		if busy and (def.has("eats") or def.has("burns")):
			_consume(s, def, dt / 60.0)
		s.idle = s.get("idle", 0.0) + dt if busy and s.note not in ["", "sowing", "harvesting", "little_game"] else 0.0
		if def.has("forest") and busy and power("regrow") > 0.0:
			s.spent = s.get("spent", 0.0) + dt if s.get("game", 1.0) < 0.2 else 0.0
			if s.spent > 2.0 and roundi(time / dt) % roundi(3.0 / dt) == s.id % roundi(3.0 / dt):
				_wander(s)


## Those who look after the forest leave the last trees standing and follow it: every three seconds they look a little further from their hut for a wood.
func _wander(s: Dictionary) -> void:
	var c := wood_at(s.type, Land.cell(middle(s)), 12 + int(s.spent / 3.0) * 8 % 232)
	if c.x >= 0:
		move(s, c, 0)


## The first place with a wood around it on a ring so many cells away, or (-1, -1).
func wood_at(type: String, from: Vector2i, ring: int) -> Vector2i:
	for i in 12:
		var c := from + Vector2i(Vector2.from_angle(i * TAU / 12.0 + ring) * ring)
		if Land.inside(c, 8) and land.trees_near(c, Data.buildings[type].forest).size() >= int(Data.rules.wood) and why_not(type, c, 0) in ["", "why.goods"]:
			return c
	return Vector2i(-1, -1)


## What this one gets done compared with the plain numbers.
func skill(type: String) -> float:
	var extra := power("yield." + type) + power("yield.all") + float(gifts.get(type, 0.0))
	if type == "field" and land.ground_kind == "steppe":
		extra += power("steppe_field")
	return 1.0 + extra + _together().get("help." + type, 0.0)


## Yards and baths use something up while they are at it.
func _consume(s: Dictionary, def: Dictionary, minutes: float) -> void:
	var uses: Dictionary = def.eats if def.has("eats") else {"wood": def.burns}
	for good: String in uses:
		if stock[good] <= 0:
			s.note = "lack:" + good
			return
	s.work += minutes
	if s.work >= 1.0:
		s.work -= 1.0
		for good: String in uses:
			s[good] = s.get(good, 0.0) + float(uses[good])
			var whole := mini(int(s[good]), stock[good])
			use(good, whole, s.type)
			s[good] -= whole


## Some things need an invention, some are found only in one kind of place.
func can_use(r: Dictionary) -> bool:
	return knows(r.get("after", "")) and r.get("plot", plot) == plot


func recipes_of(type: String) -> Array:
	return Data.buildings[type].get("recipes", []).filter(can_use)


## "" or the note why not.
func _can_make(r: Dictionary) -> String:
	for good: String in r.get("takes", {}):
		if stock[good] < int(r.takes[good]):
			return "lack:" + good
		if stock[good] < int(r.takes[good]) + int(put_by.get(good, 0)):
			return "put_by"
	return "" if _fits(r) else "full"


func _fits(r: Dictionary) -> bool:
	return r.makes.keys().any(func(good: String) -> bool: return stock[good] + int(r.makes[good]) <= room(good))


## Chosen by the player, or of all there is material for what is scarcest.
func _next_recipe(s: Dictionary, def: Dictionary) -> int:
	var missing := ""
	var best := -1
	var least := INF
	for i in def.recipes.size():
		if s.pick >= 0 and s.pick != i or not can_use(def.recipes[i]):
			continue
		var lack := _can_make(def.recipes[i])
		var good: String = def.recipes[i].makes.keys()[0]
		if lack != "":
			missing = lack
		elif stock[good] / float(room(good)) < least:
			least = stock[good] / float(room(good))
			best = i
	if best < 0:
		s.note = missing
	return best


func _produce(s: Dictionary, def: Dictionary, minutes: float) -> void:
	var speed := (skill(s.type) + haul(s)) * breadth(s)
	for a: Dictionary in s.get("add", []):
		if a.built >= 1.0:
			speed += float(Data.annexes[a.id].get("yields", 0.0))
	if def.has("seasons"):
		speed *= float(def.seasons[season()])
		if season() == WINTER and s.type == "pier":
			speed *= 1.0 + power("winter_fish")
		if speed <= 0.0:
			s.note = "winter"
			return
	if def.has("forest"):
		if time >= s.get("looks", 0.0) or not s.has("game"):      # counting trees takes long
			s.looks = time + 5.0
			s.game = clampf(land.trees_near(Land.cell(middle(s)), def.forest).size() / float(Data.rules.trees_for_full_hunt), 0.0, 1.0)
		if s.type == "woodcutter":
			if not s.has("tree") or land.tree(s.tree) == Land.Plant.NONE:
				s.erase("tree")
				var here := Land.cell(middle(s))
				for c in land.trees_near(here, def.forest):
					if not s.has("tree") or (c - here).length_squared() < (s.tree - here).length_squared():
						s.tree = c
				if not s.has("tree"):
					s.note = "no_trees"
					return
		else:
			speed *= s.game
			if s.game < 0.5:
				s.note = "little_game"
	if s.load < 0:
		if def.has("spares") and stock.wood < firewood():
			s.note = "spares"
			return
		s.load = _next_recipe(s, def)
		if s.load < 0:
			return
		for good: String in def.recipes[s.load].get("takes", {}):
			use(good, int(def.recipes[s.load].takes[good]), s.type)
	var r: Dictionary = def.recipes[s.load]
	s.work += minutes * float(r.per_minute) * speed
	if s.work < 1.0:
		return
	if not _fits(r):
		s.note = "full"      # the material goes back, next time there may be something else to make
		for good: String in r.get("takes", {}):
			gain(good, int(r.takes[good]), s.type)
		s.load = -1
		s.work = 0.0
		return
	for good: String in r.makes:
		_store(good, int(r.makes[good]), s.type)
	s.work -= 1.0
	s.load = -1
	if s.type == "woodcutter":
		tally.trees = tally.get("trees", 0) + 1
		land.fell(s.tree)
		tree_felled.emit(s.tree)
		s.erase("tree")


## What a field, a garden or an orchard brings in if this is what grows on it.
func bears(s: Dictionary, crop: String) -> float:
	return float(Data.buildings[s.type].crops[crop]) * s.soil * skill(s.type) * breadth(s)


## Sow before autumn, let it ripen, bring it in before the snow. The same soil every year grows tired.
func _till(s: Dictionary, def: Dictionary, labour: float) -> void:
	var now := season()
	var crop := bears(s, s.crop)
	labour *= crew(s) / breadth(s) * (1.0 + haul(s))      # many hands on much land
	if now == WINTER:
		if s.sown >= 0.0:
			if s.work < crop * 0.98:
				said.emit("field_lost", {}, middle(s))
			_rest_soil(s, def)
		s.note = "winter"
	elif s.sown < 0.0:
		if now == AUTUMN:
			s.note = "harvested" if s.ripe > 0.0 else "too_late"
			return
		s.ripe = 0.0
		s.work += labour * (1.0 + power("sow")) / float(def.sow_seconds)
		if s.note == "":
			s.note = "sowing"
		if s.work >= 1.0:
			s.work = 0.0
			s.sown = time
			site_changed.emit(s)
	elif now < AUTUMN:
		s.ripe = clampf((time - s.sown) * (1.0 + power("ripen")) / (float(def.ripens_minutes) * 60.0), 0.0, 1.0)
		s.note = "growing"
	else:
		if s.note == "":
			s.note = "harvesting"
		var bring: float = labour * (1.0 + power("harvest")) / float(def.harvest_seconds) * crop
		var before := int(s.work)
		s.work = minf(s.work + bring, crop * s.ripe)
		for i in int(s.work) - before:
			if not _store(s.crop, 1, s.type):
				s.work = before + i
				s.note = "full"
				return
		if s.work >= crop * s.ripe - 0.01:
			_rest_soil(s, def)
			s.note = "harvested"
			site_changed.emit(s)


## Every harvest takes something out of the ground.
func _rest_soil(s: Dictionary, def: Dictionary) -> void:
	s.sown = -1.0
	s.work = 0.0
	if not def.has("trees") and Data.buildings.field == def:
		s.soil = clampf(s.soil - maxf(float(Data.rules.soil.tires) - power("soil"), 0.0), float(Data.rules.soil.least), 1.0)


# --- living ------------------------------------------------------------------

## Wood that saws and kilns leave alone: what the hearths will burn until spring, and in the warm months a little for the builders.
func firewood() -> int:
	if season() < AUTUMN:
		return 20
	return mini(ceili(fires() * float(Data.rules.burns_per_minute) * (1.0 - power("less_wood")) * (season_start(4) - maxf(clock(), season_start(WINTER))) / 60.0), room("wood") - 10)


## For how many families the hearths burn wood: what lies dry in the sheds lasts longer.
func fires() -> float:
	return maxf(families - _extra.get("saves", 0.0), families * 0.6)


## The households under this roof. Families spread out before they share.
func residents(s: Dictionary) -> Array[People.House]:
	var list: Array[People.House] = []
	var k := 0
	var floor := 0
	while k < families:
		var before := k
		for h in sites:
			if h.has("fire") and h.built >= 1.0 and _homes_in(h) > floor:
				if h.id == s.id and k < families:
					list.append(people.houses[k])
				k += 1
		if k == before:
			break       # the others have no roof
		floor += 1
	return list


static func _homes_in(s: Dictionary) -> int:
	return s.get("add", []).reduce(func(sum: int, a: Dictionary) -> int: return sum + (int(Data.annexes[a.id].get("homes", 0)) if a.built >= 1.0 else 0), int(Data.buildings[s.type].get("homes", 0)))


func homes() -> int:
	return sites.reduce(func(sum: int, s: Dictionary) -> int: return sum + (int(Data.buildings[s.type].get("homes", 0)) if s.built >= 1.0 else 0), int(_extra.get("homes", 0)))


func _live(dt: float) -> void:
	var minutes := dt / 60.0
	people.tick(dt)
	if families == 0:
		hearth = 0.0
		_fall()
	appetite += people.mouths() * minutes * float(Data.rules.eats_per_minute) * (1.0 - power("less_food"))
	while appetite >= 1.0 and food() > 0:
		appetite -= 1.0
		use(_plenty(edible()), 1, "eat")
	appetite = minf(appetite, 1.0)
	var hungry := appetite >= 1.0
	var freezing := false
	if season() == WINTER:
		warmth += fires() * minutes * float(Data.rules.burns_per_minute) * (1.0 - power("less_wood"))
		while warmth >= 1.0 and stock.wood > 0:
			warmth -= 1.0
			use("wood", 1, "fire")
		warmth = minf(warmth, 1.0)
		freezing = warmth >= 1.0 or families > homes()
	_suffer("food", hungry, dt)
	_suffer("warmth", freezing, dt)
	_suffer("peace", loyalty < float(Data.rules.mood.unrest), dt)
	feasting = maxf(feasting - dt, 0.0)
	var here := heads()
	_meet_needs(here, minutes)
	cheer = maxf(cheer - minutes * float(Data.rules.feast.fades), 0.0)
	loyalty = 0.0
	for e: String in ESTATES:
		moods[e] = clampf(moods[e] - 12.0 * minutes if hungry or freezing else move_toward(moods[e], mood_target(e), minutes * 3.0), 0.0, 100.0)
		loyalty += moods[e] * here[e] / maxf(families, 1.0)


static var _edible := Data.goods.keys().filter(func(good: String) -> bool: return Data.goods[good].has("eat"))

static func edible() -> Array:
	return _edible


## How many kinds of food there is enough of for everybody.
func kinds_of_food() -> int:
	return edible().filter(func(good: String) -> bool: return stock[good] * 3 >= families).size()


## Nobody misses what the town never had: a need only counts once one of its goods has been seen.
func needs_of(estate: String) -> Array:
	return Data.rules.needs.keys().filter(func(n: String) -> bool:
		var need: Dictionary = Data.rules.needs[n]
		if n == "worship" and not (realm and realm.crown.faith != ""):
			return false
		return estate in need.who and (not need.has("goods") or need.goods.any(func(good: String) -> bool: return seen.has(good))))


func _meet_needs(here: Dictionary, minutes: float) -> void:
	for n: String in Data.rules.needs:
		var need: Dictionary = Data.rules.needs[n]
		var met := 0.0
		if need.has("goods"):
			if not need.goods.any(func(good: String) -> bool: return seen.has(good)):
				continue
			var mouths: int = need.who.reduce(func(sum: int, e: String) -> int: return sum + here[e], 0)
			thirst[n] += mouths * float(need.per_year) * minutes * 60.0 / season_start(4)
			while thirst[n] >= 1.0:
				var good := _plenty(need.goods)
				if good == "":
					break
				use(good, 1, "need")
				thirst[n] -= 1.0
			met = 1.0 if thirst[n] < 1.0 else 0.0
			thirst[n] = minf(thirst[n], 1.0)
		elif n == "worship":
			met = clampf(realm.crown.seats(self) / maxf(families, 1.0), 0.0, 1.0) if realm else 0.0
		else:
			met = clampf((kinds_of_food() - 1) / 3.0, 0.0, 1.0)
		comfort[n] = move_toward(comfort[n], met, minutes / 2.0)


## Where the mood of an estate is heading, and why: the parts add up to the target.
func mood_parts(estate: String) -> Dictionary:
	var rules: Dictionary = Data.rules.mood
	var over_full := maxf(families - float(rules.crowded), 0.0)
	var parts := {"base": float(rules.base), "crowd": -(maxf(families - 12.0 - over_full, 0.0) * float(rules.crowd) + over_full * float(rules.crowd_more)) * (1.0 - power("uncrowded"))}
	for n: String in needs_of(estate):
		parts["need." + n] = float(Data.rules.needs[n].joy) * (2.0 * comfort[n] - 1.0)
	parts.places = minf(_together().joy + _extra.get("joy", 0.0), float(Data.rules.mood.places))
	parts.feast = cheer
	parts.realm = power("mood") + power("mood." + estate)
	parts.court = realm.court.feeling(estate) if realm else 0.0
	return parts


func mood_target(estate: String) -> float:
	return clampf(mood_parts(estate).values().reduce(func(sum: float, x: float) -> float: return sum + x, 0.0), 0.0, 100.0)


func please(amount: float, estate := "") -> void:
	for e: String in ESTATES:
		if estate in ["", e]:
			moods[e] = clampf(moods[e] + amount, 0.0, 100.0)


## Every feast gives heart for a while, and people dance round the fire.
func celebrate(joy: float, kind := -1) -> void:
	cheer = maxf(cheer, joy)
	feasting = float(Data.rules.feast.seconds)
	feast_kind = kind


## Four times a year. A full table counts for much more than a dance.
func _keep_feast(kind: int) -> void:
	var pieces := ceili(families / float(Data.rules.feast.families_per_piece))
	if battle.raiding() or want.food > 0.0:
		return
	if kind in Data.rules.people.weddings.feasts.map(func(i: float) -> int: return int(i)):
		_keep_weddings()
	if stock.feast >= pieces:
		use("feast", pieces, "feast")
		tally.feasts = tally.get("feasts", 0) + 1
		celebrate(float(Data.rules.feast.cheer) * (1.0 + power("feast")), kind)
		said.emit("feast.%d" % kind, {}, FIRE)
	elif loyalty >= 40.0:
		celebrate(4.0, kind)
		said.emit("dance.%d" % kind, {}, FIRE)


## Whoever has found somebody lights a hearth of their own, if there is a roof for it.
func _keep_weddings() -> void:
	var couples := people.wed()
	if couples > 0:
		welcome(0)
		said.emit("weddings", {"n": couples}, FIRE)
	if people.waiting > 0:
		said.emit("weddings_wait", {"n": people.waiting}, FIRE)


func _suffer(what: String, now: bool, dt: float) -> void:
	if not now:
		want[what] = maxf(want[what] - dt, 0.0)
		return
	if want[what] == 0.0:
		said.emit("want_" + what, {}, FIRE)
	want[what] += dt
	if want[what] >= float(Data.rules.want_seconds):
		want[what] = 0.01
		if what != "peace":
			please(-8.0)
		if cozy:
			return
		families -= 1
		tally.lost = tally.get("lost", 0) + 1
		said.emit("family_lost_" + what, {}, FIRE)
		_let_go()
		if families <= 0:
			hearth = 0.0
			_fall()


## Families have gone: the last workshops stand empty and so do some houses.
func _let_go() -> void:
	for i in range(sites.size() - 1, -1, -1):
		if staffed() <= families:
			break
		if sites[i].staffed:
			staff(sites[i], false)
	for s in sites:
		if s.has("fire") and s.fire > 0.0 and not _lived_in(s):
			s.fire = 0.0
			site_changed.emit(s)


## Families go away with everything they need for a new hearth. Returns who they are.
func send_away(count: int) -> Array:
	var who := people.pack(families - count)
	families -= count
	_let_go()
	return who


## Families come to live here, those one knows or others, and the first fire burns in their homes.
func welcome(count: int, who := []) -> void:
	families += count
	people.unpack(who, families - count)
	for s in sites:
		if s.has("fire") and s.built >= 1.0 and s.fire <= 0.0 and _lived_in(s):
			s.fire = 1.0
			site_changed.emit(s)


# --- hearths -----------------------------------------------------------------

## Families spread out before they share, so the first houses are the ones lived in.
func _lived_in(s: Dictionary) -> bool:
	var i := 0
	for h in sites:
		if h.has("fire") and h.built >= 1.0:
			if h.id == s.id:
				return i < families
			i += 1
	return false


func hearth_ids() -> Array[int]:
	var ids: Array[int] = [-1]
	for s in sites:
		if s.has("fire") and s.built >= 1.0:
			ids.append(s.id)
	return ids


func burning(id: int) -> bool:
	if id == -1:
		return hearth > 0.0
	var s := site(id)
	return not s.is_empty() and s.get("fire", 0.0) > 0.0


func hearths_burning() -> int:
	return int(hearth > 0.0) + sites.reduce(func(sum: int, s: Dictionary) -> int: return sum + int(s.has("fire") and s.fire > 0.0 and s.built >= 1.0), 0)


func hearth_centre(id: int) -> Vector2:
	return FIRE if id == -1 else middle(site(id))


## Where one stands to reach that hearth.
func hearth_spot(id: int) -> Vector2:
	return FIRE + Vector2(0, 3) if id < 0 or site(id).is_empty() else door(site(id))


## Riders stamping out a hearth. Several at once are faster.
func quench(id: int, dt: float) -> void:
	if not burning(id):
		return       # somebody else was faster
	var left := dt / float(Data.rules.plunder.seconds) * (1.0 - power("less_fire"))
	if id == -1:
		hearth -= left
		if hearth > 0.0:
			return
		hearth = 0.0
	else:
		var s := site(id)
		s.fire -= left
		if s.fire > 0.0:
			return
		s.fire = 0.0
		site_changed.emit(s)
	# the more hearths there are, the less lies beside each of them
	var share := float(Data.rules.plunder.share) * minf(float(Data.rules.plunder.hearths) / hearth_ids().size(), 1.0) * (1.0 - power("less_plunder"))
	for good: String in stock:
		var gone := ceili(stock[good] * share)
		use(good, gone, "lost")
		tally.plundered = tally.get("plundered", 0) + gone
	said.emit("hearth_out", {"left": hearths_burning()}, hearth_centre(id))
	battle.prizes += 1
	if hearths_burning() == 0:
		if camp:
			battle.finish(false)
		else:
			_fall()


## As long as one fire burns, embers can be carried to the others.
func _tend_fires(dt: float) -> void:
	if battle.raiding() or hearths_burning() == 0:
		return
	var seconds := float(Data.rules.relight_seconds)
	if hearth < 1.0:
		hearth = minf(hearth + dt / seconds, 1.0) if hearth > 0.0 else 0.01
	var roofs := 0
	for s in sites:
		if not s.has("fire") or s.built < 1.0:
			continue
		roofs += 1
		if s.fire < 1.0 and roofs <= families:      # whoever is _lived_in
			var dark: bool = s.fire <= 0.0
			s.fire = minf(s.fire + dt / seconds, 1.0)
			if dark:
				site_changed.emit(s)


# --- the year's events -------------------------------------------------------

func _once(key: String) -> bool:
	if done.has(key):
		return false
	done[key] = true
	return true


func east_or_west() -> String:
	return "east" if raid_from > 0 else "west"


func scouted() -> bool:
	return done.has("scouts")


## From the tower one can tell which way they will come, once the scouts have seen them. Good scouts need no tower.
func path_known() -> bool:
	return scouted() and (has_watch() or power("scouting") > 0.0 or camp or can_fly()) and not done.has("raid")


func _calendar() -> void:
	var minute := clock() / 60.0
	var rules := Data.rules
	if season() == SUMMER:
		var due: int = done.get_or_add("due", int(rules.newcomers.count) if year() == 0 else (realm.newcomers(self) if realm else 0))
		var arrived: int = done.get("newcomers", 0)
		if arrived < due and minute >= float(rules.newcomers.from_minute) + arrived * minf(float(rules.newcomers.every_seconds), 270.0 / due) / 60.0:
			if homes() > families:
				done.newcomers = arrived + 1
				welcome(1)
				said.emit("newcomers", {"n": families}, FIRE)
			elif _once("no_room"):
				said.emit("no_room", {}, FIRE)
	for i in 4:
		if minute >= float(rules.feast.minutes[i]) and minute < float(rules.feast.minutes[i]) + 0.5 and _once("feast%d" % i):
			_keep_feast(i)
	if raid.is_empty():
		_freeze()
		return
	var early := power("warning") + (float(Data.crown.flight.warning) if can_fly() else 0.0)
	var scouts: float = minf(float(rules.scouts_minute_cozy if cozy else rules.scouts_minute), raid_at / 60.0 - float(rules.raid.scouted_minutes)) - early / 60.0
	if minute >= scouts and not (realm and realm.omens.scouts_gone()) and _once("scouts"):
		said.emit("scouts." + _news_way(), {"side": east_or_west(), "by": Realm.called(raid.by)}, FIRE)
		ways_changed.emit()
		fly()
	_freeze()
	if clock() >= raid_at - float(rules.raid.warning_seconds) - early and has_watch() and _once("alarm"):
		said.emit("alarm." + _news_way(), {"side": east_or_west(), "by": Realm.called(raid.by)}, FIRE)
		muster()
	if clock() >= raid_at and _once("raid"):
		battle.raid(raid)
		chop.clear()
	if battle.raiding() and not done.has("seen") and battle.foes().any(func(f: Battle.Fighter) -> bool:
			return f.pos.distance_to(FIRE) < (110.0 if has_watch() else 75.0)):
		done.seen = true
		said.emit("riders", {"by": Realm.called(raid.by)}, battle.foes()[0].pos)
		muster()
	if battle.phase == "camp" and _once("camp"):
		said.emit("camp", {"by": Realm.called(raid.by)}, battle.foes()[0].pos)


func _news_way() -> String:
	return "siege" if Data.peoples[raid.by].has("siege") else raid.way


func _freeze() -> void:
	if season() == WINTER and clock() >= season_start(WINTER) + 15.0 and _once("frozen"):
		land.freeze(true)
		ways_changed.emit()
		said.emit("frozen", {}, Vector2(FIRE.x, land.river_z(FIRE.x)))


## Somebody stands on a tower and looks out.
func has_watch() -> bool:
	return has("tower") or has("bastion") or has("stonetower") or has("windtower") or has("citadel")


## Somebody can leap from the tower on wings of leather: they see the whole valley long before anybody on foot does.
func can_fly() -> bool:
	return stock.glider > 0 and has("windtower")


## Off from the tower. Not every landing ends well, and then the wings are gone.
func fly() -> bool:
	if not can_fly() or flight > 0.0:
		return false
	flight = float(Data.crown.flight.seconds)
	return true


func _land_wings(dt: float) -> void:
	if flight <= 0.0:
		return
	flight = maxf(flight - dt, 0.0)
	if flight == 0.0:
		var hard := battle.rng.randf() < float(Data.crown.flight.breaks)
		if hard:
			use("glider", 1, "lost")
		said.emit("flight.hard" if hard else "flight.soft", {}, FIRE)


# --- trade -------------------------------------------------------------------

func trader_time() -> float:
	return clock() - float(visit.minute) * 60.0 if not visit.is_empty() else -INF


## Where sleds stop that come over the ice.
func on_ice() -> Vector2:
	return Vector2(4.0, land.river_z(4.0) + land.river_half(4.0) - 6.0)


func trader_docked() -> bool:
	var t := trader_time()
	var sails := float(Data.rules.trader.sails_seconds)
	return done.has("docked") and t >= sails and t < sails + trader_stays()


func trader_stays() -> float:
	return float(Data.rules.trader.stays_seconds) * (1.0 + power("trader_stays"))


func _trade(dt: float) -> void:
	swap += dt
	for s in sites:
		if s.staffed and s.note == "" and Data.buildings[s.type].has("trade"):
			s.work += dt / float(Data.rules.market.seconds) * crew(s) * skill("trade") * pace("trade")
			if s.work >= 1.0:
				s.work = 0.0
				_market_day()
	var sails := float(Data.rules.trader.sails_seconds)
	if trader_time() >= 0.0 and trader_time() < sails and _once("trader"):
		said.emit("trader_comes.ice" if land.frozen else "trader_comes", {"by": Realm.called(visit.by)}, FIRE)
	if trader_time() >= sails and _once("trader_here"):
		if (land.frozen or not dock().is_empty()) and battle.phase != "camp":
			done.docked = true
			gain("silver", maxi(int(power("toll")), 0), "trade")
			said.emit("trader_docks.ice" if land.frozen else "trader_docks", {"furs": stock.fur, "by": Realm.called(visit.by)}, on_ice() if land.frozen else middle(dock()))
		else:
			said.emit("trader_passes", {}, FIRE)
	if not trader_docked():
		if done.has("docked") and trader_time() > sails and _once("trader_left"):
			purse = 0.0
			said.emit("trader_leaves.ice" if land.frozen else "trader_leaves", {"iron": tally.get("bought", 0)}, FIRE)
			if realm:
				realm.next_visit(self)
		return
	if swap >= float(Data.rules.trader.seconds_per_swap):
		swap = 0.0
		barter(visit.sells)


## What a trader charges or pays for one piece.
func worth(good: String, buying: bool) -> float:
	return float(Data.goods[good].worth) * (1.0 if buying else 1.0 + power("trade"))


## The town sells until it can afford the next thing on its list and then buys one piece of it. Whoever wants nothing gets silver.
func barter(offer: Dictionary) -> bool:
	var wish := ""
	for good: String in buys:
		if offer.get(good, 0) > 0 and stock[good] < mini(buys[good], room(good)):
			wish = good
			break
	if wish == "" and offer.get("silver", 0) > 0 and stock.silver < room("silver"):
		wish = "silver"
	if wish == "":
		return false
	while purse < worth(wish, true):
		var most := ""
		for good: String in sells:
			if good != wish and stock[good] - sells[good] > (stock[most] - sells[most] if most else 0):
				most = good
		if most == "":
			return false
		use(most, 1, "trade")
		purse += worth(most, false)
		tally.sold = tally.get("sold", 0) + 1
	purse -= worth(wish, true)
	offer[wish] -= 1
	gain(wish, 1, "trade")
	tally[wish] = tally.get(wish, 0) + 1
	tally.bought = tally.get("bought", 0) + 1
	return true


## Pedlars come to a market all year round. They pay in silver and sell for silver, a little dearer than the ships.
func _market_day() -> void:
	var most := ""
	for good: String in sells:
		if good != "silver" and stock[good] - sells[good] > (stock[most] - sells[most] if most else 0):
			most = good
	if most != "":
		var pieces := mini(stock[most] - sells[most], 3)
		use(most, pieces, "trade")
		purse += worth(most, false) * pieces * float(Data.rules.market.share)
		tally.sold = tally.get("sold", 0) + pieces
	while purse >= worth("silver", true) and stock.silver < room("silver"):
		purse -= worth("silver", true)
		gain("silver", 1, "trade")
	for good: String in buys:
		var cost := ceili(worth(good, true) / worth("silver", true) * 1.5)
		if good != "silver" and stock[good] < mini(buys[good], room(good)) and stock.silver >= cost + sells.get("silver", 0):
			use("silver", cost, "trade")
			gain(good, 1, "trade")
			tally.bought = tally.get("bought", 0) + 1
			break


# --- defence -----------------------------------------------------------------

func order_chop(cells: Array[Vector2i]) -> int:
	var added := 0
	for c in cells:
		if can_chop(c) and c not in chop:
			chop.append(c)
			added += 1
	return added


## Ice at home, thicket where the way to an old place has grown over.
func can_chop(c: Vector2i) -> bool:
	if quest != "":
		return Land.inside(c) and land.tree(c) != Land.Plant.NONE
	return Land.inside(c) and land.frozen and not battle.raiding() and land.is_river(c) and land.solid[c.y * Land.N + c.x] == 0 and not land.holes.has(c)


func _chop(dt: float) -> void:
	var next := chop.find_custom(_within_reach) if quest != "" else mini(chop.size(), 1) - 1
	if next < 0:
		chopping = 0.0
		return
	chopping += dt
	if chopping < float(Data.rules.chop_seconds):
		return
	chopping = 0.0
	var c: Vector2i = chop.pop_at(next)
	if quest != "":
		land.fell(c)
		cleared.append(c)
		_open.clear()
		tree_felled.emit(c)
	else:
		land.set_hole(c)
	ways_changed.emit()


# --- a visit to an old place -------------------------------------------------

## The old sanctuary on its hill by the river, and a few of us at the foot of it. Hazel and juniper have closed over the way up.
func overgrow(place: String) -> void:
	quest = place
	camp = true
	visit = {}
	raid = {}
	var foot := foot_of_hill()
	var top := Land.cell(land.hill)
	for y in range(-32, 33):
		for x in range(-32, 33):
			var c := top + Vector2i(x, y)
			var p := Land.centre(c)
			var far := p.distance_to(land.hill)
			var i := c.y * Land.N + c.x
			if far < THICKET.x or p.distance_to(foot) < 11.0:
				land.trees[i] = Land.Plant.NONE
			elif far < THICKET.y and land.trees[i] == Land.Plant.NONE and land.shore(p.x, p.y) > 2.0:
				land.trees[i] = Land.Plant.HAZEL if battle.rng.randf() < 0.7 else Land.Plant.JUNIPER
	var stones := Rect2i(top - Vector2i(3, 3), Vector2i(6, 6))
	land.level(stones)
	land.set_solid(stones, true)
	for y in range(-32, 33):
		for x in range(-32, 33):
			land._weigh(top + Vector2i(x, y))
	cleared = [Land.cell(foot)]


## An old place that asks for more than an offering: the stone head on its hill, the swamp with what lives in it, or the mountain behind the woods.
func stand_before(place: String, what: String = Data.places[place].trial) -> void:
	quest = place
	camp = true
	visit = {}
	raid = {}
	trial = Trial.make(self, what)
	if what == "torch":
		for c in land.trees_near(Land.cell(FIRE + Vector2(-8, 16)), 40.0):      # nothing stands before the mountain
			land.fell(c)
		trial.begin()
		return
	var middle := trial.ground()
	for c in land.trees_near(Land.cell(middle), 48.0 if what in ["hunt", "wind"] else 21.0):
		land.fell(c)
	if what == "wind":
		families = 0
		var slab := Rect2i(Land.cell(middle) - Vector2i(2, 2), Vector2i(4, 4))
		land.level(slab)
		land.set_solid(slab, true)
	elif what != "hunt":
		families = 4
		for p in trial.brook():
			for c in land.trees_near(Land.cell(p), 2.7):
				land.fell(c)
		var stone := Rect2i(Land.cell(middle) - Vector2i(3, 3), Vector2i(6, 6))
		land.level(stone)
		land.set_solid(stone, true)
	trial.begin()


func foot_of_hill() -> Vector2:
	return land.hill + (FIRE - land.hill).normalized() * (THICKET.y + 6.0)


func _within_reach(c: Vector2i) -> bool:
	return [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(d: Vector2i) -> bool: return open_ways().has(c + d))


## All the ground round the hill one can walk to from its foot.
func open_ways() -> Dictionary:
	var next: Array[Vector2i] = []
	if _open.is_empty():
		next.append(cleared[0])
	while not next.is_empty():
		var c: Vector2i = next.pop_back()
		if _open.has(c) or not Land.inside(c) or land.walkers.is_point_solid(c) or Land.centre(c).distance_to(land.hill) > THICKET.y + 20.0:
			continue
		_open[c] = true
		next.append_array([c + Vector2i.UP, c + Vector2i.DOWN, c + Vector2i.LEFT, c + Vector2i.RIGHT])
	return _open


func way_is_free() -> bool:
	return open_ways().has(Land.cell(land.hill + Vector2(0.0, 10.0)))


## The offering is brought to the stone table.
func bring_offering() -> bool:
	if quest == "" or not way_is_free() or not _once("offered"):
		return false
	chop.clear()
	feasting = float(Data.rules.offering.seconds)
	return true


## Where the woods are spared, they come back.
func _regrow(dt: float) -> void:
	if power("regrow") <= 0.0 or season() == WINTER:
		return
	growing += dt * power("regrow")
	if growing >= float(Data.rules.regrow_seconds):
		growing = 0.0
		var c := land.regrow(battle.rng, _used)
		if c.x >= 0:
			tree_grew.emit(c)


func under_arms() -> bool:
	return not battle.ours().is_empty()


## How many of each kind could be called up right now, weapons and hands allowing.
## Rams are only taken along against a fort.
func levy(storm := false) -> Dictionary:
	if camp:
		return {}
	var hands := maxi(int(families * (float(Data.rules.fighters_per_family) + power("levy"))) - battle.ours().size() - away, 0)
	var left := stock.duplicate()
	var guards := 0
	var posts := 0
	for s in sites:
		if s.built >= 1.0:
			if s.type == "barracks" and s.staffed:
				guards += crew(s) * 2
			posts += posts_of(s)
	guards -= battle.alive("guard").size() + battle.alive("mailed").size()
	var free := {"archer": posts - battle.alive("archer").size(), "guard": guards, "mailed": guards}
	var chosen := 0
	if realm and realm.crown.faith != "":       # those who fight for their faith: one troop for every house of worship
		chosen = (count(realm.crown.house()) + 2 * count(Data.crown.faiths[realm.crown.faith].great)) * int(Data.crown.worship.troop)
	var list := {}
	for kind: String in Data.units.levy:
		if kind == "ram" and not storm:
			continue
		var unit: Dictionary = Data.units[kind]
		if unit.has("faith"):
			if realm == null or realm.crown.faith != unit.faith:
				continue
			free[kind] = chosen - battle.alive(kind).size()
		var n: int = clampi(mini(hands, free.get(kind, hands)), 0, 999) if knows(unit.get("needs", "")) else 0
		for good: String in unit.get("takes", {}):
			n = mini(n, left[good] / int(unit.takes[good]))
		for good: String in unit.get("takes", {}):
			left[good] -= n * int(unit.takes[good])
		hands -= n
		if kind == "mailed":       # the same men, in better armour
			free.guard -= n
		list[kind] = n
	return list


## How many archers find a place on this building and on what was built on to it.
static func posts_of(s: Dictionary) -> int:
	return s.get("add", []).reduce(func(sum: int, a: Dictionary) -> int: return sum + (int(Data.annexes[a.id].get("archers", 0)) if a.built >= 1.0 else 0), int(Data.buildings[s.type].get("archers", 0)))


## Two from every family. Without a plan everybody who can carry something comes.
func muster(plan := {}) -> void:
	var list := levy()
	var doors: Array[Vector2] = [FIRE + Vector2(0, 4)]
	for id in hearth_ids():
		if id >= 0:
			doors.append(door(site(id)))
	var recruits: Array[Battle.Fighter] = []
	for kind: String in list:
		for i in mini(list[kind], plan.get(kind, 999)):
			for good: String in Data.units[kind].get("takes", {}):
				use(good, int(Data.units[kind].takes[good]), "army")
			if kind == "archer":
				for s in sites:
					if s.built >= 1.0 and battle.fighters.filter(func(f: Battle.Fighter) -> bool: return f.post == s.id and f.up()).size() < posts_of(s):
						battle.enlist(kind, middle(s), s.id)
						break
			else:
				recruits.append(battle.enlist(kind, doors[recruits.size() % doors.size()] + Vector2.from_angle(recruits.size() * 2.4) * 0.8))
	battle.order_move(recruits, Battle.cluster(FIRE + Vector2(0, -5), recruits.size()))
	_call_up()


func dismiss() -> void:
	if battle.raiding():
		return
	for f in battle.ours():
		for good: String in Data.units[f.kind].get("takes", {}):
			gain(good, int(Data.units[f.kind].takes[good]), "army")
	battle.disband()
	_call_up()


## Families without work go first, then the workshops fall silent, the youngest ones first.
func _call_up() -> void:
	called.clear()
	var paid := realm.crown.standing(self) if realm else 0       # they have no other work that could fall silent
	var needed := ceili(maxi(battle.ours().size() - paid, 0) / float(Data.rules.fighters_per_family)) - free_families()
	for i in range(sites.size() - 1, -1, -1):
		if needed > 0 and sites[i].staffed:
			called.append(sites[i].id)
			needed -= crew(sites[i])


func _on_rallied() -> void:
	said.emit("rallied", {}, FIRE)


func _on_raid_over(driven_off: bool) -> void:
	done.raid_result = "won" if driven_off else "left"
	var facts := {"fallen": tally.get("fallen", 0), "riders": tally.get("foes", 0), "by": Realm.called(raid.get("by", "avars"))}
	if not camp:
		people.mourn(facts.fallen)
	if year() > 0 or camp:          # the first winter is about staying alive, later ones have more to win and to lose
		please(-1.0 * facts.fallen * (1.0 - power("wounded")))
		if driven_off:
			var share := 1.0 + power("loot")
			gain("iron", int(facts.riders * 0.4 * share), "loot")
			gain("horse", int(tally.get("horses", 0) * 0.25 * share), "loot")
			gain("silver", int(facts.riders * 0.3 * share), "loot")
	said.emit("raid_won" if driven_off else "raid_left", facts, FIRE)
	drill = minf(drill + 0.2, 1.0)
	if realm:
		realm.raid_over(self, driven_off)
	if not camp:
		dismiss()


# --- saving ------------------------------------------------------------------

## A key of the text files, or a name of its own, which stays as it is when it is looked up there.
func town_name() -> String:
	return title if title != "" else "town." + plot


func save() -> Dictionary:
	var d := {"version": VERSION, "seed": land.rng_seed, "plot": plot, "narrow": land.narrow, "fences": land.fences, "ramparts": land.ramparts, "roads": land.roads, "holes": land.holes, "traps": land.traps, "frozen": land.frozen, "cuts": land.cuts,
		"trees": Marshalls.raw_to_base64(land.trees.compress(FileAccess.COMPRESSION_ZSTD)), "battle": battle.save(), "trial": trial.save() if trial else {}}
	for key: String in SAVED:
		d[key] = get(key)
	d.people = people.save()
	return d


static func restore(d: Dictionary, of: Realm = null) -> Village:
	var v := Village.new(d.seed, of, d.plot, d.get("narrow", true))
	if d.version < 4:
		d = _moved(d, v.land)
	for key: String in SAVED:
		if d.has(key):               # a save from before there was such a thing
			v.set(key, d[key])
	v.people.restore(d.get("people", {}))
	for good: String in Data.goods:         # and the goods and needs that came later
		v.stock.get_or_add(good, 0)
	for need: String in Data.rules.needs:
		v.comfort.get_or_add(need, 0.5)
		v.thirst.get_or_add(need, 0.0)
	v.land.trees = Marshalls.base64_to_raw(d.trees).decompress(Land.N * Land.N, FileAccess.COMPRESSION_ZSTD)
	for cut: Array in d.cuts:
		v.land.level(cut[0], cut[1])
	v.land.holes.assign(d.holes)
	v.land.traps.assign(d.get("traps", {}))
	v.land.roads.assign(d.get("roads", {}))
	for s in v.sites:
		v._occupy(s, true)
	v.land.fences.assign(d.fences)        # after the gates: theirs may have been battered
	v.land.ramparts.assign(d.ramparts)
	v._count_annexes()
	v.battle.restore(d.battle)
	if d.get("trial", {}):
		v.trial = Trial.restore(v, d.trial)
	v.land.frozen = d.frozen
	v.land.forget_ways()
	return v


## A valley from before the map grew: everything it says about cells, moved to where they lie today, and its woods set into the larger ones.
static func _moved(old: Dictionary, land: Land) -> Dictionary:
	var d := old.duplicate(true)
	var by := Land.ONCE.position
	for key: String in ["fences", "ramparts", "holes", "traps"]:
		d[key] = {}
		for c: Vector2i in old.get(key, {}):
			d[key][c + by] = old[key][c]
	for cut: Array in d.cuts:
		cut[0] = Rect2i(cut[0].position + by, cut[0].size)
	for s: Dictionary in d.sites:
		s.cell += by
		if s.has("tree"):
			s.tree += by
	for key: String in ["chop", "cleared"]:
		for i in d.get(key, []).size():
			d[key][i] += by
	var wide := Land.ONCE.size.x
	var trees := Marshalls.base64_to_raw(d.trees).decompress(wide * wide, FileAccess.COMPRESSION_ZSTD)
	for i in trees.size():
		land.trees[(i / wide + by.y) * Land.N + i % wide + by.x] = trees[i]
	d.trees = Marshalls.raw_to_base64(land.trees.compress(FileAccess.COMPRESSION_ZSTD))
	return d
