class_name People extends RefCounted
## Who lives in a town: every household, how old everybody is, who is born, marries, grows old and dies.
## Lives run fast here: one winter of the game is worth several years of them, so a child of this spring has grown up after four.

const BEAT := 150.0      # seconds between two points of the curve

class Person:
	var name := 0            # in the list of names for men or for women, data/names.json
	var woman := false
	var born := 0.0          # in years of life since the first spring

class House:
	var pair: Array[Person] = []     # whose hearth it is: a couple, the man first, or somebody who is alone
	var kin: Array[Person] = []      # their children, the eldest first, and old people who live with them
	var seen := 0.0                  # until when their life has been told
	var last := -99.0                # when the youngest was born

	func all() -> Array[Person]:
		return pair + kin

var village: Village:
	get:
		return _village.get_ref()
var houses: Array[House] = []          # as many as the village has families
var waiting := 0                       # couples without a roof of their own
var book := {}                         # since the spring: born, dead.<cause>, came, left, weddings, and the years of the dead added up
var years: Array[Dictionary] = []      # the books of the years before, with the heads and houses there were at the end
var curve := PackedInt32Array()        # children, grown-ups and old people, eight times a year
var stirs := 0                         # counts up whenever anything changes
var rng := RandomNumberGenerator.new()       # its own, so that births do not change what happens in the realm

static var _dies := PackedFloat32Array()       # by age: how likely somebody dies within a year, and a wife has a child
static var _bears := PackedFloat32Array()

var _village: WeakRef
var _turn := 0.0
var _next := 0
var _beat := -1
var _health := 0.0
var _counted := {}


func _init(of: Village) -> void:
	_village = weakref(of)
	if _dies.is_empty():
		for age in 100:
			_dies.append(_between(Data.rules.people.dies, age + 0.5))
			_bears.append(_between(Data.rules.people.births, age + 0.5))


static func _between(points: Array, x: float) -> float:
	for i in range(1, points.size()):
		if x < points[i][0]:
			return remap(x, points[i - 1][0], points[i][0], points[i - 1][1], points[i][1])
	return points[-1][1]


## Years of life since the first spring.
func now() -> float:
	return village.time / Village.season_start(4) * float(Data.rules.people.pace)


static func name_of(p: Person) -> String:
	var list: Array = Data.names.women if p.woman else Data.names.men
	return list[p.name % list.size()]


# --- one day after the other -------------------------------------------------

## A few households per step, so that even a large town costs next to nothing.
func tick(dt: float) -> void:
	_turn += dt / float(Data.rules.people.round_seconds) * houses.size()
	while _turn >= 1.0 and not houses.is_empty():
		_turn -= 1.0
		_next = (_next + 1) % houses.size()
		if _next == 0:
			_health = health()
		_live(houses[_next])
	var beat := int(village.time / BEAT)
	if beat != _beat:
		_beat = beat
		_counted = {}
		curve.append_array([count().children, count().grown, count().old])


## What healers, clean water and a hot bath take away from every sickness.
func health() -> float:
	var sum := village.power("health")
	for type: String in Data.rules.people.health:
		sum += float(Data.rules.people.health[type]) if village.has(type) else 0.0
	return minf(sum, float(Data.rules.people.healthiest))


func _live(h: House) -> void:
	var rules: Dictionary = Data.rules.people
	var t := now()
	var time := minf(t - h.seen, 0.5)
	h.seen = t
	var hungry: bool = village.want.food > 0.0
	var cold: bool = village.want.warmth > 0.0
	var cradle := 1.0 - village.power("cradle")
	if h.pair.size() == 2 and t - h.last > float(rules.between):
		var chance := _bears[clampi(int(t - h.pair[1].born), 0, 99)] * time * (float(rules.fewer) if hungry or cold else 1.0)
		if rng.randf() < chance:
			h.kin.append(_person(rng.randf() < 0.488, t, h))
			h.last = t
			if not book.has("born") and years.is_empty():
				village.said.emit("first_child", {"name": name_of(h.kin[-1])}, Village.FIRE)
			_note("born")
			if rng.randf() < float(rules.childbed) * (1.0 - _health) * cradle:
				_die(h, h.pair[1], "childbed")
	var risk := time * (1.0 - _health) * (float(rules.hungry) if hungry else 1.0) * (float(rules.cold) if cold else 1.0)
	for p in h.all():
		var age := t - p.born
		if rng.randf() < _dies[clampi(int(age), 0, 99)] * risk * (cradle if age < 1.0 else 1.0):
			_die(h, p, "hunger" if hungry else ("cold" if cold else ("age" if age >= float(rules.old) else ("infancy" if age < 5.0 else "sickness"))))
			if not houses.has(h):
				return


func _die(h: House, p: Person, cause: String) -> void:
	h.pair.erase(p)
	h.kin.erase(p)
	_note("dead." + cause)
	_note("lived", int(now() - p.born))
	_mend(h)


## Somebody is missing. The eldest who is old enough keeps the hearth; orphans and old people who are left alone move in with others.
func _mend(h: House, with: House = null) -> void:
	var t := now()
	var old := float(Data.rules.people.old)
	if h.pair.is_empty():
		var heirs := h.kin.filter(func(p: Person) -> bool: return t - p.born >= float(Data.rules.people.grown))
		if not heirs.is_empty():
			heirs.sort_custom(func(a: Person, b: Person) -> bool: return (t - a.born >= old) < (t - b.born >= old))      # rather a son than an uncle
			h.kin.erase(heirs[0])
			h.pair.append(heirs[0])
			return
	elif h.pair.size() == 2 or not h.kin.is_empty() or t - h.pair[0].born < old or houses.size() == 1:
		return
	var i := houses.find(h)
	houses[i] = houses[-1]
	houses.pop_back()
	if not houses.is_empty():
		_move_in(h.all(), with if with else houses[rng.randi() % houses.size()])
	village.families = houses.size()
	village.send_away(0)


func _move_in(who: Array[Person], h: House) -> void:
	h.kin.append_array(who)
	h.kin.sort_custom(func(a: Person, b: Person) -> bool: return a.born < b.born)


func _note(what: String, n := 1) -> void:
	book[what] = book.get(what, 0) + n
	stirs += 1
	_counted = {}


# --- who comes, who goes, who marries ----------------------------------------

func _person(woman: bool, born: float, h: House) -> Person:
	var p := Person.new()
	p.woman = woman
	p.born = born
	for i in 6:      # not two of the same name under one roof
		p.name = rng.randi() % (Data.names.women if woman else Data.names.men).size()
		if not h.all().any(func(o: Person) -> bool: return o.woman == woman and o.name == p.name):
			break
	return p


## A family from elsewhere with the children it may have by now: a young one, or any if it has lived here for long.
func _strangers(settled := false) -> House:
	var h := House.new()
	var t := now()
	var hers := rng.randf_range(18.0, 56.0 if settled else 36.0)
	h.pair.append(_person(false, t - hers - rng.randf_range(0.0, 7.0), h))
	h.pair.append(_person(true, t - hers, h))
	h.seen = t
	var age := hers - rng.randf_range(18.5, 21.0)
	if rng.randf() < 0.14:
		h.kin.append(_person(rng.randf() < 0.6, t - hers - rng.randf_range(19.0, 30.0), h))      # somebody's mother or father
	while age > 0.0 and hers - age < 42.0:
		if rng.randf() < 0.75 and age < 21.0:      # the others did not live, or have a hearth of their own by now
			h.kin.append(_person(rng.randf() < 0.5, t - age, h))
			h.last = t - age
		age -= rng.randf_range(2.2, 4.6)
	return h


## The rules count in families. If some are missing strangers move in, if there are too many the last ones move away.
func fit(families: int) -> void:
	var early := village.time <= 0.0
	while houses.size() < families:
		houses.append(_strangers())
		if not early:
			_note("came", houses[-1].all().size())
	while houses.size() > families:
		_note("left", houses.pop_back().all().size())
	_counted = {}


## Whoever is old enough looks for somebody. A couple needs a roof of its own, or the hearth of somebody who was left alone.
## Returns how many new hearths there are.
func wed() -> int:
	var rules: Dictionary = Data.rules.people.weddings
	var t := now()
	var singles := {true: [], false: []}      # women, men: [who, where they live]
	for h in houses:
		for p in h.kin:
			var age := t - p.born
			if age >= float(rules.bride if p.woman else rules.groom) and age < float(rules.until):
				singles[p.woman].append([p, h])
	for woman: bool in singles:
		for i in range(singles[woman].size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var other: Array = singles[woman][i]
			singles[woman][i] = singles[woman][j]
			singles[woman][j] = other
	var from := []                            # houses that somebody has left
	for h in houses:
		if h.pair.size() == 1 and t - h.pair[0].born < float(rules.until):
			var mate := _match(singles[not h.pair[0].woman], h)
			if not mate.is_empty():
				mate[1].kin.erase(mate[0])
				from.append([mate[1], h])
				h.pair.append(mate[0])
				if h.pair[0].woman:
					h.pair.reverse()
				_note("weddings")
	var free := village.homes() - houses.size()
	var fresh: Array[House] = []
	waiting = 0
	while not singles[true].is_empty() or not singles[false].is_empty():
		var woman: bool = singles[false].is_empty()
		var one: Array = singles[woman].pop_back()
		var other := _match(singles[not woman], one[1])
		if other.is_empty() and rng.randf() > float(rules.from_afar):
			continue
		if fresh.size() >= free:
			waiting += 1
			continue
		var h := House.new()
		h.seen = t
		one[1].kin.erase(one[0])
		from.append([one[1], h])
		if other.is_empty():                  # somebody from another valley
			other = [_person(not woman, t - rng.randf_range(float(rules.groom), 28.0), h)]
			_note("came")
		else:
			other[1].kin.erase(other[0])
			from.append([other[1], h])
		h.pair.assign([other[0], one[0]] if woman else [one[0], other[0]])
		fresh.append(h)
		_note("weddings")
	houses.append_array(fresh)
	village.families = houses.size()
	for move: Array in from:                  # a mother who would be left alone goes along
		if houses.has(move[0]):
			_mend(move[0], move[1])
	return fresh.size()


## The last of them who does not come from the same house.
static func _match(list: Array, h: House) -> Array:
	for i in range(list.size() - 1, -1, -1):
		if list[i][1] != h:
			return list.pop_at(i)
	return []


## Not everybody who falls in battle gets up again.
func mourn(fallen: int) -> void:
	if village.cozy:
		return
	var t := now()
	for i in fallen:
		if rng.randf() >= float(Data.rules.people.fallen_die) * (1.0 - village.power("wounded")):
			continue
		for k in 20:
			if houses.is_empty():
				return
			var h := houses[rng.randi() % houses.size()]
			var men := h.all().filter(func(p: Person) -> bool: return not p.woman and t - p.born >= 16.0 and t - p.born < 55.0)
			if not men.is_empty():
				_die(h, men[rng.randi() % men.size()], "battle")
				break


# --- what one can count ------------------------------------------------------

## Children, grown-ups, old people, all heads, and how much they eat measured in usual families.
func count() -> Dictionary:
	if _counted.is_empty():
		var rules: Dictionary = Data.rules.people
		var t := now()
		var n := [0, 0, 0]
		for h in houses:
			for p in h.all():
				var age := t - p.born
				n[0 if age < float(rules.grown) else (1 if age < float(rules.old) else 2)] += 1
		_counted = {"children": n[0], "grown": n[1], "old": n[2], "heads": n[0] + n[1] + n[2], "mouths": (n[0] * float(rules.child_eats) + n[1] + n[2]) / float(rules.usual)}
	return _counted


func mouths() -> float:
	return count().mouths


## By age in steps of five years: men and women, the last step for everybody who is older.
func pyramid() -> Array:
	var men := PackedInt32Array()
	men.resize(16)
	var women := men.duplicate()
	var t := now()
	for h in houses:
		for p in h.all():
			var i := clampi(int((t - p.born) / 5.0), 0, 15)
			if p.woman:
				women[i] += 1
			else:
				men[i] += 1
	return [men, women]


## How old somebody of that age will become if everything stays as it is.
func expected(age := 0) -> float:
	var alive := 1.0
	var sum := 0.0
	for a in range(age, 100):
		alive *= 1.0 - _dies[a] * (1.0 - _health) * (1.0 - village.power("cradle") if a == 0 else 1.0)
		sum += alive
	return age + sum + 0.5


## Births and deaths per thousand people and year of life, this year and the one before it taken together.
func rates() -> Dictionary:
	var born := float(book.get("born", 0))
	var died := float(deaths(book))
	var span := village.clock() / Village.season_start(4)
	if not years.is_empty():
		born += years[-1].get("born", 0)
		died += deaths(years[-1])
		span += 1.0
	var points := clampi(int(span * 8.0) + 1, 1, maxi(curve.size() / 3, 1))
	var heads := 0.0
	for i in range(maxi(curve.size() - points * 3, 0), curve.size()):
		heads += curve[i]
	var lives := maxf(heads / points * maxf(span, 0.1) * float(Data.rules.people.pace), 1.0)
	return {"born": born / lives * 1000.0, "died": died / lives * 1000.0}


## How many more there are than one year ago, in percent, or since the beginning.
func growth() -> float:
	var n := curve.size() / 3
	if n == 0:
		return 0.0
	var then := maxi(n - 9, 0) * 3
	return 100.0 * (float(count().heads) / maxi(curve[then] + curve[then + 1] + curve[then + 2], 1) - 1.0)


## How old everybody is on average, and who is the oldest.
func ages() -> Dictionary:
	var t := now()
	var sum := 0.0
	var oldest: Person = null
	for h in houses:
		for p in h.all():
			sum += t - p.born
			if oldest == null or p.born < oldest.born:
				oldest = p
	return {"middle": sum / maxi(count().heads, 1), "oldest": name_of(oldest) if oldest else "", "age": int(t - oldest.born) if oldest else 0}


## Who lives round this hearth, with their ages.
func tell(h: House) -> String:
	var t := now()
	var list := h.all().map(func(p: Person) -> String: return "%s (%d)" % [name_of(p), t - p.born])
	var first: String = list[0] if h.pair.size() == 1 else Game.say("people.pair", {"he": list[0], "she": list[1]})
	return first if h.kin.is_empty() else Game.say("people.with", {"who": first, "kin": ", ".join(list.slice(h.pair.size()))})


static func deaths(of: Dictionary) -> int:
	return of.keys().reduce(func(sum: int, key: String) -> int: return sum + (of[key] if key.begins_with("dead.") else 0), 0)


## The year is over and its book goes to the others. Returns what the record of the year tells of it.
func close_year() -> Dictionary:
	var line := book.duplicate()
	line.merge({"year": village.year(), "heads": count().heads, "houses": houses.size()})
	years.append(line)
	book = {}
	return {"born": line.get("born", 0), "died": deaths(line), "heads": line.heads}


# --- saving ------------------------------------------------------------------

## Households as plain numbers, for the save and for those who are on the road: from the n-th on.
func pack(from := 0) -> Array:
	return houses.slice(maxi(from, 0)).map(func(h: House) -> PackedFloat32Array:
		var list := PackedFloat32Array([h.pair.size(), h.seen, h.last])
		for p in h.all():
			list.append_array([p.name, int(p.woman), p.born])
		return list)


## Puts them in the place of the households from the n-th on.
func unpack(list: Array, from := 0) -> void:
	for k in mini(list.size(), houses.size() - from):
		var h := House.new()
		h.seen = list[k][1]
		h.last = list[k][2]
		for i in range(3, list[k].size(), 3):
			var p := Person.new()
			p.name = int(list[k][i])
			p.woman = list[k][i + 1] > 0.5
			p.born = list[k][i + 2]
			(h.pair if h.pair.size() < int(list[k][0]) else h.kin).append(p)
		houses[from + k] = h
	stirs += 1
	_counted = {}


func save() -> Dictionary:
	return {"houses": pack(), "state": rng.state, "book": book, "years": years, "curve": curve, "waiting": waiting, "next": _next, "turn": _turn, "health": _health}


## Nothing in it: the save is from before there was such a thing, and the families are made up.
func restore(d: Dictionary) -> void:
	book = d.get("book", {})
	years.assign(d.get("years", []))
	curve = d.get("curve", PackedInt32Array())
	waiting = d.get("waiting", 0)
	_next = d.get("next", 0)
	_turn = d.get("turn", 0.0)
	_health = d.get("health", 0.0)
	_beat = int(village.time / BEAT)
	if d.has("houses"):
		unpack(d.houses)
		rng.state = d.state
	else:
		houses.clear()
		for i in village.families:
			houses.append(_strangers(true))
