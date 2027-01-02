class_name Plants extends RefCounted
## Trees made of photographed twigs on modelled trunks, and what else grows.

enum Stuff { BARK, BIRCH, LEAF, NEEDLE, CROP }
enum Leaf { NONE, BIRCH, ROWAN, OAK, WILLOW, HAZEL }        # how the leaves turn in autumn

## Every shape a tree can have: kind, seed.
const LOOKS := [[Land.Plant.SPRUCE, 1], [Land.Plant.SPRUCE, 2], [Land.Plant.PINE, 3], [Land.Plant.PINE, 4], [Land.Plant.BIRCH, 5], [Land.Plant.BIRCH, 6],
	[Land.Plant.ROWAN, 7], [Land.Plant.OAK, 8], [Land.Plant.OAK, 9], [Land.Plant.WILLOW, 10]]
const TALL := [13.0, 12.6, 14.2, 13.2, 12.4, 12.0, 6.8, 15.6, 12.6, 12.4]     # metres a far picture shows upwards; it is three quarters as wide

static var cards: Dictionary = Data.read("assets/photo/plants.json")
static var _made := {}


## Which shape a tree of this kind has at a place.
static func look(kind: int, luck: float) -> int:
	match kind:
		Land.Plant.SPRUCE: return 0 if luck < 0.55 else 1
		Land.Plant.PINE: return 2 if luck < 0.55 else 3
		Land.Plant.BIRCH: return 4 if luck < 0.6 else 5
		Land.Plant.ROWAN: return 6
		Land.Plant.OAK: return 7 if luck < 0.55 else 8
	return 9


static func leaf_of(which: int) -> Leaf:
	return {Land.Plant.BIRCH: Leaf.BIRCH, Land.Plant.ROWAN: Leaf.ROWAN, Land.Plant.OAK: Leaf.OAK, Land.Plant.WILLOW: Leaf.WILLOW}.get(LOOKS[which][0], Leaf.NONE)


## Collects limbs and twigs for one plant and turns them into a mesh.
class Shoot:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()                 # a: how much light reaches in here
	var uv := PackedVector2Array()
	var bare := PackedVector2Array()            # the same place on the winter twig
	var more := PackedFloat32Array()            # stuff, luck, how loosely it hangs, kind of leaf
	var index := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	var heart := Vector3(0, 7, 0)               # middle of the crown: normals point away from it
	var crown := Vector3(3, 4, 3)
	var leaf := Leaf.NONE
	var plain := false                          # fewer sides and folds for the distance

	func vert(p: Vector3, normal: Vector3, color: Color, at: Vector2, winter: Vector2, stuff: int, luck: float, loose: float) -> int:
		v.append(p)
		n.append(normal)
		c.append(color)
		uv.append(at)
		bare.append(winter)
		more.append_array([stuff, luck, loose, leaf])
		return v.size() - 1

	## A trunk or limb through some points, radius from the first to the last. tones: a colour for each point instead of one for all.
	func limb(path: Array, r0: float, r1: float, sides: int, color: Color, stuff := Stuff.BARK, tones := []) -> void:
		var rows: Array[int] = []
		var along := 0.0
		var x := Vector3.ZERO
		for i in path.size():
			var p: Vector3 = path[i]
			var dir := ((path[mini(i + 1, path.size() - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
			if i == 0:
				x = dir.cross(Vector3.RIGHT if absf(dir.x) < 0.8 else Vector3.UP).normalized()
			else:
				along += p.distance_to(path[i - 1])
				x = (x - dir * x.dot(dir)).normalized()
			var y := x.cross(dir)
			var r := lerpf(r0, r1, float(i) / (path.size() - 1))
			rows.append(v.size())
			if not tones.is_empty():
				color = tones[i]
			for k in sides + 1:
				var out := x * cos(TAU * k / sides) + y * sin(TAU * k / sides)
				vert(p + out * r, out, Color(color, shade(p + out * r)), Vector2(TAU * r0 * k / sides, along) / 1.6, Vector2.ZERO, stuff, 0.0, 0.0)
		for i in path.size() - 1:
			for k in sides:
				var a := rows[i] + k
				var b := rows[i + 1] + k
				index.append_array([a, b, b + 1, a, b + 1, a + 1])

	func shade(p: Vector3) -> float:
		return clampf(0.30 + 0.75 * smoothstep(0.25, 1.05, ((p - heart) / crown).length()), 0.0, 1.0)

	## A photographed twig growing from a place along dir, lying flat across side. bend lowers its tip, fold lifts its middle, tip is its width up there.
	func spray(at: Vector3, dir: Vector3, side: Vector3, long: float, card: String, color: Color, stuff := Stuff.LEAF, winter := "", bend := 0.0, fold := 0.0, wide := 1.0, half := false, tip := 1.0) -> void:
		var r: Array = Plants.cards[card]
		var w: Array = Plants.cards[winter] if winter != "" else [0, 0, 0, 0]
		var broad: float = long * r[2] * 4096.0 / (r[3] * 3072.0) * wide
		var luck := rng.randf()
		var up := side.cross(dir).normalized()
		var steps := 1 if plain else 2
		var across := [0.5, 1.0] if half else ([0.0, 1.0] if fold == 0.0 or plain else [0.0, 0.5, 1.0])
		var first := v.size()
		for i in steps + 1:
			var t := float(i) / steps
			for u: float in across:
				var p := at + dir * long * t + side * broad * lerpf(1.0, tip, t) * (u - 0.5) + Vector3.DOWN * bend * t * t + up * fold * (1.0 - absf(u - 0.5) * 2.0)
				var normal := (((p - heart) / crown).normalized() + Vector3.UP * 0.45).normalized()
				var tone := color * lerpf(0.36, 0.60, t)
				vert(p, normal, Color(tone.r, tone.g, tone.b, shade(p)), Vector2(r[0] + r[2] * u, r[1] + r[3] * (1.0 - t)), Vector2(w[0] + w[2] * u, w[1] + w[3] * (1.0 - t)), stuff, luck, t)
		var k := across.size()
		for i in steps:
			for j in k - 1:
				var a := first + i * k + j
				index.append_array([a, a + k, a + k + 1, a, a + k + 1, a + 1])

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = bare
		arrays[Mesh.ARRAY_CUSTOM0] = more
		arrays[Mesh.ARRAY_INDEX] = index
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m


## One tree. far = the plain version for the middle distance.
static func tree(which: int, far := false) -> ArrayMesh:
	var key := "tree%d%s" % [which, far]
	if not _made.has(key):
		var s := Shoot.new()
		s.rng.seed = LOOKS[which][1] * 31 + 5
		s.plain = far
		match LOOKS[which][0]:
			Land.Plant.SPRUCE: _spruce(s, far, which == 1)
			Land.Plant.PINE: _pine(s, far, which == 3)
			Land.Plant.BIRCH: _birch(s, far, which == 5)
			Land.Plant.ROWAN: _rowan(s, far)
			Land.Plant.OAK: _oak(s, far, which == 8)
			Land.Plant.WILLOW: _willow(s, far)
		_made[key] = s.mesh()
	return _made[key]


static func _dir(angle: float, rise: float) -> Vector3:
	return Vector3(cos(angle), rise, sin(angle)).normalized()


static func _spruce(s: Shoot, far: bool, slim: bool) -> void:
	var h := 11.6 if slim else 12.0
	var reach := 1.85 if slim else 2.7
	s.heart = Vector3(0, h * 0.40, 0)
	s.crown = Vector3(reach * 0.9, h * 0.62, reach * 0.9)
	s.limb([Vector3(0, -0.4, 0), Vector3(0.03, h * 0.4, 0.02), Vector3(0, h - 0.5, 0)], 0.21, 0.03, 4 if far else 8, Color(0.58, 0.50, 0.43))
	var arms := 58 if far else 124
	for i in arms:
		var t := pow(float(i) / (arms - 1), 0.88)
		var y := lerpf(0.75, h - 1.3, t) + s.rng.randf_range(-0.18, 0.18)
		var long := lerpf(reach, 0.72, pow(t, 0.82)) * s.rng.randf_range(0.66, 1.14)
		var a := i * 2.399 + s.rng.randf_range(-0.35, 0.35)
		var dir := _dir(a, lerpf(-0.30, 0.65, pow(t, 1.5)) + s.rng.randf_range(-0.14, 0.14))
		var side := dir.cross(Vector3.UP).normalized().rotated(dir, s.rng.randf_range(-0.55, 0.55))
		var tone := Color.WHITE * s.rng.randf_range(0.80, 1.16)
		var foot := Vector3(0, y, 0) + dir * 0.05
		s.spray(foot, dir, side, long, "spruce%d" % (i % 3), tone, Stuff.NEEDLE, "", 0.16 * long, 0.16 * long, (1.5 if far else 1.15) + 0.45 * t)
		if not far:      # side shoots and what hangs below the bough
			s.spray(foot + dir * long * 0.10, dir, side.cross(dir), long * 0.88, "spruce%d" % ((i + 1) % 3), tone * 0.88, Stuff.NEEDLE, "", 0.16 * long, 0.0, 1.05, true)
			if long > 1.4 and i % 3:
				var aside := dir.rotated(Vector3.UP, 0.62 if i % 2 else -0.62)
				s.spray(foot + dir * long * 0.30, (aside + Vector3.DOWN * 0.12).normalized(), aside.cross(Vector3.UP).normalized().rotated(aside, s.rng.randf_range(-0.6, 0.6)), long * 0.66, "spruce%d" % ((i + 2) % 3), tone * 1.06, Stuff.NEEDLE, "", 0.12 * long, 0.08 * long, 1.15)
	for i in 2 if far else 3:
		s.spray(Vector3(0, h - 1.9, 0), Vector3.UP, Vector3.RIGHT.rotated(Vector3.UP, i * PI / 3), 2.6, "sprucetop", Color.WHITE, Stuff.NEEDLE, "", 0.0, 0.0, 0.72, false, 0.22)


static func _pine(s: Shoot, far: bool, crooked: bool) -> void:
	var h := 11.5 if crooked else 12.6
	s.heart = Vector3(0.1, h * 0.72, 0)
	s.crown = Vector3(2.5, 3.2, 2.5)
	var lean := Vector3(0.55, 0, 0.2) if crooked else Vector3(0.12, 0, 0.05)
	var at := func(t: float) -> Vector3: return Vector3(lean.x * sin(t * 2.6), h * t, lean.z * sin(t * 2.0))
	var old := Color(0.62, 0.50, 0.42)
	var red := Color(0.98, 0.60, 0.36)
	s.limb([Vector3(0, -0.4, 0), at.call(0.18), at.call(0.30), at.call(0.50), at.call(0.72), at.call(0.96)], 0.24, 0.05, 5 if far else 9, old, Stuff.BARK, [old, old, old, red, red, red])
	var count := 10 if far else 19
	for i in count:
		var t := lerpf(0.48, 0.96, pow(float(i) / (count - 1), 0.8))
		var a := i * 2.4 + s.rng.randf_range(-0.4, 0.4)
		var from: Vector3 = at.call(t)
		var long := lerpf(2.6, 0.6, smoothstep(0.5, 1.0, t)) * s.rng.randf_range(0.65, 1.2)
		var to := from + _dir(a, 0.20 + 0.6 * t * t) * long
		if not far:
			s.limb([from, from.lerp(to, 0.5) + Vector3(0, -0.12, 0), to], 0.055, 0.022, 4, Color(0.85, 0.58, 0.40))
		for k in 3 if far else 6:
			var dir := _dir(a + s.rng.randfn() * 0.9, s.rng.randf_range(0.35, 1.6))
			var place := from.lerp(to, 1.05 - 0.13 * k) + Vector3(s.rng.randfn(), 0, s.rng.randfn()) * 0.16
			s.spray(place - dir * 0.2, dir, dir.cross(Vector3.UP).normalized().rotated(dir, s.rng.randf() * PI), (1.9 if far else 1.25) * s.rng.randf_range(0.75, 1.2), "pine%d" % (k % 2), Color(1.20, 1.36, 1.05) * s.rng.randf_range(0.80, 1.18), Stuff.NEEDLE, "", 0.10, 0.10)


## Leafy twigs all round the end of a limb.
static func _tuft(s: Shoot, at: Vector3, out: Vector3, count: int, size: float, card: String, kinds: int, color: Color, hang := 0.0) -> void:
	for i in count:
		var dir := (out + Vector3(s.rng.randfn(), s.rng.randfn() * 0.75 + 0.30, s.rng.randfn()) * 0.62).normalized()
		dir = (dir + Vector3.DOWN * hang).normalized()
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized().rotated(dir, s.rng.randf() * PI)
		var foot := at + Vector3(s.rng.randfn(), s.rng.randfn(), s.rng.randfn()) * size * 0.18 - dir * size * 0.32
		s.spray(foot, dir, side, size * s.rng.randf_range(0.72, 1.2), card + (str(s.rng.randi() % kinds) if kinds > 0 else ""), color * s.rng.randf_range(0.80, 1.18), Stuff.LEAF, "bare%d" % (s.rng.randi() % 3), size * (0.10 + hang * 0.3), size * 0.06)


## Fills a crown: twigs spread evenly over its shell and through it, each on a thin limb from the nearest strong one below.
static func _crown(s: Shoot, bones: Array, count: int, cards: int, size: float, card: String, kinds: int, color: Color, far: bool, hang := 0.0, lowest := -0.75, bark := Color(0.52, 0.44, 0.39)) -> void:
	for i in count:
		var y := lerpf(1.0, lowest, (i + 0.5) / count)
		var a := i * 2.399 + s.rng.randf_range(-0.25, 0.25)
		var ring := sqrt(maxf(1.0 - y * y, 0.02))
		var deep := s.rng.randf_range(0.66, 1.0) if i % 3 or y > 0.6 else s.rng.randf_range(0.25, 0.6)
		var p := s.heart + Vector3(cos(a) * ring, y, sin(a) * ring) * s.crown * deep * s.rng.randf_range(0.86, 1.08)
		var out := ((p - s.heart) / s.crown).normalized()
		var from: Vector3 = bones[0]
		var best := INF
		for b: Vector3 in bones:
			var d := b.distance_to(p) + (6.0 if b.y > p.y + 0.2 else 0.0)
			if d < best:
				best = d
				from = b
		if not far and from.distance_to(p) > 0.5:
			s.limb([from, from.lerp(p, 0.5) + Vector3(0, -0.10 * from.distance_to(p), 0), p], 0.018 + 0.016 * from.distance_to(p), 0.010, 3, bark)
		_tuft(s, p, out, cards, size, card, kinds, color, hang)


static func _birch(s: Shoot, far: bool, twin: bool) -> void:
	s.leaf = Leaf.BIRCH
	var h := 10.4 if twin else 11.2
	s.heart = Vector3(-0.1 if twin else 0.15, h * 0.62, 0)
	s.crown = Vector3(2.2, h * 0.39, 2.0) if twin else Vector3(1.75, h * 0.40, 1.75)
	var bones := []
	for stem: Array in [[0.14, 0.05, 1.0], [-0.42, 0.22, 0.88]] if twin else [[0.10, 0.06, 1.0]]:
		var top: float = h * stem[2]
		var at := func(t: float) -> Vector3: return Vector3(stem[0] * top * 0.30 * t * (1.0 + 0.5 * sin(t * 5.0)), top * t, stem[1] * top * 0.30 * t)
		s.limb([Vector3(0, -0.4, 0), at.call(0.2), at.call(0.45), at.call(0.7), at.call(0.95)], 0.15 * stem[2], 0.025, 4 if far else 8, Color.WHITE, Stuff.BIRCH)
		for i in 12:
			bones.append(at.call(0.24 + i * 0.06))
	_crown(s, bones, 26 if far else 58, 3 if far else 4, 1.7 if far else 1.15, "birch", 3, Color(0.88, 0.95, 0.80), far, 0.22, -0.92)


static func _rowan(s: Shoot, far: bool) -> void:
	s.leaf = Leaf.ROWAN
	s.heart = Vector3(0, 3.7, 0)
	s.crown = Vector3(1.75, 2.0, 1.75)
	var bones := []
	for k in 1 if far else 3:
		var a := k * 2.2
		var path := [Vector3(cos(a) * 0.12, -0.3, sin(a) * 0.12), Vector3(cos(a) * 0.3, 1.5, sin(a) * 0.3), Vector3(cos(a) * 0.65, 3.4, sin(a) * 0.65), Vector3(cos(a) * 0.8, 4.6, sin(a) * 0.8)]
		s.limb(path, 0.085, 0.02, 4 if far else 6, Color(0.66, 0.62, 0.58))
		bones += [path[1], path[1].lerp(path[2], 0.5), path[2], path[3]]
	_crown(s, bones, 9 if far else 18, 3 if far else 4, 1.55 if far else 1.1, "rowan", 2, Color(0.95, 1.0, 0.92), far, 0.1)


static func _oak(s: Shoot, far: bool, young: bool) -> void:
	s.leaf = Leaf.OAK
	var h := 10.0 if young else 11.8
	s.heart = Vector3(0, h * 0.62, 0)
	s.crown = Vector3(3.6, h * 0.40, 3.6) if young else Vector3(4.9, h * 0.40, 4.7)
	var bark := Color(0.60, 0.54, 0.47)
	var fork := Vector3(0.1, h * (0.30 if young else 0.24), 0.05)
	s.limb([Vector3(0, -0.5, 0), Vector3(0, 0.5, 0), fork], 0.34 if young else 0.52, 0.24 if young else 0.38, 6 if far else 11, bark)
	var bones := []
	var limbs := 5 if young else 6
	for i in limbs + 1:
		var a := TAU * i / limbs + s.rng.randf_range(-0.3, 0.3)
		var rise := s.rng.randf_range(0.6, 1.5) if i < limbs else 6.0
		var elbow := fork + _dir(a, rise) * s.crown.x * 0.45
		var end := elbow + _dir(a + s.rng.randf_range(-0.6, 0.6), rise * 0.7 + 0.2) * s.crown.x * 0.42
		s.limb([fork - Vector3(0, 0.3, 0), fork.lerp(elbow, 0.5) + Vector3(0, -0.15, 0), elbow, end], 0.17 if young else 0.25, 0.05, 4 if far else 7, bark)
		bones += [fork.lerp(elbow, 0.6), elbow, elbow.lerp(end, 0.5), end]
	_crown(s, bones, 26 if far else 56, 4 if far else 5, 2.5 if far else 1.7, "oak", 2, Color(0.60, 0.68, 0.56), far, 0.0, -0.62, bark)


static func _willow(s: Shoot, far: bool) -> void:
	s.leaf = Leaf.WILLOW
	s.heart = Vector3(0, 5.0, 0)
	s.crown = Vector3(3.5, 3.4, 3.5)
	var bark := Color(0.66, 0.60, 0.50)
	s.limb([Vector3(0, -0.4, 0), Vector3(0.1, 1.0, 0), Vector3(0.05, 2.3, 0.05)], 0.36, 0.30, 5 if far else 10, bark)
	var bones := []
	for i in 7:
		var a := i * 2.4 + s.rng.randf_range(-0.2, 0.2)
		var from := Vector3(cos(a) * 0.15, 2.2, sin(a) * 0.15)
		var top := from + _dir(a, 1.9) * s.rng.randf_range(2.8, 4.4)
		var tip := top + _dir(a, 0.1) * s.rng.randf_range(0.8, 1.4)
		s.limb([from, from.lerp(top, 0.5) + Vector3(0, 0.2, 0), top, tip], 0.11, 0.02, 3 if far else 5, bark)
		bones += [from.lerp(top, 0.5), top, tip]
	_crown(s, bones, 20 if far else 40, 3 if far else 4, 2.5 if far else 1.75, "willow", 0, Color(0.95, 1.0, 0.86), far, 0.85, -0.6, bark)


## Small things that stand where the rules put them.
static func small(what: String) -> ArrayMesh:
	if not _made.has(what):
		var s := Shoot.new()
		s.rng.seed = hash(what)
		s.heart = Vector3(0, -1.2, 0)
		s.crown = Vector3.ONE
		match what:
			"rye", "barley", "flax", "cabbage", "cucumber", "fireweed", "wheat", "woad", "madder":
				var look: Array = {"rye": [1.35, "rye", "ryegreen", 0.95], "barley": [0.98, "rye", "ryegreen", 1.15], "wheat": [1.12, "rye", "ryegreen", 1.1], "woad": [0.95, "butter", "dock", 1.0], "madder": [0.70, "berry", "berry", 1.3], "flax": [0.80, "bluet", "bluet", 0.9], "cabbage": [0.52, "dock", "dock", 1.2], "cucumber": [0.46, "butter", "dock", 2.3], "fireweed": [1.25, "fireweed0", "fireweed1", 1.0]}[what]
				for i in 3:
					var a := i * PI / 3 + 0.2
					s.spray(Vector3(0, -0.05, 0), Vector3.UP, Vector3(cos(a), 0, sin(a)), look[0], look[1], Color(1.18, 1.0, 0.72) if what == "wheat" else Color.WHITE, Stuff.CROP, look[2], 0.0, 0.0, look[3])
			"hazel", "juniper":
				s.leaf = Leaf.HAZEL if what == "hazel" else Leaf.NONE
				s.heart = Vector3(0, 0.9, 0)
				s.crown = Vector3(1.4, 1.4, 1.4)
				for i in 15:
					var a := i * 2.4
					var dir := _dir(a, s.rng.randf_range(0.5, 2.6))
					var foot := Vector3(cos(a), 0, sin(a)) * s.rng.randf_range(0.0, 0.35)
					var side := dir.cross(Vector3.UP).normalized().rotated(dir, s.rng.randf() * PI)
					if what == "hazel":
						s.spray(foot, dir, side, s.rng.randf_range(1.6, 2.5), "hazel%d" % (i % 2), Color.WHITE * s.rng.randf_range(0.8, 1.1), Stuff.LEAF, "bare%d" % (i % 3), 0.25, 0.15)
					elif i < 8:
						s.spray(foot, _dir(a, 5.0), side, s.rng.randf_range(1.4, 2.4), "juniper", Color.WHITE * s.rng.randf_range(0.8, 1.1), Stuff.NEEDLE, "", 0.0, 0.1)
		_made[what] = s.mesh()
	return _made[what]
