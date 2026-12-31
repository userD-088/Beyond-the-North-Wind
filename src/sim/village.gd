class_name Village extends RefCounted
## One village, one year. All the rules and no graphics; the numbers are in data/*.json.

signal said(key: String, args: Dictionary, at: Vector2)   # news for the player
signal site_changed(site: Dictionary)
signal site_gone(site: Dictionary)
signal tree_felled(c: Vector2i)
signal ways_changed                                        # fence or ice is different now
signal season_began(index: int)
signal ended(won: bool)

enum { SPRING, SUMMER, AUTUMN, WINTER }

const VERSION := 2
const FIRE := Vector2(1, 7)     # the fire the five families brought with them
const SHORE_FAULTS := 3         # cells of a pier that may lie wrong
const STEEPEST := 2.6           # metres a plot may rise from one corner to the other
const SAVED := ["time", "cozy", "stock", "families", "loyalty", "sites", "next_id", "hearth", "want", "appetite",
	"warmth", "done", "tally", "called", "iron_left", "swap", "raid_at", "raid_from", "chop", "chopping", "over"]

var land: Land
var battle: Battle
var time := 0.0                 # seconds since the first morning of spring
var cozy := false
var stock := {"wood": 0, "fish": 0, "bread": 0, "rye": 0, "fur": 0, "iron": 0, "spear": 0}
var families := 0
var loyalty := 0.0
var sites: Array[Dictionary] = []
var next_id := 0
var hearth := 1.0               # village fire, 0 = out
var want := {"food": 0.0, "warmth": 0.0}   # seconds without
var appetite := 0.0
var warmth := 0.0
var done := {}                  # one-off events that have happened
var tally := {}                 # for the last page of the chronicle
var called: Array[int] = []     # sites whose family stands under arms
var iron_left := 0
var swap := 0.0
var raid_at := 0.0
var raid_from := 1              # 1 east, -1 west
var chop: Array[Vector2i] = []
var chopping := 0.0
var over := ""                  # "", won, lost

var _used: Dictionary[Vector2i, int] = {}


func _init(from_seed: int) -> void:
	land = Land.new(from_seed)
	var rules := Data.rules
	var rng := RandomNumberGenerator.new()
	rng.seed = from_seed + 7
	families = rules.start.families
	loyalty = rules.start.loyalty
	for good: String in rules.start.stock:
		stock[good] = int(rules.start.stock[good])
	iron_left = rules.trader.iron
	raid_at = rng.randf_range(rules.raid.earliest, rules.raid.latest) * 60.0
	raid_from = 1 if rng.randf() < 0.5 else -1
	battle = Battle.new(self)
	battle.rng.seed = from_seed + 11
	battle.over.connect(_on_raid_over)
	battle.rallied.connect(_on_rallied)
	var middle := Land.cell(FIRE)
	for c in _cells(Rect2i(middle - Vector2i.ONE, Vector2i(3, 3))):
		_used[c] = -1
		if land.tree(c) != Land.Plant.NONE:
			land.fell(c)
	land.set_solid(Rect2i(middle, Vector2i.ONE), true)


# --- calendar ----------------------------------------------------------------

func season() -> int:
	var t := time
	for i in 4:
		t -= Data.rules.season_minutes[i] * 60.0
		if t < 0.0:
			return i
	return WINTER


## 0..1 within the season.
func season_part() -> float:
	var t := time
	for i in 4:
		var length: float = Data.rules.season_minutes[i] * 60.0
		if t < length or i == 3:
			return clampf(t / length, 0.0, 1.0)
		t -= length
	return 1.0


static func season_start(index: int) -> float:
	var t := 0.0
	for i in index:
		t += Data.rules.season_minutes[i] * 60.0
	return t


func tick(dt: float) -> void:
	if over != "":
		return
	var before := season()
	time += dt
	if season() != before:
		season_began.emit(season())
	_raise(dt)
	_work(dt)
	_live(dt)
	_calendar()
	_trade(dt)
	_chop(dt)
	battle.tick(dt)
	_tend_fires(dt)
	if over == "" and time >= season_start(4):
		land.freeze(false)
		_end(hearths_burning() > 0)


func _end(won: bool) -> void:
	if over == "":
		over = "won" if won else "lost"
		ended.emit(won)


# --- stores ------------------------------------------------------------------

func group_of(good: String) -> String:
	for group: String in Data.rules.groups:
		if good in Data.rules.groups[group]:
			return group
	return ""


func held(group: String) -> int:
	var sum := 0
	for good: String in Data.rules.groups[group]:
		sum += stock[good]
	return sum


func room(group: String) -> int:
	var sum := int(Data.rules.room[group])
	for s in sites:
		if s.type == "store" and s.built >= 1.0:
			sum += int(Data.buildings.store.room[group])
	return sum


func food() -> int:
	return stock.fish + stock.bread


func _store(good: String, amount: int) -> bool:
	var group := group_of(good)
	if held(group) + amount > room(group):
		return false
	stock[good] += amount
	tally[good] = tally.get(good, 0) + amount
	return true


# --- building ----------------------------------------------------------------

static func size_of(type: String, rot: int) -> Vector2i:
	var s := Vector2i(int(Data.buildings[type].size[0]), int(Data.buildings[type].size[1]))
	return s if rot % 2 == 0 else Vector2i(s.y, s.x)


static func area(site: Dictionary) -> Rect2i:
	return Rect2i(site.cell, size_of(site.type, site.rot))


static func middle(site: Dictionary) -> Vector2:
	var a := area(site)
	return (Vector2(a.position) + Vector2(a.size) * 0.5) * Land.CELL + Land.CORNER


## The doorstep: rot 0 faces south, then turning clockwise.
func door(site: Dictionary) -> Vector2:
	var a := area(site)
	var m := middle(site)
	match int(site.rot):
		0: m.y += a.size.y + 1.0
		1: m.x -= a.size.x + 1.0
		2: m.y -= a.size.y + 1.0
		3: m.x += a.size.x + 1.0
	return Land.centre(land.open_cell(land.walkers, Land.cell(m)))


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


## Empty if type can stand here, otherwise the key of the reason why not.
func why_not(type: String, c: Vector2i, rot: int) -> String:
	var def: Dictionary = Data.buildings[type]
	if battle.raiding():
		return "why.raid"
	if type == "field" and season() >= AUTUMN:
		return "why.season"
	var wooded := 0
	var place := Rect2i(c, size_of(type, rot))
	if type != "fence":     # an alley stays free round every house, so nobody is ever walled in
		for t in _cells(place.grow(1)):
			if _used.has(t):
				return "why.taken"
	for t in _cells(place):
		if not Land.inside(t, 5):
			return "why.edge"
		if _used.has(t) or land.fences.has(t):
			return "why.taken"
		if Land.centre(t).y < land.river_z(Land.centre(t).x) and not land.is_river(t):
			return "why.far"
		if (land.is_river(t) or land.is_brook(Land.centre(t))) and not def.get("shore", false):
			return "why.river"
		if land.tree(t) != Land.Plant.NONE:
			wooded += 1
	if def.get("shore", false):
		if _shore_faults(place, rot) > SHORE_FAULTS:
			return "why.shore"
	elif land.rise(place) > STEEPEST:
		return "why.steep"
	if type != "fence" and wooded > 3 + place.get_area() / 9:
		return "why.forest"
	if stock.wood < int(def.cost):
		return "why.wood"
	return ""


func build(type: String, c: Vector2i, rot := 0) -> bool:
	if why_not(type, c, rot) != "":
		return false
	stock.wood -= int(Data.buildings[type].cost)
	var a := Rect2i(c, size_of(type, rot))
	for t in _cells(a):
		if land.tree(t) != Land.Plant.NONE:
			land.fell(t)
			tree_felled.emit(t)
	if type not in ["fence", "field"] and not Data.buildings[type].get("shore", false):
		land.level(a)
	if type == "fence":
		land.set_fence(c, int(Data.units.fence_blows))
		tally.fence = tally.get("fence", 0) + 1
		ways_changed.emit()
		return true
	var s := {"id": next_id, "type": type, "cell": c, "rot": rot, "built": 0.0, "staffed": false, "work": 0.0, "note": ""}
	if type == "house":
		s.fire = 0.0
	if type == "field":
		s.sown = -1.0
		s.ripe = 0.0
	next_id += 1
	sites.append(s)
	_occupy(s, true)
	site_changed.emit(s)
	ways_changed.emit()
	return true


func _occupy(s: Dictionary, on: bool) -> void:
	for t in _cells(area(s)):
		if on:
			_used[t] = s.id
		else:
			_used.erase(t)
	if s.type != "field":
		land.set_solid(area(s), on)


## Gives back the full price for a site still being built, otherwise half.
func demolish(s: Dictionary) -> void:
	if battle.raiding():
		return
	stock.wood = mini(stock.wood + int(Data.buildings[s.type].cost * (0.5 if s.built >= 1.0 else 1.0)), room("wood"))
	sites.erase(s)
	called.erase(s.id)
	_occupy(s, false)
	site_gone.emit(s)
	ways_changed.emit()


func pull_fence(c: Vector2i) -> void:
	if land.fences.has(c) and not battle.raiding():
		land.set_fence(c, 0)
		stock.wood = mini(stock.wood + 1, room("wood"))
		ways_changed.emit()


func _raise(dt: float) -> void:
	for s in sites:
		if s.built < 1.0:
			s.built = minf(s.built + dt / float(Data.buildings[s.type].seconds), 1.0)
			if s.built >= 1.0:
				if s.type == "house" and hearths_burning() > 0 and _lived_in(s):
					s.fire = 1.0
				if Data.buildings[s.type].get("work", false) and free_families() > 0:
					s.staffed = true
				site_changed.emit(s)
				if s.type == "tower":
					ways_changed.emit()   # from now on the scouts' path shows


# --- work --------------------------------------------------------------------

func staffed() -> int:
	return sites.reduce(func(sum: int, s: Dictionary) -> int: return sum + int(s.staffed), 0)


func free_families() -> int:
	return families - staffed()


func staff(s: Dictionary, on: bool) -> bool:
	if on and (free_families() <= 0 or not Data.buildings[s.type].get("work", false)):
		return false
	s.staffed = on
	if not on:
		called.erase(s.id)
	site_changed.emit(s)
	return true


## Discontent slows every hand.
func pace() -> float:
	return clampf(0.5 + loyalty / 100.0, 0.5, 1.0)


func _work(dt: float) -> void:
	for s in sites:
		var def: Dictionary = Data.buildings[s.type]
		if s.built < 1.0 or not def.get("work", false):
			continue
		var busy: bool = s.staffed and s.id not in called
		s.note = "" if busy else ("armed" if s.staffed else "unstaffed")
		if s.type == "field":
			_till(s, def, dt * pace() if busy else 0.0)
		elif busy:
			_produce(s, def, dt * pace() / 60.0)


func _produce(s: Dictionary, def: Dictionary, minutes: float) -> void:
	match s.type:
		"woodcutter":
			var per_tree := int(Data.rules.wood_per_tree)
			if not s.has("tree") or land.tree(s.tree) == Land.Plant.NONE:
				s.erase("tree")
				var here := Land.cell(middle(s))
				for c in land.trees_near(here, def.forest):
					if not s.has("tree") or (c - here).length_squared() < (s.tree - here).length_squared():
						s.tree = c
				if not s.has("tree"):
					s.note = "no_trees"
					return
			if held("wood") + per_tree > room("wood"):
				s.note = "full"
				return
			s.work += minutes * def.per_minute
			if s.work >= per_tree:
				s.work -= per_tree
				_store("wood", per_tree)
				tally.trees = tally.get("trees", 0) + 1
				land.fell(s.tree)
				tree_felled.emit(s.tree)
				s.erase("tree")
		"smithy":
			if s.work <= 0.0:
				if stock.iron < int(def.takes.iron):
					s.note = "no_iron"
					return
				if stock.wood < int(def.takes.wood):
					s.note = "no_wood"
					return
				if held("wares") + 1 > room("wares"):
					s.note = "full"
					return
				stock.iron -= int(def.takes.iron)
				stock.wood -= int(def.takes.wood)
			s.work += minutes * 60.0 / float(def.batch_seconds)
			if s.work >= 1.0:
				s.work = 0.0
				stock.spear += int(def.batch)
				tally.spears = tally.get("spears", 0) + int(def.batch)
		_:
			var rate: float = def.per_minute
			if s.type == "pier" and season() == WINTER:
				rate = def.per_minute_winter
			elif s.type == "hunter":
				s.game = clampf(land.trees_near(Land.cell(middle(s)), def.forest).size() / float(Data.rules.trees_for_full_hunt), 0.0, 1.0)
				rate *= s.game
				if s.game < 0.5:
					s.note = "little_game"
			elif s.type == "bakery" and stock.rye < 1:
				s.note = "no_rye"
				return
			s.work += minutes * rate
			if s.work < 1.0:
				return
			if s.type == "bakery":
				stock.rye -= 1
				stock.bread += 1
				tally.bread = tally.get("bread", 0) + 1
			elif not _store(def.makes, 1):
				s.note = "full"
				s.work = 1.0
				return
			s.work -= 1.0


## Sow before autumn, let it ripen, bring it in before the snow.
func _till(s: Dictionary, def: Dictionary, labour: float) -> void:
	var now := season()
	if now == WINTER:
		if s.sown >= 0.0:
			if s.work < float(def.harvest):
				said.emit("field_lost", {}, middle(s))
			s.sown = -1.0
		s.note = "winter"
	elif s.sown < 0.0:
		if now == AUTUMN:
			s.note = "harvested" if s.ripe > 0.0 else "too_late"
			return
		s.work += labour / float(def.sow_seconds)
		if s.note == "":
			s.note = "sowing"
		if s.work >= 1.0:
			s.work = 0.0
			s.sown = time
			site_changed.emit(s)
	elif now < AUTUMN:
		s.ripe = clampf((time - s.sown) / (float(def.ripens_minutes) * 60.0), 0.0, 1.0)
		s.note = "growing"
	else:
		if s.note == "":
			s.note = "harvesting"
		var bring := labour / float(def.harvest_seconds) * float(def.harvest)
		var before := int(s.work)
		s.work = minf(s.work + bring, def.harvest * s.ripe)
		for i in int(s.work) - before:
			if not _store("rye", 1):
				s.work = before + i
				s.note = "full"
				return
		if s.work >= def.harvest * s.ripe - 0.01:
			s.sown = -1.0
			s.note = "harvested"
			site_changed.emit(s)


# --- living ------------------------------------------------------------------

func homes() -> int:
	return count("house") * int(Data.buildings.house.homes)


func _live(dt: float) -> void:
	var minutes := dt / 60.0
	appetite += families * minutes * float(Data.rules.eats_per_minute)
	while appetite >= 1.0 and food() > 0:
		appetite -= 1.0
		stock["fish" if stock.fish > 0 else "bread"] -= 1
	appetite = minf(appetite, 1.0)
	var hungry := appetite >= 1.0
	var freezing := false
	if season() == WINTER:
		warmth += families * minutes * float(Data.rules.burns_per_minute)
		while warmth >= 1.0 and stock.wood > 0:
			warmth -= 1.0
			stock.wood -= 1
		warmth = minf(warmth, 1.0)
		freezing = warmth >= 1.0 or families > homes()
	_suffer("food", hungry, dt)
	_suffer("warmth", freezing, dt)
	loyalty = clampf(loyalty + minutes * (-12.0 if hungry or freezing else 2.0), 0.0, 100.0)


func _suffer(what: String, now: bool, dt: float) -> void:
	if not now:
		want[what] = maxf(want[what] - dt, 0.0)
		return
	if want[what] == 0.0:
		said.emit("want_" + what, {}, FIRE)
	want[what] += dt
	if want[what] >= float(Data.rules.want_seconds):
		want[what] = 0.01
		loyalty = maxf(loyalty - 8.0, 0.0)
		if cozy:
			return
		families -= 1
		tally.lost = tally.get("lost", 0) + 1
		said.emit("family_lost_" + what, {}, FIRE)
		if staffed() > families:
			for i in range(sites.size() - 1, -1, -1):
				if sites[i].staffed:
					staff(sites[i], false)
					break
		for s in sites:
			if s.type == "house" and not _lived_in(s) and s.fire > 0.0:
				s.fire = 0.0
				site_changed.emit(s)
		if families <= 0:
			hearth = 0.0
			_end(false)


# --- hearths -----------------------------------------------------------------

## Families spread out before they share, so the first houses are the ones lived in.
func _lived_in(s: Dictionary) -> bool:
	var i := 0
	for h in sites:
		if h.type == "house" and h.built >= 1.0:
			if h.id == s.id:
				return i < families
			i += 1
	return false


func hearth_ids() -> Array[int]:
	var ids: Array[int] = [-1]
	for s in sites:
		if s.type == "house" and s.built >= 1.0:
			ids.append(s.id)
	return ids


func burning(id: int) -> bool:
	if id == -1:
		return hearth > 0.0
	var s := site(id)
	return not s.is_empty() and s.get("fire", 0.0) > 0.0


func hearths_burning() -> int:
	return hearth_ids().filter(burning).size()


func hearth_centre(id: int) -> Vector2:
	return FIRE if id == -1 else middle(site(id))


## Where one stands to reach that hearth.
func hearth_spot(id: int) -> Vector2:
	return FIRE + Vector2(0, 3) if id < 0 or site(id).is_empty() else door(site(id))


## Riders stamping out a hearth. Several at once are faster.
func quench(id: int, dt: float) -> void:
	var left := dt / float(Data.rules.plunder.seconds)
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
	for good: String in stock:
		stock[good] = int(stock[good] * (1.0 - float(Data.rules.plunder.share)))
	said.emit("hearth_out", {"left": hearths_burning()}, hearth_centre(id))
	if hearths_burning() == 0:
		_end(false)


## As long as one fire burns, embers can be carried to the others.
func _tend_fires(dt: float) -> void:
	if battle.raiding() or hearths_burning() == 0:
		return
	var seconds := float(Data.rules.relight_seconds)
	if hearth < 1.0:
		hearth = minf(hearth + dt / seconds, 1.0) if hearth > 0.0 else 0.01
	for s in sites:
		if s.type == "house" and s.built >= 1.0 and s.fire < 1.0 and _lived_in(s):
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


## From the tower one can tell which way the riders will come, once the scouts have seen them.
func path_known() -> bool:
	return scouted() and has("tower") and not done.has("raid")


func _calendar() -> void:
	var minute := time / 60.0
	var rules := Data.rules
	if season() == SUMMER:
		var arrived: int = done.get("newcomers", 0)
		if arrived < int(rules.newcomers.count) and homes() > families \
				and minute >= float(rules.newcomers.from_minute) + arrived * float(rules.newcomers.every_seconds) / 60.0:
			done.newcomers = arrived + 1
			families += 1
			said.emit("newcomers", {"n": families}, FIRE)
			for s in sites:
				if s.type == "house" and s.built >= 1.0 and s.fire <= 0.0 and _lived_in(s):
					s.fire = 1.0
					site_changed.emit(s)
		elif homes() <= families and arrived < int(rules.newcomers.count) and minute >= float(rules.newcomers.from_minute) and _once("no_room"):
			said.emit("no_room", {}, FIRE)
	if minute >= float(rules.scouts_minute_cozy if cozy else rules.scouts_minute) and _once("scouts"):
		said.emit("scouts", {"side": east_or_west()}, FIRE)
		ways_changed.emit()
	if season() == WINTER:
		if time >= season_start(WINTER) + 15.0 and _once("frozen"):
			land.freeze(true)
			ways_changed.emit()
			said.emit("frozen", {}, Vector2(FIRE.x, land.river_z(FIRE.x)))
		if has("tower") and time >= raid_at - float(rules.raid.warning_seconds) and _once("alarm"):
			said.emit("alarm", {"side": east_or_west()}, FIRE)
			muster()
		if time >= raid_at and _once("raid"):
			battle.raid(int(rules.raid.riders_cozy if cozy else rules.raid.riders), raid_from)
			chop.clear()
		if battle.raiding() and not done.has("seen") and battle.alive("rider").any(func(f: Battle.Fighter) -> bool:
				return f.pos.distance_to(FIRE) < (110.0 if has("tower") else 75.0)):
			done.seen = true
			said.emit("riders", {}, battle.alive("rider")[0].pos)
			muster()


func trader_time() -> float:
	return time - float(Data.rules.trader.minute) * 60.0


func trader_docked() -> bool:
	var t := trader_time()
	var sails := float(Data.rules.trader.sails_seconds)
	return done.has("docked") and t >= sails and t < sails + float(Data.rules.trader.stays_seconds)


func _trade(dt: float) -> void:
	var sails := float(Data.rules.trader.sails_seconds)
	if trader_time() >= 0.0 and trader_time() < sails and _once("trader"):
		said.emit("trader_comes", {}, FIRE)
	if trader_time() >= sails and _once("trader_here"):
		if has("landing"):
			done.docked = true
			said.emit("trader_docks", {"furs": stock.fur}, middle(sites.filter(func(s: Dictionary) -> bool: return s.type == "landing")[0]))
		else:
			said.emit("trader_passes", {}, FIRE)
	if not trader_docked():
		if done.has("docked") and trader_time() > sails and _once("trader_left"):
			said.emit("trader_leaves", {"iron": tally.get("iron", 0)}, FIRE)
		return
	swap += dt
	if swap >= float(Data.rules.trader.seconds_per_swap):
		swap = 0.0
		if stock.fur > 0 and iron_left > 0:
			stock.fur -= 1
			stock.iron += 1
			iron_left -= 1
			tally.iron = tally.get("iron", 0) + 1


# --- defence -----------------------------------------------------------------

func order_chop(cells: Array[Vector2i]) -> int:
	var added := 0
	if land.frozen and not battle.raiding():
		for c in cells:
			if Land.inside(c) and land.is_river(c) and land.solid[c.y * Land.N + c.x] == 0 and not land.holes.has(c) and c not in chop:
				chop.append(c)
				added += 1
	return added


func _chop(dt: float) -> void:
	if chop.is_empty():
		chopping = 0.0
		return
	chopping += dt
	if chopping >= float(Data.rules.chop_seconds):
		chopping = 0.0
		land.set_hole(chop.pop_front())
		ways_changed.emit()


func under_arms() -> bool:
	return not battle.alive("spear").is_empty() or not battle.alive("archer").is_empty()


## Two from every family: archers onto the towers first, then a spear for each hand while they last.
func muster() -> void:
	var hands := families * int(Data.rules.fighters_per_family) - battle.fighters.filter(func(f: Battle.Fighter) -> bool: return f.kind != "rider").size()
	for s in sites:
		if s.type == "tower" and s.built >= 1.0:
			while hands > 0 and battle.fighters.filter(func(f: Battle.Fighter) -> bool: return f.post == s.id).size() < int(Data.buildings.tower.archers):
				battle.enlist("archer", middle(s), s.id)
				hands -= 1
	var doors: Array[Vector2] = [FIRE + Vector2(0, 4)]
	for id in hearth_ids():
		if id >= 0:
			doors.append(door(site(id)))
	var recruits: Array[Battle.Fighter] = []
	while hands > 0 and stock.spear > 0:
		stock.spear -= 1
		hands -= 1
		recruits.append(battle.enlist("spear", doors[recruits.size() % doors.size()] + Vector2.from_angle(recruits.size() * 2.4) * 0.8))
	battle.order_move(recruits, Battle.cluster(FIRE + Vector2(0, -5), recruits.size()))
	_call_up()


func dismiss() -> void:
	if battle.raiding():
		return
	stock.spear += battle.alive("spear").size()
	battle.disband()
	_call_up()


## Families without work go first, then the workshops fall silent, the youngest ones first.
func _call_up() -> void:
	called.clear()
	var heads := battle.alive("spear").size() + battle.alive("archer").size()
	var needed := ceili(heads / float(Data.rules.fighters_per_family)) - free_families()
	for i in range(sites.size() - 1, -1, -1):
		if needed > 0 and sites[i].staffed:
			called.append(sites[i].id)
			needed -= 1


func _on_rallied() -> void:
	said.emit("rallied", {}, FIRE)


func _on_raid_over(driven_off: bool) -> void:
	done.raid_result = "won" if driven_off else "left"
	said.emit("raid_won" if driven_off else "raid_left", {"fallen": tally.get("spear", 0), "riders": tally.get("rider", 0)}, FIRE)
	dismiss()


# --- saving ------------------------------------------------------------------

func save() -> Dictionary:
	var d := {"version": VERSION, "seed": land.rng_seed, "fences": land.fences, "holes": land.holes, "frozen": land.frozen, "cuts": land.cuts,
		"trees": Marshalls.raw_to_base64(land.trees.compress(FileAccess.COMPRESSION_ZSTD)), "battle": battle.save()}
	for key: String in SAVED:
		d[key] = get(key)
	return d


static func restore(d: Dictionary) -> Village:
	var v := Village.new(d.seed)
	for key: String in SAVED:
		v.set(key, d[key])
	v.land.trees = Marshalls.base64_to_raw(d.trees).decompress(Land.N * Land.N, FileAccess.COMPRESSION_ZSTD)
	for cut: Array in d.cuts:
		v.land.level(cut[0], cut[1])
	v.land.fences.assign(d.fences)
	v.land.holes.assign(d.holes)
	for s in v.sites:
		v._occupy(s, true)
	v.battle.restore(d.battle)
	v.land.frozen = d.frozen
	for i in Land.N * Land.N:
		v.land._weigh(Vector2i(i % Land.N, i / Land.N))
	return v
