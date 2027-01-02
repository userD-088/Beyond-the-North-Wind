class_name Models extends RefCounted
## Every building of the game, near and far. The front looks south (+z), y = 0 is the ground, the middle of the plot is the origin.

const TOWER_TOP := 9.4
const HOUSES := 6
const C := preload("res://src/world/carpenter.gd")
const NEAR := ["patch", "pen", "hives", "gable_deer", "gable_crane", "gable_horse", "gable_cock", "gable_owl"]       # too small to be seen from afar
const VARIANTS := {"house": HOUSES, "clanhouse": 3, "tallhouse": 3, "pilehouse": 2, "stonehouse": 3, "boulder": 3}

static var _made := {}
static var _marks := {}
static var _bodies := {}


## look says what has been built on to it and how large its plot is, see look().
static func building(type: String, variant := 0, far := false, look := "") -> ArrayMesh:
	var key := "%s%d%s%s" % [type, variant, look, " far" if far else ""]
	if not _made.has(key):
		var k := Kit.new(hash("%s%d" % [type, variant]), far)
		k.look = look
		k.half = _half(type, look)
		k.staged = Data.buildings.get(type, {}).has("stages")
		k.stone = Data.buildings.get(type, {}).get("stone", false)
		if VillagePlans.PLANS.has(type):
			VillagePlans.PLANS[type].call(k, variant)
		elif FortPlans.PLANS.has(type):
			FortPlans.PLANS[type].call(k, variant)
		elif PrincePlans.PLANS.has(type):
			PrincePlans.PLANS[type].call(k, variant)
		elif GreatPlans.PLANS.has(type):
			GreatPlans.PLANS[type].call(k, variant)
		elif NorthPlans.PLANS.has(type):
			NorthPlans.PLANS[type].call(k, variant)
		elif StonePlans.PLANS.has(type):
			k.crook = 0.006       # masons use a plumb line
			StonePlans.PLANS[type].call(k, variant)
		elif CrownPlans.PLANS.has(type):
			k.crook = 0.006
			CrownPlans.PLANS[type].call(k, variant)
		elif type in ["earthwall", "caltrops", "plankroad", "stonewall"]:       # a sample for the sign in the building bar
			_made[key] = {"earthwall": earthwall, "caltrops": caltrops, "plankroad": planks, "stonewall": stonewall}[type].call()
			_marks[key] = {}
			_bodies[key] = {}
			return _made[key]
		elif not Goods.draw(k, type):
			push_error("no plan for " + type)
		_made[key] = k.mesh()
		_marks[key] = k.marks
		_bodies[key] = k.body
	return _made[key]


## How the building itself changes with what is built on to it: things beside the wall make way, a loft lifts the roof.
## A plot that is not as large as usual comes first: 9x12.
static func look(add: Array, own := Vector2i.ZERO) -> String:
	var letters := "" if own == Vector2i.ZERO else "%dx%d" % [own.x, own.y]
	for at: String in ["left", "right", "roof", "gable"]:
		if add.any(func(a: Dictionary) -> bool: return a.at == at or a.at == at + "_corner"):
			letters += {"left": "l", "right": "r", "roof": "u", "gable": "g"}[at]
	return letters


static func look_of(s: Dictionary) -> String:
	return look(s.get("add", []), s.get("size", Vector2i.ZERO))


static func _half(type: String, look: String) -> Vector2:
	if "x" in look:
		return Vector2(look.get_slice("x", 0).to_int(), look.get_slice("x", 1).to_int()) * Land.CELL * 0.5
	return Vector2(Village.size_of(type, 0)) * Land.CELL * 0.5 if Data.buildings.has(type) else Vector2.ZERO


## Where the trees of an orchard of that size stand: three steps from each other, with room in front for baskets and ladders.
static func grove(half: Vector2) -> Array[Vector2]:
	var n := Vector2i(int((half.x * 2.0 - 1.0) / 2.9), int((half.y * 2.0 - 1.0) / 3.0))
	var spots: Array[Vector2] = []
	for i in n.x * n.y:
		spots.append(Vector2((i % n.x - (n.x - 1) * 0.5) * 2.9 - 0.3, (i / n.x - (n.y - 1) * 0.5) * 3.0 - 0.9))
	return spots


## One thing that was built on, in the frame of the building. Null if it is part of the building's own shape, like a loft.
static func annex(type: String, variant: int, look: String, id: String, at: String, far := false) -> ArrayMesh:
	if not AnnexPlans.PLANS.has(id) or far and id in NEAR:
		return null
	var key := "%s%d%s %s %s%s" % [type, variant, "u" if "u" in look else "", id, at, " far" if far else ""]
	if not _made.has(key):
		building(type, variant, false, look)
		var k := Kit.new(hash(key.trim_suffix(" far")), far)
		AnnexPlans.draw(k, type, _bodies["%s%d%s" % [type, variant, look]], id, at)
		_made[key] = k.mesh()
		_marks[key] = k.marks
	return _made[key]


## The colour the building is painted in unless its owner wants another.
static func paint(type: String, variant: int, look: String) -> Color:
	building(type, variant, false, look)
	return _bodies["%s%d%s" % [type, variant, look]].get("paint", Color.TRANSPARENT)


static func annex_marks(type: String, variant: int, look: String, id: String, at: String, kind: String) -> Array:
	annex(type, variant, look, id, at)
	return _marks.get("%s%d%s %s %s" % [type, variant, "u" if "u" in look else "", id, at], {}).get(kind, [])


## Which of its looks a building gets.
static func variant(type: String, id: int) -> int:
	return id % (VARIANTS.get(type, 1) as int)


## Places on a building, by kind: smoke, glow, fire, work. Every entry begins with the place itself.
static func marks(type: String, kind: String, variant := 0, look := "") -> Array:
	building(type, variant, false, look)
	return _marks["%s%d%s" % [type, variant, look]].get(kind, [])


## One stretch of palisade, 2 m long along x.
static func palisade() -> ArrayMesh:
	if not _made.has("palisade"):
		var k := Kit.new(77)
		for i in 8:
			k.stake(Vector3(-0.875 + i * 0.25, -0.5, k.rng.randf_range(-0.03, 0.03)), 3.0 + k.rng.randf_range(-0.16, 0.22), 0.135, k.tint(Kit.OLD, 0.16), 7)
		k.beam(Vector3(-1.02, 1.55, -0.17), Vector3(1.02, 1.55, -0.17), 0.075, k.tint(Kit.DARK), 6)
		_made["palisade"] = k.mesh()
	return _made["palisade"]


## One stretch of rampart, 2 m long along x: boxes of logs full of earth, a walk on top and stakes on the side of the enemy (+z).
static func rampart() -> ArrayMesh:
	if not _made.has("rampart"):
		var k := Kit.new(78)
		for i in 5:
			for z: float in [-0.80, 0.80]:
				k.beam(Vector3(-1.03, 0.02 + i * 0.35, z), Vector3(1.03, 0.02 + i * 0.35, z), 0.185, k.tint(Kit.LOGWOOD, 0.14), 7)
			if i < 4:
				k.beam(Vector3(-0.62 + (i % 2) * 1.2, 0.20 + i * 0.35, -1.12), Vector3(-0.62 + (i % 2) * 1.2, 0.20 + i * 0.35, 1.12), 0.15, k.tint(Kit.DARK, 0.12), 7)
		k.box(Vector3(0, 1.66, 0), Vector3(2.04, 0.10, 1.75), k.tint(Kit.OLD), Kit.Stuff.BOARDS)
		for i in 8:
			k.stake(Vector3(-0.875 + i * 0.25, 1.2, 0.62 + k.rng.randf_range(-0.03, 0.03)), 2.15 + k.rng.randf_range(-0.12, 0.18), 0.130, k.tint(Kit.OLD, 0.16), 7)
		k.beam(Vector3(-1.02, 2.55, 0.46), Vector3(1.02, 2.55, 0.46), 0.07, k.tint(Kit.DARK), 6)
		# the bank of earth in front of it, overgrown long ago
		k.quad(Vector3(-1.02, 0.95, 0.90), Vector3(1.02, 0.95, 0.90), Vector3(1.02, -0.45, 2.45), Vector3(-1.02, -0.45, 2.45), Color(0.62, 0.72, 0.42), Kit.Stuff.MOSS)
		_made["rampart"] = k.mesh()
	return _made["rampart"]


## One stretch of a wall of limestone, 2 m long along x: filled with rubble, a walk of slabs on top and teeth on the side of the enemy (+z).
static func stonewall() -> ArrayMesh:
	if not _made.has("stonewall"):
		var k := Kit.new(83)
		k.crook = 0.0
		var lime := Mason.LIME
		for s: float in [1.0, -1.0]:
			k.inside(C.turned(Vector3.ZERO, 0.0 if s > 0.0 else PI), func() -> void:       # one whole picture on each stretch, so that they join
				k._part += 1
				var foot := 0.98 if s > 0.0 else 0.80
				k.quad(Vector3(-1.01, 4.0, 0.80), Vector3(1.01, 4.0, 0.80), Vector3(1.01, 0.5, 0.80), Vector3(-1.01, 0.5, 0.80), lime, Kit.Stuff.HEWN, [], [Vector2(0, -4.0), Vector2(2.9, -4.0), Vector2(2.9, -0.5), Vector2(0, -0.5)])
				k.quad(Vector3(-1.01, 0.5, 0.80), Vector3(1.01, 0.5, 0.80), Vector3(1.01, -0.8, foot + 0.25), Vector3(-1.01, -0.8, foot + 0.25), Mason.GREY, Kit.Stuff.WALL, [], [Vector2(0, -0.5), Vector2(2.6, -0.5), Vector2(2.6, 0.8), Vector2(0, 0.8)])
				k.quad(Vector3(1, 4.0, 0.8), Vector3(1, 4.0, -0.8), Vector3(1, -0.8, -0.8), Vector3(1, -0.8, 0.8), lime, Kit.Stuff.HEWN))       # seen only where the wall ends
		k.box(Vector3(0, 4.02, 0), Vector3(2.02, 0.12, 1.84), Mason.GREY, Kit.Stuff.SLABS)
		k.box(Vector3(0, 4.38, 0.66), Vector3(2.02, 0.66, 0.34), lime, Kit.Stuff.HEWN)
		for x: float in [-0.5, 0.5]:
			k.box(Vector3(x, 5.05, 0.66), Vector3(0.58, 0.72, 0.34), k.tint(lime, 0.06), Kit.Stuff.HEWN)
			k.box(Vector3(x, 5.44, 0.66), Vector3(0.64, 0.08, 0.44), lime * 0.94, Kit.Stuff.SLABS)
		k.box(Vector3(0, 1.9, 0.82), Vector3(0.12, 0.85, 0.06), Color(0.05, 0.05, 0.05), Kit.Stuff.CLAY)       # a slit for an arrow
		_made["stonewall"] = k.mesh()
	return _made["stonewall"]


## Where a wall of stone turns: a round of the same stone fills the gap between two stretches.
static func stonecorner() -> ArrayMesh:
	if not _made.has("stonecorner"):
		var k := Kit.new(84)
		k.crook = 0.0
		k.lathe(Vector3.ZERO, [Vector2(1.06, -0.8), Vector2(0.86, 0.5), Vector2(0.84, 4.0), Vector2(0.94, 4.0), Vector2(0.94, 4.08), Vector2(0, 4.085)], Mason.LIME, Kit.Stuff.HEWN, 12)
		_made["stonecorner"] = k.mesh()
	return _made["stonecorner"]


## One stretch of a bank of earth, 2 m long along x: grass over clay, short stakes that lean out, a ditch on the side of the enemy (+z).
static func earthwall() -> ArrayMesh:
	if not _made.has("earthwall"):
		var k := Kit.new(80)
		var line := [Vector2(-2.1, -0.35), Vector2(-1.35, 0.55), Vector2(-0.70, 1.42), Vector2(0.05, 1.52), Vector2(0.62, 1.02), Vector2(1.35, 0.05), Vector2(1.95, -0.42), Vector2(2.6, -0.30), Vector2(3.1, -0.02)]      # z, y from the back over the crest into the ditch
		const COLUMNS := 4
		var at := func(i: int, j: int) -> Vector3:       # bumpy in the middle, the same at both ends
			var bump := 0.0 if i in [0, COLUMNS] else 0.10 * sin(i * 2.9 + j * 1.7)
			return Vector3(-1.02 + 2.04 * i / COLUMNS, line[j].y + bump, line[j].x + bump * 0.6)
		for j in line.size() - 1:
			var slope: Vector2 = line[j + 1] - line[j]
			var n := Vector3(0, slope.x, -slope.y).normalized()
			for i in COLUMNS:
				var worn := j == 2 or j == 5
				k.quad(at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1), Color(0.66, 0.54, 0.38) if worn else Color(0.62, 0.72, 0.42), Kit.Stuff.CLAY if worn else Kit.Stuff.MOSS, [n, n, n, n])
		for i in 5:
			var x := -0.84 + i * 0.42 + k.rng.randf_range(-0.05, 0.05)
			k.beam(Vector3(x, 0.55, 0.55), Vector3(x + k.rng.randf_range(-0.06, 0.06), 1.95, 1.55), 0.085, k.tint(Kit.OLD, 0.16), 6, Kit.Stuff.LOG, 0.014)
		_made["earthwall"] = k.mesh()
	return _made["earthwall"]


## Iron spikes strewn over two metres by two; one always points up.
static func caltrops() -> ArrayMesh:
	if not _made.has("caltrops"):
		var k := Kit.new(81)
		k.crook = 0.0
		for i in 13:
			var p := Vector3(k.rng.randf_range(-0.95, 0.95), 0.09, k.rng.randf_range(-0.95, 0.95))
			var turn := k.rng.randf() * TAU
			for tip: Vector3 in [Vector3.UP, Vector3(0.94, -0.33, 0), Vector3(-0.47, -0.33, 0.82), Vector3(-0.47, -0.33, -0.82)]:
				k.beam(p, p + tip.rotated(Vector3.UP, turn) * 0.23, 0.030, Kit.IRON * 1.5, 4, Kit.Stuff.IRON, 0.003, false)
		_made["caltrops"] = k.mesh()
	return _made["caltrops"]


## One stretch of plank road, 2 m long along x: poles on the ground and split logs across them, the flat side up.
static func planks() -> ArrayMesh:
	if not _made.has("planks"):
		var k := Kit.new(82)
		for z: float in [-0.74, 0.74]:
			k.beam(Vector3(-1.02, 0.01, z), Vector3(1.02, 0.01, z), 0.10, k.tint(Kit.DARK), 5)
		for i in 8:
			var wide := 1.12 + k.rng.randf_range(-0.10, 0.10)
			var x := -0.875 + i * 0.25
			var slant := k.rng.randf_range(-0.035, 0.035)
			var y := 0.085 + k.rng.randf_range(-0.012, 0.012)
			k.box(Vector3(x, y, k.rng.randf_range(-0.05, 0.05)), Vector3(0.235, 0.10, wide * 2.0), k.tint(Kit.OLD, 0.16), Kit.Stuff.PLANK, Basis(Vector3.UP, slant))
		_made["planks"] = k.mesh()
	return _made["planks"]


const STOREY := 2.4
const STOREYS := 6

## Poles, planks and ladders round a great work. Every storey is a sixth of the whole.
static func scaffold(type: String) -> ArrayMesh:
	var key := "scaffold " + type
	if not _made.has(key):
		var k := Kit.new(79)
		var half := Vector2(Data.buildings[type].size[0], Data.buildings[type].size[1]) * Land.CELL * 0.5
		for n in STOREYS:
			var y := n * STOREY
			for side in 4:
				var long := half.x if side % 2 == 0 else half.y
				var away := half.y if side % 2 == 0 else half.x
				k.inside(C.turned(Vector3.ZERO, side * PI / 2), func() -> void:
					var spans := roundi(long * 2.0 / 2.6)
					for i in spans + 1:
						var x := lerpf(-long, long, float(i) / spans)
						for z: float in [away - 0.35, away + 0.75]:
							k.beam(Vector3(x, y - (0.4 if n == 0 else 0.0), z), Vector3(x + k.rng.randf_range(-0.05, 0.05), y + STOREY + 0.5, z), 0.055, k.tint(Kit.HONEY, 0.16), 5, Kit.Stuff.BARK if i % 3 else Kit.Stuff.BIRCH)
						k.beam(Vector3(x, y + STOREY - 0.12, away - 0.55), Vector3(x, y + STOREY - 0.12, away + 0.95), 0.045, k.tint(Kit.HONEY, 0.16), 5, Kit.Stuff.BARK)
						if i == spans:
							break
						var next := lerpf(-long, long, float(i + 1) / spans)
						k.beam(Vector3(x, y + STOREY + 0.45, away + 0.77), Vector3(next, y + STOREY + 0.45, away + 0.77), 0.04, k.tint(Kit.HONEY, 0.16), 5, Kit.Stuff.BARK)
						for j in 3:
							if k.rng.randf() < 0.9:
								k.box(Vector3((x + next) * 0.5, y + STOREY - 0.04, away - 0.14 + j * 0.34), Vector3(next - x + 0.3, 0.05, 0.30), k.tint(Kit.HONEY, 0.14), Kit.Stuff.PLANK, Basis(Vector3.BACK, k.rng.randf_range(-0.012, 0.012)))
						if (i + n) % 4 == 1:
							k.beam(Vector3(x, y + 0.1, away + 0.80), Vector3(next, y + STOREY, away + 0.80), 0.045, k.tint(Kit.HONEY, 0.16), 5, Kit.Stuff.BARK)
						if (i + n * 3) % 7 == 3:       # a ladder up to the next storey
							for s: float in [-0.2, 0.2]:
								k.beam(Vector3((x + next) * 0.5 + s, y, away + 1.25), Vector3((x + next) * 0.5 + s, y + STOREY + 0.6, away + 0.85), 0.03, Kit.HONEY, 5)
							for r in 8:
								var up := (r + 0.7) / 9.0
								k.beam(Vector3((x + next) * 0.5 - 0.2, y + up * (STOREY + 0.6), away + 1.25 - 0.4 * up), Vector3((x + next) * 0.5 + 0.2, y + up * (STOREY + 0.6), away + 1.25 - 0.4 * up), 0.02, Kit.HONEY, 4))
		_made[key] = k.mesh()
	return _made[key]


## How much of the scaffold stands when so much of the building does.
static func scaffolding(built: float) -> float:
	return minf(built + 0.18, 1.0)


static func flame() -> ArrayMesh:
	if not _made.has("flame"):
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		for a: float in [0.0, PI / 3, PI * 2 / 3]:
			var x := Vector3(cos(a), 0, sin(a)) * 0.62
			for q: Array in [[-x, Vector2(0, 1)], [x, Vector2(1, 1)], [x + Vector3(0, 2.1, 0), Vector2(1, 0)], [-x, Vector2(0, 1)], [x + Vector3(0, 2.1, 0), Vector2(1, 0)], [-x + Vector3(0, 2.1, 0), Vector2(0, 0)]]:
				v.append(q[0])
				uv.append(q[1])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_TEX_UV] = uv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_made["flame"] = m
	return _made["flame"]
