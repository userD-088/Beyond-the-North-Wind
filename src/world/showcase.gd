class_name Showcase extends RefCounted
## A finished hillfort to look at, for the mood test.

## What stands where: type, metres east and south of the fire, side the door looks to (0 south, 1 west, 2 north, 3 east).
## Everything takes the nearest free ground. What others are built after comes first.
const PLAN := [
	# round the fire
	["house", 19, -14, 0], ["pier", -14, -30, 0], ["landing", 9, -30, 0], ["field", -26, 64, 0], ["store", 32, -13, 0], ["sawpit", 60, 6, 1], ["carpenter", 37, 4, 1], ["claypit", -58, -20, 0], ["bakery", 31, 17, 1],
	["greathall", -27, 3, 3], ["thing", 1, 19, 2], ["idol", -12, 19, 3], ["well", 9, 6, 0], ["clanhouse", 18, 0, 1], ["clanhouse", 18, 13, 1], ["clanhouse", -3, -14, 0], ["house", 8, -15, 0], ["house", -15, -16, 0],
	["temple", -25, 24, 3], ["market", 30, -3, 1], ["brewery", 26, 31, 2], ["feasthall", 12, 34, 2], ["house", -1, 33, 2], ["house", -12, 32, 2], ["house", -42, 20, 3], ["house", -40, -15, 0], ["barracks", -27, -15, 0],
	["smithy", 38, 11, 1], ["armourer", 38, 24, 1], ["weaver", -23, 37, 2], ["tailor", -34, 34, 2], ["potter", -42, 29, 3], ["herbalist", 6, 27, 2], ["bowyer", 24, 24, 2], ["house", 35, 32, 2],
	# in front of the walls
	["mill", 30, -30, 0], ["boatyard", 42, -30, 0], ["pier", -24, -30, 0], ["field", -12, 64, 0], ["field", 22, 64, 0], ["field", 36, 62, 0], ["garden", 9, 60, 0], ["orchard", -42, 60, 0], ["farmyard", 60, 48, 1], ["stable", 60, 34, 1],
	["beekeeper", -66, 44, 3], ["hunter", -66, 20, 3], ["woodcutter", 62, -10, 1], ["woodcutter", 68, 20, 1], ["collier", 72, 6, 1], ["smokehouse", -34, -26, 0], ["gatherer", -60, 60, 3]]
## What the owners have built on, one after the other, wherever there is room for it.
const ADDED := [["wing", "gable_deer"], ["woodshed", "patch"], ["loft", "gable_crane"], ["pen"], ["wing", "hives", "gable_cock"], ["patch", "gable_horse"], ["loft", "woodshed"], ["bench", "pantry"], ["aisle", "attic", "gable_owl"]]
## The corners of the wall, in cells from the fire.
const WALL: Array[Vector2i] = [Vector2i(-25, -8), Vector2i(-25, 16), Vector2i(-18, 22), Vector2i(18, 22), Vector2i(24, 16), Vector2i(24, -8), Vector2i(18, -12), Vector2i(-19, -12), Vector2i(-25, -8)]


## And those of a wall of stone.
const STONE: Array[Vector2i] = [Vector2i(-38, -10), Vector2i(-38, 30), Vector2i(-32, 36), Vector2i(32, 36), Vector2i(38, 30), Vector2i(38, -10), Vector2i(-38, -10)]


static func village(from_seed := 5) -> Village:
	var v := Village.new(from_seed)
	fill(v)
	return v


static func fill(v: Village) -> void:
	var realm := v._realm
	v._realm = null          # here nothing has to be learned first
	for good: String in v.stock:
		v.gain(good, 9999)
	var middle := Land.cell(Village.FIRE)
	_clear(v, Rect2i(middle - Vector2i(27, 16), Vector2i(54, 41)))
	for gate: Array in [[Vector2i(-2, 22), 0], [Vector2i(2, -13), 2]]:
		v.build("gate", middle + gate[0], gate[1])
	for corner: Array in [[Vector2i(-26, -10), 3], [Vector2i(22, -11), 1], [Vector2i(-24, 18), 3], [Vector2i(20, 19), 1]]:
		v.build("bastion", middle + corner[0], corner[1])
	for i in WALL.size() - 1:
		for c in Play.trail(middle + WALL[i], middle + WALL[i + 1]):
			if v.why_not("rampart", c, 0) == "":
				v.build("rampart", c)
	for p: Array in PLAN:
		_put(v, p[0], Village.FIRE + Vector2(p[1], p[2]), p[3])
	extend(v)
	v.families = 6
	for s in v.sites:
		s.built = 1.0
		if s.has("fire"):
			s.fire = 1.0
		if s.has("stage"):
			s.stage = Data.buildings[s.type].stages.size()
		elif s.has("crop"):
			s.sown = 0.0
			s.ripe = 1.0
		elif Data.buildings[s.type].has("work"):
			s.staffed = true
			v.families += Village.crew(s)
	for good: String in v.stock:
		v.stock[good] = 40
	v._realm = realm


## Walls of stone round a town of the fourth age, with towers where they turn and a gate to every side but the river.
static func ring(v: Village) -> void:
	var middle := Land.cell(Village.FIRE)
	_clear(v, Rect2i(middle - Vector2i(40, 16), Vector2i(80, 54)))
	for gate: Array in [[Vector2i(-2, 35), 0], [Vector2i(37, 9), 3], [Vector2i(-39, 9), 1]]:
		v.build("stonegate", middle + gate[0], gate[1])
	for at: Vector2i in STONE.slice(1) + [Vector2i(-19, 36), Vector2i(18, 36), Vector2i(38, 24), Vector2i(-38, 24)]:
		v.build("stonetower", middle + at - Vector2i.ONE, 0)
	for i in STONE.size() - 1:
		for c in Play.trail(middle + STONE[i], middle + STONE[i + 1]):
			if v.why_not("stonewall", c, 0) == "":
				v.build("stonewall", c)
	for s in v.sites:
		s.built = 1.0


## Every house gets something of its own.
static func extend(v: Village) -> void:
	for i in v.sites.size():
		var s: Dictionary = v.sites[i]
		s.built = 1.0
		for id: String in ADDED[i % ADDED.size()] + ["wing", "bench", "aisle", "gable_deer"]:
			if s.type in Data.annexes[id].on and s.get("add", []).size() < 3 and v.add(s, id, v.spot_for(s, id)):
				s.add[-1].built = 1.0
		if s.type in ["house", "clanhouse"] and i % 3 == 0:
			s.paint = i / 3 % Kit.PAINTS.size()
	v._count_annexes()


static func _clear(v: Village, a: Rect2i) -> void:
	for y in range(a.position.y, a.end.y):
		for x in range(a.position.x, a.end.x):
			v.land.trees[y * Land.N + x] = Land.Plant.NONE


static func _put(v: Village, type: String, at: Vector2, rot: int) -> void:
	if Data.buildings[type].get("shore", false):
		var place := v.shore_place(type, Vector2(at.x, v.land.river_z(at.x) + v.land.river_half(at.x)))
		if not v.build(type, place[0], place[1]):
			push_error("showcase: no room for %s: %s" % [type, v.why_not(type, place[0], place[1])])
		return
	var size := Village.size_of(type, rot)
	var here := Land.cell(at) - size / 2
	for r in 14:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var c := here + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and v.why_not(type, c, rot) in ["", "why.forest"]:
					_clear(v, Rect2i(c - Vector2i.ONE, size + Vector2i(2, 2)))      # a lawn round every house
					v.build(type, c, rot)
					return
	push_error("showcase: no room for " + type)
