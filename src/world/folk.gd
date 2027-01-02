class_name Folk extends RefCounted
## What the villagers and their animals do all day. Only for the eyes: the rules never ask where anybody is.

const PACE := 1.7
const SWINGS := 0.75       # blows of an axe per second
const LANDS := 0.5         # at which part of the swing it hits
const PLANKS := 0.13       # how high one stands on a plank road
const A := Crowd.Act
const H := Crowd.Hand
## What the first of the two does at the workshop, with what in hand and how it sounds. The rest kneads, stitches and stirs.
const JOBS := {
	"carpenter": [A.STRIKE, H.HAMMER, "hammer"], "cooper": [A.STRIKE, H.HAMMER, "hammer"], "cartwright": [A.STRIKE, H.HAMMER, "hammer"], "shipyard": [A.STRIKE, H.HAMMER, "hammer"], "boatyard": [A.STRIKE, H.AXE, "chop"],
	"smithy": [A.STRIKE, H.HAMMER, "anvil"], "armourer": [A.STRIKE, H.HAMMER, "anvil"], "goldsmith": [A.STRIKE, H.HAMMER, "hammer"], "barracks": [A.STRIKE, H.SWORD, "clash"], "sawpit": [A.STRIKE, H.AXE, "chop"],
	"locksmith": [A.STRIKE, H.HAMMER, "hammer"], "ramyard": [A.STRIKE, H.AXE, "chop"], "ashburner": [A.WORK, H.HOE, ""], "harbour": [A.TALK, H.NOTHING, ""], "tollhouse": [A.TALK, H.NOTHING, ""], "chancery": [A.TALK, H.NOTHING, ""], "falconer": [A.STAND, H.NOTHING, ""], "elkyard": [A.WORK, H.NOTHING, ""],
	"claypit": [A.WORK, H.HOE, ""], "bogpit": [A.WORK, H.HOE, ""], "collier": [A.WORK, H.HOE, ""], "tarkiln": [A.WORK, H.NOTHING, ""], "farmyard": [A.WORK, H.NOTHING, ""], "stable": [A.WORK, H.NOTHING, ""], "bath": [A.WORK, H.NOTHING, ""],
	"quarry": [A.STRIKE, H.HAMMER, "hammer"], "lodge": [A.STRIKE, H.HAMMER, "hammer"], "mine": [A.STRIKE, H.HAMMER, "hammer"], "sandpit": [A.WORK, H.HOE, ""], "limekiln": [A.WORK, H.HOE, ""], "brickyard": [A.WORK, H.NOTHING, ""],
	"hammermill": [A.STRIKE, H.HAMMER, "anvil"], "mint": [A.STRIKE, H.HAMMER, "anvil"], "bellfounder": [A.STRIKE, H.HAMMER, "anvil"], "wingmaker": [A.STRIKE, H.HAMMER, "hammer"], "monastery": [A.WORK, H.HOE, ""], "fishpond": [A.WORK, H.NOTHING, ""],
	"tradehouse": [A.TALK, H.NOTHING, ""], "caravanserai": [A.TALK, H.NOTHING, ""], "school": [A.TALK, H.NOTHING, ""],
	"market": [A.TALK, H.NOTHING, ""], "markethall": [A.TALK, H.NOTHING, ""], "beekeeper": [A.WORK, H.NOTHING, ""]}
const MEETING := ["market", "markethall", "thing", "idol", "temple", "well", "bath", "pier", "landing", "harbour", "suntower", "field", "garden", "orchard",
	"fountain", "church", "kirk", "mosque", "synagogue", "greattemple", "cathedral", "minster", "grandmosque", "academy", "tradehouse", "stoneharbour"]     # where people go who have time
## Animals that belong to a building: kind, how many, the piece of ground they keep to as seen from its front.
const HERDS := {
	"farmyard": [["cow", 3, Rect2(-3.6, 1.0, 8.6, 3.0)], ["sheep", 4, Rect2(-4.6, 0.9, 9.6, 3.3)], ["pig", 2, Rect2(1.0, -1.6, 4.0, 2.4)], ["hen", 4, Rect2(-5.2, 0.8, 4.0, 3.4)], ["goose", 3, Rect2(-4.0, 6.0, 8.0, 5.0)]],
	"caravanserai": [["camel", 3, Rect2(-3.4, -2.6, 6.8, 5.2)], ["horse", 1, Rect2(-3.4, -2.6, 6.8, 5.2)]], "tradehouse": [["dog", 1, Rect2(-3.0, 5.4, 6.0, 3.0)]],
	"elkyard": [["elk", 3, Rect2(-3.6, -0.4, 7.4, 3.6)]], "falconer": [["dog", 1, Rect2(-2.6, 2.6, 5.0, 3.0)]],
	"pen": [["pig", 1], ["hen", 3]], "stable": [["horse", 3, Rect2(-2.6, 0.6, 6.4, 2.4)]], "house": [["hen", 2, Rect2(-3.5, 4.8, 7.0, 3.0)]], "hunter": [["dog", 1, Rect2(-3.0, 3.2, 6.0, 4.0)]]}

class Soul:
	var family := 0
	var role := 0                 # 0 and 1 grown-ups, 2 a child
	var pos := Vector2.ZERO
	var face := Vector2.DOWN
	var way := PackedVector2Array()
	var act := A.STAND
	var then := A.STAND           # what to do on arrival
	var hand := H.NOTHING
	var hand_then := H.NOTHING
	var look := Vector2.ZERO
	var left := 0.0               # seconds until the next idea
	var stride := 0.0
	var step := 0                 # where in the round of errands
	var inside := false
	var home := false             # on the way to bed
	var ring := ""                # what their tool sounds like
	var trade := ""               # where they work
	var up := 0.0                 # metres above the ground, on a scaffold
	var high := 0.0               # where the ladder leads

class Beast:
	var kind := ""
	var site := -1
	var at := ""                  # on which side of a house its pen lies, "" for a yard of its own
	var pen := Rect2()
	var pos := Vector2.ZERO
	var to := Vector2.ZERO
	var face := Vector2.DOWN
	var stride := 0.0
	var left := 0.0
	var look := 0

var village: Village
var ways: Ways
var souls: Array[Soul] = []
var beasts: Array[Beast] = []
var blows: Array[Array] = []      # [sound, place] of every tool that landed since the last picture
var _drawn := 0.0                 # village time of the last picture
var _merry := false
var _turned := {}                 # site id -> has its animals
var rng := RandomNumberGenerator.new()


func _init(of: Village, on: Ways) -> void:
	village = of
	ways = on


func move(dt: float, dark: bool) -> void:
	_drive(dt)
	var out := village.families if not village.under_arms() and (not village.camp or village.quest != "") else 0
	var first := souls.is_empty()
	while souls.size() < village.families * 3:
		var s := Soul.new()
		s.family = souls.size() / 3
		s.role = souls.size() % 3
		# whoever joins later walks in from the south
		s.pos = (_free(_home(s.family), 6.0) if village.quest == "" else village.foot_of_hill() + Vector2.from_angle(rng.randf() * TAU) * 6.0) if first else Village.FIRE + Vector2(rng.randf_range(-6, 6), 60)
		s.left = rng.randf() * 3.0
		souls.append(s)
	souls.resize(village.families * 3)
	if _merry != (village.feasting > 0.0):
		_merry = not _merry
		for s in souls:
			s.left = rng.randf() * 2.0
			if _merry:
				s.way.clear()
	var jobs := {}
	var i := 0
	for site in village.sites:
		if site.staffed:
			for k in Village.crew(site):
				jobs[i] = site
				i += 1
	for s in souls:
		if s.family >= out or s.role == 2 and village.quest != "":
			s.inside = true
			s.way.clear()
			s.left = 0.0
			continue
		if s.up > 0.0 and not s.way.is_empty() or s.up != s.high and s.way.is_empty():     # on the ladder
			s.up = move_toward(s.up, s.high if s.way.is_empty() else 0.0, dt * 1.3)
			continue
		if not s.way.is_empty():
			var go := PACE * dt * (1.25 if s.role == 2 else 1.0)
			s.stride += go
			var to := s.way[0] - s.pos
			if to.length() <= go:
				s.pos = s.way[0]
				s.way.remove_at(0)
				if s.way.is_empty():
					s.act = s.then
					s.hand = s.hand_then
					s.inside = s.home
					if s.look != Vector2.ZERO:
						s.face = s.look
			else:
				s.pos += to.normalized() * go
				s.face = s.face.lerp(to.normalized(), 0.2)
			continue
		s.left -= dt
		if s.left <= 0.0:
			_decide(s, jobs.get(s.family, {}), dark)


func _go(s: Soul, to: Vector2, then: Crowd.Act, seconds: float, carry := H.NOTHING, tool := H.NOTHING, look := Vector2.ZERO) -> void:
	s.inside = false
	s.home = false
	s.high = 0.0
	s.way = ways.way(s.pos, to)
	if s.way.is_empty() or s.way[-1].distance_to(to) < 3.5:
		s.way.append(to)
	s.act = A.WALK
	s.then = then
	s.hand = carry
	s.hand_then = tool
	s.look = look
	s.ring = "hammer"
	s.left = seconds * rng.randf_range(0.8, 1.2)


func _decide(s: Soul, job: Dictionary, dark: bool) -> void:
	s.step += 1
	s.trade = job.get("type", "") if s.role < 2 else ""
	if village.quest != "":
		_go_along(s)
		return
	if _merry:
		_dance(s)
		return
	var home := _home(s.family)
	if dark and not (s.role == 0 and s.trade in ["smithy", "collier"]) and s.family % 4 != 1:
		if not s.inside:
			_go(s, home, A.STAND, 6.0)
			s.home = true
		s.left = 4.0
		return
	if s.role == 2 or job.is_empty():
		_idle(s, home)
	elif job.has("crop"):
		if job.note in ["sowing", "harvesting"]:
			var a := Village.area(job)
			var p := Land.centre(a.position) + Vector2(rng.randf() * (a.size.x - 1), rng.randf() * (a.size.y - 1)) * Land.CELL
			_go(s, p, A.WORK, 6.0, H.SACK if s.step % 3 == 0 else H.HOE, H.HOE)
		else:
			_idle(s, home)
	elif job.built >= 1.0:
		_labour(s, job)
	else:
		_raise(s, job)


## With us at an old place: they cut the way free, stay close to where it has got to, and kneel when the offering is brought.
func _go_along(s: Soul) -> void:
	var i := s.family * 2 + s.role
	if village.trial:        # they sit before the stone while others keep the fires
		var out := (village.foot_of_hill() - village.land.hill).angle()
		var seat := village.land.hill + Vector2.from_angle(out + (i - 3.5) * 0.30) * (8.0 + 0.7 * (i % 2))
		_go(s, seat, A.KNEEL if village.trial.state == "won" else (A.TALK if s.step % 4 == 3 and i % 3 == 0 else A.SIT), 24.0, H.NOTHING, H.NOTHING, village.land.hill - seat)
		return
	var way := village.cleared
	if village.done.has("offered"):
		var at := village.land.hill + Vector2.from_angle(i * TAU / 10.0) * 7.6
		_go(s, at, A.KNEEL, 20.0, H.NOTHING, H.NOTHING, village.land.hill - at)
	elif village.chop.is_empty() or i >= 6:
		var at := Land.centre(way[-1 - rng.randi() % mini(6, way.size())]) + Vector2.from_angle(rng.randf() * TAU) * (4.0 if way.size() < 4 else 0.9)
		_go(s, at, [A.TALK, A.STAND, A.WORK][s.step % 3], 4.0, H.NOTHING, H.NOTHING, village.land.hill - at)
	else:
		var to := Land.centre(village.chop[mini(i / 2, village.chop.size() - 1)])
		var from := Land.centre(way[-1 - mini(i / 3, way.size() - 1)])
		_go(s, from.move_toward(to, 0.5) + Vector2.from_angle(i * 2.4) * 0.6, A.STRIKE, 2.6, H.AXE, H.AXE, to - from)
		s.ring = "chop"


## Rings round the fire, every other one turning the other way.
func _dance(s: Soul) -> void:
	var i := s.family * 3 + s.role
	var ring := i / 22
	var turn := i % 22 * TAU / 22.0 + s.step * 0.35 * (1.0 if ring % 2 else -1.0)
	var at := Village.FIRE + Vector2.from_angle(turn) * (4.4 + ring * 1.7)
	_go(s, at, A.CHEER if (s.step + i) % 5 else A.TALK, 2.2, H.NOTHING, H.NOTHING, Village.FIRE - at)


func _labour(s: Soul, job: Dictionary) -> void:
	var middle := Village.middle(job)
	var turn: float = -job.rot * PI / 2
	var marks: Array = Models.marks(job.type, "work", Models.variant(job.type, job.id), Models.look_of(job))
	var spot: Vector3 = marks[s.step % marks.size()][0] if not marks.is_empty() else Vector3(0.0, 0.0, Village.size_of(job.type, 0).y + 0.6)
	var post := middle + Vector2(spot.x, spot.z).rotated(-turn)
	var front := Vector2(0, 1).rotated(-turn)
	var depot := _depot()
	match job.type:
		"woodcutter":
			if s.role == 0 and job.has("tree"):
				var t := Land.centre(job.tree)
				if s.step % 2 == 0:
					var beside := t + (s.pos - t).normalized() * 1.1
					_go(s, beside, A.STRIKE, 9.0, H.AXE, H.AXE, t - beside)
					s.ring = "chop"
				else:
					_go(s, post + front * 1.2, A.WORK, 2.0, H.SACK)
			elif s.step % 3 == 0:
				_go(s, depot, A.WORK, 1.5, H.SACK)
			else:
				_go(s, post, A.STRIKE, 8.0, H.NOTHING, H.AXE, -front)
				s.ring = "chop"
		"hunter", "gatherer", "herbalist":
			var hunts: bool = job.type == "hunter"
			if (s.role == 0 or not hunts) and s.step % 3 == 1:
				var trees := village.land.trees_near(Land.cell(middle), 26.0)
				if not trees.is_empty():
					_go(s, Land.centre(trees[rng.randi() % trees.size()]) + Vector2(1, 1), A.SHOOT if hunts else A.WORK, 4.0 if hunts else 7.0, H.BOW if hunts else H.NOTHING, H.BOW if hunts else H.NOTHING)
					return
			_go(s, post + Vector2(s.role * 0.9, 0), A.WORK if hunts else A.KNEAD, 6.0, H.SACK if s.step % 3 == 2 else H.NOTHING, H.NOTHING, Vector2(0.6, -0.6).rotated(-turn))
		_:
			var way: Array = JOBS.get(job.type, [A.KNEAD, H.NOTHING, ""])
			if s.role == 0 or job.type in ["market", "markethall"]:
				# whoever shares the place stands a little further on
				var beside := Vector2((s.family % 5) * 1.5 - 3.0, 0).rotated(-turn) if Village.crew(job) > 1 else Vector2(s.role * 1.2, 0).rotated(-turn)
				_go(s, post + beside, way[0] if job.note == "" else A.STAND, 11.0, H.NOTHING, way[1], -front if way[0] != A.TALK else front)
				s.ring = way[2]
			else:
				_go(s, depot if s.step % 2 else post + Vector2(-0.8, 0.7).rotated(-turn), A.WORK, 3.5, H.SACK if s.step % 2 else H.NOTHING, H.NOTHING, -front)


## Someone hammers all round a building that is going up.
func _raise(s: Soul, site: Dictionary) -> void:
	var a := Village.area(site)
	if site.has("stage"):     # half of them stand on the scaffold
		var side := rng.randi() % 4
		var half := Vector2(a.size) * Land.CELL * 0.5 + Vector2(0.2, 0.2)
		var on := Vector2(rng.randf_range(-0.85, 0.85) * half.x, half.y * (1.0 if side == 0 else -1.0)) if side < 2 else Vector2(half.x * (1.0 if side == 2 else -1.0), rng.randf_range(-0.85, 0.85) * half.y)
		_go(s, Village.middle(site) + on, A.STRIKE if s.role == 0 else A.WORK, 14.0, H.SACK if s.step % 3 == 0 else H.HAMMER, H.HAMMER if s.role == 0 else H.NOTHING, -on)
		s.high = rng.randi_range(0, int(Models.scaffolding(site.built) * Models.STOREYS)) * Models.STOREY
		return
	var d := Vector2.from_angle(rng.randf() * TAU)
	_go(s, Village.middle(site) + d * (Vector2(a.size) + Vector2(0.8, 0.8)), A.STRIKE, 5.0, H.SACK if s.step % 3 == 0 else H.AXE, H.AXE, -d)


func _idle(s: Soul, home: Vector2) -> void:
	# someone is always building
	if s.role < 2:
		for site in village.sites:
			if site.built < 1.0 and not site.has("stage"):
				_raise(s, site)
				return
	var roll := rng.randf()
	if s.role == 2:     # children run about
		_go(s, _free(home if s.step % 4 else Village.FIRE, 9.0), A.STAND, 1.5)
	elif roll < 0.22:
		var seat := int(rng.randf() * 4.0) * TAU / 4.0 + 0.75
		var side := Vector2(-sin(seat), cos(seat)) * rng.randf_range(-0.7, 0.7)
		var at := Village.FIRE + Vector2(cos(seat), sin(seat)) * 2.75 + side
		if souls.any(func(o: Soul) -> bool: return o != s and o.act == A.SIT and o.pos.distance_squared_to(at) < 0.35):
			_go(s, home, A.TALK, 5.0)      # the bench is taken
		else:
			_go(s, at, A.SIT, 14.0, H.NOTHING, H.NOTHING, Village.FIRE - at)
	elif roll < 0.5:     # a word with somebody who stands about anyway
		var others := souls.filter(func(o: Soul) -> bool: return o != s and not o.inside and o.way.is_empty() and o.act in [A.TALK, A.STAND] and o.role < 2 and o.pos.distance_squared_to(s.pos) < 1600.0)
		if others.is_empty():
			_go(s, _free(home, 3.0), A.TALK, 7.0)
			return
		var friend: Soul = others[rng.randi() % others.size()]
		var at := friend.pos + friend.face.rotated(rng.randf_range(-0.7, 0.7)).normalized() * 1.15
		_go(s, at, A.TALK, 9.0, H.NOTHING, H.NOTHING, friend.pos - at)
		friend.act = A.TALK
		friend.left += 5.0
	elif roll < 0.68:
		_go(s, _free(home, 3.0), [A.WORK, A.STAND, A.KNEAD][s.step % 3], 7.0)
	elif roll < 0.88:
		var places := village.sites.filter(func(q: Dictionary) -> bool: return q.built >= 1.0 and q.type in MEETING)
		_go(s, _free(village.door(places[rng.randi() % places.size()]) if places else Village.FIRE, 4.0), A.TALK if s.step % 2 else A.STAND, 8.0)
	else:
		_go(s, _depot(), A.WORK, 3.0, H.SACK)


## A place on open ground somewhere around this one.
func _free(middle: Vector2, far: float) -> Vector2:
	for i in 5:
		var p := middle + Vector2.from_angle(rng.randf() * TAU) * far * sqrt(rng.randf())
		var c := Land.cell(p)
		if Land.inside(c) and village.site_at(c).is_empty() and not village.land.walkers.is_point_solid(c):
			return p
	return middle


func _home(family: int) -> Vector2:
	var doors: Array[Dictionary] = []
	for h in village.sites:
		if h.has("fire") and h.built >= 1.0:
			for i in int(Data.buildings[h.type].homes):
				doors.append(h)
	return village.door(doors[family * 2 % doors.size()]) if doors.size() else Village.FIRE + Vector2(0, 4)


## Goods go to one of the stores, or to the heap by the fire while there is none.
func _depot() -> Vector2:
	var stores := village.sites.filter(func(q: Dictionary) -> bool: return q.type in ["store", "landing", "harbour", "markethall"] and q.built >= 1.0)
	return _free(village.door(stores[rng.randi() % stores.size()]), 1.6) if stores else _free(Village.FIRE + Vector2(3.8, 2.6), 1.2)


# --- animals -----------------------------------------------------------------

func _drive(dt: float) -> void:
	for site in village.sites:
		if site.built >= 1.0 and HERDS.has(site.type) and not _turned.has(site.id) and (site.staffed or site.has("fire")):
			_turned[site.id] = true
			var wide := Vector2(Village.size_of(site.type, 0, site.get("size", Vector2i.ZERO))) / Vector2(Village.size_of(site.type, 0))
			for herd: Array in HERDS[site.type]:
				_drive_in(herd, site, Rect2(herd[2].position * wide, herd[2].size * wide))
		for a: Dictionary in site.get("add", []):
			if a.id == "pen" and a.built >= 1.0 and not _turned.has([site.id, a.at]):
				_turned[[site.id, a.at]] = true
				var corners := Models.annex_marks(site.type, Models.variant(site.type, site.id), Models.look(site.add), a.id, a.at, "pen").map(func(m: Array) -> Vector2: return Vector2(m[0].x, m[0].z))
				for herd: Array in HERDS.pen:
					_drive_in(herd, site, Rect2(corners[0], Vector2.ZERO).expand(corners[1]), a.at)
	for i in range(beasts.size() - 1, -1, -1):
		var b := beasts[i]
		b.left -= dt
		if b.left > 0.0:
			continue
		var to := b.to - b.pos
		var go: float = {"cow": 0.5, "horse": 0.7, "sheep": 0.6, "dog": 1.6}.get(b.kind, 0.45) * dt
		if to.length() > go:
			b.pos += to.normalized() * go
			b.stride += go
			b.face = b.face.lerp(to.normalized(), minf(dt * 4.0, 1.0)).normalized()
			continue
		var site := village.site(b.site)
		if site.is_empty() or b.at != "" and Village.annex_at(site, b.at).get("id", "") != "pen":
			_turned.erase(b.site if b.at == "" else [b.site, b.at])
			beasts.remove_at(i)
			continue
		b.to = _graze(b, site)
		b.left = rng.randf_range(4.0, 16.0)


func _drive_in(herd: Array, site: Dictionary, pen: Rect2, at := "") -> void:
	for i in int(herd[1]) * ceili(Village.breadth(site)):
		var b := Beast.new()
		b.kind = herd[0]
		b.site = site.id
		b.at = at
		b.pen = pen
		b.look = rng.randi() % 64
		b.pos = _graze(b, site)
		b.to = b.pos
		b.left = rng.randf() * 9.0
		b.face = Vector2.from_angle(rng.randf() * TAU)
		beasts.append(b)


func _graze(b: Beast, site: Dictionary) -> Vector2:
	var p := b.pen.position + Vector2(rng.randf(), rng.randf()) * b.pen.size
	return Village.middle(site) + p.rotated(site.rot * PI / 2)


func draw(crowd: Crowd, land: Land) -> void:
	blows.clear()
	for s in souls:
		if s.inside:
			continue
		var y := land.ground(s.pos).y
		var under := village.site_at(Land.cell(s.pos))
		if not under.is_empty() and Data.buildings[under.type].get("shore", false):
			y = World.DECK
		elif not under.is_empty() and not under.has("crop"):
			y += 0.1
		elif land.roads.get(Land.cell(s.pos), 0) == 2:
			y = maxf(y + PLANKS, World.DECK)
		y += s.up
		var swing := s.family * 0.37 + s.role * 0.21
		crowd.add("guard" if s.trade == "barracks" and s.role == 0 else ["man", "woman", "child"][s.role], Vector3(s.pos.x, y, s.pos.y), s.face, s.stride, s.act, s.hand, s.family * 7 + s.role * 3, fmod(village.time * SWINGS + swing, 1.0), 0.95 + fmod(s.family * 0.618 + s.role * 0.3, 1.0) * 0.09)
		if s.act == A.STRIKE and s.ring != "" and floorf(village.time * SWINGS + swing - LANDS) > floorf(_drawn * SWINGS + swing - LANDS):
			blows.append([s.ring, Vector3(s.pos.x, y + 1.0, s.pos.y)])
	for b in beasts:
		var stands := b.left > 0.0
		crowd.add(b.kind, land.ground(b.pos), b.face, b.stride, (A.GRAZE if b.look % 3 else A.STAND) if stands else A.WALK, H.NOTHING, b.look)
	_drawn = village.time
