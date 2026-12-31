class_name Folk extends RefCounted
## What the villagers do all day. Only for the eyes: the rules never ask where anybody is.

const PACE := 1.7
const SWINGS := 0.75       # blows of an axe per second
const LANDS := 0.6         # at which part of the swing it hits
## Where the first of the two stands to work, seen from the front of the building; the second carries things.
const POSTS := {"woodcutter": Vector2(1.7, 2.7), "pier": Vector2(0.3, -4.2), "bakery": Vector2(1.55, 3.9), "hunter": Vector2(1.4, 3.0), "smithy": Vector2(-0.6, 0.9), "field": Vector2(0, 0)}

class Soul:
	var family := 0
	var role := 0                 # 0 and 1 grown-ups, 2 a child
	var pos := Vector2.ZERO
	var face := Vector2.DOWN
	var way := PackedVector2Array()
	var act := Crowd.Act.STAND
	var then := Crowd.Act.STAND   # what to do on arrival
	var hand := Crowd.Hand.NOTHING
	var hand_then := Crowd.Hand.NOTHING
	var look := Vector2.ZERO
	var left := 0.0               # seconds until the next idea
	var stride := 0.0
	var step := 0                 # where in the round of errands
	var inside := false
	var home := false             # on the way to bed
	var ring := ""                # what their tool sounds like

var village: Village
var souls: Array[Soul] = []
var blows: Array[Array] = []      # [sound, place] of every tool that landed since the last picture
var _drawn := 0.0                 # village time of the last picture
var rng := RandomNumberGenerator.new()


func _init(of: Village) -> void:
	village = of


func move(dt: float, dark: bool) -> void:
	var out := village.families if not village.under_arms() else 0
	var first := souls.is_empty()
	while souls.size() < village.families * 3:
		var s := Soul.new()
		s.family = souls.size() / 3
		s.role = souls.size() % 3
		# whoever joins later walks in from the south
		s.pos = Village.FIRE + (Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.5, 7.0) if first else Vector2(rng.randf_range(-6, 6), 60))
		s.left = rng.randf() * 3.0
		souls.append(s)
	souls.resize(village.families * 3)
	var jobs := {}
	var i := 0
	for site in village.sites:
		if site.staffed:
			jobs[i] = site
			i += 1
	for s in souls:
		if s.family >= out:
			s.inside = true
			s.way.clear()
			s.left = 0.0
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


func _go(s: Soul, to: Vector2, then: Crowd.Act, seconds: float, carry := Crowd.Hand.NOTHING, tool := Crowd.Hand.NOTHING, look := Vector2.ZERO) -> void:
	s.inside = false
	s.home = false
	s.way = village.land.way(village.land.walkers, s.pos, to)
	if s.way.is_empty() or s.way[-1].distance_to(to) < 3.5:
		s.way.append(to)
	s.act = Crowd.Act.WALK
	s.then = then
	s.hand = carry
	s.hand_then = tool
	s.look = look
	s.ring = "hammer"
	s.left = seconds * rng.randf_range(0.8, 1.2)


func _decide(s: Soul, job: Dictionary, dark: bool) -> void:
	s.step += 1
	var home := _home(s.family)
	if dark and not (s.role == 0 and job.get("type", "") == "smithy") and s.family % 4 != 1:
		if not s.inside:
			_go(s, home, Crowd.Act.STAND, 6.0)
			s.home = true
		s.left = 4.0
		return
	if s.role < 2 and not job.is_empty() and job.type != "field" and job.built >= 1.0:
		_labour(s, job)
	elif s.role < 2 and not job.is_empty() and job.note in ["sowing", "harvesting"]:
		var a := Village.area(job)
		var p := Land.centre(a.position) + Vector2(rng.randf() * (a.size.x - 1), rng.randf() * (a.size.y - 1)) * Land.CELL
		_go(s, p, Crowd.Act.WORK, 6.0, Crowd.Hand.SACK if s.step % 3 == 0 else Crowd.Hand.HOE, Crowd.Hand.HOE)
	else:
		_idle(s, home)


func _labour(s: Soul, job: Dictionary) -> void:
	var middle := Village.middle(job)
	var turn: float = -job.rot * PI / 2
	var post := middle + (POSTS[job.type] as Vector2).rotated(-turn)
	var front := Vector2(0, 1).rotated(-turn)
	var depot := _depot()
	match job.type:
		"woodcutter":
			if s.role == 0 and job.has("tree"):
				var t := Land.centre(job.tree)
				if s.step % 2 == 0:
					var beside := t + (s.pos - t).normalized() * 1.1
					_go(s, beside, Crowd.Act.STRIKE, 9.0, Crowd.Hand.AXE, Crowd.Hand.AXE, t - beside)
					s.ring = "chop"
				else:
					_go(s, post + front * 1.2, Crowd.Act.WORK, 2.0, Crowd.Hand.SACK)
			elif s.step % 3 == 0:
				_go(s, depot, Crowd.Act.WORK, 1.5, Crowd.Hand.SACK)
			else:
				_go(s, post, Crowd.Act.STRIKE, 8.0, Crowd.Hand.NOTHING, Crowd.Hand.AXE, -front)
				s.ring = "chop"
		"hunter":
			if s.role == 0 and s.step % 3 == 1:
				var trees := village.land.trees_near(Land.cell(middle), 26.0)
				if not trees.is_empty():
					_go(s, Land.centre(trees[rng.randi() % trees.size()]) + Vector2(1, 1), Crowd.Act.SHOOT, 4.0, Crowd.Hand.BOW, Crowd.Hand.BOW)
					return
			_go(s, post + Vector2(s.role * 0.9, 0), Crowd.Act.WORK, 6.0, Crowd.Hand.SACK if s.step % 3 == 2 else Crowd.Hand.NOTHING, Crowd.Hand.NOTHING, Vector2(0.6, -0.6).rotated(-turn))
		"smithy":
			if s.role == 0:
				_go(s, post, Crowd.Act.STRIKE if job.note == "" else Crowd.Act.STAND, 12.0, Crowd.Hand.NOTHING, Crowd.Hand.HAMMER, -front)
				s.ring = "anvil"
			else:
				_go(s, depot if s.step % 2 else post + Vector2(1.9, 0.4).rotated(-turn), Crowd.Act.WORK, 4.0, Crowd.Hand.SACK)
		_:
			if s.role == 0:
				_go(s, post, Crowd.Act.KNEAD, 10.0, Crowd.Hand.NOTHING, Crowd.Hand.NOTHING, -front)
			else:
				_go(s, depot if s.step % 2 else post + Vector2(-0.7, 0.6).rotated(-turn), Crowd.Act.WORK, 3.0, Crowd.Hand.SACK if s.step % 2 else Crowd.Hand.NOTHING, Crowd.Hand.NOTHING, -front)


func _idle(s: Soul, home: Vector2) -> void:
	# someone is always building
	if s.role < 2:
		for site in village.sites:
			if site.built < 1.0:
				var a := Village.area(site)
				var m := Village.middle(site)
				var d := Vector2.from_angle(rng.randf() * TAU)
				_go(s, m + d * Vector2(a.size.x + 0.8, a.size.y + 0.8), Crowd.Act.STRIKE, 5.0, Crowd.Hand.AXE, Crowd.Hand.AXE, -d)
				return
	var roll := rng.randf()
	if s.role == 2:     # children run about
		_go(s, Village.FIRE + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.0, 11.0), Crowd.Act.STAND, 1.5)
	elif roll < 0.5:
		var seat := int(rng.randf() * 4.0) * TAU / 4.0 + 0.75
		var side := Vector2(-sin(seat), cos(seat)) * rng.randf_range(-0.7, 0.7)
		var at := Village.FIRE + Vector2(cos(seat), sin(seat)) * 2.75 + side
		_go(s, at, Crowd.Act.SIT, 14.0, Crowd.Hand.NOTHING, Crowd.Hand.NOTHING, Village.FIRE - at)
	elif roll < 0.8:
		_go(s, home + Vector2(rng.randf_range(-2, 2), rng.randf_range(0, 2)), Crowd.Act.TALK if roll < 0.65 else Crowd.Act.STAND, 5.0)
	else:
		_go(s, _depot(), Crowd.Act.WORK, 3.0, Crowd.Hand.SACK)


func _home(family: int) -> Vector2:
	var houses := village.sites.filter(func(h: Dictionary) -> bool: return h.type == "house" and h.built >= 1.0)
	return village.door(houses[family % houses.size()]) if houses.size() else Village.FIRE + Vector2(0, 4)


## Goods go to the granary, or to the heap by the fire while there is none.
func _depot() -> Vector2:
	for site in village.sites:
		if site.type == "store" and site.built >= 1.0:
			return village.door(site)
	return Village.FIRE + Vector2(3.8, 2.6)


func draw(crowd: Crowd, land: Land) -> void:
	blows.clear()
	for s in souls:
		if s.inside:
			continue
		var y := land.ground(s.pos).y
		var under := village.site_at(Land.cell(s.pos))
		if not under.is_empty() and Data.buildings[under.type].get("shore", false):
			y = World.DECK
		elif not under.is_empty() and under.type != "field":
			y += 0.1
		var swing := s.family * 0.37 + s.role * 0.21
		crowd.add(["man", "woman", "child"][s.role], Vector3(s.pos.x, y, s.pos.y), s.face, s.stride, s.act, s.hand, s.family * 7 + s.role * 3, fmod(village.time * SWINGS + swing, 1.0), 0.95 + fmod(s.family * 0.618 + s.role * 0.3, 1.0) * 0.09)
		if s.act == Crowd.Act.STRIKE and floorf(village.time * SWINGS + swing - LANDS) > floorf(_drawn * SWINGS + swing - LANDS):
			blows.append([s.ring, Vector3(s.pos.x, y + 1.0, s.pos.y)])
	_drawn = village.time
