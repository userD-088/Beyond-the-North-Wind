class_name Models extends RefCounted
## Every building of the game, near and far. The front looks south (+z), y = 0 is the ground, the middle of the plot is the origin.

const TOWER_TOP := 9.4
const HOUSES := 6
const C := preload("res://src/world/carpenter.gd")
const VARIANTS := {"house": HOUSES, "clanhouse": 3, "boulder": 3}

static var _made := {}
static var _marks := {}


static func building(type: String, variant := 0, far := false) -> ArrayMesh:
	var key := "%s%d%s" % [type, variant, "far" if far else ""]
	if not _made.has(key):
		var k := Kit.new(hash("%s%d" % [type, variant]), far)
		if VillagePlans.PLANS.has(type):
			VillagePlans.PLANS[type].call(k, variant)
		elif FortPlans.PLANS.has(type):
			FortPlans.PLANS[type].call(k, variant)
		elif not Goods.draw(k, type):
			push_error("no plan for " + type)
		_made[key] = k.mesh()
		_marks[key] = k.marks
	return _made[key]


## Which of its looks a building gets.
static func variant(type: String, id: int) -> int:
	return id % (VARIANTS.get(type, 1) as int)


## Places on a building, by kind: smoke, glow, fire, work. Every entry begins with the place itself.
static func marks(type: String, kind: String, variant := 0) -> Array:
	building(type, variant)
	return _marks["%s%d" % [type, variant]].get(kind, [])


## One stretch of palisade, 2 m long along x.
static func palisade() -> ArrayMesh:
	if not _made.has("palisade"):
		var k := Kit.new(77)
		for i in 8:
			k.stake(Vector3(-0.875 + i * 0.25, -0.5, k.rng.randf_range(-0.03, 0.03)), 3.0 + k.rng.randf_range(-0.16, 0.22), 0.135, k.tint(Kit.OLD, 0.16), 7)
		k.beam(Vector3(-1.02, 1.55, -0.17), Vector3(1.02, 1.55, -0.17), 0.075, k.tint(Kit.DARK), 6)
		_made["palisade"] = k.mesh()
	return _made["palisade"]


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
